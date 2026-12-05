"""School administrator dashboard (Rangeen Direction B, admin page).

Access: signed-in members of the `school_admin` group (or superusers) only.
Teachers have their own app and get 403 here (role-based access control).
"""

from __future__ import annotations

from functools import wraps

from django.contrib.auth.decorators import login_required
from django.core.exceptions import PermissionDenied
from django.http import HttpResponse, HttpResponseBadRequest
from django.shortcuts import redirect, render
from django.views.decorators.http import require_GET, require_POST

from . import services
from .pdf import referral_pdf

ADMIN_GROUP = "school_admin"


def school_admin_required(view):
    @login_required
    @wraps(view)
    def wrapped(request, *args, **kwargs):
        user = request.user
        if not (user.is_superuser or user.groups.filter(name=ADMIN_GROUP).exists()):
            raise PermissionDenied
        return view(request, *args, **kwargs)

    return wrapped


def _base_context(request, active: str) -> dict:
    return {"school": services.school_for_request(request), "active": active, "sample_data": True}


@require_GET
@school_admin_required
def overview(request):
    ctx = _base_context(request, "overview")
    school = ctx["school"]
    ctx.update(
        follow_up=school.count("follow_up"),
        screened=school.screened,
        total=school.total,
        getting_help=school.getting_help,
        referred=school.referred,
        waiting=school.referred - school.getting_help,
        grade_bars=school.grade_bars(),
        next_steps=school.referral_rows(services.NEEDS_NEXT_STEP)[:6],
        signal_labels=services.SIGNAL_LABELS,
    )
    return render(request, "dashboard/overview.html", ctx)


@require_GET
@school_admin_required
def referrals(request):
    ctx = _base_context(request, "referrals")
    ctx.update(
        rows=ctx["school"].referral_rows(),
        statuses=[(s, services.REFERRAL_LABELS[s]) for s in services.REFERRAL_STATUSES],
    )
    return render(request, "dashboard/referrals.html", ctx)


@require_POST
@school_admin_required
def update_referral(request, child_id: str):
    status = request.POST.get("status", "")
    school = services.demo_school()
    if child_id not in school.referrals or status not in services.REFERRAL_STATUSES:
        return HttpResponseBadRequest("Unknown child or status.")
    overrides = dict(request.session.get("referral_status", {}))
    overrides[child_id] = status
    request.session["referral_status"] = overrides
    return redirect("dashboard:referrals")


@require_GET
@school_admin_required
def referral_list_pdf(request):
    school = services.school_for_request(request)
    selected = set(request.GET.getlist("child"))
    rows = school.referral_rows(services.NEEDS_NEXT_STEP + ("getting_help",))
    if selected:
        rows = [r for r in rows if r["child"].id in selected]
    compress = request.GET.get("compress", "1") != "0"
    response = HttpResponse(referral_pdf(school, rows, compress=compress), content_type="application/pdf")
    response["Content-Disposition"] = 'attachment; filename="ilm-referral-list.pdf"'
    response["Cache-Control"] = "no-store"
    return response


@require_GET
@school_admin_required
def classes(request):
    ctx = _base_context(request, "classes")
    ctx["rows"] = ctx["school"].class_rows()
    return render(request, "dashboard/classes.html", ctx)


@require_GET
@school_admin_required
def teachers(request):
    ctx = _base_context(request, "teachers")
    ctx["rows"] = ctx["school"].teacher_rows()
    return render(request, "dashboard/teachers.html", ctx)
