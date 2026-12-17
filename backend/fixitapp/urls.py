from django.urls import path
from rest_framework_simplejwt.views import TokenRefreshView
from .views import (
    register,
    login,
    profile,
    services,
    smart_search,
    job_requests,
    notifications_list,
    mark_as_read,
    bookings,
    update_booking,
    create_rating,
    get_ratings,
    my_services,
    categories,
    delete_booking,
    worker_dashboard,
    ai_guide,
    health,
    worker_profile,
    delete_job_request,
    mark_all_as_read,
)

urlpatterns = [
    path('health/', health),

    # AUTH
    path('auth/register/', register),
    path('auth/login/', login),
    path('auth/refresh/', TokenRefreshView.as_view()),
    path('auth/profile/', profile),

    # SERVICES
    path('services/', services),
    path('services/<int:service_id>/', services),
    path('my-services/', my_services),
    path('workers/<int:worker_id>/', worker_profile),

    # SMART SEARCH
    path('search/', smart_search),

    # JOB REQUESTS
    path('requests/', job_requests),
    path('requests/<int:id>/', delete_job_request),

    # NOTIFICATIONS
    path('notifications/', notifications_list),
    path('notifications/read-all/', mark_all_as_read),
    path('notifications/<int:id>/', mark_as_read),

    # BOOKINGS
    path('bookings/', bookings),
    path('bookings/<int:id>/', update_booking),
    path('booking/delete/<int:id>/', delete_booking),

    # RATINGS
    path('ratings/', create_rating),
    path('ratings/<int:worker_id>/', get_ratings),

    # CATEGORIES
    path('categories/', categories),
    path('worker/dashboard/', worker_dashboard),
    path('ai-guide/', ai_guide),
]
