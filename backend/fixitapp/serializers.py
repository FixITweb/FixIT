from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError
from rest_framework import serializers
from .models import JobRequest, Notification, Booking, Rating, User, Service


def latitude_field(**kwargs):
    return serializers.FloatField(min_value=-90, max_value=90, **kwargs)


def longitude_field(**kwargs):
    return serializers.FloatField(min_value=-180, max_value=180, **kwargs)


class RegisterSerializer(serializers.ModelSerializer):
    latitude = latitude_field(required=False, allow_null=True)
    longitude = longitude_field(required=False, allow_null=True)

    class Meta:
        model = User
        fields = [
            "username", "password", "role", "phone_number",
            "first_name", "last_name", "email", "latitude", "longitude",
        ]
        extra_kwargs = {
            "password": {"write_only": True},
            "role": {"required": True},
        }

    def validate(self, attrs):
        # Run settings.AUTH_PASSWORD_VALIDATORS, which create_user() skips.
        candidate = User(
            username=attrs.get("username"),
            phone_number=attrs.get("phone_number"),
            first_name=attrs.get("first_name", ""),
            last_name=attrs.get("last_name", ""),
            email=attrs.get("email", ""),
        )
        try:
            validate_password(attrs.get("password"), user=candidate)
        except DjangoValidationError as exc:
            raise serializers.ValidationError({"password": list(exc.messages)})
        return attrs

    def create(self, validated_data):
        password = validated_data.pop("password")
        return User.objects.create_user(password=password, **validated_data)


class UserProfileSerializer(serializers.ModelSerializer):
    latitude = latitude_field(required=False, allow_null=True)
    longitude = longitude_field(required=False, allow_null=True)

    class Meta:
        model = User
        fields = [
            'id', 'username', 'role', 'created_at', 'latitude', 'longitude',
            'phone_number', 'first_name', 'last_name', 'email',
        ]
        read_only_fields = ['id', 'username', 'role', 'created_at']


class ServiceSerializer(serializers.ModelSerializer):
    worker = serializers.SerializerMethodField()
    price = serializers.FloatField(min_value=0)
    latitude = latitude_field()
    longitude = longitude_field()

    class Meta:
        model = Service
        fields = [
            "id",
            "title",
            "description",
            "category",
            "price",
            "rating",
            "created_at",
            "latitude",
            "longitude",
            "worker"
        ]
        # Only the ratings endpoint may change this, from real customer reviews.
        read_only_fields = ["rating"]

    def validate_category(self, value):
        value = value.strip()
        if not value:
            raise serializers.ValidationError("This field may not be blank.")
        return value

    def get_worker(self, obj):
        return {
            "id": obj.worker.id,
            "username": obj.worker.username,
            "first_name": obj.worker.first_name,
            "last_name": obj.worker.last_name,
        }


class JobRequestSerializer(serializers.ModelSerializer):
    budget = serializers.FloatField(min_value=0)

    class Meta:
        model = JobRequest
        fields = [
            "id",
            "title",
            "description",
            "category",
            "budget",
            "status",
            "created_at"
        ]
        read_only_fields = ["status"]


class NotificationSerializer(serializers.ModelSerializer):
    service_id = serializers.IntegerField(source='service.id')

    class Meta:
        model = Notification
        fields = [
            "id",
            "message",
            "service_id",
            "created_at",
            "is_read"
        ]


class BookingSerializer(serializers.ModelSerializer):
    service = ServiceSerializer(read_only=True)
    customer = serializers.SerializerMethodField()

    createdAt = serializers.DateTimeField(source="created_at", read_only=True)
    created_at = serializers.DateTimeField(read_only=True)
    customerPhone = serializers.SerializerMethodField()
    workerPhone = serializers.SerializerMethodField()

    class Meta:
        model = Booking
        fields = [
            "id",
            "status",
            "is_rated",
            "note",
            "scheduled_for",
            "createdAt",
            "created_at",
            "updated_at",
            "service",
            "customer",
            "customerPhone",
            "workerPhone",
        ]

    def get_customer(self, obj):
        # Not the full profile: a worker shouldn't see the customer's email.
        c = obj.customer
        return {
            "id": c.id,
            "username": c.username,
            "role": c.role,
            "first_name": c.first_name,
            "last_name": c.last_name,
            "created_at": c.created_at,
            "latitude": c.latitude,
            "longitude": c.longitude,
        }

    def _role(self):
        request = self.context.get("request")
        if not request or not request.user.is_authenticated:
            return None
        return str(getattr(request.user, "role", "")).strip().lower()

    def get_customerPhone(self, obj):
        if self._role() == "worker":
            return getattr(obj.customer, "phone_number", None)
        return None

    def get_workerPhone(self, obj):
        role = self._role()
        if role == "customer" and obj.status == "accepted":
            return getattr(obj.service.worker, "phone_number", None)
        if role == "worker":
            return getattr(obj.service.worker, "phone_number", None)
        return None


class BookingCreateSerializer(serializers.Serializer):
    service_id = serializers.IntegerField(min_value=1)
    note = serializers.CharField(required=False, allow_blank=True, max_length=1000, default='')
    scheduled_for = serializers.DateTimeField(required=False, allow_null=True, default=None)


class RatingSerializer(serializers.ModelSerializer):
    class Meta:
        model = Rating
        fields = [
            "rating",
            "review",
            "created_at"
        ]
