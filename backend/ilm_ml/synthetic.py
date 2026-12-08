"""Synthetic screening sessions for building and testing the pipeline.

THESE ARE NOT CHILDREN. They are made-up sessions with raw strokes and raw
WAV audio, generated so that the feature extractor, training, thresholds and
server scoring can be built and checked end to end before the clinician-
labelled pilot data exists. A model trained on them must never be used to
make decisions about real children.

How a synthetic child is made:
- grade 1-5; older children write and read faster;
- `at_risk` (about 15%), in degrees from mild to marked: slower rapid naming, more pauses, slower and
  missed sound-game answers, more hesitation while writing (spelling);
- `motor` (about 10%, independent): slow, uneven handwriting only, reading
  normal. Should get a handwriting note, not a follow-up;
- left-handed (about 12%): slightly slower writing, no reading difference.
  Used to check the model does not flag left-handers;
- room noise varies, as in real classrooms;
- about 4% of labels are flipped, like clinician disagreement.
"""

from __future__ import annotations

import io
import wave
from dataclasses import dataclass

import numpy as np

RATE = 16_000
ITEM_PROMPTS = [("pa-ur-1", 5), ("pa-en-1", 5), ("nwr-ur-1", 5), ("nwr-en-1", 5)]


@dataclass
class SyntheticChild:
    grade: int
    at_risk: bool
    motor: bool
    left_handed: bool
    writing: list[dict]
    recordings: list[tuple[str, int | None, bytes]]
    expected_items: int


def _wav(signal: np.ndarray) -> bytes:
    pcm = (np.clip(signal, -1, 1) * 32767).astype("<i2")
    buf = io.BytesIO()
    with wave.open(buf, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    return buf.getvalue()


def _speech(rng, onset: float, units: int, unit_s: float, pause_p: float, pause_s: float, noise_db: float) -> bytes:
    """Room noise, then `units` voiced bursts (syllables / words) with short
    gaps, and a longer pause after each with probability `pause_p`."""
    parts = [rng.normal(0, 1, int(onset * RATE))]
    for _ in range(units):
        n = int(max(rng.normal(unit_s, unit_s * 0.25), 0.08) * RATE)
        t = np.arange(n) / RATE
        f0 = rng.uniform(180, 300)
        envelope = np.sin(np.pi * np.arange(n) / n)
        voice = envelope * (np.sin(2 * np.pi * f0 * t) + 0.5 * np.sin(4 * np.pi * f0 * t))
        parts.append(voice * 0.3 * 10 ** (-noise_db / 20) + rng.normal(0, 1, n))
        gap = rng.uniform(0.05, 0.15)
        if rng.random() < pause_p:
            gap += rng.uniform(pause_s * 0.6, pause_s * 1.6)
        parts.append(rng.normal(0, 1, int(gap * RATE)))
    parts.append(rng.normal(0, 1, int(0.4 * RATE)))
    noise_amp = 10 ** (noise_db / 20)
    return _wav(np.concatenate(parts) * noise_amp)


def _word_strokes(rng, speed: float, hesitation: float, wobble: float, n_strokes: int) -> dict:
    strokes, t, x0 = [], 0, 20.0
    base_h = rng.uniform(50, 70)
    for _ in range(n_strokes):
        points = []
        n = int(rng.integers(8, 20))
        h = base_h * max(rng.normal(1, wobble), 0.3)
        for i in range(n):
            points.append(
                {
                    "x": x0 + i * 3 + rng.normal(0, 1),
                    "y": 100 + h * np.sin(np.pi * i / max(n - 1, 1)) + rng.normal(0, 1),
                    "t": int(t),
                    "p": None,
                }
            )
            t += max(rng.normal(25 / speed, 12 * wobble / speed), 4)
        strokes.append(points)
        x0 += 30
        t += rng.uniform(120, 350) / speed
        if rng.random() < hesitation:
            t += rng.uniform(1600, 3500)
    return {"prompt_id": "w-syn", "canvas_width": 360, "canvas_height": 200, "strokes": strokes}


def make_child(rng: np.random.Generator, grade: int | None = None, at_risk: bool | None = None) -> SyntheticChild:
    """`grade` and `at_risk` are random unless given (the demo data sets them)."""
    forced = at_risk is not None
    grade = int(rng.integers(1, 6)) if grade is None else grade
    at_risk = bool(rng.random() < 0.15) if at_risk is None else at_risk
    motor = bool(rng.random() < 0.10)
    left = bool(rng.random() < 0.12)
    age = (grade - 1) / 4  # 0..1
    # Children differ a lot even without any difficulty, and difficulty
    # comes in degrees: a mild case looks much like a slow typical reader.
    personal = rng.normal(0, 0.45)
    sev = rng.uniform(0.15, 1.0) if at_risk else 0.0

    # Writing.
    speed = (0.6 + 0.7 * age) * np.exp(rng.normal(0, 0.2))
    if left:
        speed *= 0.9
    if motor:
        speed *= 0.6
    hesitation = 0.08 + 0.15 * sev + max(personal, 0) * 0.15
    wobble = 0.15 + (0.25 if motor else 0) + 0.04 * sev + abs(rng.normal(0, 0.06))
    writing = []
    for _ in range(6):
        if rng.random() < 0.04 + 0.08 * sev:
            writing.append({"prompt_id": "w-syn", "canvas_width": 360, "canvas_height": 200, "strokes": []})
            continue
        n = int(rng.integers(3, 7)) + int(rng.integers(0, 3) * sev)
        writing.append(_word_strokes(rng, speed, hesitation, wobble, n))

    # Reading.
    noise_db = rng.uniform(-62, -38)
    slow = 1 + 0.35 * sev + personal * 0.45 + (1 - age) * 0.5
    slow = max(slow, 0.6)
    pause_p = min(0.08 + 0.12 * sev + max(personal, 0) * 0.12 + (1 - age) * 0.08, 0.8)
    recordings: list[tuple[str, int | None, bytes]] = []
    expected = 0
    for prompt, items in ITEM_PROMPTS:
        for i in range(1, items + 1):
            expected += 1
            if rng.random() < 0.06 + 0.12 * sev + (1 - age) * 0.06:
                continue  # said nothing: no file
            onset = max(rng.normal(0.7 * slow + 0.25 * sev, 0.35), 0.15)
            recordings.append((prompt, i, _speech(rng, onset, int(rng.integers(1, 4)), 0.25, 0.05, 0.4, noise_db)))
    recordings.append(("ran-1", None, _speech(rng, 0.5, 20, 0.22 * slow, pause_p, 0.6, noise_db)))
    recordings.append(("wl-ur-1", None, _speech(rng, 0.5, 10, 0.35 * slow, pause_p, 0.7, noise_db)))
    recordings.append(("r-ur-1", None, _speech(rng, 0.5, 18, 0.3 * slow, pause_p, 0.8, noise_db)))
    # Clinicians do not always agree: about 4% of labels flip.
    label = at_risk if rng.random() > 0.04 else not at_risk
    if forced:
        label = at_risk
    return SyntheticChild(grade, label, motor, left, writing, recordings, expected)
