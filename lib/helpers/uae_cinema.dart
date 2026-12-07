part of 'helpers.dart';

/// Filters the provider's cinema category against movies that are actually
/// showing in UAE cinemas today.
///
/// The provider category is only a hint: it can contain movies that have
/// already ended or that were never released in the UAE. We read the public
/// "now showing" pages of VOX, Reel and Novo cinemas in the UAE, cache the
/// titles for a few hours, and keep only movies whose titles match.
class UaeCinemaService {
  UaeCinemaService._();

  static final UaeCinemaService instance = UaeCinemaService._();

  static const String _titlesKey = 'uae_cinema_titles_v1';
  static const String _titlesAtKey = 'uae_cinema_titles_at_v1';
  static const Duration _cacheTtl = Duration(hours: 4);

  static const String _mobileUserAgent =
      'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) '
      'AppleWebKit/605.1.15 (KHTML, like Gecko) '
      'Version/17.0 Mobile/15E148 Safari/604.1';

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 25),
      headers: const {
        'User-Agent': _mobileUserAgent,
        'Accept': 'text/html,application/xhtml+xml',
        'Accept-Language': 'en-US,en;q=0.9',
      },
    ),
  );

  List<String>? _memoryTitles;
  DateTime? _memoryAt;
  Future<List<String>>? _inFlight;

  /// Returns [movies] reduced to titles that are currently showing in a UAE
  /// cinema. If the listings cannot be loaded, the original list is returned
  /// so the section is never left empty.
  Future<List<ChannelMovie>> filterNowShowing(
      List<ChannelMovie> movies) async {
    if (movies.isEmpty) return movies;
    final titles = await nowShowingTitles();
    if (titles.isEmpty) return movies;
    final filtered = movies.where((movie) => _isShowing(movie, titles)).toList();
    return filtered.isEmpty ? movies : filtered;
  }

  /// Public now-showing titles, cached in memory and SharedPreferences.
  Future<List<String>> nowShowingTitles({bool force = false}) {
    final existing = _inFlight;
    if (existing != null) return existing;
    final future = _loadTitles(force: force);
    _inFlight = future;
    return future.whenComplete(() {
      _inFlight = null;
    });
  }

  Future<List<String>> _loadTitles({required bool force}) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();

    if (!force) {
      final memory = _memoryTitles;
      final memoryAt = _memoryAt;
      if (memory != null &&
          memory.isNotEmpty &&
          memoryAt != null &&
          now.difference(memoryAt) < _cacheTtl) {
        return memory;
      }

      final savedAt = prefs.getInt(_titlesAtKey);
      final raw = prefs.getString(_titlesKey);
      if (savedAt != null &&
          raw != null &&
          now.difference(DateTime.fromMillisecondsSinceEpoch(savedAt)) <
              _cacheTtl) {
        final cached = _decodeTitles(raw);
        if (cached.isNotEmpty) {
          _memoryTitles = cached;
          _memoryAt = DateTime.fromMillisecondsSinceEpoch(savedAt);
          return cached;
        }
      }
    }

    final fetched = await _fetchTitles();
    if (fetched.isNotEmpty) {
      _memoryTitles = fetched;
      _memoryAt = now;
      await prefs.setString(_titlesKey, jsonEncode(fetched));
      await prefs.setInt(_titlesAtKey, now.millisecondsSinceEpoch);
      return fetched;
    }

    // The network failed: use an expired cache rather than showing movies
    // that may no longer be in cinemas.
    final memory = _memoryTitles;
    if (memory != null && memory.isNotEmpty) return memory;
    final raw = prefs.getString(_titlesKey);
    if (raw != null) {
      final cached = _decodeTitles(raw);
      if (cached.isNotEmpty) return cached;
    }
    return const [];
  }

  Future<List<String>> _fetchTitles() async {
    final sources = await Future.wait([
      _safe(_fetchVox),
      _safe(_fetchReel),
      _safe(_fetchNovo),
    ]);
    final set = <String>{};
    for (final list in sources) {
      for (final title in list) {
        final clean = title.trim();
        if (clean.isNotEmpty) set.add(clean);
      }
    }
    return set.toList();
  }

  Future<List<String>> _safe(Future<List<String>> Function() fetch) async {
    try {
      return await fetch();
    } catch (e) {
      debugPrint('UAE cinema listing error: $e');
      return const [];
    }
  }

  /// VOX's showtimes page contains one <article class="movie-compare"> per
  /// movie that has real showtimes for today. Advance bookings without a
  /// showtime today are not included.
  Future<List<String>> _fetchVox() async {
    final response = await _dio.get<String>(
      'https://uae.voxcinemas.com/showtimes',
      options: Options(responseType: ResponseType.plain),
    );
    final html = response.data ?? '';
    final articles = RegExp(
      r'<article\s+class="movie-compare[^"]*"[^>]*>([\s\S]*?)</article>',
      caseSensitive: false,
    ).allMatches(html);
    final titles = <String>[];
    for (final article in articles) {
      final body = article.group(1) ?? '';
      final heading = RegExp(
        r'<h2[^>]*>([\s\S]*?)</h2>',
        caseSensitive: false,
      ).firstMatch(body);
      if (heading == null) continue;
      final title = _cleanHtml(heading.group(1) ?? '');
      if (title.isNotEmpty) titles.add(title);
    }
    return titles;
  }

  /// Reel Cinemas' card list marks advance bookings and coming-soon titles
  /// explicitly, so those cards are skipped.
  Future<List<String>> _fetchReel() async {
    final response = await _dio.get<String>(
      'https://www.reelcinemas.ae/en/now-showing',
      options: Options(responseType: ResponseType.plain),
    );
    final html = response.data ?? '';
    final cards = RegExp(
      r'<article\s+data-testid="movie-card"[^>]*>([\s\S]*?)</article>',
      caseSensitive: false,
    ).allMatches(html);
    final titles = <String>[];
    for (final card in cards) {
      final body = card.group(1) ?? '';
      if (body.contains('Advance Booking') ||
          body.contains('Releasing on') ||
          body.contains('Coming Soon')) {
        continue;
      }
      final heading = RegExp(
        r'<h3[^>]*>[\s\S]*?<span[^>]*>([\s\S]*?)</span>',
        caseSensitive: false,
      ).firstMatch(body);
      if (heading == null) continue;
      final title = _cleanHtml(heading.group(1) ?? '');
      if (title.isNotEmpty) titles.add(title);
    }
    return titles;
  }

  /// Novo's UAE movie page embeds its movie list as escaped JSON. Movies that
  /// are only available for advance booking, or whose rating is still TBC/TBA,
  /// are coming soon rather than showing now.
  Future<List<String>> _fetchNovo() async {
    final response = await _dio.get<String>(
      'https://uae.novocinemas.com/movies',
      options: Options(responseType: ResponseType.plain),
    );
    final raw = (response.data ?? '').replaceAll(r'\"', '"');
    final movies = RegExp(
      r'"movie_title":"([^"]+)"[\s\S]{0,700}?"movie_rating":"([^"]+)"'
      r'[\s\S]{0,500}?"isAdvanceBookingAvailable":(true|false)',
      caseSensitive: false,
    ).allMatches(raw);
    final titles = <String>[];
    for (final movie in movies) {
      final title = _cleanHtml(movie.group(1) ?? '');
      final rating = (movie.group(2) ?? '').toUpperCase();
      final advance = (movie.group(3) ?? 'false').toLowerCase() == 'true';
      if (title.isEmpty || advance) continue;
      if (rating.contains('TBC') || rating.contains('TBA')) continue;
      titles.add(title);
    }
    return titles;
  }

  List<String> _decodeTitles(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .map((item) => item.toString())
            .where((item) => item.trim().isNotEmpty)
            .toList();
      }
    } catch (_) {
      // Ignore a broken cache entry; the caller will fetch fresh data.
    }
    return const [];
  }

  bool _isShowing(ChannelMovie movie, List<String> showingTitles) {
    final raw = (movie.name ?? movie.title ?? '').trim();
    if (raw.isEmpty) return true;
    // English listings cannot be matched reliably against Arabic titles.
    // Keeping Arabic films is safer than hiding valid local releases.
    if (RegExp(r'[\u0600-\u06FF]').hasMatch(raw)) return true;

    final movieKey = _canonicalTitle(raw);
    if (movieKey.isEmpty) return true;

    for (final showing in showingTitles) {
      final showingKey = _canonicalTitle(showing);
      if (showingKey.isEmpty) continue;
      if (_titleMatches(movieKey, showingKey)) return true;
    }
    return false;
  }

  String _cleanHtml(String input) {
    var text = input.replaceAll(RegExp(r'<[^>]*>'), ' ');
    text = text
        .replaceAll('&amp;', '&')
        .replaceAll('&#39;', "'")
        .replaceAll('&quot;', '"')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
    text = text.replaceAllMapped(RegExp(r'&#x([0-9a-fA-F]+);'), (match) {
      final code = int.tryParse(match.group(1) ?? '', radix: 16);
      return code == null ? match.group(0)! : String.fromCharCode(code);
    });
    text = text.replaceAllMapped(RegExp(r'&#([0-9]+);'), (match) {
      final code = int.tryParse(match.group(1) ?? '');
      return code == null ? match.group(0)! : String.fromCharCode(code);
    });
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  String _canonicalTitle(String input) {
    var text = _cleanHtml(input).toLowerCase();
    text = text.replaceAll('&', ' and ');

    // Parenthesised years, languages, formats and re-release labels.
    text = text.replaceAll(RegExp(r'\([^)]*\)'), ' ');
    text = text.replaceAll(RegExp(r'\[[^\]]*\]'), ' ');

    text = text.replaceAll(
      RegExp(r'\b(re[\s-]?release|rerelease|preview screening|infinity vision|'
          r'imax|4dx|dolby cinema|screenx|atmos|3d|2d)\b'),
      ' ',
    );
    text = text.replaceAll(
      RegExp(r'\b(english|arabic|hindi|malayalam|tamil|telugu|japanese|'
          r'korean)\s*$'),
      ' ',
    );
    text = text.replaceAll(
      RegExp(r'\b(dubbed|subtitled|subbed|sub|dub)\s*$'),
      ' ',
    );

    text = text.replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF]+'), ' ');
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    text = text.replaceFirst(RegExp(r'^(the|a|an)\s+'), '');
    text = text.replaceAll(RegExp(r'\bone\b'), '1');
    text = text.replaceAll(RegExp(r'\btwo\b'), '2');
    text = text.replaceAll(RegExp(r'\bthree\b'), '3');
    return text;
  }

  bool _titleMatches(String movie, String showing) {
    if (movie == showing) return true;

    final movieTokens =
        movie.split(' ').where((token) => token.isNotEmpty).toList();
    final showingTokens =
        showing.split(' ').where((token) => token.isNotEmpty).toList();
    if (movieTokens.isEmpty || showingTokens.isEmpty) return false;

    final shorter =
        movieTokens.length <= showingTokens.length ? movieTokens : showingTokens;
    final longer =
        movieTokens.length <= showingTokens.length ? showingTokens : movieTokens;

    // A single short word must not match a long, different title. This stops
    // e.g. "Dune" from matching "Dune: Part Two" and "Three" from matching
    // "Dune: Part Three".
    if (shorter.length == 1 &&
        longer.length > 2 &&
        shorter.first.length < 6) {
      return false;
    }

    for (final token in shorter) {
      var best = 0.0;
      for (final candidate in longer) {
        final score = _tokenSimilarity(token, candidate);
        if (score > best) best = score;
        if (best >= 1.0) break;
      }
      if (best < 0.82) return false;
    }
    return true;
  }

  double _tokenSimilarity(String a, String b) {
    if (a == b) return 1.0;
    final maxLength = a.length > b.length ? a.length : b.length;
    if (maxLength == 0) return 1.0;
    return 1.0 - (_levenshtein(a, b) / maxLength);
  }

  int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    var previous = List<int>.generate(b.length + 1, (index) => index);
    var current = List<int>.filled(b.length + 1, 0);
    for (var i = 0; i < a.length; i++) {
      current[0] = i + 1;
      for (var j = 0; j < b.length; j++) {
        final cost = a.codeUnitAt(i) == b.codeUnitAt(j) ? 0 : 1;
        final insertion = current[j] + 1;
        final deletion = previous[j + 1] + 1;
        final substitution = previous[j] + cost;
        var best = insertion < deletion ? insertion : deletion;
        if (substitution < best) best = substitution;
        current[j + 1] = best;
      }
      final temp = previous;
      previous = current;
      current = temp;
    }
    return previous[b.length];
  }
}
