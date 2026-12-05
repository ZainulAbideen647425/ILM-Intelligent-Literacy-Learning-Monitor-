import os

import pytest
from django.contrib.auth.models import Group

# Playwright's sync API runs an event loop; Django's ORM must be allowed to
# run alongside it in these browser tests only.
os.environ.setdefault("DJANGO_ALLOW_ASYNC_UNSAFE", "true")

PASSWORD = "classroom1"


@pytest.fixture
def admin_user(transactional_db, django_user_model):
    user = django_user_model.objects.create_user(username="admin@school.pk", password=PASSWORD)
    user.groups.add(Group.objects.get_or_create(name="school_admin")[0])
    return user


@pytest.fixture
def signed_in(page, live_server, admin_user):
    page.goto(f"{live_server.url}/login/")
    page.get_by_label("School email").fill(admin_user.username)
    page.get_by_label("Password").fill(PASSWORD)
    page.get_by_role("button", name="Sign in").click()
    page.wait_for_url(f"{live_server.url}/")
    return page


@pytest.fixture
def school_admin(transactional_db, django_user_model):
    """An administrator with a real school (database mode), with one class."""
    from api.models import Child, Role, School, SchoolClass, StaffProfile

    school = School.objects.create(name="Model School Gulberg")
    user = django_user_model.objects.create_user(username="head@school.pk", email="head@school.pk", password=PASSWORD)
    head = StaffProfile.objects.create(user=user, school=school, role=Role.SCHOOL_ADMIN, display_name="Head Teacher")
    klass = SchoolClass.objects.create(school=school, teacher=head, name="Class 3-B", name_ur="جماعت سوم ب", grade=3)
    Child.objects.create(school_class=klass, display_name="Noor Fatima", parent_consent=True, child_assent=True)
    Child.objects.create(school_class=klass, display_name="Saad Rehman")
    return head


@pytest.fixture
def signed_in_real(page, live_server, school_admin):
    page.goto(f"{live_server.url}/login/")
    page.get_by_label("School email").fill("head@school.pk")
    page.get_by_label("Password").fill(PASSWORD)
    page.get_by_role("button", name="Sign in").click()
    page.wait_for_url(f"{live_server.url}/")
    return page
