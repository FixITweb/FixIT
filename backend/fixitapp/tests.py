import os
import runpy
from pathlib import Path
from unittest import mock

from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.test import SimpleTestCase
from rest_framework.test import APITestCase

from .models import Booking, JobRequest, Notification, Rating, Service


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
    def setUp(self):
        cache.clear()  # throttle counters live in the cache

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
        self.assertEqual(self.register("Plumb-Sink-42!").status_code, 201)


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


class ApiTestBase(APITestCase):
    """A worker with one service and two customers, all logged out."""

    def setUp(self):
        cache.clear()
        User = get_user_model()
        self.customer = User.objects.create_user(
            username="customer", password="test-password", role="customer", phone_number="0911"
        )
        self.other = User.objects.create_user(
            username="other", password="test-password", role="customer"
        )
        self.worker = User.objects.create_user(
            username="worker", password="test-password", role="worker", phone_number="0922"
        )
        self.service = Service.objects.create(
            worker=self.worker, title="Sink repair", description="Leaks",
            category="Plumbing", price=15, latitude=9.0, longitude=38.7,
        )

    def as_user(self, user):
        self.client.force_authenticate(user)
        return self.client


class InputValidationTests(ApiTestBase):
    def test_bad_list_filters_give_400_not_500(self):
        client = self.as_user(self.customer)
        for query in ("min_price=abc", "max_price=x", "rating=abc", "rating=9",
                      "lat=abc&lng=1", "lat=95&lng=1", "radius=abc", "radius=-1"):
            self.assertEqual(client.get("/api/services/?" + query).status_code, 400, query)

    def test_valid_list_filters_still_work(self):
        client = self.as_user(self.customer)
        response = client.get("/api/services/?min_price=10&max_price=20&rating=0&lat=9&lng=38.7&radius=5&sort=distance")
        self.assertEqual(response.status_code, 200)
        self.assertEqual([s["id"] for s in response.data], [self.service.id])

    def test_service_price_and_location_are_range_checked(self):
        client = self.as_user(self.worker)
        base = {"title": "T", "description": "D", "category": "C", "price": 5, "latitude": 9, "longitude": 38}
        for bad in ({"price": -1}, {"latitude": 91}, {"longitude": -181}, {"category": "  "}):
            self.assertEqual(client.post("/api/services/", {**base, **bad}, format="json").status_code, 400, bad)
        response = client.put(f"/api/services/{self.service.id}/", {"price": -3}, format="json")
        self.assertEqual(response.status_code, 400)

    def test_job_request_budget_cannot_be_negative(self):
        response = self.as_user(self.customer).post(
            "/api/requests/", {"title": "t", "description": "d", "category": "c", "budget": -1}, format="json"
        )
        self.assertEqual(response.status_code, 400)

    def test_workers_cannot_post_job_requests(self):
        response = self.as_user(self.worker).post(
            "/api/requests/", {"title": "t", "description": "d", "category": "c", "budget": 1}, format="json"
        )
        self.assertEqual(response.status_code, 403)

    def test_customer_can_delete_only_own_request(self):
        req = JobRequest.objects.create(customer=self.customer, title="t", description="d", category="c", budget=1)
        self.assertEqual(self.as_user(self.other).delete(f"/api/requests/{req.id}/").status_code, 404)
        self.assertEqual(self.as_user(self.customer).delete(f"/api/requests/{req.id}/").status_code, 200)

    def test_profile_update_validates_and_saves_contact_details(self):
        client = self.as_user(self.customer)
        self.assertEqual(client.put("/api/auth/profile/", {"latitude": "abc"}, format="json").status_code, 400)
        self.assertEqual(client.put("/api/auth/profile/", {"latitude": 999}, format="json").status_code, 400)
        response = client.put("/api/auth/profile/", {"first_name": "Hana", "phone_number": "0933", "role": "worker"}, format="json")
        self.assertEqual(response.status_code, 200)
        self.customer.refresh_from_db()
        self.assertEqual((self.customer.first_name, self.customer.phone_number), ("Hana", "0933"))
        self.assertEqual(self.customer.role, "customer")  # role can't be changed here

    def test_rating_nan_is_rejected(self):
        response = self.as_user(self.customer).post(
            "/api/ratings/", {"worker_id": self.worker.id, "rating": "nan"}, format="json"
        )
        self.assertEqual(response.status_code, 400)


