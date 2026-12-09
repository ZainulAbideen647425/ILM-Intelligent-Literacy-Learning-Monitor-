"""API-01..: REST API v1 against docs/api-contract.yaml, with role checks."""

import io
import json
import struct
from pathlib import Path

import pytest
from django.core.management import call_command
from rest_framework.authtoken.models import Token
from rest_framework.test import APIClient

from api.models import Child, Recording, Referral, Result, Role, School, SchoolClass, ScreeningSession, StaffProfile

pytestmark = pytest.mark.django_db


@pytest.fixture(autouse=True)
def private_media(tmp_path, settings):
    settings.MEDIA_ROOT = tmp_path / "media"


def make_staff(django_user_model, school, email, role=Role.TEACHER, name="Saima Rehman"):
    user = django_user_model.objects.create_user(username=email, email=email, password="classroom1")
    return StaffProfile.objects.create(user=user, school=school, role=role, display_name=name)


def api_for(staff) -> APIClient:
    client = APIClient()
    client.credentials(HTTP_AUTHORIZATION=f"Token {Token.objects.get_or_create(user=staff.user)[0].key}")
    return client


@pytest.fixture
def school():
    return School.objects.create(name="Demo Primary School")


@pytest.fixture
def teacher(django_user_model, school):
    return make_staff(django_user_model, school, "teacher@school.pk")


@pytest.fixture
def other_teacher(django_user_model, school):
    return make_staff(django_user_model, school, "other@school.pk", name="Other Teacher")


@pytest.fixture
def head(django_user_model, school):
    return make_staff(django_user_model, school, "admin@school.pk", role=Role.SCHOOL_ADMIN, name="Head")


@pytest.fixture
def outsider(django_user_model):
    return make_staff(
        django_user_model, School.objects.create(name="Other School"), "far@school.pk", role=Role.SCHOOL_ADMIN
    )


@pytest.fixture
def room(teacher):
    return SchoolClass.objects.create(school=teacher.school, teacher=teacher, name="Class 3-B", grade=3)


@pytest.fixture
def noor(room):
    return Child.objects.create(school_class=room, display_name="Noor Fatima", parent_consent=True, child_assent=True)


def wav(seconds: float = 0.1) -> io.BytesIO:
    frames = int(16000 * seconds)
    data = b"\x00\x00" * frames
    header = b"RIFF" + struct.pack("<I", 36 + len(data)) + b"WAVEfmt "
    header += struct.pack("<IHHIIHH", 16, 1, 1, 16000, 32000, 2, 16) + b"data" + struct.pack("<I", len(data))
    buffer = io.BytesIO(header + data)
    buffer.name = "a.wav"
    return buffer


def session_payload(child_id: str, **extra) -> dict:
    return {
        "child_id": child_id,
        "client_id": "phone-1-session-7",
        "started_at": "2026-12-03T09:15:00+05:00",
        "room_noise_db": -48.2,
        "teacher_checklist": {"vision": "no", "hearing": "unsure"},
        "writing": [
            {
                "prompt_id": "w-ur-ghar",
                "canvas_width": 320,
                "canvas_height": 240,
                "strokes": [[{"x": 1, "y": 2, "t": 0, "p": None}, {"x": 3, "y": 4, "t": 16}]],
            }
        ],
        "readings": [
            {"prompt_id": "pa-ur-1", "item": 1},
            {"prompt_id": "pa-ur-1", "item": 2},
            {"prompt_id": "ran-1"},
            {"prompt_id": "r-en-5"},
        ],
        **extra,
    }


def upload(client, payload, *, skip=(), files=None):
    parts = {"session": json.dumps(payload)}
    for r in payload["readings"]:
        name = f"reading_{r['prompt_id']}" + (f"_{r['item']}" if "item" in r else "")
        if name not in skip:
            parts[name] = wav()
    parts.update(files or {})
    return client.post("/api/v1/sessions", parts, format="multipart")


