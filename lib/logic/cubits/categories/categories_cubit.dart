import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../repository/api/api.dart';
import '../../../repository/models/category.dart';

part 'categories_state.dart';

class CategoriesCubit extends Cubit<CategoriesState> {
  CategoriesCubit() : super(CategoriesState(const [], const [], const []));

  Future<void>? _moviesRefresh;
  DateTime? _lastMoviesRefresh;

  /// Re-fetches movie categories from the provider even when a cached list
  /// already exists. This makes newly added categories (for example
  /// "أفلام تعرض في السينما") appear without a full content update.
  Future<void> refreshMovies({bool force = false}) {
    final existing = _moviesRefresh;
    if (existing != null) return existing;

    final last = _lastMoviesRefresh;
    if (!force &&
        last != null &&
        DateTime.now().difference(last) < const Duration(minutes: 5)) {
      return Future.value();
    }

    final future = _refreshMovies();
    _moviesRefresh = future;
    return future.whenComplete(() {
      _moviesRefresh = null;
      _lastMoviesRefresh = DateTime.now();
    });
  }

  Future<void> _refreshMovies() async {
    try {
      final api = IpTvApi();
      final movies = await api.getCategories("get_vod_categories");
      if (movies.isEmpty) return;
      await ChannelsLocale.saveChannels(movies, "movies");
      emit(CategoriesState(state.lives, movies, state.series));
    } catch (e) {
      debugPrint("refreshMovies error: $e");
    }
  }

  initialCategories() async {
    var lives = await ChannelsLocale.getChannels("lives");
    var movies = await ChannelsLocale.getChannels("movies");
    var series = await ChannelsLocale.getChannels("series");

    if (lives.isEmpty && movies.isEmpty && series.isEmpty) {
      final api = IpTvApi();
      lives = await api.getCategories("get_live_categories");
      if (lives.isNotEmpty) await ChannelsLocale.saveChannels(lives, "lives");
      movies = await api.getCategories("get_vod_categories");
      if (movies.isNotEmpty) await ChannelsLocale.saveChannels(movies, "movies");
      series = await api.getCategories("get_series_categories");
      if (series.isNotEmpty) await ChannelsLocale.saveChannels(series, "series");
    }

    emit(CategoriesState(lives, movies, series));
  }
}
