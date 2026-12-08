"""Train the ILM screening models and write backend/ilm_ml/model.json.

Two data sources:

    # Build and test the pipeline on made-up sessions (no real children):
    python ml/train.py --synthetic 1500

    # Real pilot data: features exported by the server
    # (python manage.py export_features out.csv), with a `label` column
    # filled in by the clinician: 1 = needs follow-up, 0 = typical.
    python ml/train.py --data labelled.csv

Fits three logistic-regression models (writing only, reading only, both),
picks the follow-up and watch thresholds on a validation split, and reports
sensitivity, specificity and ROC-AUC on a held-out test split, also per
writing hand (left-handed children must not be flagged more).
"""

from __future__ import annotations

import argparse
import csv
import json
import math
import sys
from datetime import UTC, datetime
from pathlib import Path

import numpy as np
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import roc_auc_score
from sklearn.model_selection import train_test_split

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "backend"))

from ilm_ml.features import FEATURES, READING_FEATURES, WRITING_FEATURES, session_features  # noqa: E402

MODEL_OUT = ROOT / "backend" / "ilm_ml" / "model.json"
REPORT_OUT = ROOT / "ml" / "reports"


def synthetic_rows(n: int, seed: int) -> list[dict]:
    from ilm_ml.synthetic import make_child

    rng = np.random.default_rng(seed)
    rows = []
    for i in range(n):
        c = make_child(rng)
        f = session_features(c.writing, c.recordings, c.grade, c.expected_items)
        f.update(label=int(c.at_risk), hand="left" if c.left_handed else "right", motor=int(c.motor))
        rows.append(f)
        if (i + 1) % 250 == 0:
            print(f"  made {i + 1}/{n} synthetic sessions", flush=True)
    return rows


def csv_rows(path: Path) -> list[dict]:
    rows = []
    with path.open(encoding="utf-8") as fh:
        for r in csv.DictReader(fh):
            if r.get("label", "").strip() not in ("0", "1"):
                continue  # not labelled by the clinician yet
            row = {f: _num(r.get(f)) for f in FEATURES}
            row.update(label=int(r["label"]), hand=r.get("hand", "") or "unknown", motor=0)
            rows.append(row)
    return rows


def _num(v) -> float:
    try:
        return float(v)
    except (TypeError, ValueError):
        return math.nan


def fit(rows: list[dict], features: tuple[str, ...]) -> tuple[dict, LogisticRegression]:
    x = np.array([[r[f] for f in features] for r in rows], dtype=float)
    y = np.array([r["label"] for r in rows])
    median = np.nanmedian(x, axis=0)
    median = np.where(np.isnan(median), 0.0, median)
    x = np.where(np.isnan(x), median, x)
    mean, scale = x.mean(axis=0), x.std(axis=0)
    scale = np.where(scale < 1e-9, 1.0, scale)
    clf = LogisticRegression(C=0.5, max_iter=2000)
    clf.fit((x - mean) / scale, y)
    params = {
        "features": list(features),
        "median": _round(median),
        "mean": _round(mean),
        "scale": _round(scale),
        "coef": _round(clf.coef_[0]),
        "intercept": round(float(clf.intercept_[0]), 6),
    }
    return params, clf


def _round(a) -> list[float]:
    return [round(float(v), 6) for v in a]


def probs(model, rows: list[dict]) -> np.ndarray:
    return np.array([model.probability(r) for r in rows])


def rates(y: np.ndarray, flagged: np.ndarray) -> dict:
    tp = int(((y == 1) & flagged).sum())
    fn = int(((y == 1) & ~flagged).sum())
    tn = int(((y == 0) & ~flagged).sum())
    fp = int(((y == 0) & flagged).sum())
    return {
        "sensitivity": round(tp / (tp + fn), 3) if tp + fn else None,
        "specificity": round(tn / (tn + fp), 3) if tn + fp else None,
        "flagged_share": round(float(flagged.mean()), 3) if len(flagged) else None,
        "tp": tp,
        "fn": fn,
        "tn": tn,
        "fp": fp,
    }


