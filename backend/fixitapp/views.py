import os
import json
import math
import logging
from datetime import timedelta

import requests as http_requests
from django.contrib.auth import authenticate
from django.db import connection
from django.db.models import Avg, Sum, Count
from django.shortcuts import get_object_or_404
from django.utils.timezone import now
from rest_framework import status
from rest_framework.decorators import api_view, permission_classes, throttle_classes
from rest_framework.exceptions import ValidationError
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.throttling import SimpleRateThrottle
from rest_framework_simplejwt.tokens import RefreshToken

from .models import JobRequest, Notification, Booking, Rating, Service, User
from .serializers import (
    BookingCreateSerializer,
    JobRequestSerializer,
    RegisterSerializer,
    UserProfileSerializer,
    ServiceSerializer,
    BookingSerializer
)
from .utils import (
    match_services,
    calculate_distance,
    is_match,
    match_services_title,
    match_job_request_for_booking,
)
from .permissions import IsWorker

logger = logging.getLogger(__name__)

# Which status a worker may move a booking to, from each status.
BOOKING_TRANSITIONS = {
    'pending': {'accepted', 'rejected'},
    'accepted': {'completed', 'rejected'},
}
# Customers may remove a booking only before the worker has taken it on.
CANCELLABLE_BOOKING_STATUSES = {'pending', 'rejected'}
ACTIVE_BOOKING_STATUSES = ('pending', 'accepted')

# Used for distances when neither the request nor the user has a location.
DEFAULT_LOCATION = (9.0, 38.7)  # Addis Ababa

AI_PROMPT_MAX_LENGTH = 1000


class _IPThrottle(SimpleRateThrottle):
    """Limits a sign-in style endpoint per client IP. Rates: settings.REST_FRAMEWORK."""

    def get_cache_key(self, request, view):
        return self.cache_format % {'scope': self.scope, 'ident': self.get_ident(request)}


class LoginThrottle(_IPThrottle):
    scope = 'login'


class RegisterThrottle(_IPThrottle):
    scope = 'register'


class AIGuideThrottle(SimpleRateThrottle):
    """The AI guide costs money per call, so limit it per user."""
    scope = 'ai_guide'

    def get_cache_key(self, request, view):
        return self.cache_format % {'scope': self.scope, 'ident': request.user.pk}


def _float_param(request, name, min_value=None, max_value=None):
    """A float query parameter, or None when absent. Bad values give a 400."""
    raw = request.GET.get(name)
    if raw in (None, ''):
        return None
    try:
        value = float(raw)
    except (TypeError, ValueError):
        raise ValidationError({name: "Must be a number."})
    if not math.isfinite(value):
        raise ValidationError({name: "Must be a number."})
    if min_value is not None and value < min_value:
        raise ValidationError({name: f"Must be at least {min_value}."})
    if max_value is not None and value > max_value:
        raise ValidationError({name: f"Must be at most {max_value}."})
    return value


def _service_dict(s, distance):
    return {
        "id": s.id,
        "title": s.title,
        "description": s.description,
        "category": s.category,
        "price": s.price,
        "rating": s.rating,
        "created_at": s.created_at,
        "distance": distance,
        "latitude": s.latitude,
        "longitude": s.longitude,
        "worker": {
            "id": s.worker.id,
            "username": s.worker.username,
            "first_name": s.worker.first_name,
            "last_name": s.worker.last_name,
        }
    }


def _origin(request):
    lat = _float_param(request, 'lat', -90, 90)
    lng = _float_param(request, 'lng', -180, 180)
    if lat is None or lng is None:
        lat = getattr(request.user, "latitude", None)
        lng = getattr(request.user, "longitude", None)
    if lat is None or lng is None:
        return DEFAULT_LOCATION
    return float(lat), float(lng)


