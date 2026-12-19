import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/search_bloc.dart';
import '../bloc/search_event.dart';
import '../bloc/search_state.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/widgets/fixit_ui.dart';
import '../../../search/data/datasources/search_api.dart';
import '../../../search/data/repositories/search_repository.dart';

class EnhancedSearchScreen extends StatelessWidget {
  final String? initialQuery;

  const EnhancedSearchScreen({super.key, this.initialQuery});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => SearchBloc(
        SearchRepository(SearchApi(ApiClient())),
      )..add(initialQuery != null
          ? SearchServices(initialQuery!)
          : LoadSearchSuggestions()),
      child: EnhancedSearchView(initialQuery: initialQuery),
    );
  }
}

class EnhancedSearchView extends StatefulWidget {
  final String? initialQuery;
  const EnhancedSearchView({super.key, this.initialQuery});

  @override
  State<EnhancedSearchView> createState() => _EnhancedSearchViewState();
}

class _EnhancedSearchViewState extends State<EnhancedSearchView> {
  late final TextEditingController _searchController =
      TextEditingController(text: widget.initialQuery ?? '');
  final FocusNode _searchFocus = FocusNode();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// Waits for a short pause in typing before asking the server.
  void _onChanged(String value) {
    setState(() {}); // show or hide the clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final bloc = context.read<SearchBloc>();
      value.trim().isEmpty ? bloc.add(LoadSearchSuggestions()) : bloc.add(SearchServices(value));
    });
  }

  void _searchFor(String term) {
    _debounce?.cancel();
    _searchController.text = term;
    _searchFocus.unfocus();
    setState(() {});
    context.read<SearchBloc>().add(SearchServices(term));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocus,
              autofocus: widget.initialQuery == null,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Plumbing, phone repair, wiring…',
                prefixIcon: Icon(Icons.search_rounded, color: scheme.onSurfaceVariant),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _debounce?.cancel();
                          _searchController.clear();
                          setState(() {});
                          context.read<SearchBloc>().add(ClearSearch());
                        },
                      ),
              ),
              onChanged: _onChanged,
              onSubmitted: (v) {
                if (v.trim().isNotEmpty) _searchFor(v.trim());
              },
            ),
          ),
          Expanded(
            child: BlocBuilder<SearchBloc, SearchState>(
              builder: (context, state) {
                if (state is SearchLoading || state is SearchInitial) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is SearchError) {
                  return EmptyView(
                    icon: Icons.wifi_off_rounded,
                    title: 'Search failed',
                    body: state.message,
                    action: FilledButton(
                      onPressed: () => _searchController.text.trim().isEmpty
                          ? context.read<SearchBloc>().add(LoadSearchSuggestions())
                          : _searchFor(_searchController.text.trim()),
                      child: const Text('Try again'),
                    ),
                  );
                }
                if (state is SearchSuggestionsLoaded) return _suggestions(context, state);
                if (state is SearchResultsLoaded) return _results(context, state);
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _heading(BuildContext context, IconData icon, String text) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(width: 8),
          Text(text, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }

  Widget _suggestions(BuildContext context, SearchSuggestionsLoaded state) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        if (state.categories.isNotEmpty) ...[
          _heading(context, Icons.grid_view_rounded, 'Browse categories'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 2.4,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: state.categories.length,
            itemBuilder: (context, index) {
              final category = state.categories[index];
              return FadeSlideIn(
                index: index,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: categoryGradient(category),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: PressableScale(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _searchFor(category),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          Icon(_categoryIcon(category), color: Colors.white),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(category,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
        ],
        _heading(context, Icons.lightbulb_outline_rounded, 'Try searching for'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in state.suggestions)
              ActionChip(
                avatar: Icon(Icons.search_rounded, size: 16, color: scheme.primary),
                label: Text(s),
                onPressed: () => _searchFor(s),
              ),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.secondaryContainer.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.tips_and_updates_outlined, color: scheme.primary),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  "Search understands typos and similar words, so \"plumer\" still finds plumbers.",
                  style: TextStyle(height: 1.4, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _results(BuildContext context, SearchResultsLoaded state) {
    final scheme = Theme.of(context).colorScheme;
    if (state.results.isEmpty) {
      return EmptyView(
        icon: Icons.search_off_rounded,
        title: 'No services found',
        body: "Post a request and we'll notify you when a technician offers it.",
        action: FilledButton.icon(
          onPressed: () => Navigator.pushNamed(context, '/create-request'),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Post a request'),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
          child: Text(
            '${state.results.length} ${state.results.length == 1 ? 'result' : 'results'}',
            style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600),
          ),
        ),
        for (var i = 0; i < state.results.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: FadeSlideIn(
              index: i,
              child: FixServiceCard(
                data: ServiceCardData(
                  title: state.results[i].title,
                  description: state.results[i].description,
                  category: state.results[i].category,
                  price: state.results[i].price,
                  rating: state.results[i].rating,
                  workerName: state.results[i].worker.username,
                  distanceKm: state.results[i].distance,
                ),
                onTap: () => Navigator.pushNamed(
                  context,
                  '/service-detail',
                  arguments: state.results[i].id.toString(),
                ),
              ),
            ),
          ),
        if (state.suggestions.isNotEmpty) ...[
          const SizedBox(height: 10),
          _heading(context, Icons.recommend_outlined, 'Related searches'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in state.suggestions) ActionChip(label: Text(s), onPressed: () => _searchFor(s)),
            ],
          ),
        ],
      ],
    );
  }

  IconData _categoryIcon(String category) {
    final c = category.toLowerCase();
    if (c.contains('plumb')) return Icons.plumbing_rounded;
    if (c.contains('electr')) return Icons.electrical_services_rounded;
    if (c.contains('clean')) return Icons.cleaning_services_rounded;
    if (c.contains('carpen') || c.contains('wood')) return Icons.carpenter_rounded;
    if (c.contains('paint')) return Icons.format_paint_rounded;
    if (c.contains('phone') || c.contains('mobile')) return Icons.smartphone_rounded;
    if (c.contains('applian')) return Icons.kitchen_rounded;
    return Icons.handyman_rounded;
  }
}
