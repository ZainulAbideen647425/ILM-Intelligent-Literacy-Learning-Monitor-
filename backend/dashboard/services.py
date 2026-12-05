"""School data for the dashboard.

An administrator with a school account (StaffProfile, role school_admin)
sees their real school from the database (`school_from_db`). Accounts
without one (older demo logins) see the generated sample school, marked
"Sample data", in the same shape; views and templates are shared.

Every name in the sample school is invented.
"""

from __future__ import annotations

import random
from dataclasses import dataclass, field
from datetime import date, timedelta
from functools import lru_cache

SIGNALS = ("follow_up", "watch", "all_clear", "not_yet")
SIGNAL_LABELS = {
    "follow_up": "Follow up",
    "watch": "Watch",
    "all_clear": "All clear",
    "not_yet": "Not yet",
}

# Referral workflow, in order. The first three need a next step from the school.
REFERRAL_STATUSES = ("meet_parents", "send_referral", "chase_clinic", "getting_help", "closed")
REFERRAL_LABELS = {
    "meet_parents": "Meet parents",
    "send_referral": "Send referral",
    "chase_clinic": "Chase clinic",
    "getting_help": "Getting specialist help",
    "closed": "Closed",
}
NEEDS_NEXT_STEP = ("meet_parents", "send_referral", "chase_clinic")


@dataclass(frozen=True)
class Child:
    id: str
    name: str
    class_id: str
    signal: str


@dataclass(frozen=True)
class Teacher:
    id: str
    name: str
    active: bool = True


@dataclass(frozen=True)
class SchoolClass:
    id: str
    name: str
    name_ur: str
    grade: int
    teacher_id: str
    last_screened: date | None


@dataclass
class Referral:
    child_id: str
    status: str
    since: date
    note: str = ""


@dataclass
class School:
    name: str
    today: date
    teachers: dict[str, Teacher]
    classes: dict[str, SchoolClass]
    children: dict[str, Child]
    referrals: dict[str, Referral] = field(default_factory=dict)

    # ---- aggregates used by the pages ------------------------------------

    def children_in(self, class_id: str) -> list[Child]:
        return [c for c in self.children.values() if c.class_id == class_id]

    def count(self, signal: str, children: list[Child] | None = None) -> int:
        pool = self.children.values() if children is None else children
        return sum(1 for c in pool if c.signal == signal)

    @property
    def total(self) -> int:
        return len(self.children)

    @property
    def screened(self) -> int:
        return self.total - self.count("not_yet")

    def grade_bars(self) -> list[dict]:
        """One stacked bar per grade: counts and percentage widths per signal."""
        bars = []
        for grade in sorted({c.grade for c in self.classes.values()}):
            pool = [ch for ch in self.children.values() if self.classes[ch.class_id].grade == grade]
            total = len(pool) or 1
            segments = [
                {
                    "signal": s,
                    "label": SIGNAL_LABELS[s],
                    "count": self.count(s, pool),
                    "pct": round(100 * self.count(s, pool) / total, 1),
                }
                for s in SIGNALS
            ]
            bars.append({"grade": grade, "total": len(pool), "segments": segments})
        return bars

    def referral_rows(self, statuses: tuple[str, ...] | None = None) -> list[dict]:
        rows = []
        for r in self.referrals.values():
            if statuses and r.status not in statuses:
                continue
            child = self.children[r.child_id]
            klass = self.classes[child.class_id]
            rows.append(
                {
                    "child": child,
                    "class": klass,
                    "status": r.status,
                    "status_label": REFERRAL_LABELS[r.status],
                    "since": r.since,
                    "age": waiting_label(self.today, r.since, r.status),
                    "note": r.note,
                }
            )
        # Longest-waiting first: they need attention soonest.
        return sorted(rows, key=lambda row: (row["since"], row["child"].name))

    @property
    def getting_help(self) -> int:
        return sum(1 for r in self.referrals.values() if r.status == "getting_help")

    @property
    def referred(self) -> int:
        return sum(1 for r in self.referrals.values() if r.status in ("send_referral", "chase_clinic", "getting_help"))

    def class_rows(self) -> list[dict]:
        rows = []
        for klass in sorted(self.classes.values(), key=lambda k: (k.grade, k.name)):
            pool = self.children_in(klass.id)
            rows.append(
                {
                    "class": klass,
                    "teacher": self.teachers[klass.teacher_id],
                    "total": len(pool),
                    "screened": len(pool) - self.count("not_yet", pool),
                    "follow_up": self.count("follow_up", pool),
                    "watch": self.count("watch", pool),
                }
            )
        return rows

    def teacher_rows(self) -> list[dict]:
        rows = []
        for teacher in sorted(self.teachers.values(), key=lambda t: t.name):
            classes = [k for k in self.classes.values() if k.teacher_id == teacher.id]
            last = max((k.last_screened for k in classes if k.last_screened), default=None)
            pool = [c for k in classes for c in self.children_in(k.id)]
            rows.append(
                {
                    "teacher": teacher,
                    "classes": sorted(k.name for k in classes),
                    "screened": len(pool) - self.count("not_yet", pool),
                    "total": len(pool),
                    "last_screened": last,
                }
            )
        return rows


