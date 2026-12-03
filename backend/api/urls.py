from django.urls import path

from . import views

app_name = "api"

urlpatterns = [
    path("auth/login", views.LoginView.as_view(), name="login"),
    path("auth/logout", views.LogoutView.as_view(), name="logout"),
    path("me", views.MeView.as_view(), name="me"),
    path("classes", views.ClassListView.as_view(), name="classes"),
    path("classes/<str:class_id>", views.ClassDetailView.as_view(), name="class"),
    path("classes/<str:class_id>/children", views.ChildListView.as_view(), name="children"),
    path("children/<str:child_id>", views.ChildDetailView.as_view(), name="child"),
    path("children/<str:child_id>/result", views.ChildResultView.as_view(), name="result"),
    path("sessions", views.SessionUploadView.as_view(), name="sessions"),
    path("referrals", views.ReferralListView.as_view(), name="referrals"),
]
