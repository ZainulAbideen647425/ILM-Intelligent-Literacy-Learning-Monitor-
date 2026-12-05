"""F7: notify a parent by WhatsApp or email (same wording as the app)."""

from urllib.parse import parse_qs, unquote, urlparse

import pytest
from django.urls import reverse

from dashboard import parents, services

# Shared with mobile/test/features/notify_parent_test.dart: app and dashboard
# must produce exactly this text.
SHARED_ENGLISH = (
    "Assalam-o-Alaikum Mrs Khan. This is Saima Rehman (Class 3-B). "
    "We would like to meet you briefly about Ayesha's reading. "
    "Please visit the school this week, or reply to this message to choose "
    "a time. There is nothing to worry about. Thank you."
)


def referred_child():
    school = services.demo_school()
    child_id = sorted(school.referrals)[0]
    return school, school.children[child_id]


def test_f7_tc_01_english_wording_matches_the_app():
    text = parents.message(
        language="en", parent="Mrs Khan", child="Ayesha", teacher="Saima Rehman", class_name="Class 3-B"
    )
    assert text == SHARED_ENGLISH


@pytest.mark.parametrize("language", ["en", "ur"])
def test_f7_tc_02_message_never_shares_results_or_labels(language):
    text = parents.message(language=language, parent="P", child="C", teacher="T", class_name="K").lower()
    for word in ["dyslexia", "score", "risk", "diagnos", "follow-up", "result", "ڈسلیکسیا", "نتیجہ"]:
        assert word not in text


def test_f7_tc_03_urdu_greeting_and_day():
    text = parents.message(language="ur", parent="", child="عائشہ", teacher="صائمہ", class_name="K", day="جمعرات کو")
    assert text.startswith("السلام علیکم۔")
    assert "جمعرات کو" in text


@pytest.mark.parametrize(
    ("raw", "expected"),
    [
        ("0300 1234567", "923001234567"),
        ("+92 321-7654321", "923217654321"),
        ("0092 3001234567", "923001234567"),
        ("3001234567", "923001234567"),
        ("042 35761234", None),
        ("12345", None),
    ],
)
def test_f7_tc_04_pakistani_mobile_numbers(raw, expected):
    assert parents.normalise_mobile(raw) == expected


@pytest.mark.django_db
def test_f7_tc_05a_signed_out_users_go_to_sign_in(client):
    _, child = referred_child()
    assert client.get(reverse("dashboard:notify_parent", args=[child.id])).status_code == 302


@pytest.mark.django_db
def test_f7_tc_05b_teachers_cannot_use_the_dashboard_page(teacher_client):
    _, child = referred_child()
    assert teacher_client.get(reverse("dashboard:notify_parent", args=[child.id])).status_code == 403


@pytest.mark.django_db
def test_f7_tc_06_page_prefills_an_urdu_invitation(admin_client):
    school, child = referred_child()
    response = admin_client.get(reverse("dashboard:notify_parent", args=[child.id]))
    assert response.status_code == 200
    message = response.context["form"].initial["message"]
    assert message.startswith("السلام علیکم")
    assert child.name.split()[0] in message
    assert admin_client.get(reverse("dashboard:notify_parent", args=["nobody"])).status_code == 404


def _post(admin_client, child, **fields):
    data = {
        "parent_name": "Mrs Khan",
        "phone": "0300 1234567",
        "email": "",
        "language": "en",
        "day": "",
        "message": "Assalam-o-Alaikum. Please visit the school this week.",
        **fields,
    }
    return admin_client.post(reverse("dashboard:notify_parent", args=[child.id]), data)


@pytest.mark.django_db
def test_f7_tc_07_nothing_is_sent_without_consent(admin_client):
    _, child = referred_child()
    response = _post(admin_client, child, action="whatsapp")
    assert response.status_code == 200
    assert b"Tick consent first" in response.content
    assert "parent_notices" not in admin_client.session


@pytest.mark.django_db
def test_f7_tc_08_whatsapp_opens_with_number_and_message(admin_client):
    _, child = referred_child()
    response = _post(admin_client, child, action="whatsapp", may_contact="on")
    assert response.status_code == 302
    url = urlparse(response["Location"])
    assert (url.scheme, url.netloc, url.path) == ("https", "wa.me", "/923001234567")
    assert parse_qs(url.query)["text"][0] == "Assalam-o-Alaikum. Please visit the school this week."
    assert admin_client.session["parent_notices"][child.id]["channel"] == "whatsapp"
    assert admin_client.session["parent_contacts"][child.id]["may_contact"] is True

    page = admin_client.get(reverse("dashboard:referrals"))
    assert b"Notified" in page.content and b"WhatsApp" in page.content


@pytest.mark.django_db
def test_f7_tc_09_bad_number_and_email(admin_client):
    _, child = referred_child()
    response = _post(admin_client, child, action="whatsapp", may_contact="on", phone="12345")
    assert b"Enter a Pakistani mobile number" in response.content
    response = _post(admin_client, child, action="email", may_contact="on")
    assert b"Enter the parent&#x27;s email address" in response.content
    response = _post(admin_client, child, action="email", may_contact="on", email="parent@mail.pk")
    assert response.status_code == 302
    location = response["Location"]
    assert location.startswith("mailto:parent@mail.pk?subject=")
    assert "About" in unquote(location)


@pytest.mark.django_db
def test_f7_tc_10_rebuild_switches_language_and_keeps_fields(admin_client):
    _, child = referred_child()
    response = _post(admin_client, child, action="refresh", language="en", day="on Thursday")
    form = response.context["form"]
    assert form.initial["message"].startswith("Assalam-o-Alaikum Mrs Khan.")
    assert "on Thursday" in form.initial["message"]
    assert form.initial["phone"] == "0300 1234567"