def pick_thresholds(y: np.ndarray, p: np.ndarray) -> tuple[float, float]:
    """follow_up: best balance (Youden's J). watch: lower, to catch more
    at-risk children (aim 85%) without putting over 40% of the class on the
    watch list."""
    cuts = np.unique(np.round(p, 4))
    best, follow_up = -1.0, 0.5
    for c in cuts:
        r = rates(y, p >= c)
        if r["sensitivity"] is None or r["specificity"] is None:
            continue
        j = r["sensitivity"] + r["specificity"] - 1
        if j > best:
            best, follow_up = j, float(c)
    watch = follow_up
    for c in sorted(cuts, reverse=True):
        if c >= follow_up:
            continue
        r = rates(y, p >= c)
        if r["flagged_share"] > 0.40:
            break
        watch = float(c)
        if r["sensitivity"] >= 0.85:
            break
    return round(follow_up, 4), round(watch, 4)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    src = ap.add_mutually_exclusive_group(required=True)
    src.add_argument("--synthetic", type=int, metavar="N", help="train on N made-up sessions")
    src.add_argument("--data", type=Path, help="CSV from `manage.py export_features` with a label column")
    ap.add_argument("--seed", type=int, default=7)
    ap.add_argument("--out", type=Path, default=MODEL_OUT)
    args = ap.parse_args()

    from ilm_ml.model import Linear, RiskModel

    if args.synthetic:
        print(f"Making {args.synthetic} synthetic sessions (not real children)...")
        rows = synthetic_rows(args.synthetic, args.seed)
        trained_on = "synthetic"
    else:
        rows = csv_rows(args.data)
        trained_on = "pilot"
    labels = [r["label"] for r in rows]
    if len(rows) < 40 or sum(labels) < 8 or len(rows) - sum(labels) < 8:
        sys.exit(f"Not enough labelled sessions to train ({len(rows)} rows, {sum(labels)} follow-up).")

    train, rest = train_test_split(rows, test_size=0.4, random_state=args.seed, stratify=labels)
    val, test = train_test_split(rest, test_size=0.5, random_state=args.seed, stratify=[r["label"] for r in rest])

    params = {
        name: fit(train, feats)[0]
        for name, feats in (("composite", FEATURES), ("writing", WRITING_FEATURES), ("reading", READING_FEATURES))
    }
    linear = {k: Linear(**v) for k, v in params.items()}

    y_val = np.array([r["label"] for r in val])
    follow_up, watch = pick_thresholds(y_val, probs(linear["composite"], val))

    y = np.array([r["label"] for r in test])
    p = {k: probs(m, test) for k, m in linear.items()}
    hands = np.array([r["hand"] for r in test])
    metrics = {
        "split": {
            "train": len(train),
            "validation": len(val),
            "test": len(test),
            "follow_up_share": round(float(np.mean(labels)), 3),
        },
        "roc_auc": {k: round(float(roc_auc_score(y, v)), 3) for k, v in p.items()},
        "at_follow_up": rates(y, p["composite"] >= follow_up),
        "at_watch_or_above": rates(y, p["composite"] >= watch),
        "by_hand_at_follow_up": {
            h: rates(y[hands == h], p["composite"][hands == h] >= follow_up) for h in sorted(set(hands))
        },
    }
    if args.synthetic:
        motor = np.array([r["motor"] for r in test]) == 1
        typical_motor = motor & (y == 0)
        metrics["motor_only_children_flagged_follow_up"] = (
            round(float((p["composite"][typical_motor] >= follow_up).mean()), 3) if typical_motor.any() else None
        )

    version = f"ilm-lr-{'syn' if args.synthetic else 'pilot'}-{datetime.now(UTC):%Y%m%d}"
    model = {
        "version": version,
        "trained_on": trained_on,
        "trained_at": datetime.now(UTC).isoformat(timespec="seconds"),
        "features": list(FEATURES),
        "models": params,
        "thresholds": {"follow_up": follow_up, "watch": watch},
        # Writing / reading gauges use the same cut points as the signal.
        "levels": {"many": follow_up, "some": watch},
        "metrics": metrics,
    }
    RiskModel.from_dict(model)  # the server must be able to load it
    args.out.write_text(json.dumps(model, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    REPORT_OUT.mkdir(exist_ok=True)
    (REPORT_OUT / f"metrics-{trained_on}.json").write_text(json.dumps(metrics, indent=1) + "\n", encoding="utf-8")
    print(json.dumps({"version": version, "thresholds": model["thresholds"], **metrics}, indent=1))
    print(f"Wrote {args.out}")


if __name__ == "__main__":
    main()
