"""The screening model as plain JSON numbers, and how to score with it.

`ml/train.py` fits three logistic-regression models (writing only, reading
only, both together) and writes them to `model.json`. The server loads that
file and scores with NumPy alone, so no scikit-learn on the server.

Output is a screening signal, never a diagnosis:
  follow_up  composite risk >= thresholds.follow_up  (meet parents, refer)
  watch      composite risk >= thresholds.watch      (screen again later)
  all_clear  otherwise
"""

from __future__ import annotations

import json
import math
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np

DEFAULT_MODEL = Path(__file__).with_name("model.json")

# Plain-language notes for teachers, one per feature that pushed risk up.
# Words describe what happened in the session, never the child.
NOTES: dict[str, tuple[str, str]] = {
    "w_secs": (
        "Took a long time to write each word.",
        "ہر لفظ لکھنے میں کافی وقت لگا۔",
    ),
    "w_strokes": (
        "Wrote and rewrote many strokes for each word.",
        "ہر لفظ کے لیے بار بار لکیریں لگائیں۔",
    ),
    "w_air_ratio": (
        "Stopped often while writing, finger off the screen.",
        "لکھتے ہوئے بار بار رکے۔",
    ),
    "w_long_gaps": (
        "Long pauses in the middle of writing words.",
        "لفظ لکھتے ہوئے لمبے وقفے آئے۔",
    ),
    "w_speed_cv": (
        "Writing speed was uneven.",
        "لکھنے کی رفتار ایک جیسی نہیں تھی۔",
    ),
    "w_size_cv": (
        "Letter sizes changed a lot.",
        "حروف کا سائز بہت بدلتا رہا۔",
    ),
    "w_blank": (
        "Left some dictation words empty.",
        "املا کے کچھ الفاظ خالی چھوڑ دیے۔",
    ),
    "ran_secs": (
        "Naming the pictures and colours quickly was slow.",
        "تصویریں اور رنگ جلدی بولنے میں دیر لگی۔",
    ),
    "wl_pause_rate": (
        "Paused often between words in the word list.",
        "الفاظ کی فہرست پڑھتے ہوئے بار بار رکے۔",
    ),
    "ps_pause_rate": (
        "Paused often while reading the story.",
        "کہانی پڑھتے ہوئے بار بار رکے۔",
    ),
    "ps_voiced": (
        "Long quiet stretches while reading the story.",
        "کہانی پڑھتے ہوئے لمبی خاموشی رہی۔",
    ),
    "item_latency": (
        "Took a while to start answering the sound games.",
        "آوازوں کے کھیل میں جواب شروع کرنے میں دیر لگی۔",
    ),
    "item_missing": (
        "Did not answer some sound games or repeat-after-me words.",
        "کچھ آوازوں کے کھیل یا دہرانے والے الفاظ کا جواب نہیں دیا۔",
    ),
}


@dataclass
class Linear:
    """Median fill for missing values, standardise, then logistic."""

    features: list[str]
    median: list[float]
    mean: list[float]
    scale: list[float]
    coef: list[float]
    intercept: float

    def _z(self, values: dict[str, float]) -> np.ndarray:
        x = np.array(
            [
                values.get(f, math.nan) if not _missing(values.get(f)) else m
                for f, m in zip(self.features, self.median, strict=True)
            ],
            dtype=float,
        )
        return (x - np.array(self.mean)) / np.array(self.scale)

    def probability(self, values: dict[str, float]) -> float:
        logit = float(self._z(values) @ np.array(self.coef) + self.intercept)
        return 1 / (1 + math.exp(-max(min(logit, 40), -40)))

    def contributions(self, values: dict[str, float]) -> dict[str, float]:
        z = self._z(values)
        return {f: float(c * v) for f, c, v in zip(self.features, self.coef, z, strict=True)}


@dataclass
class Score:
    risk: float
    writing_risk: float
    reading_risk: float
    signal: str
    writing_level: str
    reading_level: str
    handwriting_note: bool
    observations: list[dict] = field(default_factory=list)


@dataclass
class RiskModel:
    version: str
    trained_on: str
    composite: Linear
    writing: Linear
    reading: Linear
    follow_up: float
    watch: float
    many: float = 0.6
    some: float = 0.35
    metrics: dict = field(default_factory=dict)

    @classmethod
    def load(cls, path: Path | str = DEFAULT_MODEL) -> RiskModel:
        data = json.loads(Path(path).read_text(encoding="utf-8"))
        return cls.from_dict(data)

    @classmethod
    def from_dict(cls, data: dict) -> RiskModel:
        m = data["models"]
        return cls(
            version=data["version"],
            trained_on=data.get("trained_on", "unknown"),
            composite=Linear(**m["composite"]),
            writing=Linear(**m["writing"]),
            reading=Linear(**m["reading"]),
            follow_up=data["thresholds"]["follow_up"],
            watch=data["thresholds"]["watch"],
            many=data.get("levels", {}).get("many", 0.6),
            some=data.get("levels", {}).get("some", 0.35),
            metrics=data.get("metrics", {}),
        )

    def _level(self, p: float) -> str:
        return "many" if p >= self.many else "some" if p >= self.some else "few"

    def score(self, values: dict[str, float]) -> Score:
        risk = self.composite.probability(values)
        w = self.writing.probability(values)
        r = self.reading.probability(values)
        signal = "follow_up" if risk >= self.follow_up else "watch" if risk >= self.watch else "all_clear"
        writing_level, reading_level = self._level(w), self._level(r)
        observations = []
        if signal != "all_clear":
            pushes = sorted(
                (
                    (c, f)
                    for f, c in self.composite.contributions(values).items()
                    if f in NOTES and c > 0.25 and not _missing(values.get(f))
                ),
                reverse=True,
            )
            for _, f in pushes[:3]:
                en, ur = NOTES[f]
                observations.append({"text_en": en, "text_ur": ur, "signal": signal})
        return Score(
            risk=risk,
            writing_risk=w,
            reading_risk=r,
            signal=signal,
            writing_level=writing_level,
            reading_level=reading_level,
            # Slow or messy writing with fluent reading: hand control,
            # not reading. Shown as a note; does not raise the signal.
            handwriting_note=writing_level == "many" and reading_level == "few",
            observations=observations,
        )


def _missing(v) -> bool:
    return v is None or (isinstance(v, float) and math.isnan(v))
