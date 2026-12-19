import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/notifications_bloc.dart';
import '../bloc/notifications_event.dart';
import '../bloc/notifications_state.dart';
import '../../data/models/notification_model.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/fixit_ui.dart';
import '../../../notifications/data/datasources/notifications_api.dart';
import '../../../notifications/data/repositories/notifications_repository.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => NotificationsBloc(
        NotificationsRepository(NotificationsApi(ApiClient())),
      )..add(LoadNotifications()),
      child: const NotificationsView(),
    );
  }
}

/// Notification list shared by customers and technicians.
class NotificationsView extends StatefulWidget {
  /// Technicians' notifications are about jobs, so tapping one opens Jobs.
  final bool forWorker;
  const NotificationsView({super.key, this.forWorker = false});

  @override
  State<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<NotificationsView> {
  bool _unreadOnly = false;

  void _open(BuildContext context, NotificationModel n) {
    if (!n.isRead) context.read<NotificationsBloc>().add(MarkAsRead(n.id));
    final m = n.message.toLowerCase();
    if (widget.forWorker) {
      if (m.contains('book') || m.contains('job')) Navigator.pushNamed(context, '/worker-bookings');
    } else if (n.serviceId != null && !m.contains('booking')) {
      Navigator.pushNamed(context, '/service-detail', arguments: n.serviceId.toString());
    } else if (m.contains('booking')) {
      Navigator.pushNamed(context, '/bookings');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Notifications"),
        actions: [
          BlocBuilder<NotificationsBloc, NotificationsState>(
            builder: (context, state) {
              final unread = state is NotificationsLoaded ? state.notifications.where((n) => !n.isRead).length : 0;
              if (unread == 0) return const SizedBox.shrink();
              return TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () => context.read<NotificationsBloc>().add(MarkAllAsRead()),
                icon: const Icon(Icons.done_all_rounded, size: 20),
                label: const Text('Mark all read'),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<NotificationsBloc, NotificationsState>(
        builder: (context, state) {
          if (state is NotificationsError) {
            return EmptyView(
              icon: Icons.wifi_off_rounded,
              title: "Couldn't load notifications",
              body: state.message,
              action: FilledButton(
                onPressed: () => context.read<NotificationsBloc>().add(LoadNotifications()),
                child: const Text('Try again'),
              ),
            );
          }
          if (state is! NotificationsLoaded) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = state.notifications;
          if (all.isEmpty) {
            return EmptyView(
              icon: Icons.notifications_none_rounded,
              title: 'No notifications yet',
              body: widget.forWorker
                  ? "You'll hear about new bookings and reviews here."
                  : "You'll hear about booking updates and matching services here.",
            );
          }
          final unread = all.where((n) => !n.isRead).length;
          final visible = _unreadOnly ? all.where((n) => !n.isRead).toList() : all;

          return RefreshIndicator(
            onRefresh: () async => context.read<NotificationsBloc>().add(LoadNotifications()),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                Row(
                  children: [
                    NotificationFilterChip(label: 'All', isSelected: !_unreadOnly, onTap: () => setState(() => _unreadOnly = false)),
                    const SizedBox(width: 8),
                    NotificationFilterChip(
                      label: 'Unread ($unread)',
                      isSelected: _unreadOnly,
                      onTap: () => setState(() => _unreadOnly = true),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (visible.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: EmptyView(icon: Icons.mark_email_read_outlined, title: "You're all caught up"),
                  )
                else
                  for (var i = 0; i < visible.length; i++)
                    FadeSlideIn(
                      index: i,
                      child: NotificationCard(notification: visible[i], onTap: () => _open(context, visible[i])),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class NotificationCard extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;
  const NotificationCard({super.key, required this.notification, required this.onTap});

  static (IconData, Color) styleFor(String message) {
    final m = message.toLowerCase();
    if (m.contains('accepted')) return (Icons.check_circle_rounded, FixColors.accepted);
    if (m.contains('completed')) return (Icons.task_alt_rounded, FixColors.completed);
    if (m.contains('rejected') || m.contains('declined') || m.contains('cancel')) {
      return (Icons.cancel_rounded, FixColors.rejected);
    }
    if (m.contains('rated') || m.contains('review')) return (Icons.star_rounded, FixColors.accent);
    if (m.contains('book')) return (Icons.event_available_rounded, FixColors.pending);
    if (m.contains('available') || m.contains('offering') || m.contains('match')) {
      return (Icons.auto_awesome_rounded, FixColors.brandBright);
    }
    return (Icons.notifications_rounded, FixColors.brandBright);
  }

  static String timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    if (diff.inDays < 7) return '${diff.inDays} d ago';
    return formatMonthDay(date);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, color) = styleFor(notification.message);
    final unread = !notification.isRead;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          color: unread ? scheme.surface : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: unread ? scheme.primary.withValues(alpha: 0.35) : scheme.outlineVariant),
          boxShadow: unread ? softShadow(context) : const [],
        ),
        child: PressableScale(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.message,
                        style: TextStyle(
                          fontWeight: unread ? FontWeight.w700 : FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                      if ((notification.serviceTitle ?? '').isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(notification.serviceTitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: scheme.primary, fontSize: 13, fontWeight: FontWeight.w600)),
                      ],
                      const SizedBox(height: 5),
                      Text(timeAgo(notification.createdAt),
                          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
                    ],
                  ),
                ),
                if (unread)
                  Container(
                    margin: const EdgeInsets.only(top: 6, left: 8),
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.primary),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pill filter (All / Unread).
class NotificationFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const NotificationFilterChip({super.key, required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? scheme.primary : scheme.surfaceContainer,
          border: Border.all(color: isSelected ? scheme.primary : scheme.outlineVariant),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? scheme.onPrimary : scheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
