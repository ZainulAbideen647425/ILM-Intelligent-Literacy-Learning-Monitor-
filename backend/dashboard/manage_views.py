"""School set-up for administrators: teachers, classes and children.

Only for an administrator's own, real school (a school account); the sample
school cannot be changed. Every query is limited to that school.
"""

from __future__ import annotations

from functools import wraps

from django.contrib import messages
from django.contrib.auth import get_user_model
from django.db import transaction
from django.http import Http404
from django.shortcuts import redirect, render
from django.views.decorators.http import require_http_methods

from api.models import Child, Role, SchoolClass, ScreeningSession, StaffProfile

from . import forms
from .views import _base_context, admin_staff, school_admin_required


def real_school_required(view):
    """Set-up pages need a school account; sample-data logins see why not."""

    @school_admin_required
    @wraps(view)
    def wrapped(request, *args, **kwargs):
        staff = admin_staff(request)
        if staff is None:
            path = request.path
            active = "children" if "/children" in path else "classes" if "/classes" in path else "teachers"
            ctx = _base_context(request, active)
            return render(request, "dashboard/manage_unavailable.html", ctx, status=403)
        return view(request, staff, *args, **kwargs)

    return wrapped


def _form_page(request, *, active, title, form, submit, back, extra=None):
    ctx = _base_context(request, active)
    ctx.update(form=form, form_title=title, submit_label=submit, back_url=back, **(extra or {}))
    return render(request, "dashboard/form_page.html", ctx)


# ---- Teachers ----------------------------------------------------------------


@require_http_methods(["GET", "POST"])
@real_school_required
def teacher_add(request, staff):
    form = forms.TeacherForm(request.POST or None)
    if request.method == "POST" and form.is_valid():
        d = form.cleaned_data
        with transaction.atomic():
            user = get_user_model().objects.create_user(username=d["email"], email=d["email"], password=d["password"])
            StaffProfile.objects.create(
                user=user, school=staff.school, role=Role.TEACHER, display_name=d["display_name"]
            )
        messages.success(request, f"{d['display_name']} can now sign in to the app with {d['email']}.")
        return redirect("dashboard:teachers")
    return _form_page(
        request, active="teachers", title="Add a teacher", form=form, submit="Add teacher", back="dashboard:teachers"
    )


def _teacher(staff, pk) -> StaffProfile:
    try:
        return StaffProfile.objects.select_related("user").get(pk=pk, school=staff.school)
    except StaffProfile.DoesNotExist as exc:
        raise Http404 from exc


@require_http_methods(["GET", "POST"])
@real_school_required
def teacher_edit(request, staff, pk: int):
    teacher = _teacher(staff, pk)
    initial = {
        "display_name": teacher.display_name,
        "email": teacher.user.email or teacher.user.username,
        "is_active": teacher.user.is_active,
    }
    form = forms.TeacherForm(request.POST or None, user=teacher.user, initial=initial)
    if request.method == "POST" and form.is_valid():
        d = form.cleaned_data
        if teacher.pk == staff.pk and not d["is_active"]:
            form.add_error("is_active", "You cannot switch off your own account.")
        else:
            user = teacher.user
            user.username = user.email = d["email"]
            user.is_active = d["is_active"]
            if d["password"]:
                user.set_password(d["password"])
            with transaction.atomic():
                user.save()
                teacher.display_name = d["display_name"]
                teacher.save(update_fields=["display_name"])
                if not d["is_active"] or d["password"]:
                    # Signs the teacher out of the app everywhere.
                    from rest_framework.authtoken.models import Token

                    Token.objects.filter(user=user).delete()
            messages.success(request, f"Saved {teacher.display_name}.")
            return redirect("dashboard:teachers")
    return _form_page(
        request,
        active="teachers",
        title=f"Edit {teacher.display_name}",
        form=form,
        submit="Save",
        back="dashboard:teachers",
        extra={
            "note": "Switching a teacher off stops them signing in. Their classes stay; choose a new class teacher."
        },
    )


# ---- Classes -----------------------------------------------------------------


def _class(staff, class_id) -> SchoolClass:
    try:
        return SchoolClass.objects.get(school=staff.school, public_id=class_id)
    except SchoolClass.DoesNotExist as exc:
        raise Http404 from exc


@require_http_methods(["GET", "POST"])
@real_school_required
def class_add(request, staff):
    form = forms.ClassForm(request.POST or None, school=staff.school)
    if request.method == "POST" and form.is_valid():
        d = form.cleaned_data
        SchoolClass.objects.create(
            school=staff.school, teacher=d["teacher"], name=d["name"], name_ur=d["name_ur"], grade=d["grade"]
        )
        messages.success(request, f"Added {d['name']}.")
        return redirect("dashboard:classes")
    return _form_page(
        request, active="classes", title="Add a class", form=form, submit="Add class", back="dashboard:classes"
    )


