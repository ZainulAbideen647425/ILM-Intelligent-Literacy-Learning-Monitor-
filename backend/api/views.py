"""ILM REST API v1 (docs/api-contract.yaml)."""

import json

from django.contrib.auth import authenticate
from django.db import IntegrityError, transaction
from django.db.models import Prefetch, prefetch_related_objects
from django.shortcuts import get_object_or_404
from rest_framework import status
from rest_framework.authtoken.models import Token
from rest_framework.exceptions import ValidationError
from rest_framework.parsers import FormParser, JSONParser, MultiPartParser
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.throttling import AnonRateThrottle
from rest_framework.views import APIView

from .models import Child, Recording, Referral, Result, SchoolClass, ScreeningSession
from .permissions import IsSchoolAdmin, IsStaff, child_for, class_for, staff_of, visible_children, visible_classes
from .scoring import score_quietly
from .serializers import (
    ITEM_TASKS,
    ChildSerializer,
    ClassRoomSerializer,
    ClassSummarySerializer,
    ReferralSerializer,
    ResultSerializer,
    SessionUploadSerializer,
    with_sessions,
)

MAX_AUDIO_BYTES = 10 * 1024 * 1024


class LoginThrottle(AnonRateThrottle):
    scope = "login"


def _me(staff) -> dict:
    return {
        "name": staff.display_name,
        "email": staff.user.email or staff.user.username,
        "role": staff.role,
        "school": staff.school.name,
    }


class LoginView(APIView):
    """POST {email, password} → {token, ...}. The app keeps the token in
    encrypted storage and sends `Authorization: Token <token>`."""

    permission_classes = [AllowAny]
    authentication_classes = []
    throttle_classes = [LoginThrottle]

    def post(self, request):
        email = str(request.data.get("email", "")).strip().lower()
        password = str(request.data.get("password", ""))
        user = authenticate(request, username=email, password=password)
        staff = getattr(user, "staff", None) if user else None
        if staff is None:
            return Response({"detail": "Email or password is not right."}, status=status.HTTP_400_BAD_REQUEST)
        token, _ = Token.objects.get_or_create(user=user)
        return Response({"token": token.key, **_me(staff)})


class LogoutView(APIView):
    permission_classes = [IsStaff]

    def post(self, request):
        Token.objects.filter(user=request.user).delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


class MeView(APIView):
    permission_classes = [IsStaff]

    def get(self, request):
        return Response(_me(staff_of(request)))


class ClassListView(APIView):
    permission_classes = [IsStaff]

    def get(self, request):
        classes = visible_classes(staff_of(request)).prefetch_related("children")
        return Response(ClassSummarySerializer(classes, many=True).data)

    def post(self, request):
        staff = staff_of(request)
        serializer = ClassSummarySerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        if visible_classes(staff).filter(teacher=staff, name__iexact=serializer.validated_data["name"]).exists():
            raise ValidationError({"name": ["You already have a class with this name."]})
        school_class = serializer.save(school=staff.school, teacher=staff)
        return Response(ClassSummarySerializer(school_class).data, status=status.HTTP_201_CREATED)


class ClassDetailView(APIView):
    """`GET /classes/{classId}`: the register in the contract's shape."""

    permission_classes = [IsStaff]

    def get(self, request, class_id):
        school_class = class_for(staff_of(request), class_id)
        prefetch_related_objects([school_class], Prefetch("children", queryset=with_sessions(Child.objects.all())))
        return Response(ClassRoomSerializer(school_class).data)

    def patch(self, request, class_id):
        school_class = self._own(request, class_id)
        serializer = ClassSummarySerializer(school_class, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data)

    def delete(self, request, class_id):
        school_class = self._own(request, class_id)
        if ScreeningSession.objects.filter(child__school_class=school_class).exists():
            raise ValidationError({"detail": "This class has screenings and cannot be removed."})
        school_class.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)

    @staticmethod
    def _own(request, class_id) -> SchoolClass:
        staff = staff_of(request)
        school_class = class_for(staff, class_id)
        if school_class.teacher_id != staff.id:
            raise ValidationError({"detail": "Only the class teacher can change this class."})
        return school_class


class ChildListView(APIView):
    permission_classes = [IsStaff]

    def post(self, request, class_id):
        staff = staff_of(request)
        school_class = class_for(staff, class_id)
        if school_class.teacher_id != staff.id:
            raise ValidationError({"detail": "Only the class teacher can add children."})
        serializer = ChildSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        child = serializer.save(school_class=school_class)
        return Response(ChildSerializer(child).data, status=status.HTTP_201_CREATED)


class ChildDetailView(APIView):
    permission_classes = [IsStaff]

    def patch(self, request, child_id):
        child = self._own(request, child_id)
        serializer = ChildSerializer(child, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data)

    def delete(self, request, child_id):
        child = self._own(request, child_id)
        child.delete()  # Sessions and recordings go too (right to withdraw).
        return Response(status=status.HTTP_204_NO_CONTENT)

    @staticmethod
    def _own(request, child_id) -> Child:
        staff = staff_of(request)
        child = child_for(staff, child_id)
        if child.school_class.teacher_id != staff.id:
            raise ValidationError({"detail": "Only the class teacher can change this child."})
        return child


