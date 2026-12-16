import os
import runpy
from pathlib import Path
from unittest import mock

from django.contrib.auth import get_user_model
from django.test import SimpleTestCase
from rest_framework.test import APITestCase

from .models import Booking, JobRequest, Service


class BookingRequestStatusTests(APITestCase):
    def setUp(self):
        user_model = get_user_model()
        self.customer = user_model.objects.create_user(
            username="customer",
            password="test-password",
            role="customer",
        )
        self.worker = user_model.objects.create_user(
            username="worker",
            password="test-password",
            role="worker",
        )
        self.service = Service.objects.create(
            worker=self.worker,
            title="Plumbing repair",
            description="Home plumbing service",
            category="Plumbing",
            price=50,
            latitude=9.0,
            longitude=38.0,
        )
        self.client.force_authenticate(user=self.customer)

    def create_request(self, customer, title, category):
        return JobRequest.objects.create(
            customer=customer,
            title=title,
            description="Please help",
            category=category,
            budget=100,
        )

    def test_booking_matches_the_best_relevant_customer_request(self):
        matching_request = self.create_request(
            self.customer, "Repair a leaking sink", "Plumbing"
        )
        other_request = self.create_request(
            self.customer, "Install a new light", "Electrical"
        )
        another_customer_request = self.create_request(
            get_user_model().objects.create_user(
                username="another-customer",
                password="test-password",
                role="customer",
            ),
            "Repair a leaking sink",
            "Plumbing",
        )

        response = self.client.post(
            "/api/bookings/",
            {"service_id": self.service.id},
            format="json",
        )

        self.assertEqual(response.status_code, 201)
        matching_request.refresh_from_db()
        other_request.refresh_from_db()
        another_customer_request.refresh_from_db()
        self.assertEqual(matching_request.status, "matched")
        self.assertEqual(other_request.status, "waiting")
        self.assertEqual(another_customer_request.status, "waiting")

    def test_unrelated_booking_does_not_change_request_status(self):
        job_request = self.create_request(
            self.customer, "Repair a leaking sink", "Plumbing"
        )
        unrelated_service = Service.objects.create(
            worker=self.worker,
            title="Yoga instruction",
            description="Fitness service",
            category="Fitness",
            price=50,
            latitude=9.0,
            longitude=38.0,
        )

        response = self.client.post(
            "/api/bookings/",
            {"service_id": unrelated_service.id},
            format="json",
        )

        self.assertEqual(response.status_code, 201)
        job_request.refresh_from_db()
        self.assertEqual(job_request.status, "waiting")

    def test_loading_requests_matches_a_previously_created_booking(self):
        job_request = self.create_request(
            self.customer, "Repair a leaking sink", "Plumbing"
        )
        Booking.objects.create(service=self.service, customer=self.customer)

        response = self.client.get("/api/requests/")

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data[0]["status"], "matched")
        job_request.refresh_from_db()
        self.assertEqual(job_request.status, "matched")


class RatingTests(APITestCase):
    def setUp(self):
        user_model = get_user_model()
        self.customer = user_model.objects.create_user(
            username="customer", password="test-password", role="customer"
        )
        self.worker = user_model.objects.create_user(
            username="worker", password="test-password", role="worker"
        )
        self.service = Service.objects.create(
            worker=self.worker,
            title="Plumbing repair",
            description="Home plumbing service",
            category="Plumbing",
            price=50,
            latitude=9.0,
            longitude=38.0,
        )

    def rate(self, value):
        return self.client.post(
            "/api/ratings/",
            {"worker_id": self.worker.id, "rating": value, "review": ""},
            format="json",
        )

    def test_one_completed_booking_allows_only_one_rating(self):
        Booking.objects.create(
            service=self.service, customer=self.customer, status="completed"
        )
        self.client.force_authenticate(user=self.customer)

        self.assertEqual(self.rate(5).status_code, 201)
        self.assertEqual(self.rate(1).status_code, 400)

        self.service.refresh_from_db()
        self.assertEqual(self.service.rating, 5)

    def test_worker_cannot_set_own_service_rating(self):
        self.client.force_authenticate(user=self.worker)

        response = self.client.put(
            f"/api/services/{self.service.id}/", {"rating": 5}, format="json"
        )

        self.assertEqual(response.status_code, 200)
        self.service.refresh_from_db()
        self.assertEqual(self.service.rating, 0)


