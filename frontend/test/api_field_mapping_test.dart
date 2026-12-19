import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/theme/app_theme.dart';
import 'package:frontend/features/bookings/data/models/booking_model.dart';
import 'package:frontend/features/notifications/data/models/notification_model.dart';
import 'package:frontend/features/profile/data/models/profile_model.dart';
import 'package:frontend/features/worker/bookings/data/models/worker_booking_model.dart';
import 'package:frontend/shared/widgets/fixit_ui.dart';

/// The app reads the same JSON the backend sends. These tests pin the field
/// names, so a rename on either side fails here instead of in the UI.
void main() {
  test('technician jobs use scheduled_for, then created_at, for the date', () {
    final scheduled = WorkerBookingModel.fromJson({
      'id': 1,
      'status': 'pending',
      'scheduled_for': '2026-12-20T09:30:00Z',
      'created_at': '2026-12-01T08:00:00Z',
      'note': 'Back door',
      'service': {'title': 'Sink repair', 'price': 15, 'category': 'Plumbing'},
      'customer': {'username': 'Hana', 'latitude': 9.01, 'longitude': 38.76},
    });
    expect(scheduled.isScheduled, isTrue);
    expect(scheduled.scheduledDate.toUtc(), DateTime.utc(2026, 12, 20, 9, 30));
    expect(scheduled.note, 'Back door');
    expect(scheduled.category, 'Plumbing');
    expect(scheduled.customerLat, 9.01);

    final unscheduled = WorkerBookingModel.fromJson({
      'id': 2,
      'created_at': '2026-12-01T08:00:00Z',
    });
    expect(unscheduled.isScheduled, isFalse);
    expect(unscheduled.scheduledDate.toUtc(), DateTime.utc(2026, 12, 1, 8));
    expect(unscheduled.copyWith(status: 'accepted').status, 'accepted');
  });

  test('customer bookings read note, schedule and rated flag', () {
    final b = BookingModel.fromJson({
      'id': 3,
      'status': 'completed',
      'note': 'Cracked screen',
      'scheduled_for': '2026-12-18T10:00:00Z',
      'is_rated': true,
      'created_at': '2026-12-17T10:00:00Z',
      'service': {
        'id': 1,
        'title': 'Screen repair',
        'description': '',
        'category': 'Phones',
        'price': 10,
        'worker': {'id': 2, 'username': 'Meron_Mobile'},
      },
    });
    expect(b.note, 'Cracked screen');
    expect(b.isRated, isTrue);
    expect(b.scheduledFor, isNotNull);
  });

  test('profile reads names and contact details', () {
    final p = ProfileModel.fromJson({
      'id': 1,
      'username': 'hana_t',
      'role': 'customer',
      'created_at': '2026-01-01T00:00:00Z',
      'first_name': 'Hana',
      'last_name': 'Tesfaye',
      'phone_number': '+251900000000',
    });
    expect(p.displayName, 'Hana Tesfaye');
    expect(p.phoneNumber, '+251900000000');
    expect(ProfileModel.fromJson({'id': 2, 'username': 'x', 'role': 'worker', 'created_at': '2026-01-01T00:00:00Z'}).displayName, 'x');
  });

  test('notifications keep the service title and can be marked read', () {
    final n = NotificationModel.fromJson({
      'id': 5,
      'message': 'Your booking was accepted',
      'is_read': false,
      'service_title': 'Sink repair',
      'created_at': '2026-12-17T10:00:00Z',
    });
    expect(n.serviceTitle, 'Sink repair');
    expect(n.copyWith(isRead: true).isRead, isTrue);
    expect(n.isRead, isFalse);
  });

  test('display helpers match the web app', () {
    expect(formatMoney(15), '\$15');
    expect(formatMoney(12.5), '\$12.50');
    expect(formatDistance(0.65), '650 m');
    expect(formatDistance(2.44), '2.4 km');
    expect(formatDistance(0), isNull);
    expect(formatRating(0), 'New');
    expect(initialsOf('Abebe_Plumbing'), 'AP');
    expect(prettyName('Meron_Mobile'), 'Meron Mobile');
  });

  testWidgets('status badges use readable labels in both themes', (tester) async {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: Column(children: [
            StatusBadge(status: 'pending'),
            StatusBadge(status: 'rejected'),
            BookingTimeline(status: 'accepted'),
          ]),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Declined'), findsOneWidget);
      expect(find.text('Accepted'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
