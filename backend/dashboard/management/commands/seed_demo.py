"""Creates demo accounts for trying the dashboard locally.

    python manage.py seed_demo                    # accounts, class, children
    python manage.py seed_demo --with-screenings  # + made-up scored sessions

admin@school.pk  -> school administrator (dashboard access)
teacher@school.pk -> teacher (no dashboard access; uses the app)

Password: classroom1 locally, or ILM_DEMO_PASSWORD when set (always set it
on a server that is on the internet).

--with-screenings gives each consenting child a synthetic session (made-up
strokes and audio, ilm_ml.synthetic) scored by the real pipeline, so the
dashboard shows signals, levels and the referral list. NOT real children.
"""

import os
from datetime import timedelta

import numpy as np
from django.contrib.auth import get_user_model
from django.contrib.auth.models import Group
from django.core.files.base import ContentFile
from django.core.management.base import BaseCommand
from django.utils import timezone

from api.models import Child, Recording, Role, School, SchoolClass, ScreeningSession, StaffProfile
from api.scoring import score
from dashboard.views import ADMIN_GROUP
from ilm_ml.synthetic import make_child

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

DEMO_PASSWORD = os.environ.get("ILM_DEMO_PASSWORD") or "classroom1"
# Which demo children get an at-risk synthetic session (a mix of signals).
DEMO_AT_RISK = {"Faraz Malik", "Imran Siddiq", "Taha Javed"}


class Command(BaseCommand):
    help = "Create demo administrator and teacher accounts (local development only)."

    def add_arguments(self, parser):
        parser.add_argument(
            "--with-screenings", action="store_true", help="add made-up scored sessions for the demo children"
        )

    def handle(self, *args, with_screenings: bool = False, **options):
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
        if with_screenings:
            self._screenings(school_class, teacher)
        self.stdout.write(self.style.WARNING("Demo accounts and data are made up, for trying the system only."))

    def _screenings(self, school_class: SchoolClass, teacher: StaffProfile) -> None:
        rng = np.random.default_rng(16)
        made = 0
        for i, child in enumerate(school_class.children.order_by("display_name")):
            if not child.has_consent or child.sessions.filter(client_id="demo-seed").exists():
                continue
            fake = make_child(rng, grade=school_class.grade or 3, at_risk=child.display_name in DEMO_AT_RISK)
            child.writing_hand = "left" if fake.left_handed else "right"
            child.save(update_fields=["writing_hand"])
            session = ScreeningSession.objects.create(
                child=child,
                uploaded_by=teacher,
                client_id="demo-seed",
                started_at=timezone.now() - timedelta(days=i),
                room_noise_db=-48.0,
                writing=fake.writing,
                expected_items=fake.expected_items,
            )
            for prompt_id, item, data in fake.recordings:
                rec = Recording(session=session, prompt_id=prompt_id, item=item, size_bytes=len(data))
                rec.audio.save("a.wav", ContentFile(data), save=False)
                rec.save()
            result = score(session)
            made += 1
            self.stdout.write(f"  {child.display_name}: {result.signal}")
        self.stdout.write(f"scored {made} demo sessions")