def test_api01_login_returns_token_and_role(teacher):
    client = APIClient()
    ok = client.post("/api/v1/auth/login", {"email": "Teacher@School.pk", "password": "classroom1"}, format="json")
    assert ok.status_code == 200
    assert ok.json()["role"] == "teacher"
    assert ok.json()["name"] == "Saima Rehman"
    bad = client.post("/api/v1/auth/login", {"email": "teacher@school.pk", "password": "nope"}, format="json")
    assert bad.status_code == 400
    client.credentials(HTTP_AUTHORIZATION=f"Token {ok.json()['token']}")
    assert client.get("/api/v1/me").json()["school"] == "Demo Primary School"
    assert client.post("/api/v1/auth/logout").status_code == 204
    assert client.get("/api/v1/me").status_code == 401


def test_api02_no_token_no_data(noor):
    assert APIClient().get(f"/api/v1/classes/{noor.school_class.public_id}").status_code == 401


def test_api03_teacher_creates_class_and_children(teacher):
    client = api_for(teacher)
    made = client.post("/api/v1/classes", {"name": "Class 2-A", "name_ur": "جماعت دوم الف", "grade": 2}, format="json")
    assert made.status_code == 201
    class_id = made.json()["id"]
    assert client.post("/api/v1/classes", {"name": "class 2-a"}, format="json").status_code == 400
    assert client.post("/api/v1/classes", {"name": "Class 9", "grade": 9}, format="json").status_code == 400
    child = client.post(
        f"/api/v1/classes/{class_id}/children",
        {"display_name": "  Ali   Raza ", "writing_hand": "left"},
        format="json",
    )
    assert child.status_code == 201
    assert child.json()["display_name"] == "Ali Raza"
    assert child.json()["has_consent"] is False
    consent = {"parent_name": "Sara Bibi", "relation": "mother", "language": "ur", "at": "2026-12-03T08:00:00Z"}
    patched = client.patch(
        f"/api/v1/children/{child.json()['id']}",
        {"parent_consent": True, "child_assent": True, "consent_record": consent},
        format="json",
    )
    assert patched.json()["has_consent"] is True
    assert patched.json()["consent_record"]["parent_name"] == "Sara Bibi"
    assert [c["name"] for c in client.get("/api/v1/classes").json()] == ["Class 2-A"]


def test_api04_register_matches_the_contract(noor):
    data = api_for(noor.school_class.teacher).get(f"/api/v1/classes/{noor.school_class.public_id}").json()
    assert {"id", "name", "name_ur", "children", "saved_offline_count"} <= data.keys()
    child = data["children"][0]
    assert child["signal"] == "not_yet"
    assert child["has_consent"] is True
    assert child["has_pending_session"] is False
    assert child["sessions_count"] == 0


def test_api05_teachers_and_schools_are_isolated(noor, other_teacher, outsider, head):
    path = f"/api/v1/classes/{noor.school_class.public_id}"
    assert api_for(other_teacher).get(path).status_code == 404
    assert api_for(outsider).get(path).status_code == 404
    assert api_for(head).get(path).status_code == 200, "admins see the whole school"
    assert api_for(other_teacher).get(f"/api/v1/children/{noor.public_id}/result").status_code == 404
    # An administrator can look but not upload or edit a class.
    assert upload(api_for(head), session_payload(noor.public_id)).status_code == 400
    edit = api_for(head).patch(f"/api/v1/children/{noor.public_id}", {"display_name": "X"}, format="json")
    assert edit.status_code == 400


def test_api06_upload_stores_session_and_recordings(noor):
    client = api_for(noor.school_class.teacher)
    response = upload(client, session_payload(noor.public_id))
    assert response.status_code == 202
    session = ScreeningSession.objects.get(public_id=response.json()["session_id"])
    assert session.room_noise_db == -48.2
    assert session.teacher_checklist == {"vision": "no", "hearing": "unsure"}
    assert session.writing[0]["prompt_id"] == "w-ur-ghar"
    keys = sorted((r.prompt_id, r.item) for r in session.recordings.all())
    assert keys == [("pa-ur-1", 1), ("pa-ur-1", 2), ("r-en-5", None), ("ran-1", None)]
    path = Path(session.recordings.first().audio.path)
    assert path.exists() and path.suffix == ".wav"
    assert noor.public_id not in str(path), "file names never carry the child's id"
    register = client.get(f"/api/v1/classes/{noor.school_class.public_id}").json()["children"][0]
    assert register["has_pending_session"] is True
    assert register["sessions_count"] == 1


