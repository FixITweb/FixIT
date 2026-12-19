import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/worker_profile_bloc.dart';
import '../bloc/worker_profile_event.dart';
import '../bloc/worker_profile_state.dart';
import '../../data/repositories/worker_profile_repository.dart';
import '../../data/datasources/worker_profile_api.dart';
import '../../../../../core/network/api_client.dart';
import '../../../dashboard/presentation/widgets/worker_bottom_nav.dart';
import '../../../../../shared/widgets/theme_toggle_button.dart';
import '../../../../../shared/widgets/fixit_ui.dart';
import '../../../dashboard/data/datasources/worker_dashboard_api.dart';

class WorkerProfileScreen extends StatelessWidget {
  const WorkerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final apiClient = ApiClient();

        return WorkerProfileBloc(
          WorkerProfileRepository(
            WorkerProfileApi(apiClient),
            WorkerDashboardApi(apiClient),
          ),
        )..add(LoadWorkerProfile());
      },
      child: const WorkerProfileView(),
    );
  }
}

class WorkerProfileView extends StatelessWidget {
  const WorkerProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Profile"),
        actions: const [
          ThemeToggleButton(),
        ],
      ),
      body: BlocBuilder<WorkerProfileBloc, WorkerProfileState>(
        builder: (context, state) {
          if (state is WorkerProfileLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is WorkerProfileError) {
            return EmptyView(
              icon: Icons.wifi_off_rounded,
              title: "Couldn't load your profile",
              body: state.message.split('\n').first,
              action: FilledButton(
                onPressed: () => context.read<WorkerProfileBloc>().add(LoadWorkerProfile()),
                child: const Text('Try again'),
              ),
            );
          }

          if (state is WorkerProfileLoaded) {
            final profile = state.profile;
            return RefreshIndicator(
              onRefresh: () async => context.read<WorkerProfileBloc>().add(RefreshWorkerProfile()),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: [
                  FadeSlideIn(
                    child: ProfileHero(
                      name: profile.username,
                      role: 'worker',
                      memberSince: profile.createdAt,
                      chips: [
                        HeroStat(value: formatRating(profile.averageRating), label: 'Rating'),
                        HeroStat(value: '${profile.completedJobs}', label: 'Jobs done'),
                        HeroStat(value: formatMoney(profile.totalEarnings), label: 'Earned'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  FadeSlideIn(
                    index: 1,
                    child: MenuGroup(
                      title: 'Account',
                      children: [
                        MenuTile(icon: Icons.alternate_email_rounded, title: 'Username', subtitle: profile.username),
                        MenuTile(
                          icon: Icons.mail_outline_rounded,
                          title: 'Email',
                          subtitle: profile.email.isEmpty ? 'Not added yet' : profile.email,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  FadeSlideIn(
                    index: 2,
                    child: MenuGroup(
                      title: 'Work',
                      children: [
                        MenuTile(
                          icon: Icons.handyman_outlined,
                          title: 'My services',
                          subtitle: '${profile.servicesCount} listed',
                          onTap: () => Navigator.pushReplacementNamed(context, '/worker-services'),
                        ),
                        MenuTile(
                          icon: Icons.work_outline_rounded,
                          title: 'Jobs',
                          subtitle: '${profile.bookingsCount} total',
                          onTap: () => Navigator.pushReplacementNamed(context, '/worker-bookings'),
                        ),
                        MenuTile(
                          icon: Icons.star_outline_rounded,
                          title: 'Reviews',
                          subtitle: 'See what customers say',
                          onTap: () => Navigator.pushNamed(
                            context,
                            '/worker-ratings',
                            arguments: {
                              'workerId': profile.id,
                              'workerName': profile.username,
                              'averageRating': profile.averageRating,
                            },
                          ),
                        ),
                        MenuTile(
                          icon: Icons.notifications_none_rounded,
                          title: 'Notifications',
                          onTap: () => Navigator.pushNamed(context, '/worker-notifications'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  FadeSlideIn(
                    index: 3,
                    child: MenuGroup(
                      title: 'App',
                      children: [
                        MenuTile(
                          icon: Icons.tune_rounded,
                          title: 'Settings',
                          subtitle: 'Theme and appearance',
                          onTap: () => Navigator.pushNamed(context, '/settings'),
                        ),
                        MenuTile(
                          icon: Icons.logout_rounded,
                          title: 'Sign out',
                          danger: true,
                          onTap: () async {
                            if (!await confirmSignOut(context)) return;
                            await ApiClient.clearSession();
                            if (!context.mounted) return;
                            Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          return const Center(child: Text('No data'));
        },
      ),
      bottomNavigationBar: const WorkerBottomNav(currentIndex: 3),
    );
  }
}
