import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:frontend/core/error/exceptions.dart';
import 'notifications_event.dart';
import 'notifications_state.dart';
import '../../data/repositories/notifications_repository.dart';

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  final NotificationsRepository repository;

  NotificationsBloc(this.repository) : super(NotificationsInitial()) {
    on<LoadNotifications>((event, emit) async {
      // A refresh keeps the current list on screen.
      if (state is! NotificationsLoaded) emit(NotificationsLoading());
      try {
        final notifications = await repository.getNotifications();
        emit(NotificationsLoaded(notifications));
      } catch (e) {
        if (state is! NotificationsLoaded) emit(NotificationsError(userMessage(e)));
      }
    });

    // Mark as read instantly; the server call happens in the background and
    // the old state comes back if it fails.
    on<MarkAsRead>((event, emit) async {
      final current = state;
      if (current is! NotificationsLoaded) return;
      emit(NotificationsLoaded([
        for (final n in current.notifications) n.id == event.notificationId ? n.copyWith(isRead: true) : n,
      ]));
      try {
        await repository.markAsRead(event.notificationId);
      } catch (_) {
        emit(current);
      }
    });

    on<MarkAllAsRead>((event, emit) async {
      final current = state;
      if (current is! NotificationsLoaded) return;
      emit(NotificationsLoaded([for (final n in current.notifications) n.copyWith(isRead: true)]));
      try {
        await repository.markAllAsRead();
      } catch (_) {
        emit(current);
      }
    });

    on<RefreshNotifications>((event, emit) async {
      add(LoadNotifications());
    });
  }
}
