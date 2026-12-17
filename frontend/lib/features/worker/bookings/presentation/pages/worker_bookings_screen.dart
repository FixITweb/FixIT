import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/worker_bookings_bloc.dart';
import '../bloc/worker_bookings_event.dart';
import '../bloc/worker_bookings_state.dart';
import '../../data/models/worker_booking_model.dart';
import '../../data/datasources/worker_bookings_api.dart';
import '../../data/repositories/worker_bookings_repository.dart';
import '../../../dashboard/presentation/widgets/worker_bottom_nav.dart';
import '../../../../../core/network/api_client.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../shared/widgets/fixit_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class WorkerBookingsScreen extends StatelessWidget {
  const WorkerBookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => WorkerBookingsBloc(
        WorkerBookingsRepository(WorkerBookingsApi(ApiClient())),
      )..add(LoadWorkerBookings()),
      child: const WorkerBookingsView(),
    );
  }
}

class WorkerBookingsView extends StatefulWidget {
  const WorkerBookingsView({super.key});

  @override
  State<WorkerBookingsView> createState() => _WorkerBookingsViewState();
}

class _WorkerBookingsViewState extends State<WorkerBookingsView> {
  String _selectedFilter = 'all';
  static const _filters = ['all', 'pending', 'accepted', 'completed'];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jobs'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<WorkerBookingsBloc>().add(LoadWorkerBookings()),
          ),
        ],
      ),
      body: BlocConsumer<WorkerBookingsBloc, WorkerBookingsState>(
        listenWhen: (prev, next) => next is WorkerBookingsLoaded && next.message != null,
        listener: (context, state) {
          final s = state as WorkerBookingsLoaded;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              content: Text(s.message!),
              backgroundColor: s.isError ? scheme.error : null,
            ));
        },
        builder: (context, state) {
          if (state is WorkerBookingsError) {
            return EmptyView(
              icon: Icons.wifi_off_rounded,
              title: "Couldn't load jobs",
              body: state.message,
              action: FilledButton(
                onPressed: () => context.read<WorkerBookingsBloc>().add(LoadWorkerBookings()),
                child: const Text('Try again'),
              ),
            );
          }
          if (state is! WorkerBookingsLoaded) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.bookings.isEmpty) {
            return const EmptyView(
              icon: Icons.work_outline_rounded,
              title: 'No jobs yet',
              body: 'When customers book one of your services, the job shows up here.',
            );
          }

          int count(String f) => f == 'all'
              ? state.bookings.length
              : state.bookings.where((b) => b.status.toLowerCase() == f).length;
          final visible = _selectedFilter == 'all'
              ? state.bookings
              : state.bookings.where((b) => b.status.toLowerCase() == _selectedFilter).toList();

          return RefreshIndicator(
            onRefresh: () async => context.read<WorkerBookingsBloc>().add(LoadWorkerBookings()),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 60,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      itemCount: _filters.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final f = _filters[i];
                        final selected = f == _selectedFilter;
                        return ChoiceChip(
                          selected: selected,
                          label: Text('${f == 'all' ? 'All' : StatusBadge.labelFor(f)} · ${count(f)}'),
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                          ),
                          onSelected: (_) => setState(() => _selectedFilter = f),
                        );
                      },
                    ),
                  ),
                ),
                if (visible.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyView(
                      icon: Icons.inbox_outlined,
                      title: 'Nothing ${StatusBadge.labelFor(_selectedFilter).toLowerCase()}',
                      body: 'Jobs with this status will show up here.',
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    sliver: SliverList.builder(
                      itemCount: visible.length,
                      itemBuilder: (context, index) => FadeSlideIn(
                        index: index,
                        child: _WorkerBookingCard(
                          booking: visible[index],
                          busy: state.busyId == visible[index].id,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: const WorkerBottomNav(currentIndex: 2),
    );
  }
}

class _WorkerBookingCard extends StatelessWidget {
  final WorkerBookingModel booking;
  final bool busy;
  const _WorkerBookingCard({required this.booking, required this.busy});

  String _when(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '${formatMonthDay(d, year: false)}, $h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  Future<bool> _confirm(BuildContext context, String title, String body, String action, {bool danger = false}) async {
    final scheme = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          FilledButton(
            style: danger ? FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError) : null,
            onPressed: () => Navigator.pop(d, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = booking.status.toLowerCase();
    final title = booking.serviceTitle == 'Unavailable Service' ? 'Booking #${booking.id}' : booking.serviceTitle;
    final customer = prettyName(booking.customerName);
    final muted = TextStyle(color: scheme.onSurfaceVariant, fontSize: 13);
    final bloc = context.read<WorkerBookingsBloc>();
    final hasPhone = booking.customerPhone != null && booking.customerPhone!.isNotEmpty;
    final hasLocation = booking.customerLat != null && booking.customerLng != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SectionCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: StatusBadge.colorFor(status),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FixAvatar(name: customer, size: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text('for $customer', maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(status: status),
                    ],
                  ),
                  if (booking.note.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text('"${booking.note}"',
                          style: muted.copyWith(fontStyle: FontStyle.italic, fontSize: 14)),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(booking.isScheduled ? Icons.event_rounded : Icons.schedule_rounded,
                          size: 16, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${booking.isScheduled ? 'Wanted' : 'Booked'} ${_when(booking.scheduledDate)}',
                          style: muted,
                        ),
                      ),
                      Text(
                        booking.price > 0 ? formatMoney(booking.price) : '—',
                        style: const TextStyle(fontFamily: AppTheme.displayFont, fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  if (status == 'accepted' && (hasPhone || hasLocation)) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (hasPhone)
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => launchUrl(Uri(scheme: 'tel', path: booking.customerPhone)),
                              icon: const Icon(Icons.call_rounded, size: 18),
                              label: const Text('Call'),
                            ),
                          ),
                        if (hasPhone && hasLocation) const SizedBox(width: 10),
                        if (hasLocation)
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => launchUrl(
                                Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${booking.customerLat},${booking.customerLng}'),
                                mode: LaunchMode.externalApplication,
                              ),
                              icon: const Icon(Icons.directions_rounded, size: 18),
                              label: const Text('Directions'),
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (status == 'pending' || status == 'accepted') ...[
                    const SizedBox(height: 14),
                    if (busy)
                      const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()))
                    else if (status == 'pending')
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                              onPressed: () async {
                                if (await _confirm(context, 'Decline this job?',
                                    "$customer will be told you can't take it.", 'Decline', danger: true)) {
                                  bloc.add(RejectBooking(booking.id));
                                }
                              },
                              child: const Text('Decline'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: FilledButton.icon(
                              onPressed: () => bloc.add(AcceptBooking(booking.id)),
                              icon: const Icon(Icons.check_rounded),
                              label: const Text('Accept job'),
                            ),
                          ),
                        ],
                      )
                    else
                      FilledButton.icon(
                        onPressed: () async {
                          if (await _confirm(context, 'Mark as complete?',
                              '$customer will be asked to rate your work.', 'Complete')) {
                            bloc.add(CompleteBooking(booking.id));
                          }
                        },
                        icon: const Icon(Icons.task_alt_rounded),
                        label: const Text('Mark complete'),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
