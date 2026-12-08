from django.contrib.auth import get_user_model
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
