from django.urls import path

from . import manage_views, views

app_name = "dashboard"

urlpatterns = [
    path("", views.overview, name="overview"),
    path("referrals/", views.referrals, name="referrals"),
    path("referrals/<str:child_id>/status/", views.update_referral, name="update_referral"),
    path("referrals/list.pdf", views.referral_list_pdf, name="referral_pdf"),
    path("referrals/<str:child_id>/notify/", views.notify_parent, name="notify_parent"),
    path("classes/", views.classes, name="classes"),
    path("teachers/", views.teachers, name="teachers"),
    path("teachers/add/", manage_views.teacher_add, name="teacher_add"),
    path("teachers/<int:pk>/edit/", manage_views.teacher_edit, name="teacher_edit"),
    path("classes/add/", manage_views.class_add, name="class_add"),
    path("classes/<str:class_id>/edit/", manage_views.class_edit, name="class_edit"),
    path("children/", manage_views.children, name="children"),
    path("children/add/", manage_views.children_add, name="children_add"),
    path("children/<str:child_id>/edit/", manage_views.child_edit, name="child_edit"),
]