def waiting_label(today: date, since: date, status: str) -> str:
    """Plain-language age, e.g. 'Flagged today' or 'Waiting 3 weeks'."""
    days = (today - since).days
    if status == "meet_parents" and days == 0:
        return "Flagged today"
    if days <= 0:
        return "Today"
    if days == 1:
        return "Waiting 1 day"
    if days < 14:
        return f"Waiting {days} days"
    return f"Waiting {days // 7} weeks"


_FIRST = (
    "Areeba Faraz Hania Imran Noor Saad Mahnoor Taha Ayesha Bilal Hamza Zara Usman Iqra Ali Fatima "
    "Hassan Maryam Ahmed Sana Omer Hira Zain Amna Danish Rida Ibrahim Laiba Musa Anaya"
).split()
_LAST = "Khan Malik Qureshi Siddiq Rehman Ali Javed Ahmed Butt Sheikh Raza Iqbal Hussain Aslam Shah Tariq".split()
_TEACHERS = ("Ms. Saima Arif", "Mr. Kashif Noor", "Ms. Rabia Hameed", "Ms. Nadia Farooq", "Mr. Adeel Akhtar")
_URDU_GRADES = {1: "اول", 2: "دوم", 3: "سوم", 4: "چہارم", 5: "پنجم"}
_URDU_SECTIONS = {"A": "الف", "B": "ب"}


def build_school(*, seed: int = 7, per_class: int = 30, today: date | None = None) -> School:
    """Deterministic sample school: grades 1-5, two sections each."""
    rng = random.Random(seed)  # noqa: S311 - sample data, not security
    today = today or date(2026, 12, 1)
    teachers = {f"t{i + 1}": Teacher(f"t{i + 1}", name) for i, name in enumerate(_TEACHERS)}
    classes: dict[str, SchoolClass] = {}
    children: dict[str, Child] = {}
    referrals: dict[str, Referral] = {}
    n = 0
    for grade in range(1, 6):
        for section in ("A", "B"):
            cid = f"class-{grade}{section.lower()}"
            screened_share = rng.uniform(0.45, 0.95)
            classes[cid] = SchoolClass(
                id=cid,
                name=f"Class {grade}-{section}",
                name_ur=f"جماعت {_URDU_GRADES[grade]} {_URDU_SECTIONS[section]}",
                grade=grade,
                teacher_id=f"t{grade}",
                last_screened=today - timedelta(days=rng.randint(0, 20)),
            )
            for _ in range(per_class):
                n += 1
                if rng.random() > screened_share:
                    signal = "not_yet"
                else:
                    signal = rng.choices(("follow_up", "watch", "all_clear"), weights=(1, 2, 7))[0]
                child = Child(
                    id=f"s{n:04d}",
                    name=f"{rng.choice(_FIRST)} {rng.choice(_LAST)}",
                    class_id=cid,
                    signal=signal,
                )
                children[child.id] = child
                if signal == "follow_up" and rng.random() < 0.8:
                    status = rng.choices(REFERRAL_STATUSES, weights=(3, 2, 2, 3, 1))[0]
                    flagged_today = status == "meet_parents" and rng.random() < 0.4
                    since = today - timedelta(days=0 if flagged_today else rng.randint(1, 40))
                    referrals[child.id] = Referral(child.id, status, since)
    return School(
        name="Government Primary School, Lahore (sample)",
        today=today,
        teachers=teachers,
        classes=classes,
        children=children,
        referrals=referrals,
    )