class TokenRefreshTests(APITestCase):
    def test_refresh_token_gives_working_access_and_new_refresh(self):
        get_user_model().objects.create_user(
            username="worker", password="test-password", role="worker"
        )
        login = self.client.post(
            "/api/auth/login/",
            {"username": "worker", "password": "test-password"},
            format="json",
        )

        refreshed = self.client.post(
            "/api/auth/refresh/", {"refresh": login.data["refresh"]}, format="json"
        )
        self.assertEqual(refreshed.status_code, 200)
        # Rotation: the app stores this new refresh token so the 60 days restart.
        self.assertNotEqual(refreshed.data["refresh"], login.data["refresh"])

        self.client.credentials(HTTP_AUTHORIZATION=f"Bearer {refreshed.data['access']}")
        self.assertEqual(self.client.get("/api/auth/profile/").status_code, 200)

    def test_invalid_refresh_token_is_rejected(self):
        response = self.client.post(
            "/api/auth/refresh/", {"refresh": "not-a-token"}, format="json"
        )
        self.assertEqual(response.status_code, 401)


class BookingTransitionTests(APITestCase):
    def setUp(self):
        user_model = get_user_model()
        self.customer = user_model.objects.create_user(
            username="customer", password="test-password", role="customer"
        )
        self.worker = user_model.objects.create_user(
            username="worker", password="test-password", role="worker"
        )
        self.service = Service.objects.create(
            worker=self.worker,
            title="Plumbing repair",
            description="Home plumbing service",
            category="Plumbing",
            price=50,
            latitude=9.0,
            longitude=38.0,
        )

    def booking(self, status):
        return Booking.objects.create(
            service=self.service, customer=self.customer, status=status
        )

    def set_status(self, booking, new_status):
        self.client.force_authenticate(user=self.worker)
        return self.client.put(
            f"/api/bookings/{booking.id}/", {"status": new_status}, format="json"
        )

    def test_normal_flow_pending_accepted_completed(self):
        booking = self.booking("pending")
        self.assertEqual(self.set_status(booking, "accepted").status_code, 200)
        self.assertEqual(self.set_status(booking, "completed").status_code, 200)
        booking.refresh_from_db()
        self.assertEqual(booking.status, "completed")

    def test_pending_cannot_jump_to_completed(self):
        booking = self.booking("pending")
        self.assertEqual(self.set_status(booking, "completed").status_code, 400)
        booking.refresh_from_db()
        self.assertEqual(booking.status, "pending")

    def test_finished_bookings_cannot_change(self):
        for status in ("completed", "rejected"):
            booking = self.booking(status)
            for new_status in ("accepted", "completed", "rejected"):
                self.assertEqual(
                    self.set_status(booking, new_status).status_code, 400
                )

    def cancel(self, booking):
        self.client.force_authenticate(user=self.customer)
        return self.client.delete(f"/api/booking/delete/{booking.id}/")

    def test_customer_can_cancel_pending_booking(self):
        booking = self.booking("pending")
        self.assertEqual(self.cancel(booking).status_code, 200)
        self.assertFalse(Booking.objects.filter(id=booking.id).exists())

    def test_customer_cannot_delete_accepted_or_completed_booking(self):
        for status in ("accepted", "completed"):
            booking = self.booking(status)
            self.assertEqual(self.cancel(booking).status_code, 400)
            self.assertTrue(Booking.objects.filter(id=booking.id).exists())


class RatingInputTests(APITestCase):
    def setUp(self):
        self.customer = get_user_model().objects.create_user(
            username="customer", password="test-password", role="customer"
        )
        self.client.force_authenticate(user=self.customer)

    def test_non_numeric_values_are_rejected_not_crashed(self):
        for payload in (
            {"worker_id": 1, "rating": "abc"},
            {"worker_id": "abc", "rating": 4},
        ):
            response = self.client.post("/api/ratings/", payload, format="json")
            self.assertEqual(response.status_code, 400)


class RegisterPasswordTests(APITestCase):
    def register(self, password):
        return self.client.post(
            "/api/auth/register/",
            {"username": "newuser", "password": password, "role": "customer"},
            format="json",
        )

    def test_weak_passwords_are_rejected(self):
        for password in ("1", "12345678", "password", "newuser123"):
            response = self.register(password)
            self.assertEqual(response.status_code, 400, password)
            self.assertIn("password", response.data)
        self.assertFalse(get_user_model().objects.filter(username="newuser").exists())

    def test_strong_password_is_accepted(self):
        self.assertEqual(self.register("Plumb-Sink-42!").status_code, 200)


