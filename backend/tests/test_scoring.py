"""Automatic scoring: upload -> features -> model -> Result on the dashboard."""

import csv
import io
import json
import math
import wave

import numpy as np
import pytest
from django.core.management import call_command

from api import scoring
from api.models import Referral, Result, ScreeningSession
from ilm_ml.features import FEATURES, audio_measures, writing_features
from ilm_ml.model import RiskModel

from .test_api import api_for, head, noor, private_media, room, school, session_payload, teacher, upload  # noqa: F401

pytestmark = pytest.mark.django_db


@pytest.fixture(autouse=True)
def auto_score(settings):
    settings.ILM_AUTO_SCORE = True
    scoring.model.cache_clear()
    yield
    scoring.model.cache_clear()


def tone_wav(pattern: list[tuple[float, bool]]) -> bytes:
    """(seconds, voiced) pieces at 16 kHz."""
    rng = np.random.default_rng(0)
    parts = []
    for secs, voiced in pattern:
        n = int(16000 * secs)
        x = rng.normal(0, 0.002, n)
        if voiced:
            x += 0.3 * np.sin(2 * np.pi * 220 * np.arange(n) / 16000)
        parts.append(x)
    pcm = (np.concatenate(parts) * 32767).astype("<i2")
    buf = io.BytesIO()
    with wave.open(buf, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(16000)
        w.writeframes(pcm.tobytes())
    return buf.getvalue()


def flat_model(follow_up: float, watch: float) -> dict:
    """A model whose risk is always 0.5, to steer the signal in tests."""
    lin = {"features": ["grade"], "median": [3], "mean": [3], "scale": [1], "coef": [0], "intercept": 0}
    return {
        "version": "test-flat",
        "models": {"composite": lin, "writing": lin, "reading": lin},
        "thresholds": {"follow_up": follow_up, "watch": watch},
    }


def test_sc01_audio_measures_find_onset_and_pauses():
    m = audio_measures(tone_wav([(0.6, False), (0.5, True), (0.7, False), (0.5, True), (0.3, False)]))
    assert m["onset"] == pytest.approx(0.6, abs=0.06)
    assert m["pauses"] == 1
    assert m["span"] == pytest.approx(1.7, abs=0.1)
    silent = audio_measures(tone_wav([(1.0, False)]))
    assert math.isnan(silent["onset"]) and silent["span"] == 0


def test_sc02_writing_features_count_gaps_and_blanks():
    word = {
        "strokes": [
            [{"x": 0, "y": 0, "t": 0}, {"x": 5, "y": 10, "t": 100}],
            [{"x": 10, "y": 0, "t": 2000}, {"x": 12, "y": 10, "t": 2100}],
        ]
    }
    f = writing_features([word, {"strokes": []}])
    assert f["w_blank"] == 0.5
    assert f["w_strokes"] == 2
    assert f["w_long_gaps"] == 1
    assert f["w_secs"] == pytest.approx(2.1)


def test_sc03_shipped_model_loads_and_is_marked_synthetic():
    m = RiskModel.load()
    assert m.composite.features == list(FEATURES)
    assert m.watch < m.follow_up
    assert m.trained_on == "synthetic" and "-syn-" in m.version


def test_sc04_upload_is_scored_at_once_and_shows_in_results(noor):  # noqa: F811 - fixture
    client = api_for(noor.school_class.teacher)
    response = upload(client, session_payload(noor.public_id))
    assert response.status_code == 202
    session = ScreeningSession.objects.get()
    assert session.status == ScreeningSession.Status.SCORED
    assert set(session.features) == set(FEATURES)
    assert session.expected_items == 2
    result = client.get(f"/api/v1/children/{noor.public_id}/result")
    assert result.status_code == 200
    assert result.json()["signal"] in ("follow_up", "watch", "all_clear")


def test_sc05_follow_up_puts_child_on_referral_list(noor, tmp_path, settings):  # noqa: F811 - fixture
    path = tmp_path / "m.json"
    path.write_text(json.dumps(flat_model(follow_up=0.4, watch=0.2)))
    settings.ILM_MODEL_PATH = str(path)
    upload(api_for(noor.school_class.teacher), session_payload(noor.public_id))
    assert Result.objects.get().signal == "follow_up"
    assert Referral.objects.filter(child=noor).exists()


def test_sc06_broken_model_never_loses_the_upload(noor, tmp_path, settings):  # noqa: F811 - fixture
    settings.ILM_MODEL_PATH = str(tmp_path / "missing.json")
    response = upload(api_for(noor.school_class.teacher), session_payload(noor.public_id))
    assert response.status_code == 202
    session = ScreeningSession.objects.get()
    assert session.status == ScreeningSession.Status.RECEIVED
    # Fixed model later: the waiting session is scored by the command.
    path = tmp_path / "m.json"
    path.write_text(json.dumps(flat_model(follow_up=0.9, watch=0.4)))
    settings.ILM_MODEL_PATH = str(path)
    scoring.model.cache_clear()
    call_command("score_sessions")
    session.refresh_from_db()
    assert session.status == ScreeningSession.Status.SCORED
    assert session.result.signal == "watch"


def test_sc07_export_has_features_and_no_names(noor, tmp_path):  # noqa: F811 - fixture
    upload(api_for(noor.school_class.teacher), session_payload(noor.public_id))
    out = tmp_path / "features.csv"
    call_command("export_features", str(out))
    text = out.read_text(encoding="utf-8")
    assert "Noor" not in text
    rows = list(csv.DictReader(io.StringIO(text)))
    assert len(rows) == 1 and rows[0]["child_id"] == noor.public_id and rows[0]["label"] == ""
    assert set(FEATURES) <= set(rows[0])
