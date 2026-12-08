import pytest
from django.contrib.auth.models import Group


@pytest.fixture
def admin_client(client, django_user_model):
    user = django_user_model.objects.create_user(username="admin@school.pk", password="classroom1")
    user.groups.add(Group.objects.get_or_create(name="school_admin")[0])
    client.force_login(user)
    return client


@pytest.fixture
def teacher_client(client, django_user_model):
    user = django_user_model.objects.create_user(username="teacher@school.pk", password="classroom1")
    user.groups.add(Group.objects.get_or_create(name="teacher")[0])
    client.force_login(user)
    return client


@pytest.fixture(autouse=True)
def _no_auto_scoring(settings):
    """Most tests check the upload itself; test_scoring turns scoring on."""
    settings.ILM_AUTO_SCORE = False
