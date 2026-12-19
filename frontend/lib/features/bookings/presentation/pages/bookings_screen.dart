import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/booking_bloc.dart';
import '../bloc/booking_event.dart';
import '../bloc/booking_state.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/datasources/booking_api.dart';
import '../../../../core/network/api_client.dart';
import '../../../customer/home/presentation/widgets/bottom_nav.dart';
import '../../../ratings/presentation/pages/rating_page.dart';
import '../../data/models/booking_model.dart';
import '../../../../shared/widgets/fixit_ui.dart';
import '../../../../core/theme/app_theme.dart';

class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => BookingBloc(
        BookingRepository(BookingApi(ApiClient())),
      )..add(LoadBookings()),
      child: const BookingsView(),
    );
  }
}

class BookingsView extends StatelessWidget {
  const BookingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings'),
      ),
      body: BlocBuilder<BookingBloc, BookingState>(
        builder: (context, state) {
          if (state is BookingLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is BookingError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cloud_off, size: 64, color: Theme.of(context).colorScheme.onSurface),
                    const SizedBox(height: 16),
                    Text(
                      'Oops! Something went wrong',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(state.message, textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () =>
                          context.read<BookingBloc>().add(LoadBookings()),
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is BookingLoaded) {
            if (state.bookings.isEmpty) {
              return EmptyView(
                icon: Icons.event_available_rounded,
                title: 'No Bookings Yet',
                body: 'Services you book will appear here, with live status updates.',
                action: FilledButton.icon(
                  onPressed: () => Navigator.pushReplacementNamed(context, '/customer-home'),
                  icon: const Icon(Icons.explore_rounded),
                  label: const Text('Explore services'),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                context.read<BookingBloc>().add(LoadBookings());
              },
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                itemCount: state.bookings.length,
                itemBuilder: (context, index) {
                  final booking = state.bookings[index];
                  return FadeSlideIn(index: index, child: _BookingCard(booking: booking));
                },
              ),
            );
          }

          return const SizedBox();
        },
      ),
      bottomNavigationBar: const BottomNav(currentIndex: 3),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final BookingModel booking;
  const _BookingCard({required this.booking});

  String _date(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '${months[d.month - 1]} ${d.day}, $h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = booking.status.toLowerCase();
    final title = booking.service.title == 'Unavailable Service' ? 'Booking #${booking.id}' : booking.service.title;
    final worker = prettyName(booking.service.worker.username);
    final muted = TextStyle(color: scheme.onSurfaceVariant, fontSize: 13);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SectionCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 4, decoration: BoxDecoration(
              color: StatusBadge.colorFor(status),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            )),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          gradient: categoryGradient(booking.service.category.isEmpty ? title : booking.service.category, deep: true),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.handyman_rounded, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text('with $worker', maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(status: status),
                    ],
                  ),
                  if (status != 'rejected') ...[
                    const SizedBox(height: 16),
                    BookingTimeline(status: status),
                  ],
                  if (booking.note.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text('"${booking.note}"', maxLines: 3, overflow: TextOverflow.ellipsis,
                          style: muted.copyWith(fontStyle: FontStyle.italic)),
                    ),
                  ],
                  if (booking.workerPhone != null && status == 'accepted') ...[
                    const SizedBox(height: 12),
                    Row(children: [
                      Icon(Icons.call_rounded, size: 16, color: scheme.primary),
                      const SizedBox(width: 6),
                      Expanded(child: Text(booking.workerPhone!, style: const TextStyle(fontWeight: FontWeight.w700))),
                    ]),
                  ],
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(booking.scheduledFor != null ? 'Scheduled' : 'Booked', style: muted.copyWith(fontSize: 12)),
                            Text(_date(booking.scheduledFor ?? booking.createdAt.toLocal()),
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      Text(
                        booking.service.price > 0 ? formatMoney(booking.service.price) : '—',
                        style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 20, fontWeight: FontWeight.w700, color: scheme.onSurface),
                      ),
                    ],
                  ),
                  if (status == 'pending') ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (d) => AlertDialog(
                              title: const Text('Cancel this booking?'),
                              content: const Text('The technician will no longer see this request.'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Keep it')),
                                FilledButton(
                                  style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
                                  onPressed: () => Navigator.pop(d, true),
                                  child: const Text('Cancel booking'),
                                ),
                              ],
                            ),
                          );
                          if (ok == true && context.mounted) {
                            context.read<BookingBloc>().add(DeleteBooking(booking.id));
                          }
                        },
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('Cancel booking'),
                      ),
                    ),
                  ],
                  if (status == 'completed' && booking.isRated) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: FixColors.completed.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.verified_rounded, size: 18, color: FixColors.completed),
                          SizedBox(width: 6),
                          Text('Thanks for rating', style: TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                  if (status == 'completed' && !booking.isRated) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => RatingPage(
                                workerId: booking.service.worker.id,
                                workerName: booking.service.worker.username,
                                serviceName: booking.service.title,
                              ),
                            ),
                          ).then((result) {
                            if (result == true && context.mounted) {
                              context.read<BookingBloc>().add(LoadBookings());
                            }
                          });
                        },
                        icon: const Icon(Icons.star_rounded),
                        label: const Text('Rate technician'),
                      ),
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
