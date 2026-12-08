"""Turns one screening session into a fixed list of numbers (features).

Used in two places, so training and scoring measure children the same way:
- the server, when the phone uploads a session (api/scoring.py);
- the training scripts (ml/train.py), on real or synthetic sessions.

Only NumPy and the standard library: the server stays small (Render free
instance has 512 MB).

What is measured (no speech recognition yet, so nothing here knows whether
a word was read *correctly*; it measures timing and fluency):

Writing (dictation strokes, contract `WritingSample`):
  w_secs        seconds per word, first touch to last lift
  w_strokes     strokes per word
  w_air_ratio   share of the time the finger is off the screen (hesitation)
  w_long_gaps   gaps longer than 1.5 s per word
  w_speed_cv    how uneven the pen speed is (coefficient of variation)
  w_size_cv     how uneven the stroke heights are
  w_blank       share of words left empty

Reading (16 kHz mono WAV, contract `ReadingSample`):
  ran_secs      rapid naming: seconds of speech from first to last sound
  wl_pause_rate word lists and letter sounds: pauses (>= 0.4 s) per second of reading
  ps_pause_rate passages: pauses per second of reading
  ps_voiced     passages: share of the reading span with voice
  item_latency  sound games and repeat after me: seconds
                before the child starts to answer
  item_missing  share of item answers with no recording (child said nothing)

Plus `grade` (1-5): younger children are slower, so the model sees it.
"""

from __future__ import annotations

import io
import math
import wave
from collections.abc import Iterable, Sequence

import numpy as np

FEATURES: tuple[str, ...] = (
    "grade",
    "w_secs",
    "w_strokes",
    "w_air_ratio",
    "w_long_gaps",
    "w_speed_cv",
    "w_size_cv",
    "w_blank",
    "ran_secs",
    "wl_pause_rate",
    "ps_pause_rate",
    "ps_voiced",
    "item_latency",
    "item_missing",
)
WRITING_FEATURES = ("grade",) + tuple(f for f in FEATURES if f.startswith("w_"))
READING_FEATURES = ("grade",) + tuple(f for f in FEATURES if f != "grade" and not f.startswith("w_"))

ITEM_PREFIXES = ("pa-", "nwr-")
LONG_GAP_MS = 1500
FRAME_MS = 20
MIN_PAUSE_S = 0.4


# ---------------------------------------------------------------- writing


def _writing_one(sample: dict) -> dict | None:
    strokes = [s for s in sample.get("strokes", []) if s]
    if not strokes:
        return None
    times = [p["t"] for s in strokes for p in s]
    start, end = min(times), max(times)
    total = max(end - start, 1)
    pen_down = sum(max(s[-1]["t"] - s[0]["t"], 0) for s in strokes)
    gaps = [strokes[i + 1][0]["t"] - strokes[i][-1]["t"] for i in range(len(strokes) - 1)]
    speeds: list[float] = []
    heights: list[float] = []
    for s in strokes:
        ys = [p["y"] for p in s]
        heights.append(max(ys) - min(ys))
        for a, b in zip(s, s[1:], strict=False):
            dt = b["t"] - a["t"]
            if dt > 0:
                speeds.append(math.hypot(b["x"] - a["x"], b["y"] - a["y"]) / dt)
    return {
        "secs": total / 1000,
        "strokes": len(strokes),
        "air": 1 - min(pen_down / total, 1.0),
        "long_gaps": sum(g >= LONG_GAP_MS for g in gaps),
        "speed_cv": _cv(speeds),
        "size_cv": _cv([h for h in heights if h > 0]),
    }


def writing_features(writing: Sequence[dict]) -> dict[str, float]:
    per_word = [_writing_one(s) for s in writing]
    done = [w for w in per_word if w is not None]
    out = {
        "w_blank": (len(per_word) - len(done)) / len(per_word) if per_word else math.nan,
    }
    for key, name in (
        ("secs", "w_secs"),
        ("strokes", "w_strokes"),
        ("air", "w_air_ratio"),
        ("long_gaps", "w_long_gaps"),
        ("speed_cv", "w_speed_cv"),
        ("size_cv", "w_size_cv"),
    ):
        out[name] = float(np.mean([w[key] for w in done])) if done else math.nan
    return out


# ---------------------------------------------------------------- audio