def test_api07_retried_upload_is_stored_once(noor):
    client = api_for(noor.school_class.teacher)
    first = upload(client, session_payload(noor.public_id))
    again = upload(client, session_payload(noor.public_id))
    assert again.status_code == 200
    assert again.json()["session_id"] == first.json()["session_id"]
    assert ScreeningSession.objects.count() == 1


def test_api08_upload_needs_consent(room):
    child = Child.objects.create(school_class=room, display_name="Saad Rehman", parent_consent=True)
    response = upload(api_for(room.teacher), session_payload(child.public_id))
    assert response.status_code == 409
    assert ScreeningSession.objects.count() == 0


@pytest.mark.parametrize(
    ("change", "files", "skip"),
    [
        ({"readings": [{"prompt_id": "ran-1", "item": 1}]}, None, ()),  # item on a whole-prompt task
        ({"readings": [{"prompt_id": "x-1"}]}, None, ()),  # unknown task
        ({"teacher_checklist": {"vision": "maybe"}}, None, ()),
        ({"room_noise_db": 20}, None, ()),
        ({"writing": [{"prompt_id": "w-ur-ghar", "canvas_width": 0, "canvas_height": 1, "strokes": []}]}, None, ()),
        ({}, None, ("reading_ran-1",)),  # missing whole-prompt recording
        ({}, {"reading_ran-1": io.BytesIO(b"not audio at all")}, ()),
    ],
)
def test_api09_bad_uploads_are_refused(noor, change, files, skip):
    client = api_for(noor.school_class.teacher)
    response = upload(client, session_payload(noor.public_id, **change), files=files, skip=skip)
    assert response.status_code == 400
    assert ScreeningSession.objects.count() == 0
    assert Recording.objects.count() == 0


def test_api10_silent_item_answers_may_have_no_file(noor):
    response = upload(api_for(noor.school_class.teacher), session_payload(noor.public_id), skip=("reading_pa-ur-1_2",))
    assert response.status_code == 202
    assert Recording.objects.count() == 3


def test_api11_result_pending_then_scored_with_previous(noor, tmp_path):
    client = api_for(noor.school_class.teacher)
    path = f"/api/v1/children/{noor.public_id}/result"
    assert client.get(path).status_code == 404
    first = upload(client, session_payload(noor.public_id, client_id="a", started_at="2026-09-15T09:00:00+05:00"))
    assert client.get(path).status_code == 204
    scores = tmp_path / "scores.json"
    scores.write_text(
        json.dumps(
            [
                {
                    "session_id": first.json()["session_id"],
                    "signal": "follow_up",
                    "writing_level": "many",
                    "reading_level": "some",
                    "observations": [
                        {"text_en": "Mixed up ب and پ", "text_ur": "ب اور پ میں الجھن", "signal": "follow_up"}
                    ],
                    "model_version": "test-0.1",
                }
            ]
        ),
        encoding="utf-8",
    )
    call_command("import_results", str(scores))
    result = client.get(path).json()
    assert result["signal"] == "follow_up"
    assert result["handwriting_note"] is False
    assert "previous" not in result

    second = upload(client, session_payload(noor.public_id, client_id="b"))
    scores.write_text(
        json.dumps(
            [
                {
                    "session_id": second.json()["session_id"],
                    "signal": "watch",
                    "writing_level": "some",
                    "reading_level": "few",
                    "handwriting_note": True,
                    "model_version": "test-0.1",
                }
            ]
        ),
        encoding="utf-8",
    )
    call_command("import_results", str(scores))
    result = client.get(path).json()
    assert result["signal"] == "watch"
    assert result["handwriting_note"] is True
    assert result["previous"] == {
        "signal": "follow_up",
        "writing_level": "many",
        "reading_level": "some",
        "screened_on": "2026-09-15",
    }
    register = client.get(f"/api/v1/classes/{noor.school_class.public_id}").json()["children"][0]
    assert register["signal"] == "watch"
    assert Result.objects.count() == 2