class AIGuideTests(APITestCase):
    def setUp(self):
        self.user = get_user_model().objects.create_user(
            username="customer", password="test-password", role="customer"
        )

    def ask(self):
        return self.client.post(
            "/api/ai-guide/", {"user_prompt": "door squeaks"}, format="json"
        )

    def test_requires_login(self):
        self.assertEqual(self.ask().status_code, 401)

    @mock.patch.dict(os.environ, {"OPENROUTER_API_KEY": ""})
    def test_missing_key_gives_clear_unavailable_error(self):
        self.client.force_authenticate(user=self.user)
        response = self.ask()
        self.assertEqual(response.status_code, 503)
        self.assertEqual(response.data["status"], "error")

    @mock.patch.dict(os.environ, {"OPENROUTER_API_KEY": "test-key"})
    @mock.patch("fixitapp.views.http_requests.post")
    def test_upstream_errors_are_not_leaked(self, post):
        post.side_effect = RuntimeError("401 for url https://openrouter.ai/secret-detail")
        self.client.force_authenticate(user=self.user)
        with self.assertLogs("fixitapp.views", level="ERROR"):
            response = self.ask()
        self.assertEqual(response.status_code, 502)
        self.assertNotIn("openrouter", response.data["message"].lower())

    @mock.patch.dict(os.environ, {"OPENROUTER_API_KEY": "test-key"})
    @mock.patch("fixitapp.views.http_requests.post")
    def test_returns_parsed_steps(self, post):
        post.return_value.json.return_value = {"choices": [{"message": {
            "content": '```json\n[{"title": "Oil hinge", "description": "Apply oil."}]\n```'
        }}]}
        self.client.force_authenticate(user=self.user)
        response = self.ask()
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data["guide"][0]["title"], "Oil hinge")


SETTINGS_FILE = Path(__file__).resolve().parent.parent / "config" / "settings.py"


class SettingsFromEnvironmentTests(SimpleTestCase):
    """Loads settings.py fresh under a given environment; the running settings are untouched."""

    def load(self, **env):
        base = {"SECRET_KEY": "x" * 40}
        names = ("ALLOWED_HOSTS", "DEBUG", "DATABASE_URL", "DB_NAME", "DB_SSLMODE")
        cleared = {name: "" for name in names}
        with mock.patch.dict(os.environ, {**cleared, **base, **env}), \
                mock.patch("dotenv.load_dotenv"):
            for name in names:
                if os.environ[name] == "":
                    del os.environ[name]
            return runpy.run_path(str(SETTINGS_FILE))

    def test_default_hosts_cover_local_runs_and_android_emulator(self):
        hosts = self.load(DEBUG="True")["ALLOWED_HOSTS"]
        for host in ("fixit-vj74.onrender.com", "localhost", "127.0.0.1", "10.0.2.2"):
            self.assertIn(host, hosts)

    def test_hosts_come_from_environment(self):
        hosts = self.load(DEBUG="True", ALLOWED_HOSTS=" a.com , b.com ,")["ALLOWED_HOSTS"]
        self.assertEqual(hosts, ["a.com", "b.com"])

    def test_postgres_sslmode_defaults_to_require_and_can_be_changed(self):
        db = self.load(DB_NAME="fixit")["DATABASES"]["default"]
        self.assertEqual(db["OPTIONS"]["sslmode"], "require")
        db = self.load(DB_NAME="fixit", DB_SSLMODE="disable")["DATABASES"]["default"]
        self.assertEqual(db["OPTIONS"]["sslmode"], "disable")

    def test_debug_without_database_uses_sqlite(self):
        db = self.load(DEBUG="True")["DATABASES"]["default"]
        self.assertEqual(db["ENGINE"], "django.db.backends.sqlite3")

    def test_production_without_database_refuses_to_start(self):
        from django.core.exceptions import ImproperlyConfigured
        with self.assertRaises(ImproperlyConfigured):
            self.load(DEBUG="False")

    def test_static_files_use_whitenoise_storage(self):
        storages = self.load(DEBUG="True")["STORAGES"]
        self.assertEqual(
            storages["staticfiles"]["BACKEND"],
            "whitenoise.storage.CompressedManifestStaticFilesStorage",
        )
