"""SETUP-01..: the dashboard on the real database, and school set-up pages."""

import json

import pytest
from django.core.management import call_command
from django.urls import reverse
from rest_framework.authtoken.models import Token
from rest_framework.test import APIClient

from api.models import Child, Referral, Role, School, SchoolClass, ScreeningSession, StaffProfile

pytestmark = pytest.mark.django_db

# A test-only password that passes Django's rules (built so scanners do not
# mistake it for a real credential).
GOOD_PASSWORD = "-".join(["Strong", "pass", "42"])


def make_staff(django_user_model, school, email, role, name):
    user = django_user_model.objects.create_user(username=email, email=email, password="classroom1")
    return StaffProfile.objects.create(user=user, school=school, role=role, display_name=name)


@pytest.fixture
def school():
    return School.objects.create(name="Model School Gulberg")


@pytest.fixture
def head(django_user_model, school):
    return make_staff(django_user_model, school, "head@school.pk", Role.SCHOOL_ADMIN, "Head Teacher")


@pytest.fixture
def saima(django_user_model, school):
    return make_staff(django_user_model, school, "saima@school.pk", Role.TEACHER, "Saima Rehman")


@pytest.fixture
def room(school, saima):
    return SchoolClass.objects.create(school=school, teacher=saima, name="Class 3-B", name_ur="جماعت سوم ب", grade=3)


@pytest.fixture
def web(client, head):
    client.force_login(head.user)
    return client


def test_setup01_real_school_replaces_sample_data(web, room):
    Child.objects.create(school_class=room, display_name="Noor Fatima", parent_consent=True, child_assent=True)
    page = web.get(reverse("dashboard:overview")).content.decode()
    assert "Model School Gulberg" in page
    assert "Sample data" not in page
    classes = web.get(reverse("dashboard:classes")).content.decode()
    assert "Class 3-B" in classes and "Saima Rehman" in classes and "0 of 1" in classes


def test_setup02_teachers_with_a_school_account_still_get_403(client, saima):
    client.force_login(saima.user)
    assert client.get(reverse("dashboard:overview")).status_code == 403
    assert client.get(reverse("dashboard:teacher_add")).status_code == 403


def test_setup03_add_a_teacher_who_can_then_sign_in_to_the_app(web, school):
    form = reverse("dashboard:teacher_add")
    weak = web.post(form, {"display_name": "Ayesha Noor", "email": "ayesha@school.pk", "password": "12345678"})
    assert weak.status_code == 200 and b"entirely numeric" in weak.content
    taken = web.post(form, {"display_name": "X", "email": "HEAD@school.pk", "password": GOOD_PASSWORD})
    assert b"already uses this email" in taken.content
    done = web.post(form, {"display_name": "  Ayesha   Noor ", "email": "Ayesha@School.pk", "password": GOOD_PASSWORD})
    assert done.status_code == 302
    teacher = StaffProfile.objects.get(user__username="ayesha@school.pk")
    assert teacher.display_name == "Ayesha Noor" and teacher.role == Role.TEACHER and teacher.school == school
    login = APIClient().post(
        "/api/v1/auth/login", {"email": "ayesha@school.pk", "password": GOOD_PASSWORD}, format="json"
    )
    assert login.status_code == 200
    assert "Ayesha Noor" in web.get(reverse("dashboard:teachers")).content.decode()


def test_setup04_switching_a_teacher_off_signs_them_out(web, saima, head):
    Token.objects.create(user=saima.user)
    url = reverse("dashboard:teacher_edit", args=[saima.pk])
    data = {"display_name": "Saima Rehman", "email": "saima@school.pk", "password": ""}
    assert web.post(url, data).status_code == 302  # is_active unticked
    saima.user.refresh_from_db()
    assert saima.user.is_active is False
    assert not Token.objects.filter(user=saima.user).exists()
    assert "Switched off" in web.get(reverse("dashboard:teachers")).content.decode()
    own = web.post(reverse("dashboard:teacher_edit", args=[head.pk]), {**data, "email": "head@school.pk"})
    assert b"cannot switch off your own account" in own.content


def test_setup05_classes_add_edit_and_remove_only_when_empty(web, saima, school):
    add = reverse("dashboard:class_add")
    assert web.post(add, {"name": "Class 2-A", "grade": "2", "teacher": saima.pk}).status_code == 302
    assert b"already has a class" in web.post(add, {"name": "class 2-a", "grade": "2", "teacher": saima.pk}).content
    assert b"Select a valid choice" in web.post(add, {"name": "Class 9", "grade": "9", "teacher": saima.pk}).content
    klass = SchoolClass.objects.get(name="Class 2-A")
    edit = reverse("dashboard:class_edit", args=[klass.public_id])
    web.post(edit, {"name": "Class 2-A", "name_ur": "جماعت دوم الف", "grade": "2", "teacher": saima.pk})
    klass.refresh_from_db()
    assert klass.name_ur == "جماعت دوم الف"
    Child.objects.create(school_class=klass, display_name="Ali")
    web.post(edit, {"action": "delete", "confirm": "yes"})
    assert SchoolClass.objects.filter(pk=klass.pk).exists(), "classes with children stay"
    klass.children.all().delete()
    web.post(edit, {"action": "delete"})
    assert SchoolClass.objects.filter(pk=klass.pk).exists(), "needs the confirm tick"
    web.post(edit, {"action": "delete", "confirm": "yes"})
    assert not SchoolClass.objects.filter(pk=klass.pk).exists()


