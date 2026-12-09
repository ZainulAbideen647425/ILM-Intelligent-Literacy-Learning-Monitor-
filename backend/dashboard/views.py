"""School administrator dashboard (Rangeen Direction B, admin page).

Access: signed-in members of the `school_admin` group (or superusers) only.
Teachers have their own app and get 403 here (role-based access control).
"""

from __future__ import annotations

from functools import wraps

from django.contrib.auth.decorators import login_required
from django.core.exceptions import PermissionDenied
from django.http import Http404, HttpResponse, HttpResponseBadRequest, HttpResponseRedirect
from django.shortcuts import redirect, render
from django.utils import timezone
from django.views.decorators.http import require_GET, require_http_methods, require_POST

from . import parents, services
from .forms import NotifyParentForm
from .pdf import referral_pdf

ADMIN_GROUP = "school_admin"


def admin_staff(request):
    """The signed-in administrator's school account, or None (sample data)."""
    staff = getattr(request.user, "staff", None)
    return staff if staff is not None and staff.is_admin else None


def school_admin_required(view):
    @login_required
    @wraps(view)
    def wrapped(request, *args, **kwargs):
        user = request.user
        allowed = user.is_superuser or user.groups.filter(name=ADMIN_GROUP).exists() or admin_staff(request) is not None
        if not allowed:
            raise PermissionDenied
        return view(request, *args, **kwargs)

    return wrapped


def current_school(request) -> services.School:
    staff = admin_staff(request)
    return services.school_from_db(staff) if staff else services.school_for_request(request)


def _base_context(request, active: str) -> dict:
    staff = admin_staff(request)
    name = (staff.display_name if staff else "") or request.user.get_full_name() or request.user.get_username()
    name = name.split("@")[0]
    initials = "".join(part[0] for part in name.replace(".", " ").split()[:2]).upper() or "?"
    return {
        "school": current_school(request),
        "active": active,
        "sample_data": staff is None,
        "can_manage": staff is not None,
        "me_name": name,
        "me_first": name.split()[0] if name.split() else name,
        "me_initials": initials,
        "me_role": "School admin" if staff else "Administrator",
    }


@require_GET
@school_admin_required
def overview(request):
    ctx = _base_context(request, "overview")
    school = ctx["school"]
    ctx.update(
        follow_up=school.count("follow_up"),
        watch=school.count("watch"),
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


CHANNEL_LABELS = {"whatsapp": "WhatsApp", "email": "email"}


@require_GET
@school_admin_required
def referrals(request):
    ctx = _base_context(request, "referrals")
    notices = request.session.get("parent_notices", {})
    rows = ctx["school"].referral_rows()
    for row in rows:
        notice = notices.get(row["child"].id)
        row["notice"] = (
            {"on": notice["on"], "channel": CHANNEL_LABELS.get(notice["channel"], notice["channel"])}
            if notice
            else None
        )
    ctx.update(
        rows=rows,
        statuses=[(s, services.REFERRAL_LABELS[s]) for s in services.REFERRAL_STATUSES],
    )
    return render(request, "dashboard/referrals.html", ctx)


@require_POST
@school_admin_required
def update_referral(request, child_id: str):
    status = request.POST.get("status", "")
    staff = admin_staff(request)
    if staff is not None:
        from api.models import Referral

        referral = Referral.objects.filter(child__school_class__school=staff.school, child__public_id=child_id).first()
        if referral is None or status not in services.REFERRAL_STATUSES:
            return HttpResponseBadRequest("Unknown child or status.")
        referral.status = status
        referral.updated_by = staff
        referral.save(update_fields=["status", "updated_by", "updated_at"])
        return redirect("dashboard:referrals")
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
    school = current_school(request)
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


class _OpenOtherApp(HttpResponseRedirect):
    """Redirect to WhatsApp (https://wa.me) or the email app (mailto:)."""

    allowed_schemes = ["https", "mailto"]


@require_http_methods(["GET", "POST"])
@school_admin_required
def notify_parent(request, child_id: str):
    """Invite a parent to talk about a referred child (WhatsApp or email).

    Contacts and the "notified" record live in the session until the real
    backend stores them. Nothing is sent without the consent tick, and the
    message never carries results or labels.
    """
    school = current_school(request)
    if child_id not in school.referrals:
        raise Http404("Not on the referral list.")
    child = school.children[child_id]
    klass = school.classes[child.class_id]
    teacher = school.teachers[klass.teacher_id]
    first_name = child.name.split()[0]
    saved = request.session.get("parent_contacts", {}).get(child_id, {})

    def build_message(data) -> str:
        return parents.message(
            language=data.get("language") or "ur",
            parent=data.get("parent_name", ""),
            child=first_name,
            teacher=teacher.name,
            class_name=klass.name,
            day=data.get("day", ""),
        )

    if request.method == "GET":
        initial = {"language": "ur", **saved}
        initial["message"] = build_message(initial)
        form = NotifyParentForm(initial=initial)
    else:
        action = request.POST.get("action", "refresh")
        if action not in ("whatsapp", "email"):
            data = request.POST.copy()
            data["message"] = build_message(data)
            form = NotifyParentForm(initial=data.dict())
        else:
            form = NotifyParentForm(request.POST)
            target = form.check_for(action) if form.is_valid() else None
            if target is not None:
                d = form.cleaned_data
                contacts = dict(request.session.get("parent_contacts", {}))
                contacts[child_id] = {
                    k: d[k] for k in ("parent_name", "phone", "email", "language", "day", "may_contact")
                }
                request.session["parent_contacts"] = contacts
                notices = dict(request.session.get("parent_notices", {}))
                today = timezone.localdate()
                notices[child_id] = {"channel": action, "on": f"{today.day} {today:%b %Y}"}
                request.session["parent_notices"] = notices
                if action == "whatsapp":
                    return _OpenOtherApp(parents.whatsapp_url(target, d["message"]))
                return _OpenOtherApp(
                    parents.mailto_url(
                        d["email"], parents.subject(language=d["language"], child=first_name), d["message"]
                    )
                )

    ctx = _base_context(request, "referrals")
    ctx.update(child=child, klass=klass, teacher=teacher, form=form)
    return render(request, "dashboard/notify_parent.html", ctx)
