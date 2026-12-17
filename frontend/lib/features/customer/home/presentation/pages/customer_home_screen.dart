import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/home_bloc.dart';
import '../bloc/home_event.dart';
import '../bloc/home_state.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/filter_bottom_sheet.dart';
import '../../../../../core/network/api_client.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../../shared/widgets/fixit_ui.dart';
import '../../../../../core/theme/theme_bloc.dart';
import '../../../../../core/theme/theme_event.dart';
import '../../../../../core/theme/theme_state.dart';
import '../../../../services/data/datasources/services_api.dart';
import '../../../../services/data/repositories/services_repository.dart';

class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => HomeBloc(
        ServiceRepository(
          ServiceApi(ApiClient()),
        ),
      )..add(LoadServices()),
      child: const CustomerHomeView(),
    );
  }
}

class CustomerHomeView extends StatelessWidget {
  const CustomerHomeView({super.key});

  void _openFilters(BuildContext context, HomeLoaded state) {
    final homeBloc = context.read<HomeBloc>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => BlocProvider.value(
        value: homeBloc,
        child: FilterBottomSheet(state: state),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<HomeBloc, HomeState>(
          builder: (context, state) {
            if (state is HomeError) {
              return EmptyView(
                icon: Icons.wifi_off_rounded,
                title: "Couldn't load services",
                body: state.message,
                action: FilledButton(
                  onPressed: () => context.read<HomeBloc>().add(LoadServices()),
                  child: const Text('Try again'),
                ),
              );
            }

            final loaded = state is HomeLoaded ? state : null;
            final services = loaded?.filteredServices ?? const [];

            return RefreshIndicator(
              onRefresh: () async => context.read<HomeBloc>().add(LoadServices()),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // Header row
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 16, 4),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        children: [
                          const Expanded(
                            child: Align(alignment: Alignment.centerLeft, child: FixLogo()),
                          ),
                          BlocBuilder<ThemeBloc, ThemeState>(
                            builder: (context, theme) => HeaderIconButton(
                              icon: theme.isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                              tooltip: theme.isDarkMode ? 'Switch to light mode' : 'Switch to dark mode',
                              onPressed: () => context.read<ThemeBloc>().add(ToggleTheme()),
                            ),
                          ),
                          const SizedBox(width: 8),
                          HeaderIconButton(
                            icon: Icons.notifications_none_rounded,
                            tooltip: 'Notifications',
                            onPressed: () => Navigator.pushNamed(context, '/notifications'),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Hero search
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: FadeSlideIn(
                        child: HeroPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Find Services',
                                style: AppTheme.brandHeaderTitleStyle,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'What needs fixing today?',
                                style: TextStyle(
                                  fontFamily: AppTheme.bodyFont,
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () => Navigator.pushNamed(context, '/search'),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.search_rounded, color: Color(0xFF94A3B8)),
                                        const SizedBox(width: 10),
                                        const Expanded(
                                          child: Text(
                                            'Search plumbing, phones, wiring…',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 15),
                                          ),
                                        ),
                                        IconButton.filled(
                                          tooltip: 'Filter services',
                                          onPressed: loaded == null ? null : () => _openFilters(context, loaded),
                                          style: IconButton.styleFrom(
                                            backgroundColor: FixColors.brand,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                          icon: const Icon(Icons.tune_rounded, size: 20),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              InkWell(
                                borderRadius: BorderRadius.circular(99),
                                onTap: () => Navigator.pushReplacementNamed(context, '/ai-guide'),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.auto_awesome_rounded, color: Color(0xFF5EEAD4), size: 18),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'Small fix? Ask the free AI guide',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.arrow_forward_rounded, color: Color(0xFF5EEAD4), size: 16),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Categories
                  if (loaded != null)
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 64,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                          itemCount: loaded.categories.length + 1,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final cat = index == 0 ? 'All' : loaded.categories[index - 1];
                            final selected = cat == loaded.selectedCategory;
                            return ChoiceChip(
                              selected: selected,
                              label: Text(cat),
                              labelStyle: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                              ),
                              onSelected: (_) => context.read<HomeBloc>().add(FilterServices(cat)),
                            );
                          },
                        ),
                      ),
                    ),

                  // Count
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        loaded == null
                            ? 'Finding technicians…'
                            : '${services.length} ${services.length == 1 ? 'service' : 'services'} near you',
                        style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),

                  if (loaded == null)
                    const SliverPadding(
                      padding: EdgeInsets.fromLTRB(16, 4, 16, 120),
                      sliver: SliverToBoxAdapter(child: _CardSkeletons()),
                    )
                  else if (services.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyView(
                        icon: Icons.search_off_rounded,
                        title: 'No services found',
                        body: "Post a request and we'll notify you when a technician offers it.",
                        action: FilledButton.icon(
                          onPressed: () => Navigator.pushNamed(context, '/create-request'),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Post a request'),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                      sliver: SliverList.separated(
                        itemCount: services.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final service = services[index];
                          return FadeSlideIn(
                            index: index,
                            child: FixServiceCard(
                              data: ServiceCardData(
                                title: service.title,
                                description: service.description,
                                category: service.category,
                                price: service.price,
                                rating: service.rating,
                                workerName: service.worker.username,
                                distanceKm: service.distance,
                              ),
                              onTap: () => Navigator.pushNamed(
                                context,
                                '/service-detail',
                                arguments: service.id.toString(),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/create-request'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Post request'),
      ),
      bottomNavigationBar: const BottomNav(currentIndex: 0),
    );
  }
}

class _CardSkeletons extends StatelessWidget {
  const _CardSkeletons();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(8)),
        );
    return Column(
      children: List.generate(
        3,
        (i) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: SectionCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 92,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [bar(180, 16), const SizedBox(height: 10), bar(240, 12), const SizedBox(height: 6), bar(140, 12)],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