@require_http_methods(["GET", "POST"])
@real_school_required
def class_edit(request, staff, class_id: str):
    klass = _class(staff, class_id)
    has_screenings = ScreeningSession.objects.filter(child__school_class=klass).exists()
    if request.method == "POST" and request.POST.get("action") == "delete":
        if request.POST.get("confirm") != "yes":
            messages.error(request, "Tick the box to confirm.")
            return redirect("dashboard:class_edit", class_id=class_id)
        if has_screenings or klass.children.exists():
            messages.error(request, "Move or remove the children first. A class with screenings cannot be removed.")
            return redirect("dashboard:class_edit", class_id=class_id)
        name = klass.name
        klass.delete()
        messages.success(request, f"Removed {name}.")
        return redirect("dashboard:classes")
    initial = {"name": klass.name, "name_ur": klass.name_ur, "grade": klass.grade, "teacher": klass.teacher}
    form = forms.ClassForm(request.POST or None, school=staff.school, instance=klass, initial=initial)
    if request.method == "POST" and form.is_valid():
        d = form.cleaned_data
        klass.name, klass.name_ur, klass.grade, klass.teacher = d["name"], d["name_ur"], d["grade"], d["teacher"]
        klass.save()
        messages.success(request, f"Saved {klass.name}.")
        return redirect("dashboard:classes")
    return _form_page(
        request,
        active="classes",
        title=f"Edit {klass.name}",
        form=form,
        submit="Save",
        back="dashboard:classes",
        extra={"can_delete": not klass.children.exists(), "delete_label": f"Remove {klass.name}"},
    )


# ---- Children ----------------------------------------------------------------


@require_http_methods(["GET"])
@real_school_required
def children(request, staff):
    classes = list(SchoolClass.objects.filter(school=staff.school))
    selected = request.GET.get("class", "")
    rows = Child.objects.filter(school_class__school=staff.school).select_related("school_class")
    if selected:
        rows = rows.filter(school_class__public_id=selected)
    school = _base_context(request, "children")
    signals = {c.id: c.signal for c in school["school"].children.values()}
    ctx = school
    ctx.update(
        classes=classes,
        selected=selected,
        rows=[
            {"child": c, "signal": signals.get(c.public_id, "not_yet")}
            for c in rows.order_by("school_class__grade", "school_class__name", "display_name")
        ],
    )
    return render(request, "dashboard/children.html", ctx)


@require_http_methods(["GET", "POST"])
@real_school_required
def children_add(request, staff):
    initial = {}
    if klass := SchoolClass.objects.filter(school=staff.school, public_id=request.GET.get("class", "")).first():
        initial["school_class"] = klass
    form = forms.AddChildrenForm(request.POST or None, school=staff.school, initial=initial)
    if request.method == "POST" and form.is_valid():
        d = form.cleaned_data
        klass = d["school_class"]
        existing = {n.lower() for n in klass.children.values_list("display_name", flat=True)}
        new = [n for n in d["names"] if n.lower() not in existing]
        Child.objects.bulk_create(
            [
                Child(
                    school_class=klass,
                    display_name=name,
                    writing_hand=d["writing_hand"],
                    parent_consent=d["consent"],
                    child_assent=d["consent"],
                )
                for name in new
            ]
        )
        skipped = len(d["names"]) - len(new)
        text = f"Added {len(new)} {'child' if len(new) == 1 else 'children'} to {klass.name}."
        if skipped:
            text += f" {skipped} already in the class."
        messages.success(request, text)
        return redirect(f"{_url('dashboard:children')}?class={klass.public_id}")
    return _form_page(
        request, active="children", title="Add children", form=form, submit="Add children", back="dashboard:children"
    )


def _child(staff, child_id) -> Child:
    try:
        return Child.objects.select_related("school_class").get(school_class__school=staff.school, public_id=child_id)
    except Child.DoesNotExist as exc:
        raise Http404 from exc


@require_http_methods(["GET", "POST"])
@real_school_required
def child_edit(request, staff, child_id: str):
    child = _child(staff, child_id)
    if request.method == "POST" and request.POST.get("action") == "delete":
        if request.POST.get("confirm") != "yes":
            messages.error(request, "Tick the box to confirm.")
            return redirect("dashboard:child_edit", child_id=child_id)
        name = child.display_name
        back = child.school_class.public_id
        child.delete()  # Sessions, recordings and audio files go too.
        messages.success(request, f"Removed {name} and all of their screening data.")
        return redirect(f"{_url('dashboard:children')}?class={back}")
    initial = {
        "display_name": child.display_name,
        "school_class": child.school_class,
        "writing_hand": child.writing_hand,
        "parent_consent": child.parent_consent,
        "child_assent": child.child_assent,
    }
    form = forms.ChildForm(request.POST or None, school=staff.school, initial=initial)
    if request.method == "POST" and form.is_valid():
        d = form.cleaned_data
        for field in ("display_name", "school_class", "writing_hand", "parent_consent", "child_assent"):
            setattr(child, field, d[field])
        child.save()
        messages.success(request, f"Saved {child.display_name}.")
        return redirect(f"{_url('dashboard:children')}?class={child.school_class.public_id}")
    return _form_page(
        request,
        active="children",
        title=f"Edit {child.display_name}",
        form=form,
        submit="Save",
        back="dashboard:children",
        extra={
            "can_delete": True,
            "delete_label": f"Remove {child.display_name}",
            "delete_warning": (
                "This deletes the child's screenings and recordings for good. "
                "Use it when a parent withdraws consent or the child leaves."
            ),
        },
    )


def _url(name: str) -> str:
    from django.urls import reverse

    return reverse(name)