def test_api12_import_rejects_the_whole_file_on_one_bad_entry(noor, tmp_path):
    first = upload(api_for(noor.school_class.teacher), session_payload(noor.public_id))
    scores = tmp_path / "scores.json"
    scores.write_text(
        json.dumps(
            [
                {
                    "session_id": first.json()["session_id"],
                    "signal": "watch",
                    "writing_level": "some",
                    "reading_level": "few",
                    "model_version": "t",
                },
                {
                    "session_id": first.json()["session_id"],
                    "signal": "dyslexic",
                    "writing_level": "some",
                    "reading_level": "few",
                    "model_version": "t",
                },
            ]
        )
    )
    with pytest.raises(Exception, match="Invalid entries"):
        call_command("import_results", str(scores))
    assert Result.objects.count() == 0


def test_api13_referrals_are_for_administrators(noor, head, outsider):
    body = {"child_id": noor.public_id, "status": "meet_parents", "note": "Call mother"}
    assert api_for(noor.school_class.teacher).post("/api/v1/referrals", body, format="json").status_code == 403
    assert api_for(outsider).post("/api/v1/referrals", body, format="json").status_code == 404
    client = api_for(head)
    assert client.post("/api/v1/referrals", body, format="json").status_code == 201
    updated = client.post("/api/v1/referrals", {**body, "status": "getting_help"}, format="json")
    assert updated.status_code == 200
    rows = client.get("/api/v1/referrals").json()
    assert len(rows) == 1
    assert rows[0] | {"updated_at": None} == {
        "child_id": noor.public_id,
        "status": "getting_help",
        "note": "Call mother",
        "updated_at": None,
    }
    assert api_for(outsider).get("/api/v1/referrals").json() == []
    assert Referral.objects.count() == 1


def test_api14_removing_a_child_removes_their_data(noor):
    client = api_for(noor.school_class.teacher)
    upload(client, session_payload(noor.public_id))
    stored = Path(Recording.objects.first().audio.path)
    assert client.delete(f"/api/v1/children/{noor.public_id}").status_code == 204
    assert ScreeningSession.objects.count() == 0
    assert Recording.objects.count() == 0
    # Files are removed by the storage clean-up below.
    assert not stored.exists()


def test_api15_seed_demo_creates_a_working_class():
    call_command("seed_demo")
    teacher = StaffProfile.objects.get(user__username="teacher@school.pk")
    data = api_for(teacher).get("/api/v1/classes").json()
    assert data[0]["name"] == "Class 3-B"
    assert data[0]["children_count"] == 8


def test_api_class_register_queries_do_not_grow_with_children(room, teacher, django_assert_max_num_queries):
    """Each query is a round trip to the database server (far away on the
    free hosting), so the register must not cost one query per child."""
    for i in range(12):
        child = Child.objects.create(
            school_class=room, display_name=f"Child {i}", parent_consent=True, child_assent=True
        )
        session = ScreeningSession.objects.create(
            child=child, uploaded_by=teacher, client_id=f"c{i}", started_at="2026-12-01T09:00:00Z"
        )
        if i % 2:
            Result.objects.create(session=session, signal="watch", writing_level="some", reading_level="few")
            session.status = ScreeningSession.Status.SCORED
            session.save()
    client = api_for(teacher)
    with django_assert_max_num_queries(8):
        response = client.get(f"/api/v1/classes/{room.public_id}")
    children = response.json()["children"]
    assert len(children) == 12
    assert {c["signal"] for c in children} == {"watch", "not_yet"}
    assert all(c["sessions_count"] == 1 for c in children)
    assert sum(c["has_pending_session"] for c in children) == 6
