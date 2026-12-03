"""Creates demo accounts for trying the dashboard locally.

    python manage.py seed_demo

admin@school.pk / classroom1  -> school administrator (dashboard access)
teacher@school.pk / classroom1 -> teacher (no dashboard access; uses the app)
"""

from django.contrib.auth import get_user_model
from django.contrib.auth.models import Group
from django.core.management.base import BaseCommand

from api.models import Child, Role, School, SchoolClass, StaffProfile
from dashboard.views import ADMIN_GROUP

DEMO_CHILDREN = [
    ("Areeba Khan", True),
    ("Faraz Malik", True),
    ("Hania Qureshi", True),
    ("Imran Siddiq", True),
    ("Noor Fatima", True),
    ("Saad Rehman", False),
    ("Mahnoor Ali", True),
    ("Taha Javed", True),
]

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
        school, _ = School.objects.get_or_create(name="Demo Primary School", defaults={"name_ur": "ڈیمو پرائمری اسکول"})
        admin_staff, _ = StaffProfile.objects.update_or_create(
            user=User.objects.get(username="admin@school.pk"),
            defaults={"school": school, "role": Role.SCHOOL_ADMIN, "display_name": "Head Teacher"},
        )
        teacher, _ = StaffProfile.objects.update_or_create(
            user=User.objects.get(username="teacher@school.pk"),
            defaults={"school": school, "role": Role.TEACHER, "display_name": "Saima Rehman"},
        )
        school_class, created = SchoolClass.objects.get_or_create(
            school=school,
            teacher=teacher,
            name="Class 3-B",
            defaults={"name_ur": "جماعت سوم ب", "grade": 3},
        )
        if created:
            for name, consent in DEMO_CHILDREN:
                Child.objects.create(
                    school_class=school_class,
                    display_name=name,
                    parent_consent=consent,
                    child_assent=consent,
                )
        count = school_class.children.count()
        self.stdout.write(f"class {school_class.name}: {count} children ({school_class.public_id})")
        self.stdout.write(self.style.WARNING("Demo accounts are for local testing only."))