class BookingCreationTests(ApiTestBase):
    def test_bad_service_id_gives_400(self):
        response = self.as_user(self.customer).post("/api/bookings/", {"service_id": "abc"}, format="json")
        self.assertEqual(response.status_code, 400)

    def test_no_duplicate_active_booking(self):
        client = self.as_user(self.customer)
        self.assertEqual(client.post("/api/bookings/", {"service_id": self.service.id}, format="json").status_code, 201)
        self.assertEqual(client.post("/api/bookings/", {"service_id": self.service.id}, format="json").status_code, 400)
        Booking.objects.update(status="completed")
        self.assertEqual(client.post("/api/bookings/", {"service_id": self.service.id}, format="json").status_code, 201)

    def test_note_and_schedule_are_saved_and_returned(self):
        response = self.as_user(self.customer).post(
            "/api/bookings/",
            {"service_id": self.service.id, "note": "Kitchen tap", "scheduled_for": "2027-01-05T09:00:00Z"},
            format="json",
        )
        self.assertEqual(response.status_code, 201)
        self.assertEqual(response.data["note"], "Kitchen tap")
        self.assertTrue(response.data["scheduled_for"].startswith("2027-01-05T09:00"))

    def test_worker_does_not_see_customer_email(self):
        self.customer.email = "private@example.com"
        self.customer.save()
        Booking.objects.create(service=self.service, customer=self.customer)
        data = self.as_user(self.worker).get("/api/bookings/").data
        self.assertNotIn("email", data[0]["customer"])
        self.assertEqual(data[0]["customerPhone"], "0911")


class NewEndpointTests(ApiTestBase):
    def test_health_is_public(self):
        response = self.client.get("/api/health/")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data["status"], "ok")

    def test_get_single_service(self):
        client = self.as_user(self.customer)
        response = client.get(f"/api/services/{self.service.id}/")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data["id"], self.service.id)
        self.assertIn("distance", response.data)
        self.assertEqual(client.get("/api/services/999/").status_code, 404)

    def test_worker_profile(self):
        Rating.objects.create(worker=self.worker, customer=self.customer, rating=4, review="ok")
        response = self.as_user(self.customer).get(f"/api/workers/{self.worker.id}/")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data["total_ratings"], 1)
        self.assertEqual(len(response.data["services"]), 1)
        self.assertEqual(self.as_user(self.customer).get(f"/api/workers/{self.customer.id}/").status_code, 404)

    def test_mark_all_notifications_read_only_touches_own(self):
        Notification.objects.create(user=self.worker, service=self.service, message="a")
        Notification.objects.create(user=self.worker, service=self.service, message="b")
        theirs = Notification.objects.create(user=self.customer, service=self.service, message="c")
        response = self.as_user(self.worker).put("/api/notifications/read-all/")
        self.assertEqual(response.data["updated"], 2)
        theirs.refresh_from_db()
        self.assertFalse(theirs.is_read)

    def test_login_returns_profile(self):
        response = self.client.post("/api/auth/login/", {"username": "worker", "password": "test-password"}, format="json")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data["user"]["username"], "worker")
        self.assertEqual(response.data["role"], "worker")

    def test_login_is_throttled(self):
        statuses = [
            self.client.post("/api/auth/login/", {"username": "worker", "password": "wrong"}, format="json").status_code
            for _ in range(12)
        ]
        self.assertIn(429, statuses)

    def test_dashboard_counts_by_status(self):
        Booking.objects.create(service=self.service, customer=self.customer, status="pending")
        Booking.objects.create(service=self.service, customer=self.other, status="completed")
        data = self.as_user(self.worker).get("/api/worker/dashboard/").data
        self.assertEqual((data["pending_bookings"], data["completed_bookings"], data["active_bookings"]), (1, 1, 1))
        self.assertEqual(data["total_earnings"], 15)


class AIGuideInputTests(ApiTestBase):
    def test_overlong_prompt_is_rejected_before_calling_upstream(self):
        response = self.as_user(self.customer).post("/api/ai-guide/", {"user_prompt": "x" * 1001}, format="json")
        self.assertEqual(response.status_code, 400)

    @mock.patch.dict(os.environ, {"OPENROUTER_API_KEY": "test-key"})
    @mock.patch("fixitapp.views.http_requests.post")
    def test_malformed_steps_are_dropped(self, post):
        post.return_value.json.return_value = {"choices": [{"message": {"content":
            '[{"title": "Turn off water", "description": "Close the valve."}, {"oops": 1}, "junk"]'}}]}
        response = self.as_user(self.customer).post("/api/ai-guide/", {"user_prompt": "leak"}, format="json")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.data["guide"], [{"title": "Turn off water", "description": "Close the valve."}])