def read_wav(data: bytes) -> tuple[np.ndarray, int]:
    """Mono float samples in -1..1 and the sample rate."""
    with wave.open(io.BytesIO(data)) as w:
        rate, width, channels = w.getframerate(), w.getsampwidth(), w.getnchannels()
        raw = w.readframes(w.getnframes())
    if width == 2:
        x = np.frombuffer(raw, dtype="<i2").astype(np.float32) / 32768
    elif width == 1:
        x = (np.frombuffer(raw, dtype=np.uint8).astype(np.float32) - 128) / 128
    elif width == 4:
        x = np.frombuffer(raw, dtype="<i4").astype(np.float32) / 2**31
    else:
        raise ValueError(f"Unsupported WAV sample width: {width}")
    if channels > 1:
        x = x.reshape(-1, channels).mean(axis=1)
    return x, rate


def voice_activity(x: np.ndarray, rate: int) -> np.ndarray:
    """True for each 20 ms frame that holds voice.

    Energy threshold set from the recording itself (quietest frames = room),
    so a noisier room raises the bar instead of counting as speech."""
    n = int(rate * FRAME_MS / 1000)
    frames = len(x) // n
    if frames == 0:
        return np.zeros(0, dtype=bool)
    rms = np.sqrt(np.mean(x[: frames * n].reshape(frames, n) ** 2, axis=1) + 1e-12)
    db = 20 * np.log10(rms)
    floor = np.percentile(db, 10)
    threshold = max(floor + 12, -50.0)
    voiced = db > threshold
    # Close tiny holes (< 100 ms) between syllables.
    return _close_gaps(voiced, 5)


def _close_gaps(v: np.ndarray, max_len: int) -> np.ndarray:
    v = v.copy()
    idx = np.flatnonzero(v)
    for a, b in zip(idx, idx[1:], strict=False):
        if 1 < b - a <= max_len + 1:
            v[a:b] = True
    return v


def audio_measures(data: bytes) -> dict[str, float]:
    """Onset, span, pauses and voiced share of one recording."""
    x, rate = read_wav(data)
    v = voice_activity(x, rate)
    frame_s = FRAME_MS / 1000
    idx = np.flatnonzero(v)
    if len(idx) == 0:
        return {"onset": math.nan, "span": 0.0, "pauses": 0, "voiced": 0.0}
    first, last = idx[0], idx[-1]
    inside = v[first : last + 1]
    pauses = 0
    run = 0
    for f in inside:
        if not f:
            run += 1
        else:
            if run * frame_s >= MIN_PAUSE_S:
                pauses += 1
            run = 0
    span = (last - first + 1) * frame_s
    return {
        "onset": first * frame_s,
        "span": span,
        "pauses": pauses,
        "voiced": float(inside.mean()),
    }


def reading_features(
    recordings: Iterable[tuple[str, int | None, bytes]],
    expected_items: int = 0,
) -> dict[str, float]:
    """`recordings`: (prompt_id, item, wav bytes). `expected_items`: how many
    item answers the phone asked for (some may have no file)."""
    ran, wl, ps, onsets = [], [], [], []
    item_files = 0
    for prompt_id, _item, data in recordings:
        try:
            m = audio_measures(data)
        except (ValueError, EOFError, wave.Error):
            continue
        if prompt_id.startswith(ITEM_PREFIXES):
            item_files += 1
            if not math.isnan(m["onset"]):
                onsets.append(m["onset"])
        elif prompt_id.startswith("ran-"):
            ran.append(m)
        elif prompt_id.startswith(("wl-", "ls-")):
            wl.append(m)
        elif prompt_id.startswith("r-"):
            ps.append(m)
    expected = max(expected_items, item_files)
    return {
        "ran_secs": _mean([m["span"] for m in ran if m["span"] > 0]),
        "wl_pause_rate": _rate(wl),
        "ps_pause_rate": _rate(ps),
        "ps_voiced": _mean([m["voiced"] for m in ps if m["span"] > 0]),
        "item_latency": _mean(onsets),
        "item_missing": (expected - len(onsets)) / expected if expected else math.nan,
    }


def session_features(
    writing: Sequence[dict],
    recordings: Iterable[tuple[str, int | None, bytes]],
    grade: int | None,
    expected_items: int = 0,
) -> dict[str, float]:
    out = {"grade": float(grade) if grade else math.nan}
    out.update(writing_features(writing))
    out.update(reading_features(recordings, expected_items))
    return {k: out[k] for k in FEATURES}


# ---------------------------------------------------------------- helpers


def _cv(values: Sequence[float]) -> float:
    if len(values) < 2:
        return 0.0
    mean = float(np.mean(values))
    return float(np.std(values) / mean) if mean > 0 else 0.0


def _mean(values: Sequence[float]) -> float:
    return float(np.mean(values)) if len(values) else math.nan


def _rate(measures: Sequence[dict]) -> float:
    spans = sum(m["span"] for m in measures)
    return sum(m["pauses"] for m in measures) / spans if spans > 0 else math.nan