# HEALTH
@api_view(['GET'])
@permission_classes([AllowAny])
def health(request):
    """For uptime checks and the hosting platform: is the API and database up?"""
    try:
        with connection.cursor() as cursor:
            cursor.execute("SELECT 1")
    except Exception:
        logger.exception("Health check: database unavailable")
        return Response({"status": "error", "database": "unavailable"}, status=503)
    return Response({"status": "ok", "database": "ok", "time": now()})


@api_view(['POST'])
@permission_classes([AllowAny])
@throttle_classes([RegisterThrottle])
def register(request):
    serializer = RegisterSerializer(data=request.data)
    if serializer.is_valid():
        serializer.save()
        return Response({"message": "User created successfully"}, status=201)
    return Response(serializer.errors, status=400)


@api_view(['POST'])
@permission_classes([AllowAny])
@throttle_classes([LoginThrottle])
def login(request):
    user = authenticate(
        username=request.data.get('username'),
        password=request.data.get('password')
    )

    if user:
        refresh = RefreshToken.for_user(user)
        return Response({
            "access": str(refresh.access_token),
            "refresh": str(refresh),
            "role": user.role,
            "user": UserProfileSerializer(user).data,
        })

    return Response({"error": "Incorrect username or password."}, status=400)


@api_view(['GET', 'PUT', 'PATCH'])
@permission_classes([IsAuthenticated])
def profile(request):
    if request.method in ('PUT', 'PATCH'):
        serializer = UserProfileSerializer(request.user, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()

    return Response(UserProfileSerializer(request.user).data)


@api_view(['GET'])
@permission_classes([IsAuthenticated, IsWorker])
def my_services(request):
    services = Service.objects.filter(worker=request.user).select_related('worker').order_by('-created_at')
    serializer = ServiceSerializer(services, many=True)
    return Response(serializer.data)


@api_view(['GET', 'POST', 'PUT', 'PATCH', 'DELETE'])
@permission_classes([IsAuthenticated])
def services(request, service_id=None):

    if request.method in ('PUT', 'PATCH', 'DELETE') and not service_id:
        return Response({"error": "A service id is required."}, status=405)

    if request.method == 'DELETE':
        service = get_object_or_404(Service, id=service_id)

        if service.worker != request.user:
            return Response({"error": "You can only change your own services."}, status=403)

        active_bookings = Booking.objects.filter(
            service=service,
            status__in=ACTIVE_BOOKING_STATUSES
        ).count()

        if active_bookings > 0:
            return Response({
                "error": f"Cannot delete service with {active_bookings} active booking(s)"
            }, status=400)

        service_title = service.title
        service.delete()

        return Response({
            "message": f"Service '{service_title}' deleted successfully"
        })

    if request.method in ('PUT', 'PATCH'):
        service = get_object_or_404(Service, id=service_id)

        if service.worker != request.user:
            return Response({"error": "You can only change your own services."}, status=403)

        serializer = ServiceSerializer(service, data=request.data, partial=True)
        if serializer.is_valid():
            serializer.save()
            return Response(serializer.data)
        return Response(serializer.errors, status=400)

    if request.method == 'POST':
        if service_id:
            return Response({"error": "Method not allowed."}, status=405)
        if request.user.role != 'worker':
            return Response({"error": "Only workers can add services."}, status=403)

        serializer = ServiceSerializer(data=request.data)
        if serializer.is_valid():
            service = serializer.save(worker=request.user)

            match_services(service)

            return Response(ServiceSerializer(service).data, status=201)
        return Response(serializer.errors, status=400)

    # GET one service
    if service_id:
        service = get_object_or_404(Service.objects.select_related('worker'), id=service_id)
        lat, lng = _origin(request)
        return Response(_service_dict(service, calculate_distance(lat, lng, service.latitude, service.longitude)))

    # GET list
    services = Service.objects.select_related('worker')
    search = request.GET.get('search')
    category = request.GET.get('category')
    min_price = _float_param(request, 'min_price', 0)
    max_price = _float_param(request, 'max_price', 0)
    rating = _float_param(request, 'rating', 0, 5)
    radius = _float_param(request, 'radius', 0)
    date = request.GET.get('date')
    sort = request.GET.get('sort')
    lat, lng = _origin(request)

    if search:
        services = services.filter(title__icontains=search)

    if category:
        services = services.filter(category=category)

    if min_price is not None:
        services = services.filter(price__gte=min_price)

    if max_price is not None:
        services = services.filter(price__lte=max_price)

    if rating is not None:
        services = services.filter(rating__gte=rating)

    if date == "today":
        services = services.filter(created_at__date=now().date())

    elif date == "this_week":
        services = services.filter(created_at__gte=now() - timedelta(days=7))

    result = []

    for s in services:
        distance = calculate_distance(lat, lng, s.latitude, s.longitude)

        if radius is not None and distance > radius:
            continue

        result.append(_service_dict(s, distance))

    if sort == "distance":
        result.sort(key=lambda x: x["distance"])

    elif sort == "rating":
        result.sort(key=lambda x: x["rating"], reverse=True)

    elif sort == "newest":
        result.sort(key=lambda x: x["created_at"], reverse=True)

    elif sort == "price_low":
        result.sort(key=lambda x: x["price"])

    elif sort == "price_high":
        result.sort(key=lambda x: x["price"], reverse=True)

    elif sort == "name":
        result.sort(key=lambda x: x["title"].lower())

    return Response(result)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def worker_profile(request, worker_id):
    """A worker's public page: who they are, their rating and their services."""
    worker = get_object_or_404(User, id=worker_id, role='worker')
    ratings = Rating.objects.filter(worker=worker).aggregate(avg=Avg('rating'), count=Count('id'))
    services_qs = Service.objects.filter(worker=worker).select_related('worker').order_by('-created_at')
    lat, lng = _origin(request)
    return Response({
        "id": worker.id,
        "username": worker.username,
        "first_name": worker.first_name,
        "last_name": worker.last_name,
        "member_since": worker.created_at,
        "rating": ratings["avg"] or 0,
        "total_ratings": ratings["count"],
        "completed_jobs": Booking.objects.filter(service__worker=worker, status='completed').count(),
        "services": [
            _service_dict(s, calculate_distance(lat, lng, s.latitude, s.longitude))
            for s in services_qs
        ],
    })


@api_view(['GET'])
@permission_classes([AllowAny])
def smart_search(request):
    query = request.GET.get('q', '').strip().lower()

    if not query:
        return Response({
            "results": [],
            "suggestions": []
        })

    services = Service.objects.select_related('worker')

    results = []
    suggestions = set()

    for s in services:
        if is_match(query, s.title):
            results.append(ServiceSerializer(s).data)
            suggestions.add(s.category)

    return Response({
        "results": results,
        "suggestions": sorted(suggestions)
    })


# JOB REQUESTS
@api_view(['GET', 'POST'])
@permission_classes([IsAuthenticated])
def job_requests(request):

    if request.method == 'GET':
        booked_services = Service.objects.filter(
            bookings__customer=request.user
        ).distinct()
        for service in booked_services:
            match_job_request_for_booking(request.user, service)

        data = JobRequest.objects.filter(customer=request.user).order_by('-created_at')
        return Response(JobRequestSerializer(data, many=True).data)

    if request.user.role != 'customer':
        return Response({"error": "Only customers can post requests."}, status=403)

    serializer = JobRequestSerializer(data=request.data)
    if serializer.is_valid():
        job_request = serializer.save(customer=request.user)

        match_services_title(job_request)
        job_request.refresh_from_db()

        return Response(JobRequestSerializer(job_request).data, status=201)

    return Response(serializer.errors, status=400)


@api_view(['DELETE'])
@permission_classes([IsAuthenticated])
def delete_job_request(request, id):
    job_request = get_object_or_404(JobRequest, id=id, customer=request.user)
    job_request.delete()
    return Response({"message": "Request deleted"})


# NOTIFICATIONS
@api_view(['GET'])
@permission_classes([IsAuthenticated])
def notifications_list(request):

    data = (
        Notification.objects.filter(user=request.user)
        .select_related('user', 'service')
        .order_by('-created_at')
    )

    return Response([
        {
            "id": n.id,
            "user": n.user.username,
            "message": n.message,
            "service_id": n.service_id,
            "service_title": n.service.title if n.service else None,
            "is_read": n.is_read,
            "created_at": n.created_at,
        }
        for n in data
    ])


@api_view(['PUT'])
@permission_classes([IsAuthenticated])
def mark_as_read(request, id):
    notification = get_object_or_404(Notification, id=id, user=request.user)
    notification.is_read = True
    notification.save(update_fields=['is_read'])
    return Response({"message": "Marked as read"})


@api_view(['PUT', 'POST'])
@permission_classes([IsAuthenticated])
def mark_all_as_read(request):
    updated = Notification.objects.filter(user=request.user, is_read=False).update(is_read=True)
    return Response({"message": "All marked as read", "updated": updated})


# BOOKINGS
def _bookings_for(user):
    qs = Booking.objects.select_related('service', 'service__worker', 'customer').order_by('-created_at')
    if user.role == 'customer':
        return qs.filter(customer=user)
    return qs.filter(service__worker=user)


@api_view(['GET', 'POST'])
@permission_classes([IsAuthenticated])
def bookings(request):

    if request.method == 'GET':
        serializer = BookingSerializer(
            _bookings_for(request.user),
            many=True,
            context={"request": request}
        )
        return Response(serializer.data)

    # POST
    if request.user.role != 'customer':
        return Response({"error": "Only customers can book"}, status=403)

    data = request.data.copy() if hasattr(request.data, 'copy') else dict(request.data)
    if not data.get('service_id') and data.get('service'):
        data['service_id'] = data.get('service')
    if not data.get('service_id'):
        return Response({"error": "service_id is required"}, status=400)

    payload = BookingCreateSerializer(data=data)
    if not payload.is_valid():
        if 'service_id' in payload.errors:
            return Response({"error": "service_id must be a valid service id."}, status=400)
        return Response(payload.errors, status=400)

    service = get_object_or_404(Service, id=payload.validated_data['service_id'])

    if Booking.objects.filter(
        service=service, customer=request.user, status__in=ACTIVE_BOOKING_STATUSES
    ).exists():
        return Response({
            "error": "You already have an active booking for this service."
        }, status=400)

    booking = Booking.objects.create(
        service=service,
        customer=request.user,
        note=payload.validated_data.get('note') or '',
        scheduled_for=payload.validated_data.get('scheduled_for'),
    )
    match_job_request_for_booking(request.user, service)

    Notification.objects.create(
        user=service.worker,
        service=service,
        message="New booking request"
    )

    serializer = BookingSerializer(
        booking,
        context={"request": request}
    )

    return Response(serializer.data, status=201)


# UPDATE BOOKING
@api_view(['PUT', 'PATCH'])
@permission_classes([IsAuthenticated])
def update_booking(request, id):

    booking = get_object_or_404(Booking.objects.select_related('service__worker', 'customer'), id=id)

    if booking.service.worker != request.user:
        return Response({"error": "Only the worker for this booking can change it."}, status=403)

    new_status = request.data.get('status')

    if new_status not in ['accepted', 'completed', 'rejected']:
        return Response({"error": "Invalid status"}, status=400)

    if new_status not in BOOKING_TRANSITIONS.get(booking.status, set()):
        return Response({
            "error": f"A {booking.status} booking can't be marked {new_status}."
        }, status=400)

    booking.status = new_status
    booking.save()

    Notification.objects.create(
        user=booking.customer,
        service=booking.service,
        message=f"Booking {new_status}"
    )

    serializer = BookingSerializer(
        booking,
        context={"request": request}
    )
    return Response(serializer.data)


# DELETE BOOKING
@api_view(['DELETE'])
@permission_classes([IsAuthenticated])
def delete_booking(request, id):

    booking = get_object_or_404(Booking, id=id)

    if booking.customer != request.user:
        return Response({"error": "You can only cancel your own bookings."}, status=403)

    if booking.status not in CANCELLABLE_BOOKING_STATUSES:
        return Response({
            "error": f"This booking was already {booking.status}, so it can't be cancelled."
        }, status=400)

    booking.delete()

    return Response({"message": "Booking deleted successfully"}, status=200)


# RATINGS
@api_view(['POST'])
@permission_classes([IsAuthenticated])
def create_rating(request):

    if request.user.role != 'customer':
        return Response({"error": "Only customers can rate"}, status=403)

    worker_id = request.data.get('worker_id')
    rating_value = request.data.get('rating')
    review = request.data.get('review', '') or ''

    if not worker_id or not rating_value:
        return Response({"error": "Please choose a star rating."}, status=400)

    try:
        rating_value = float(rating_value)
        worker_id = int(worker_id)
    except (TypeError, ValueError):
        return Response({"error": "Rating must be between 1 and 5 stars."}, status=400)

    if not math.isfinite(rating_value) or rating_value < 1 or rating_value > 5:
        return Response({"error": "Rating must be between 1 and 5 stars."}, status=400)

    if len(str(review)) > 2000:
        return Response({"error": "Please keep your review under 2000 characters."}, status=400)

    completed_bookings = Booking.objects.filter(
        customer=request.user,
        service__worker_id=worker_id,
        status='completed',
        is_rated=False,
    )

    if not completed_bookings.exists():
        return Response({"error": "You can rate a worker once for each completed job."}, status=400)

    booking = completed_bookings.first()

    Rating.objects.create(
        worker_id=worker_id,
        customer=request.user,
        rating=rating_value,
        review=review
    )

    booking.is_rated = True
    booking.save(update_fields=['is_rated', 'updated_at'])

    avg = Rating.objects.filter(worker_id=worker_id).aggregate(
        Avg("rating")
    )["rating__avg"]

    Service.objects.filter(worker_id=worker_id).update(rating=avg)

    return Response({
        "message": "Rating submitted",
        "average_rating": avg
    }, status=201)


# GET RATINGS
@api_view(['GET'])
@permission_classes([AllowAny])
def get_ratings(request, worker_id):

    ratings = Rating.objects.filter(worker_id=worker_id).select_related('customer').order_by("-created_at")

    avg = ratings.aggregate(Avg("rating"))["rating__avg"]

    # Return a flat list so Flutter can parse directly with `if response.data is List`
    # Average rating is embedded in each item and also exposed as X-Average-Rating header.
    ratings_list = [
        {
            "id": r.id,
            "worker_id": worker_id,
            "rating": r.rating,
            "review": r.review,
            "customer_id": r.customer.id if r.customer else None,
            "customer_name": r.customer.username if r.customer else "Anonymous",
            "created_at": r.created_at
        } for r in ratings
    ]

    response = Response(ratings_list)
    response['X-Average-Rating'] = str(avg or 0)
    response['X-Total-Ratings'] = str(len(ratings_list))
    return response


@api_view(['GET'])
@permission_classes([AllowAny])
def categories(request):
    categories = (
        Service.objects
        .exclude(category__isnull=True)
        .exclude(category__exact='')
        .values_list('category', flat=True)
        .distinct()
        .order_by('category')
    )
    return Response(categories)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def worker_dashboard(request):

    user = request.user

    if user.role != "worker":
        return Response({"error": "Only workers can access dashboard"}, status=403)
    services = Service.objects.filter(worker=user)

    total_services = services.count()

    bookings = Booking.objects.filter(service__worker=user)
    counts = {
        row['status']: row['n']
        for row in bookings.values('status').annotate(n=Count('id'))
    }

    total_earnings = bookings.filter(status="completed").aggregate(
        total=Sum("service__price")
    )["total"] or 0

    rating_data = Rating.objects.filter(worker=user).aggregate(
        avg_rating=Avg("rating"),
        total_ratings=Count("id")
    )

    return Response({
        "username": user.username,
        "rating": rating_data["avg_rating"] or 0,
        "total_ratings": rating_data.get("total_ratings", 0),
        "total_earnings": total_earnings,
        "active_bookings": counts.get('pending', 0) + counts.get('accepted', 0),
        "pending_bookings": counts.get('pending', 0),
        "accepted_bookings": counts.get('accepted', 0),
        "completed_bookings": counts.get('completed', 0),
        "rejected_bookings": counts.get('rejected', 0),
        "total_services": total_services,
    })


def _clean_guide(data):
    """Keep only well-formed steps: a list of {title, description} strings."""
    if isinstance(data, dict):
        data = data.get('steps') or data.get('guide') or []
    if not isinstance(data, list):
        return []
    steps = []
    for item in data:
        if isinstance(item, dict) and item.get('title') and item.get('description'):
            steps.append({"title": str(item['title']).strip(), "description": str(item['description']).strip()})
    return steps


@api_view(['POST'])
@permission_classes([IsAuthenticated])
@throttle_classes([AIGuideThrottle])
def ai_guide(request):
    user_prompt = request.data.get('user_prompt')
    if not user_prompt or not str(user_prompt).strip():
        return Response({"status": "error", "message": "user_prompt is required"}, status=400)
    user_prompt = str(user_prompt).strip()
    if len(user_prompt) > AI_PROMPT_MAX_LENGTH:
        return Response({
            "status": "error",
            "message": f"Please describe the problem in under {AI_PROMPT_MAX_LENGTH} characters."
        }, status=400)

    api_key = os.environ.get("OPENROUTER_API_KEY", "")
    if not api_key:
        logger.error("AI guide called but OPENROUTER_API_KEY is not set")
        return Response({
            "status": "error",
            "message": "The AI guide is not available right now."
        }, status=503)

    try:
        system_instruction = (
            "You are an expert DIY repair assistant. The user will provide a household or electronic issue. "
            "You must respond strictly with a valid JSON array of objects. Each object must represent one step "
            "of the fix and contain two keys: 'title' (a short, bold-worthy title without markdown symbols) and "
            "'description' (the detailed action required, plain text, no markdown). "
            "If the fix is dangerous (mains electricity, gas, structural work), the first step must say to "
            "stop and call a qualified technician. "
            "Do not include any conversational text outside the JSON array."
        )

        response = http_requests.post(
            url="https://openrouter.ai/api/v1/chat/completions",
            headers={
                "Authorization": f"Bearer {api_key}",
                "Content-Type": "application/json",
            },
            json={
                "model": os.environ.get("OPENROUTER_MODEL", "openai/gpt-4o-mini"),
                "messages": [
                    {"role": "system", "content": system_instruction},
                    {"role": "user", "content": f"User Issue: {user_prompt}"},
                ],
            },
            timeout=30,
        )

        response.raise_for_status()
        raw_text = response.json()["choices"][0]["message"]["content"].strip()

        if raw_text.startswith("```json"):
            raw_text = raw_text[7:]
        if raw_text.startswith("```"):
            raw_text = raw_text[3:]
        if raw_text.endswith("```"):
            raw_text = raw_text[:-3]

        guide_data = _clean_guide(json.loads(raw_text.strip()))
        if not guide_data:
            raise ValueError("AI guide returned no usable steps")

        return Response({
            "status": "success",
            "guide": guide_data
        })
    except Exception:
        # Details go to the server log only; they can contain upstream URLs and responses.
        logger.exception("AI guide request failed")
        return Response({
            "status": "error",
            "message": "Couldn't create a guide right now. Please try again."
        }, status=502)
