"""F5-TC-01..14: admin dashboard pages, access control, referrals, PDF, safety."""

import re
import time
from pathlib import Path

import pytest
from django.test import Client
from django.urls import reverse

from dashboard import services

PAGES = ["dashboard:overview", "dashboard:referrals", "dashboard:classes", "dashboard:teachers"]


@pytest.mark.django_db
@pytest.mark.parametrize("name", PAGES)
def test_f5_tc_01_signed_out_users_are_sent_to_sign_in(client, name):
    response = client.get(reverse(name))
    assert response.status_code == 302
    assert response["Location"].startswith(reverse("login"))


@pytest.mark.django_db
@pytest.mark.parametrize("name", PAGES + ["dashboard:referral_pdf"])
def test_f5_tc_02_teachers_cannot_open_the_admin_dashboard(teacher_client, name):
    assert teacher_client.get(reverse(name)).status_code == 403


@pytest.mark.django_db
@pytest.mark.parametrize("name", PAGES)
def test_f5_tc_03_admins_see_every_page(admin_client, name):
    response = admin_client.get(reverse(name))
    assert response.status_code == 200
    assert b"Sample data" in response.content


@pytest.mark.django_db
def test_f5_tc_04_overview_numbers_match_the_data(admin_client):
    school = services.demo_school()
    ctx = admin_client.get(reverse("dashboard:overview")).context
    assert ctx["follow_up"] == school.count("follow_up")
    assert ctx["screened"] == school.total - school.count("not_yet")
    assert ctx["total"] == school.total == 300
    assert ctx["getting_help"] == sum(r.status == "getting_help" for r in school.referrals.values())


@pytest.mark.django_db
def test_f5_tc_05_grade_bars_add_up_and_cover_every_child(admin_client):
    bars = admin_client.get(reverse("dashboard:overview")).context["grade_bars"]
    assert [b["grade"] for b in bars] == [1, 2, 3, 4, 5]
    assert sum(b["total"] for b in bars) == 300
    for bar in bars:
        assert sum(s["count"] for s in bar["segments"]) == bar["total"]
        assert sum(s["pct"] for s in bar["segments"]) == pytest.approx(100, abs=0.5)


@pytest.mark.django_db
def test_f5_tc_06_next_step_cards_only_show_children_who_need_one(admin_client):
    rows = admin_client.get(reverse("dashboard:overview")).context["next_steps"]
    assert 0 < len(rows) <= 6
    assert {r["status"] for r in rows} <= set(services.NEEDS_NEXT_STEP)
    assert [r["since"] for r in rows] == sorted(r["since"] for r in rows), "longest waiting first"


@pytest.mark.django_db
def test_f5_tc_07_changing_a_referral_status_is_remembered(admin_client):
    child_id, referral = next((k, r) for k, r in services.demo_school().referrals.items() if r.status != "closed")
    original = referral.status
    url = reverse("dashboard:update_referral", args=[child_id])
    response = admin_client.post(url, {"status": "closed"})
    assert response.status_code == 302
    rows = admin_client.get(reverse("dashboard:referrals")).context["rows"]
    assert next(r for r in rows if r["child"].id == child_id)["status"] == "closed"
    # Shared sample data is unchanged: the change lives in this session until the backend stores it.
    assert services.demo_school().referrals[child_id].status == original


@pytest.mark.django_db
@pytest.mark.parametrize("child_id,status", [("nobody", "closed"), (None, "not-a-status")])
def test_f5_tc_08_invalid_referral_updates_are_rejected(admin_client, child_id, status):
    child_id = child_id or next(iter(services.demo_school().referrals))
    url = reverse("dashboard:update_referral", args=[child_id])
    assert admin_client.post(url, {"status": status}).status_code == 400


@pytest.mark.django_db
def test_f5_tc_09_status_change_requires_csrf_token(django_user_model):
    from django.contrib.auth.models import Group

    user = django_user_model.objects.create_user(username="a@s.pk", password="classroom1")
    user.groups.add(Group.objects.get_or_create(name="school_admin")[0])
    strict = Client(enforce_csrf_checks=True)
    strict.force_login(user)
    child_id = next(iter(services.demo_school().referrals))
    response = strict.post(reverse("dashboard:update_referral", args=[child_id]), {"status": "closed"})
    assert response.status_code == 403


@pytest.mark.django_db
def test_f5_tc_10_referral_pdf_downloads(admin_client):
    response = admin_client.get(reverse("dashboard:referral_pdf"))
    assert response.status_code == 200
    assert response["Content-Type"] == "application/pdf"
    assert "attachment" in response["Content-Disposition"]
    assert response["Cache-Control"] == "no-store"
    assert response.content.startswith(b"%PDF")


@pytest.mark.django_db
def test_f5_tc_11_pdf_lists_only_the_selected_children(admin_client):
    school = services.demo_school()
    rows = school.referral_rows(services.NEEDS_NEXT_STEP)
    chosen, other = rows[0]["child"], next(r["child"] for r in rows if r["child"].name != rows[0]["child"].name)
    response = admin_client.get(reverse("dashboard:referral_pdf"), {"child": chosen.id, "compress": "0"})
    text = response.content.decode("latin-1")
    assert chosen.name in text
    assert other.name not in text
    assert "screening, not a diagnosis" in text


@pytest.mark.django_db
def test_f5_tc_12_security_headers(admin_client):
    response = admin_client.get(reverse("dashboard:overview"))
    assert response["X-Frame-Options"] == "DENY"
    assert response["X-Content-Type-Options"] == "nosniff"
    assert response["Referrer-Policy"] == "same-origin"


def test_f5_tc_13_no_child_is_labelled_dyslexic_or_weak():
    root = Path(__file__).resolve().parent.parent / "dashboard"
    banned = re.compile(r"dyslexi|\bweak\b|disabled", re.IGNORECASE)
    for path in list(root.rglob("*.html")) + [root / "services.py", root / "pdf.py"]:
        assert not banned.search(path.read_text(encoding="utf-8")), path


@pytest.mark.django_db
def test_f5_tc_14_overview_renders_fast_for_a_large_school(admin_client, monkeypatch):
    big = services.build_school(per_class=100)  # 1,000 children
    monkeypatch.setattr(services, "school_for_request", lambda request: big)
    start = time.perf_counter()
    response = admin_client.get(reverse("dashboard:overview"))
    elapsed = time.perf_counter() - start
    assert response.status_code == 200
    assert response.context["total"] == 1000
    assert elapsed < 2.0, f"overview took {elapsed:.2f}s"


def test_waiting_labels():
    from datetime import date

    today = date(2026, 12, 1)
    assert services.waiting_label(today, today, "meet_parents") == "Flagged today"
    assert services.waiting_label(today, date(2026, 11, 30), "send_referral") == "Waiting 1 day"
    assert services.waiting_label(today, date(2026, 11, 20), "send_referral") == "Waiting 11 days"
    assert services.waiting_label(today, date(2026, 11, 10), "chase_clinic") == "Waiting 3 weeks"
