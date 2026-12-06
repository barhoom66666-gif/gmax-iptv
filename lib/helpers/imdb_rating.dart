part of 'helpers.dart';

/// Fetches movie ratings from IMDb's public GraphQL endpoint.
///
/// Results are cached in memory and in [SharedPreferences] so a movie is only
/// looked up once. When a rating cannot be found the app falls back to the
/// rating supplied by the IPTV provider.
class ImdbRatingService {
  ImdbRatingService._();

  static final ImdbRatingService instance = ImdbRatingService._();

  static const String _endpoint = 'https://api.graphql.imdb.com/';
  static const String _prefsPrefix = 'imdb_rating_v1_';

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  final Map<String, double?> _memory = {};
  final Map<String, Future<double?>> _pending = {};
  Future<SharedPreferences>? _prefsFuture;

  Future<SharedPreferences> get _preferences =>
      _prefsFuture ??= SharedPreferences.getInstance();

  /// Returns the IMDb score (0-10) for [rawTitle] / [rawYear], or `null`.
  Future<double?> ratingFor(String? rawTitle, String? rawYear) async {
    final raw = (rawTitle ?? '').trim();
    if (raw.isEmpty) return null;

    final parenthesizedYear =
        RegExp(r'\(((?:19|20)\d{2})\)').firstMatch(raw)?.group(1);
    final year = _cleanYear(rawYear) ?? parenthesizedYear;
    final title = _cleanTitle(raw, year);
    if (title.isEmpty) return null;

    final key = '${title.toLowerCase()}|${year ?? ''}';
    if (_memory.containsKey(key)) return _memory[key];

    final prefs = await _preferences;
    final prefKey = '$_prefsPrefix$key';
    if (prefs.containsKey(prefKey)) {
      final stored = prefs.getString(prefKey);
      final value =
          (stored == null || stored == 'none') ? null : double.tryParse(stored);
      _memory[key] = value;
      return value;
    }

    return _pending.putIfAbsent(key, () async {
      try {
        final rating = await _fetchRating(title, year);
        _memory[key] = rating;
        await prefs.setString(
          prefKey,
          rating == null ? 'none' : rating.toString(),
        );
        return rating;
      } catch (e) {
        debugPrint('IMDb rating lookup failed for "$title": $e');
        return null;
      } finally {
        _pending.remove(key);
      }
    });
  }

  Future<double?> _fetchRating(String title, String? year) async {
    final searchTerm = (year == null || year.isEmpty) ? title : '$title $year';
    final query = '''
query {
  mainSearch(first: 8, options: {searchTerm: ${jsonEncode(searchTerm)}, type: TITLE}) {
    edges {
      node {
        entity {
          ... on Title {
            titleText { text }
            releaseYear { year }
            ratingsSummary { aggregateRating }
          }
        }
      }
    }
  }
}
''';

    final response = await _dio.post<dynamic>(
      _endpoint,
      data: {'query': query},
      options: Options(
        contentType: Headers.jsonContentType,
        headers: {
          'Origin': 'https://www.imdb.com',
          'Referer': 'https://www.imdb.com/',
          'x-imdb-client-name': 'imdb-web-next',
          'x-imdb-user-country': 'US',
          'x-imdb-user-language': 'en-US',
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
                  '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        },
        validateStatus: (status) => status != null && status < 500,
      ),
    );

    if (response.statusCode != 200) {
      throw Exception('IMDb request failed (${response.statusCode})');
    }
    final body = response.data;
    if (body is! Map) return null;

    final data = body['data'];
    if (data is! Map) return null;
    final search = data['mainSearch'];
    if (search is! Map) return null;
    final edges = search['edges'];
    if (edges is! List) return null;

    final target = _normalize(title);
    final targetYear = int.tryParse(year ?? '');
    final targetTokens =
        target.split(' ').where((e) => e.isNotEmpty).toSet();

    double? bestRating;
    var bestScore = -1000;

    for (final edge in edges) {
      if (edge is! Map) continue;
      final node = edge['node'];
      if (node is! Map) continue;
      final entity = node['entity'];
      if (entity is! Map) continue;

      final titleText = entity['titleText'];
      final candidateTitle =
          titleText is Map ? (titleText['text']?.toString() ?? '') : '';
      final releaseYear = entity['releaseYear'];
      final candidateYear = releaseYear is Map
          ? int.tryParse(releaseYear['year']?.toString() ?? '')
          : null;
      final ratingsSummary = entity['ratingsSummary'];
      final rawRating =
          ratingsSummary is Map ? ratingsSummary['aggregateRating'] : null;
      final rating = rawRating is num ? rawRating.toDouble() : null;
      if (rating == null || rating <= 0) continue;

      final candidate = _normalize(candidateTitle);
      if (candidate.isEmpty) continue;

      var score = 0;
      if (candidate == target) {
        score += 100;
      } else {
        final candidateTokens =
            candidate.split(' ').where((e) => e.isNotEmpty).toSet();
        score += targetTokens.intersection(candidateTokens).length * 8;
        if (candidate.contains(target) || target.contains(candidate)) {
          score += 20;
        }
      }

      if (targetYear != null && candidateYear != null) {
        final diff = (candidateYear - targetYear).abs();
        if (diff == 0) {
          score += 40;
        } else if (diff <= 1) {
          score += 10;
        } else {
          score -= 15;
        }
      }

      if (score > bestScore) {
        bestScore = score;
        bestRating = rating;
      }
    }

    if (bestScore <= 0) return null;
    return bestRating;
  }

  String _cleanTitle(String raw, String? year) {
    var value = raw
        .replaceAll(RegExp(r'\[[^\]]*\]'), ' ')
        .replaceAll(RegExp(r'\([^)]*\)'), ' ')
        .replaceAll(
          RegExp(
            r'\b(4K|8K|UHD|FHD|HD|SD|CAM|WEB[- ]?DL|BluRay|BRRip|HDRip|HDR|HEVC|x264|x265|AAC|DDP?5\.1)\b',
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    // Remove only the movie's actual release year. Years that are part of the
    // title itself (for example "Blade Runner 2049") must be preserved.
    if (year != null && year.isNotEmpty) {
      final withoutYear =
          value.replaceAll(RegExp('\\b$year\\b'), ' ').trim();
      if (withoutYear.isNotEmpty) {
        value = withoutYear.replaceAll(RegExp(r'\s+'), ' ').trim();
      }
    }
    return value;
  }

  String? _cleanYear(String? raw) {
    if (raw == null) return null;
    final match = RegExp(r'(19|20)\d{2}').firstMatch(raw);
    return match?.group(0);
  }

  String _normalize(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
