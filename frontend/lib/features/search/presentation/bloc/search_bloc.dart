import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:frontend/core/error/exceptions.dart';
import 'search_event.dart';
import 'search_state.dart';
import '../../data/repositories/search_repository.dart';

class SearchBloc extends Bloc<SearchEvent, SearchState> {
  final SearchRepository repository;
  String _latestQuery = '';

  SearchBloc(this.repository) : super(SearchInitial()) {
    on<LoadSearchSuggestions>((event, emit) async {
      _latestQuery = '';
      List<String> categories = const [];
      try {
        categories = await repository.categories();
      } catch (_) {
        // Suggestions still work without the live category list.
      }
      if (_latestQuery.isNotEmpty) return; // the user started typing meanwhile
      emit(SearchSuggestionsLoaded(
        suggestions: const [
          'Plumber near me',
          'Emergency electrician',
          'Phone screen repair',
          'Furniture assembly',
          'Fridge not cooling',
        ],
        trending: categories.take(4).toList(),
        categories: categories,
      ));
    });

    on<SearchServices>((event, emit) async {
      final query = event.query.trim();
      if (query.isEmpty) return;
      _latestQuery = query;
      emit(SearchLoading());
      try {
        final searchResult = await repository.search(query);
        // A slower reply to an older query must not replace newer results.
        if (query != _latestQuery) return;
        emit(SearchResultsLoaded(
          results: searchResult.results,
          suggestions: searchResult.suggestions,
        ));
      } catch (e) {
        if (query != _latestQuery) return;
        emit(SearchError(userMessage(e)));
      }
    });

    on<ClearSearch>((event, emit) async {
      add(LoadSearchSuggestions());
    });
  }
}
