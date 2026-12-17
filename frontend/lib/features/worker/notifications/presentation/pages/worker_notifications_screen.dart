import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/features/notifications/data/datasources/notifications_api.dart';
import 'package:frontend/features/notifications/data/repositories/notifications_repository.dart';
import 'package:frontend/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:frontend/features/notifications/presentation/bloc/notifications_event.dart';
import 'package:frontend/features/notifications/presentation/pages/notifications_screen.dart';

export 'package:frontend/features/notifications/presentation/pages/notifications_screen.dart'
    show NotificationFilterChip;

/// Technicians use the shared notifications view; tapping opens their jobs.
class WorkerNotificationsScreen extends StatelessWidget {
  const WorkerNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => NotificationsBloc(
        NotificationsRepository(NotificationsApi(ApiClient())),
      )..add(LoadNotifications()),
      child: const NotificationsView(forWorker: true),
    );
  }
}
