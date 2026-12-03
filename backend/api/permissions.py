"""Role-based access: teachers see only their own classes; school
administrators see their whole school. Nobody sees another school."""

from rest_framework.exceptions import NotFound
from rest_framework.permissions import BasePermission

from .models import Child, SchoolClass, StaffProfile


def staff_of(request) -> StaffProfile | None:
    return getattr(request.user, "staff", None) if request.user.is_authenticated else None


class IsStaff(BasePermission):
    message = "This account is not linked to a school."

    def has_permission(self, request, view) -> bool:
        return staff_of(request) is not None


class IsSchoolAdmin(BasePermission):
    message = "Only school administrators can do this."

    def has_permission(self, request, view) -> bool:
        staff = staff_of(request)
        return staff is not None and staff.is_admin


def visible_classes(staff: StaffProfile):
    classes = SchoolClass.objects.filter(school=staff.school)
    return classes if staff.is_admin else classes.filter(teacher=staff)


def visible_children(staff: StaffProfile):
    return Child.objects.filter(school_class__in=visible_classes(staff))


def class_for(staff: StaffProfile, public_id: str) -> SchoolClass:
    # 404 (not 403) so ids from other schools or classes reveal nothing.
    try:
        return visible_classes(staff).get(public_id=public_id)
    except SchoolClass.DoesNotExist as exc:
        raise NotFound() from exc


def child_for(staff: StaffProfile, public_id: str) -> Child:
    try:
        return visible_children(staff).select_related("school_class").get(public_id=public_id)
    except Child.DoesNotExist as exc:
        raise NotFound() from exc
