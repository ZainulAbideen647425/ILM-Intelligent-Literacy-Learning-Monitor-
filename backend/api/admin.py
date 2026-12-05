"""Django admin: set up schools, staff accounts and classes. Screening data
is read-only here; results come only from the scoring pipeline."""

from django.contrib import admin

from .models import Child, Recording, Referral, Result, School, SchoolClass, ScreeningSession, StaffProfile


@admin.register(School)
class SchoolAdmin(admin.ModelAdmin):
    list_display = ["name", "name_ur", "created_at"]


@admin.register(StaffProfile)
class StaffProfileAdmin(admin.ModelAdmin):
    list_display = ["display_name", "user", "school", "role"]
    list_filter = ["school", "role"]


@admin.register(SchoolClass)
class SchoolClassAdmin(admin.ModelAdmin):
    list_display = ["name", "grade", "teacher", "school", "public_id"]
    list_filter = ["school", "grade"]


@admin.register(Child)
class ChildAdmin(admin.ModelAdmin):
    list_display = ["display_name", "school_class", "parent_consent", "child_assent", "public_id"]
    list_filter = ["school_class__school"]


class RecordingInline(admin.TabularInline):
    model = Recording
    fields = ["prompt_id", "item", "size_bytes"]
    readonly_fields = fields
    extra = 0
    can_delete = False


@admin.register(ScreeningSession)
class ScreeningSessionAdmin(admin.ModelAdmin):
    def has_add_permission(self, request) -> bool:
        return False

    list_display = ["public_id", "child", "status", "started_at", "room_noise_db"]
    list_filter = ["status"]
    readonly_fields = [f.name for f in ScreeningSession._meta.fields]
    inlines = [RecordingInline]
    exclude = ["writing"]


@admin.register(Result)
class ResultAdmin(admin.ModelAdmin):
    """Results only come from `manage.py import_results`."""

    list_display = ["session", "signal", "writing_level", "reading_level", "model_version", "scored_at"]
    readonly_fields = [f.name for f in Result._meta.fields]

    def has_add_permission(self, request) -> bool:
        return False

    def has_change_permission(self, request, obj=None) -> bool:
        return False


@admin.register(Referral)
class ReferralAdmin(admin.ModelAdmin):
    list_display = ["child", "status", "updated_at"]
