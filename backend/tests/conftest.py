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
