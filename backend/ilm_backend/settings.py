"""Django settings for the ILM backend: REST API for the app (api/), the
school dashboard (dashboard/) and Django admin for school set-up.

Secrets and environment-specific values come from environment variables;
nothing secret is committed (ISO/IEC 27001 secure development).
"""

import os
from pathlib import Path

import dj_database_url

BASE_DIR = Path(__file__).resolve().parent.parent

DEBUG = os.environ.get("ILM_DEBUG", "0") == "1"
SECRET_KEY = os.environ.get("ILM_SECRET_KEY", "")
if not SECRET_KEY:
    if DEBUG or os.environ.get("ILM_ALLOW_DEV_KEY") == "1":
        SECRET_KEY = "dev-only-insecure-key-do-not-use-in-production"
    else:
        raise RuntimeError("Set ILM_SECRET_KEY (or ILM_DEBUG=1 for local development).")

# Local testing (ILM_DEBUG=1) accepts any address, so the phone can reach the
# laptop over Wi-Fi (python manage.py runserver 0.0.0.0:8000). Production
# lists its real host names in ILM_ALLOWED_HOSTS.
_hosts = os.environ.get("ILM_ALLOWED_HOSTS", "")
ALLOWED_HOSTS = [h for h in _hosts.split(",") if h] or (["*"] if DEBUG else ["localhost", "127.0.0.1"])
# Render sets RENDER_EXTERNAL_HOSTNAME (e.g. ilm-dashboard.onrender.com).
RENDER_HOST = os.environ.get("RENDER_EXTERNAL_HOSTNAME", "")
if RENDER_HOST:
    ALLOWED_HOSTS.append(RENDER_HOST)
CSRF_TRUSTED_ORIGINS = [f"https://{h}" for h in ALLOWED_HOSTS if h not in ("*", "localhost", "127.0.0.1")]

INSTALLED_APPS = [
    "django.contrib.admin",
    "django.contrib.auth",
    "django.contrib.contenttypes",
    "django.contrib.sessions",
    "django.contrib.messages",
    "django.contrib.staticfiles",
    "rest_framework",
    "rest_framework.authtoken",
    "api",
    "dashboard",
]

MIDDLEWARE = [
    "django.middleware.security.SecurityMiddleware",
    # Serves the dashboard's CSS/JS in production (no separate web server).
    "whitenoise.middleware.WhiteNoiseMiddleware",
    "django.contrib.sessions.middleware.SessionMiddleware",
    "django.middleware.common.CommonMiddleware",
    "django.middleware.csrf.CsrfViewMiddleware",
    "django.contrib.auth.middleware.AuthenticationMiddleware",
    "django.contrib.messages.middleware.MessageMiddleware",
    "django.middleware.clickjacking.XFrameOptionsMiddleware",
]

ROOT_URLCONF = "ilm_backend.urls"

TEMPLATES = [
    {
        "BACKEND": "django.template.backends.django.DjangoTemplates",
        "DIRS": [],
        "APP_DIRS": True,
        "OPTIONS": {
            "context_processors": [
                "django.template.context_processors.request",
                "django.contrib.auth.context_processors.auth",
                "django.contrib.messages.context_processors.messages",
                "dashboard.context.screening_model",
            ],
        },
    },
]

WSGI_APPLICATION = "ilm_backend.wsgi.application"

# PostgreSQL in production via DATABASE_URL
# (postgres://user:password@host:5432/ilm); SQLite for local work and tests.
DATABASES = {
    "default": dj_database_url.config(
        default=f"sqlite:///{os.environ.get('ILM_DB_PATH', str(BASE_DIR / 'db.sqlite3'))}",
        conn_max_age=60,
        # Neon closes idle connections; check before reuse instead of failing.
        conn_health_checks=True,
    )
}

# Recordings: private storage, never served by Django or the web server.
MEDIA_ROOT = Path(os.environ.get("ILM_MEDIA_ROOT", str(BASE_DIR / "private_media")))
MEDIA_URL = "/private-media-not-served/"
# One session: up to 31 short WAV recordings.
DATA_UPLOAD_MAX_MEMORY_SIZE = 5 * 1024 * 1024
FILE_UPLOAD_MAX_MEMORY_SIZE = 2 * 1024 * 1024
DATA_UPLOAD_MAX_NUMBER_FILES = 40

REST_FRAMEWORK = {
    "DEFAULT_AUTHENTICATION_CLASSES": [
        "rest_framework.authentication.TokenAuthentication",
    ],
    "DEFAULT_PERMISSION_CLASSES": ["rest_framework.permissions.IsAuthenticated"],
    "DEFAULT_PARSER_CLASSES": ["rest_framework.parsers.JSONParser"],
    "DEFAULT_RENDERER_CLASSES": ["rest_framework.renderers.JSONRenderer"],
    "DEFAULT_THROTTLE_RATES": {"login": "10/minute"},
}

AUTH_PASSWORD_VALIDATORS = [
    {"NAME": "django.contrib.auth.password_validation.UserAttributeSimilarityValidator"},
    {"NAME": "django.contrib.auth.password_validation.MinimumLengthValidator"},
    {"NAME": "django.contrib.auth.password_validation.CommonPasswordValidator"},
    {"NAME": "django.contrib.auth.password_validation.NumericPasswordValidator"},
]

LANGUAGE_CODE = "en-gb"
TIME_ZONE = "Asia/Karachi"
USE_I18N = True
USE_TZ = True

STATIC_URL = "static/"
STATIC_ROOT = BASE_DIR / "staticfiles"
# Compressed, cache-busted static files after `collectstatic` (Render build).
if os.environ.get("ILM_COMPRESS_STATIC") == "1":
    STORAGES = {
        "default": {"BACKEND": "django.core.files.storage.FileSystemStorage"},
        "staticfiles": {"BACKEND": "whitenoise.storage.CompressedManifestStaticFilesStorage"},
    }

# Screening model (ml/train.py writes it); scored right after each upload.
ILM_MODEL_PATH = os.environ.get("ILM_MODEL_PATH", str(BASE_DIR / "ilm_ml" / "model.json"))
ILM_AUTO_SCORE = os.environ.get("ILM_AUTO_SCORE", "1") == "1"

DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"

LOGIN_URL = "login"
LOGIN_REDIRECT_URL = "dashboard:overview"
LOGOUT_REDIRECT_URL = "login"

# Security headers and cookies.
SECURE_CONTENT_TYPE_NOSNIFF = True
SECURE_REFERRER_POLICY = "same-origin"
X_FRAME_OPTIONS = "DENY"
SESSION_COOKIE_HTTPONLY = True
SESSION_COOKIE_AGE = 60 * 60 * 8  # one school day
SESSION_COOKIE_SECURE = not DEBUG and os.environ.get("ILM_HTTPS", "1") == "1"
CSRF_COOKIE_SECURE = SESSION_COOKIE_SECURE
SECURE_SSL_REDIRECT = SESSION_COOKIE_SECURE
SECURE_HSTS_SECONDS = 60 * 60 * 24 * 30 if SESSION_COOKIE_SECURE else 0
# Behind Render's (or any) HTTPS proxy.
SECURE_PROXY_SSL_HEADER = ("HTTP_X_FORWARDED_PROTO", "https")

# Children's data: never log personal details.
LOGGING = {
    "version": 1,
    "disable_existing_loggers": False,
    "handlers": {"console": {"class": "logging.StreamHandler"}},
    "root": {"handlers": ["console"], "level": "WARNING"},
}