def test_setup06_paste_a_list_of_children(web, room):
    Child.objects.create(school_class=room, display_name="Noor Fatima")
    response = web.post(
        reverse("dashboard:children_add"),
        {
            "school_class": room.pk,
            "names": "Areeba Khan\n  faraz   malik \nnoor fatima\n\nAreeba Khan, Taha Javed",
            "writing_hand": "right",
            "consent": "on",
        },
        follow=True,
    )
    names = sorted(room.children.values_list("display_name", flat=True))
    assert names == ["Areeba Khan", "Noor Fatima", "Taha Javed", "faraz malik"]
    assert "Added 3 children to Class 3-B. 1 already in the class." in response.content.decode()
    assert Child.objects.get(display_name="Taha Javed").has_consent


def test_setup07_edit_move_and_remove_a_child_with_all_data(web, room, saima, school, tmp_path, settings):
    settings.MEDIA_ROOT = tmp_path
    other = SchoolClass.objects.create(school=school, teacher=saima, name="Class 3-A", grade=3)
    kid = Child.objects.create(school_class=room, display_name="Noor")
    url = reverse("dashboard:child_edit", args=[kid.public_id])
    web.post(
        url,
        {
            "display_name": "Noor Fatima",
            "school_class": other.pk,
            "writing_hand": "left",
            "parent_consent": "on",
            "child_assent": "on",
        },
    )
    kid.refresh_from_db()
    assert (kid.display_name, kid.school_class, kid.writing_hand, kid.has_consent) == (
        "Noor Fatima",
        other,
        "left",
        True,
    )
    ScreeningSession.objects.create(child=kid, uploaded_by=saima, started_at="2026-12-01T09:00:00+05:00")
    web.post(url, {"action": "delete", "confirm": "yes"})
    assert not Child.objects.filter(pk=kid.pk).exists()
    assert ScreeningSession.objects.count() == 0


def test_setup08_another_schools_data_is_out_of_reach(web, django_user_model):
    far = School.objects.create(name="Far School")
    their_teacher = make_staff(django_user_model, far, "t@far.pk", Role.TEACHER, "Far Teacher")
    their_class = SchoolClass.objects.create(school=far, teacher=their_teacher, name="Class 1", grade=1)
    their_child = Child.objects.create(school_class=their_class, display_name="Far Child")
    assert web.get(reverse("dashboard:teacher_edit", args=[their_teacher.pk])).status_code == 404
    assert web.get(reverse("dashboard:class_edit", args=[their_class.public_id])).status_code == 404
    assert web.get(reverse("dashboard:child_edit", args=[their_child.public_id])).status_code == 404
    assert (
        web.post(reverse("dashboard:children_add"), {"school_class": their_class.pk, "names": "X"}).status_code == 200
    )
    assert not their_class.children.filter(display_name="X").exists()
    assert "Far Child" not in web.get(reverse("dashboard:children")).content.decode()


def test_setup09_sample_logins_cannot_change_anything(admin_client):
    response = admin_client.get(reverse("dashboard:teacher_add"))
    assert response.status_code == 403
    assert b"sample data" in response.content


def test_setup10_scored_follow_up_joins_the_referral_list(web, room, saima, tmp_path):
    kid = Child.objects.create(school_class=room, display_name="Noor Fatima", parent_consent=True, child_assent=True)
    session = ScreeningSession.objects.create(child=kid, uploaded_by=saima, started_at="2026-12-01T09:00:00+05:00")
    scores = tmp_path / "s.json"
    scores.write_text(
        json.dumps(
            [
                {
                    "session_id": str(session.public_id),
                    "signal": "follow_up",
                    "writing_level": "many",
                    "reading_level": "some",
                    "model_version": "t",
                }
            ]
        )
    )
    call_command("import_results", str(scores))
    referral = Referral.objects.get(child=kid)
    assert referral.status == "meet_parents" and referral.updated_by is None
    page = web.get(reverse("dashboard:referrals")).content.decode()
    assert "Noor Fatima" in page
    web.post(reverse("dashboard:update_referral", args=[kid.public_id]), {"status": "send_referral"})
    referral.refresh_from_db()
    assert referral.status == "send_referral"
    assert referral.updated_by is not None
    pdf = web.get(reverse("dashboard:referral_pdf") + "?compress=0")
    assert pdf.status_code == 200 and b"Noor Fatima" in pdf.content
    overview = web.get(reverse("dashboard:overview")).content.decode()
    assert "Noor Fatima" in overview
