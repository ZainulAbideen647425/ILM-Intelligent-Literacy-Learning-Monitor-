"""Creates demo accounts for trying the dashboard locally.

    python manage.py seed_demo

admin@school.pk / classroom1  -> school administrator (dashboard access)
teacher@school.pk / classroom1 -> teacher (no dashboard access; uses the app)
"""

from django.contrib.auth import get_user_model
from django.contrib.auth.models import Group
from django.core.management.base import BaseCommand

from dashboard.views import ADMIN_GROUP

DEMO_PASSWORD = "classroom1"


class Command(BaseCommand):
    help = "Create demo administrator and teacher accounts (local development only)."

    def handle(self, *args, **options):
        User = get_user_model()
        admins, _ = Group.objects.get_or_create(name=ADMIN_GROUP)
        Group.objects.get_or_create(name="teacher")
        for username, group in (("admin@school.pk", ADMIN_GROUP), ("teacher@school.pk", "teacher")):
            user, created = User.objects.get_or_create(username=username, defaults={"email": username})
            user.set_password(DEMO_PASSWORD)
            user.save()
            user.groups.add(Group.objects.get(name=group))
            self.stdout.write(f"{'created' if created else 'updated'} {username} ({group})")
        self.stdout.write(self.style.WARNING("Demo accounts are for local testing only."))
