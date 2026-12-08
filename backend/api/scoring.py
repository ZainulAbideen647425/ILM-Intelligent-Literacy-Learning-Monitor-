"""Scores uploaded sessions with the trained model (backend/ilm_ml).

Runs right after an upload, so the teacher sees the result on the phone and
the school sees it on the dashboard without anyone importing files. Also run
by `manage.py score_sessions` to score anything left waiting or to re-score
with a newer model.

A scoring problem never loses an upload: the session stays "received" and
can be scored later.
"""

from __future__ import annotations

import logging
import math
from functools import lru_cache
from pathlib import Path

from django.conf import settings
from django.db import transaction

from ilm_ml.features import session_features
from ilm_ml.model import RiskModel

from .models import Referral, Result, ScreeningSession, Signal

log = logging.getLogger(__name__)


@lru_cache(maxsize=1)
def model() -> RiskModel:
    return RiskModel.load(Path(settings.ILM_MODEL_PATH))


def measure(session: ScreeningSession) -> dict[str, float]:
    """Features from the stored strokes and audio files. Missing values are
    stored as None (JSON has no NaN)."""
    recordings = []
    for rec in session.recordings.all():
        try:
            with rec.audio.open("rb") as fh:
                recordings.append((rec.prompt_id, rec.item, fh.read()))
        except OSError:
            continue  # file gone (e.g. temporary disk): score what is left
    values = session_features(
        session.writing,
        recordings,
        session.child.school_class.grade,
        session.expected_items,
    )
    return {k: (None if isinstance(v, float) and math.isnan(v) else round(v, 4)) for k, v in values.items()}


def score(session: ScreeningSession, *, remeasure: bool = False) -> Result:
    if remeasure or not session.features:
        session.features = measure(session)
        session.save(update_fields=["features"])
    m = model()
    values = {k: (math.nan if v is None else v) for k, v in session.features.items()}
    s = m.score(values)
    with transaction.atomic():
        result, _ = Result.objects.update_or_create(
            session=session,
            defaults={
                "signal": s.signal,
                "writing_level": s.writing_level,
                "reading_level": s.reading_level,
                "handwriting_note": s.handwriting_note,
                "observations": s.observations,
                "model_version": m.version[:40],
            },
        )
        session.status = ScreeningSession.Status.SCORED
        session.save(update_fields=["status"])
        if s.signal == Signal.FOLLOW_UP:
            Referral.objects.get_or_create(child=session.child)
    return result


def score_quietly(session: ScreeningSession) -> Result | None:
    """For the upload view: never turn a stored upload into an error."""
    if not settings.ILM_AUTO_SCORE:
        return None
    try:
        return score(session)
    except Exception:  # noqa: BLE001 - logged; the session waits for a re-run
        log.exception("Scoring failed for session %s; left as received.", session.public_id)
        return None
