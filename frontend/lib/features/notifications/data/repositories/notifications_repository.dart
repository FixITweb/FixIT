import '../models/notification_model.dart';
import '../datasources/notifications_api.dart';

class NotificationsRepository {
  final NotificationsApi api;

  NotificationsRepository(this.api);

  Future<List<NotificationModel>> getNotifications() async {
    final data = await api.getNotifications();
    return data.map((e) => NotificationModel.fromJson(e)).toList();
  }

  Future<void> markAsRead(int notificationId) async {
    await api.markAsRead(notificationId);
  }

  Future<void> markAllAsRead() => api.markAllAsRead();
}
