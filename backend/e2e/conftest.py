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
