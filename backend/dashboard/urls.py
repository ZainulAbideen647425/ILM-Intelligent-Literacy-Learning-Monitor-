from django.urls import path

from . import views

app_name = "dashboard"

urlpatterns = [
    path("", views.overview, name="overview"),
    path("referrals/", views.referrals, name="referrals"),
    path("referrals/<str:child_id>/status/", views.update_referral, name="update_referral"),
    path("referrals/list.pdf", views.referral_list_pdf, name="referral_pdf"),
    path("referrals/<str:child_id>/notify/", views.notify_parent, name="notify_parent"),
    path("classes/", views.classes, name="classes"),
    path("teachers/", views.teachers, name="teachers"),
]
