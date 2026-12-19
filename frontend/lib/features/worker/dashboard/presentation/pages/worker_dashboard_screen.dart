import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../widgets/worker_bottom_nav.dart';
import '../../../../../shared/widgets/theme_toggle_button.dart';
import '../bloc/worker_dashboard_bloc.dart';
import '../bloc/worker_dashboard_event.dart';
import '../bloc/worker_dashboard_state.dart';
import '../../data/datasources/worker_dashboard_api.dart';
import '../../data/repositories/worker_dashboard_repository.dart';
import '../../../../../core/network/api_client.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../shared/widgets/fixit_ui.dart';

class WorkerDashboardScreen extends StatelessWidget {
  const WorkerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => WorkerDashboardBloc(
        WorkerDashboardRepository(WorkerDashboardApi(ApiClient())),
      )..add(const LoadWorkerDashboard()),
      child: const WorkerDashboardView(),
    );
  }
}

class WorkerDashboardView extends StatelessWidget {
  const WorkerDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Dashboard"),
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            tooltip: 'Notifications',
            onPressed: () {
              Navigator.pushNamed(context, '/worker-notifications');
            },
          ),
          const ThemeToggleButton(),
        ],
      ),
      body: BlocBuilder<WorkerDashboardBloc, WorkerDashboardState>(
        builder: (context, state) {
          if (state is WorkerDashboardLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is WorkerDashboardError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 56,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(state.message),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context
                        .read<WorkerDashboardBloc>()
                        .add(const LoadWorkerDashboard()),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state is WorkerDashboardLoaded) {
            final dashboard = state.dashboard;

            return RefreshIndicator(
              onRefresh: () async {
                context
                    .read<WorkerDashboardBloc>()
                    .add(const RefreshWorkerDashboard());
              },
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FadeSlideIn(
                      child: HeroPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                FixAvatar(name: prettyName(dashboard.username), size: 58),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Welcome back',
                                        style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.72)),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        prettyName(dashboard.username),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTheme.brandHeaderTitleStyle.copyWith(fontSize: 24),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _HeroChip(
                                  icon: Icons.star_rounded,
                                  iconColor: FixColors.accent,
                                  label: '${formatRating(dashboard.averageRating)} rating',
                                ),
                                _HeroChip(
                                  icon: Icons.handyman_rounded,
                                  iconColor: const Color(0xFF5EEAD4),
                                  label: '${dashboard.servicesCount} services live',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Text(
                      'Overview',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),

                    // Row 1: Earnings and Bookings
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            icon: Icons.attach_money,
                            title: 'Total Earnings',
                            value:
                                formatMoney(dashboard.totalEarnings),
                            subtitle: 'From completed jobs',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatCard(
                            icon: Icons.calendar_month_outlined,
                            title: 'Active Bookings',
                            value: dashboard.bookingsCount.toString(),
                            subtitle: 'In progress',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Row 2: Completed Jobs and Services
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            icon: Icons.task_alt_rounded,
                            title: 'Completed Jobs',
                            value: dashboard.completedJobs.toString(),
                            subtitle: 'Total completed',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatCard(
                            icon: Icons.work_outline_rounded,
                            title: 'Services',
                            value: dashboard.servicesCount.toString(),
                            subtitle: 'Active services',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }

          return const SizedBox();
        },
      ),
      bottomNavigationBar: const WorkerBottomNav(currentIndex: 0),
    );
  }
}

class _HeroChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  const _HeroChip({required this.icon, required this.iconColor, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 16),
          const SizedBox(width: 5),
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String subtitle;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  static const _palettes = {
    'Total Earnings': [Color(0xFF34D399), Color(0xFF0F766E)],
    'Active Bookings': [Color(0xFF38BDF8), Color(0xFF2563EB)],
    'Completed Jobs': [Color(0xFFA78BFA), Color(0xFF7C3AED)],
    'Services': [Color(0xFFFBBF24), Color(0xFFEA580C)],
  };

  @override
  Widget build(BuildContext context) {
    return StatTile(
      icon: icon,
      label: title,
      value: value,
      caption: subtitle,
      colors: _palettes[title] ?? const [Color(0xFF2DD4BF), Color(0xFF0F766E)],
    );
  }
}