@lru_cache(maxsize=1)
def demo_school() -> School:
    return build_school()


def school_for_request(request) -> School:
    """The sample school with this browser session's referral changes applied.

    Status changes are kept in the session until the real backend stores them.
    """
    base = demo_school()
    overrides: dict[str, str] = request.session.get("referral_status", {})
    if not overrides:
        return base
    referrals = {k: Referral(r.child_id, r.status, r.since, r.note) for k, r in base.referrals.items()}
    for child_id, status in overrides.items():
        if child_id in referrals:
            referrals[child_id].status = status
    return School(
        name=base.name,
        today=base.today,
        teachers=base.teachers,
        classes=base.classes,
        children=base.children,
        referrals=referrals,
    )


# ---- Real school data (database) -----------------------------------------


def school_from_db(staff) -> School:
    """The administrator's own school from the database, in the same shape as
    the sample school, so every page and the PDF work unchanged."""
    from django.db.models import Max
    from django.utils import timezone

    from api.models import Referral as ReferralRow
    from api.models import Result, ScreeningSession, StaffProfile
    from api.models import SchoolClass as ClassRow

    school = staff.school
    class_rows = list(ClassRow.objects.filter(school=school).select_related("teacher").prefetch_related("children"))
    teacher_rows = StaffProfile.objects.filter(school=school).filter(models_q_teacher_or_has_class(school)).distinct()
    teachers = {
        str(t.pk): Teacher(str(t.pk), t.display_name, t.user.is_active) for t in teacher_rows.select_related("user")
    }

    last = dict(
        ScreeningSession.objects.filter(child__school_class__school=school)
        .values("child__school_class")
        .annotate(last=Max("started_at"))
        .values_list("child__school_class", "last")
    )
    classes = {
        c.public_id: SchoolClass(
            id=c.public_id,
            name=c.name,
            name_ur=c.name_ur,
            grade=c.grade or 0,
            teacher_id=str(c.teacher_id),
            last_screened=timezone.localdate(last[c.pk]) if c.pk in last else None,
        )
        for c in class_rows
    }

    # Latest scored signal per child.
    latest: dict[int, str] = {}
    for child_pk, signal in (
        Result.objects.filter(session__child__school_class__school=school)
        .order_by("session__child", "-session__started_at")
        .values_list("session__child", "signal")
    ):
        latest.setdefault(child_pk, signal)
    children = {}
    for c in class_rows:
        for kid in c.children.all():
            children[kid.public_id] = Child(
                id=kid.public_id,
                name=kid.display_name,
                class_id=c.public_id,
                signal=latest.get(kid.pk, "not_yet"),
            )

    referrals = {
        r.child.public_id: Referral(
            child_id=r.child.public_id,
            status=r.status,
            since=timezone.localdate(r.updated_at),
            note=r.note,
        )
        for r in ReferralRow.objects.filter(child__school_class__school=school).select_related("child")
    }
    return School(
        name=school.name,
        today=timezone.localdate(),
        teachers=teachers,
        classes=classes,
        children=children,
        referrals=referrals,
    )


def models_q_teacher_or_has_class(school):
    from django.db.models import Q

    from api.models import Role

    return Q(role=Role.TEACHER) | Q(classes__school=school)
