import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_theme.dart';
import '../bloc/requests_bloc.dart';
import '../bloc/requests_event.dart';
import '../bloc/requests_state.dart';
import '../../../home/presentation/widgets/bottom_nav.dart';
import '../../../../../shared/widgets/fixit_ui.dart';

class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => RequestsBloc()..add(LoadRequests()),
      child: const RequestsView(),
    );
  }
}

class RequestsView extends StatelessWidget {
  const RequestsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("My Requests"),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<RequestsBloc>().add(LoadRequests()),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/create-request'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Request'),
      ),
      body: BlocBuilder<RequestsBloc, RequestsState>(
        builder: (context, state) {
          if (state is RequestsLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is RequestsError) {
            return EmptyView(
              icon: Icons.wifi_off_rounded,
              title: "Couldn't load requests",
              body: state.message,
              action: FilledButton(
                onPressed: () => context.read<RequestsBloc>().add(LoadRequests()),
                child: const Text('Try again'),
              ),
            );
          }

          if (state is RequestsLoaded) {
            if (state.requests.isEmpty) {
              return EmptyView(
                icon: Icons.campaign_rounded,
                title: 'No Requests Yet',
                body: "Can't find the service you need? Post a request and nearby technicians who offer it will be notified.",
                action: FilledButton.icon(
                  onPressed: () => Navigator.pushNamed(context, '/create-request'),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Post a Request'),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async => context.read<RequestsBloc>().add(LoadRequests()),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
                itemCount: state.requests.length,
                itemBuilder: (context, index) {
                  final req = state.requests[index] as Map<String, dynamic>;
                  return FadeSlideIn(index: index, child: _RequestCard(req: req));
                },
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
      bottomNavigationBar: const BottomNav(currentIndex: 1),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final Map<String, dynamic> req;
  const _RequestCard({required this.req});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = (req['status'] ?? 'pending').toString();
    final category = (req['category'] ?? '').toString();
    final budget = num.tryParse('${req['budget'] ?? 0}') ?? 0;
    final created = DateTime.tryParse('${req['created_at'] ?? ''}')?.toLocal();
    final muted = TextStyle(color: scheme.onSurfaceVariant, fontSize: 13);
    final matched = status == 'matched';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: categoryGradient(category.isEmpty ? 'request' : category, deep: true),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.campaign_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${req['title'] ?? 'Untitled'}', maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(category, maxLines: 1, overflow: TextOverflow.ellipsis, style: muted),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _StatusChip(status: status),
              ],
            ),
            if ((req['description'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('${req['description']}', maxLines: 3, overflow: TextOverflow.ellipsis,
                  style: muted.copyWith(fontSize: 14, height: 1.4)),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: matched ? FixColors.completed.withValues(alpha: 0.1) : scheme.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(matched ? Icons.check_circle_rounded : Icons.notifications_active_outlined,
                      size: 18, color: matched ? FixColors.completed : scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      matched
                          ? 'A matching service was found. Check your notifications.'
                          : "We'll notify you when a technician offers this.",
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                if (budget > 0) ...[
                  Text('Budget ', style: muted),
                  Text(formatMoney(budget), style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(width: 12),
                ],
                if (created != null)
                  Expanded(child: Text('Posted ${created.day}/${created.month}/${created.year}', style: muted))
                else
                  const Spacer(),
                if (req['id'] is int)
                  IconButton(
                    tooltip: 'Delete request',
                    color: scheme.error,
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (d) => AlertDialog(
                          title: const Text('Delete this request?'),
                          content: const Text("You won't be notified about it any more."),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Keep it')),
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
                              onPressed: () => Navigator.pop(d, true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true && context.mounted) {
                        context.read<RequestsBloc>().add(DeleteRequest(req['id'] as int));
                      }
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final matched = status == 'matched';
    final c = matched ? FixColors.completed : FixColors.pending;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: dark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        matched ? 'Matched' : 'Open',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: dark ? Color.lerp(c, Colors.white, 0.35) : Color.lerp(c, Colors.black, 0.35),
        ),
      ),
    );
  }
}