def _audio_part(prompt_id: str, item: int | None) -> str:
    return f"reading_{prompt_id}" + (f"_{item}" if item else "")


def _is_wav(upload) -> bool:
    head = upload.read(12)
    upload.seek(0)
    return len(head) == 12 and head[:4] == b"RIFF" and head[8:12] == b"WAVE"


class SessionUploadView(APIView):
    """`POST /sessions` (multipart): part `session` holds the JSON
    (`SessionUpload`), and each recording is a WAV part named
    `reading_<prompt_id>` or `reading_<prompt_id>_<item>`.

    202 when stored; 200 with the same id when the phone retries an upload
    it already sent (same `client_id`)."""

    permission_classes = [IsStaff]
    parser_classes = [MultiPartParser, FormParser]

    def post(self, request):
        staff = staff_of(request)
        try:
            payload = json.loads(request.data.get("session", ""))
        except (TypeError, ValueError) as exc:
            raise ValidationError({"session": ["Send the session as JSON in the `session` part."]}) from exc
        serializer = SessionUploadSerializer(data=payload)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data

        child = child_for(staff, data["child_id"])
        if child.school_class.teacher_id != staff.id:
            raise ValidationError({"detail": "Only the class teacher can upload for this child."})
        if not child.has_consent:
            return Response(
                {"detail": "Parent consent and the child's agreement are needed first."},
                status=status.HTTP_409_CONFLICT,
            )
        client_id = data.get("client_id", "")
        if client_id:
            existing = child.sessions.filter(client_id=client_id).first()
            if existing:
                return Response({"session_id": str(existing.public_id)}, status=status.HTTP_200_OK)

        files = {}
        for reading in data["readings"]:
            item = reading.get("item")
            name = _audio_part(reading["prompt_id"], item)
            upload = request.FILES.get(name)
            if upload is None:
                # Saying nothing is a valid answer in item tasks: no file.
                if reading["prompt_id"].startswith(ITEM_TASKS):
                    continue
                raise ValidationError({name: ["Recording is missing."]})
            if upload.size > MAX_AUDIO_BYTES:
                raise ValidationError({name: ["Recording is too large."]})
            if not _is_wav(upload):
                raise ValidationError({name: ["Recording must be a WAV file."]})
            files[(reading["prompt_id"], item)] = upload

        try:
            with transaction.atomic():
                session = ScreeningSession.objects.create(
                    child=child,
                    uploaded_by=staff,
                    client_id=client_id,
                    started_at=data["started_at"],
                    room_noise_db=data.get("room_noise_db"),
                    teacher_checklist=data.get("teacher_checklist", {}),
                    writing=payload["writing"],
                    expected_items=sum(r["prompt_id"].startswith(ITEM_TASKS) for r in data["readings"]),
                )
                for (prompt_id, item), upload in files.items():
                    Recording.objects.create(
                        session=session,
                        prompt_id=prompt_id,
                        item=item,
                        audio=upload,
                        size_bytes=upload.size,
                    )
        except IntegrityError:
            existing = child.sessions.get(client_id=client_id)
            return Response({"session_id": str(existing.public_id)}, status=status.HTTP_200_OK)
        # Score now, so the result is ready on the phone and the dashboard.
        score_quietly(session)
        return Response({"session_id": str(session.public_id)}, status=status.HTTP_202_ACCEPTED)


class ChildResultView(APIView):
    """`GET /children/{childId}/result`: 200 with the latest result, 204
    while the newest session waits for scoring, 404 if never screened."""

    permission_classes = [IsStaff]

    def get(self, request, child_id):
        child = child_for(staff_of(request), child_id)
        newest = child.sessions.exclude(status=ScreeningSession.Status.REJECTED).first()
        if newest is None:
            return Response({"detail": "Not screened yet."}, status=status.HTTP_404_NOT_FOUND)
        if newest.status == ScreeningSession.Status.RECEIVED:
            return Response(status=status.HTTP_204_NO_CONTENT)
        result = Result.objects.select_related("session__child").get(session=newest)
        return Response(ResultSerializer(result).data)


class ReferralListView(APIView):
    """School administrators: the referral list, and add or update one."""

    permission_classes = [IsSchoolAdmin]
    parser_classes = [JSONParser]

    def get(self, request):
        staff = staff_of(request)
        referrals = Referral.objects.filter(child__school_class__school=staff.school).select_related("child")
        return Response(ReferralSerializer(referrals, many=True).data)

    def post(self, request):
        staff = staff_of(request)
        serializer = ReferralSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        child = get_object_or_404(visible_children(staff), public_id=serializer.validated_data["child_id"])
        referral, created = Referral.objects.update_or_create(
            child=child,
            defaults={
                "status": serializer.validated_data["status"],
                "note": serializer.validated_data.get("note", ""),
                "updated_by": staff,
            },
        )
        return Response(
            ReferralSerializer(referral).data,
            status=status.HTTP_201_CREATED if created else status.HTTP_200_OK,
        )
