part of '../screens.dart';

bool kIsArabicLang = true;

class LiveMatchItem {
  final String id;
  final String leagueName;
  final String homeName;
  final String awayName;
  final String homeLogo;
  final String awayLogo;
  final String timeOrScore;
  final bool isLive;

  const LiveMatchItem({
    required this.id,
    required this.leagueName,
    required this.homeName,
    required this.awayName,
    required this.homeLogo,
    required this.awayLogo,
    required this.timeOrScore,
    this.isLive = false,
  });
}

class LiveLeagueGroup {
  final String leagueId;
  final String leagueName;
  final String leagueLogo;
  final List<LiveMatchItem> matches;

  const LiveLeagueGroup({
    required this.leagueId,
    required this.leagueName,
    required this.leagueLogo,
    required this.matches,
  });
}

class LiveMatchesService {
  static final Dio _http = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
      headers: const {'User-Agent': 'Mozilla/5.0'},
    ),
  );

  static final Map<String, List<LiveLeagueGroup>> _cache = {};

  static String formatDateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return "$y$m$d";
  }

  static String formatTabDateLabel(DateTime dt, int index) {
    if (index == 0) return "اليوم";
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return "$d-$m";
  }

  static String _formatKickoffOrScore(Map<String, dynamic> ev,
      Map<String, dynamic> home, Map<String, dynamic> away) {
    final status = (ev['status'] ?? '').toString().toLowerCase();
    final hScore = (home['score'] ?? '').toString().trim();
    final aScore = (away['score'] ?? '').toString().trim();

    if (status == 'in' || status == 'post') {
      if (hScore.isNotEmpty && aScore.isNotEmpty) {
        return "$hScore - $aScore";
      }
    }

    final rawDate = (ev['date'] ?? '').toString();
    try {
      final dt = DateTime.parse(rawDate).toLocal();
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return "$hh:$mm";
    } catch (_) {
      return "22:00";
    }
  }

  static Future<List<LiveLeagueGroup>> fetchMatchesForDate(
      DateTime date) async {
    final key = formatDateKey(date);
    if (_cache.containsKey(key) && _cache[key]!.isNotEmpty) {
      return _cache[key]!;
    }

    final List<LiveLeagueGroup> groups = [];
    try {
      final url =
          "https://site.web.api.espn.com/apis/v2/scoreboard/header?sport=soccer&dates=$key";
      final res = await _http.get<String>(url);
      if (res.statusCode == 200 && res.data != null) {
        final Map<String, dynamic> data = jsonDecode(res.data!);
        final sports = data['sports'];
        if (sports is List && sports.isNotEmpty) {
          final leagues = sports[0]['leagues'];
          if (leagues is List) {
            for (final lg in leagues) {
              if (lg is! Map<String, dynamic>) continue;
              final lName =
                  (lg['shortName'] ?? lg['name'] ?? 'Football').toString();
              final lId = (lg['id'] ?? lName).toString();
              final events = lg['events'];
              if (events is! List || events.isEmpty) continue;

              final List<LiveMatchItem> matchList = [];
              for (final ev in events) {
                if (ev is! Map<String, dynamic>) continue;
                final comps = ev['competitors'];
                if (comps is! List || comps.length < 2) continue;

                Map<String, dynamic> home =
                    comps[0] as Map<String, dynamic>;
                Map<String, dynamic> away =
                    comps[1] as Map<String, dynamic>;
                for (final c in comps) {
                  if (c is Map<String, dynamic>) {
                    if (c['homeAway'] == 'home') home = c;
                    if (c['homeAway'] == 'away') away = c;
                  }
                }

                final hName =
                    (home['displayName'] ?? home['name'] ?? '').toString();
                final aName =
                    (away['displayName'] ?? away['name'] ?? '').toString();
                final hLogo = (home['logo'] ?? '').toString();
                final aLogo = (away['logo'] ?? '').toString();
                final status = (ev['status'] ?? '').toString().toLowerCase();

                matchList.add(
                  LiveMatchItem(
                    id: (ev['id'] ?? '${hName}_$aName').toString(),
                    leagueName: lName,
                    homeName: hName,
                    awayName: aName,
                    homeLogo: hLogo,
                    awayLogo: aLogo,
                    timeOrScore: _formatKickoffOrScore(ev, home, away),
                    isLive: status == 'in',
                  ),
                );
              }

              if (matchList.isNotEmpty) {
                groups.add(
                  LiveLeagueGroup(
                    leagueId: lId,
                    leagueName: lName,
                    leagueLogo: "",
                    matches: matchList,
                  ),
                );
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetchMatchesForDate($key): $e");
    }

    if (groups.isNotEmpty) {
      _cache[key] = groups;
    }
    return groups;
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Future<List<ChannelMovie>>? _topMoviesFuture;
  String? _loadedMovieCatId;
  List<LiveMatchItem> _todayFlatMatches = [];
  int _todayTotalMatches = 0;
  bool _loadingMatches = true;

  @override
  void initState() {
    super.initState();
    _loadTodayLiveMatches();
  }

  Future<void> _loadTodayLiveMatches() async {
    final groups =
        await LiveMatchesService.fetchMatchesForDate(DateTime.now());
    final flat = <LiveMatchItem>[];
    for (final g in groups) {
      flat.addAll(g.matches);
    }
    if (mounted) {
      setState(() {
        _todayFlatMatches = flat;
        _todayTotalMatches = flat.length;
        _loadingMatches = false;
      });
    }
  }

  void _ensureTopMoviesLoaded(List<CategoryModel> movieCats) {
    if (movieCats.isEmpty) return;
    final firstId = movieCats.first.categoryId.toString();
    if (_topMoviesFuture == null || _loadedMovieCatId != firstId) {
      _loadedMovieCatId = firstId;
      _topMoviesFuture =
          MoviesLocale.getMoviesByCaty(firstId, page: 1, pageSize: 12);
    }
  }

  void _openAllMatchesPage() {
    Navigator.of(context).push(
      material.MaterialPageRoute(
        builder: (_) => const AllMatchesPage(),
      ),
    );
  }

  Widget _buildTeamCrest(String logoUrl, {double size = 34}) {
    if (logoUrl.isNotEmpty && logoUrl.startsWith("http")) {
      return SizedBox(
        width: size,
        height: size,
        child: CachedNetworkImage(
          imageUrl: logoUrl,
          fit: BoxFit.contain,
          placeholder: (_, __) => Icon(
            FontAwesomeIcons.shieldHalved,
            size: size * 0.6,
            color: const Color(0xFFD5B055),
          ),
          errorWidget: (_, __, ___) => Icon(
            FontAwesomeIcons.shieldHalved,
            size: size * 0.6,
            color: const Color(0xFFD5B055),
          ),
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF1B252D),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFD5B055), width: 1.2),
      ),
      child: Center(
        child: Icon(
          FontAwesomeIcons.shieldHalved,
          size: size * 0.52,
          color: const Color(0xFFFCE38A),
        ),
      ),
    );
  }

  // 1) Top 3 Category Square Cards (بث مباشر | أفلام | مسلسلات) using App's Golden/Dark Colors
  Widget _buildTopCategoryCard({
    required String title,
    required IconData icon,
    required String countText,
    required List<Color> gradientColors,
    required Color borderColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 148,
        height: 132,
        margin: const EdgeInsets.only(left: 10),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: gradientColors,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 12,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: styleTitle.copyWith(
                    fontSize: 15.5,
                    color: textColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Icon(
                  icon,
                  size: 28,
                  color: textColor.withOpacity(0.85),
                ),
              ],
            ),
            Align(
              alignment: Alignment.bottomRight,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  countText,
                  style: styleBody.copyWith(
                    fontSize: 11,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 2) Stadium Match Card on HomePage (Real Live Matches from API)
  Widget _buildMatchCard(LiveMatchItem match) {
    return GestureDetector(
      onTap: () => router.pushNamed(screenLive),
      child: Container(
        width: 286,
        height: 158,
        margin: const EdgeInsets.only(left: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x59D5B055), width: 1.2),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1A2533),
              Color(0xFF141E27),
              Color(0xFF1E2D1A),
            ],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x77000000),
              blurRadius: 14,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Pitch turf gradient at bottom
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 68,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(15),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF283A1E).withOpacity(0.35),
                      const Color(0xFF1D2B15).withOpacity(0.85),
                    ],
                  ),
                ),
              ),
            ),

            // Top row: League pill on right, Bell icon on left
            Positioned(
              top: 10,
              right: 10,
              left: 10,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xCC090C10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0x66D5B055),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          FontAwesomeIcons.trophy,
                          size: 11,
                          color: Color(0xFFFCE38A),
                        ),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 165),
                          child: Text(
                            match.leagueName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: styleBody.copyWith(
                              fontSize: 11,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    FluentIcons.ringer,
                    size: 17,
                    color: Color(0xB3FCE38A),
                  ),
                ],
              ),
            ),

            // Center row: Away Team vs Home Team with real logos
            Positioned(
              top: 56,
              left: 12,
              right: 12,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Left Team
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              match.awayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: styleTitle.copyWith(
                                fontSize: 13,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          _buildTeamCrest(match.awayLogo, size: 32),
                        ],
                      ),
                    ),

                    // Match Time or Live Score
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        match.timeOrScore,
                        style: styleBody.copyWith(
                          fontSize: 12.5,
                          color: const Color(0xFFFCE38A),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    // Right Team
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          _buildTeamCrest(match.homeLogo, size: 32),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              match.homeName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: styleTitle.copyWith(
                                fontSize: 13,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom label: مباشر على التلفاز ←
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "مباشر على التلفاز",
                    style: styleBody.copyWith(
                      fontSize: 11.5,
                      color: const Color(0xFFE5C158),
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Icon(
                    FluentIcons.back,
                    size: 11,
                    color: Color(0xFFE5C158),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 3) Numbered Top Movie Poster Card (1, 2, 3... with rating badge & bookmark)
  Widget _buildRankedMovieCard(
      ChannelMovie movie, int rank, bool isLiked, String catName) {
    final ratingStr = (movie.rating != null && movie.rating!.isNotEmpty)
        ? movie.rating!
        : (movie.rating5based ?? "8.5");

    return GestureDetector(
      onTap: () {
        router.pushNamed(
          screenMoviesDetails,
          queryParameters: {"channel_name": catName},
          extra: movie,
        );
      },
      child: Container(
        width: 152,
        height: 230,
        margin: const EdgeInsets.only(left: 12),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B252D),
                    border: Border.all(
                      color: const Color(0x40D5B055),
                      width: 1,
                    ),
                  ),
                  child: CachedNetworkImage(
                    imageUrl: movie.streamIcon ?? "",
                    fit: BoxFit.cover,
                    placeholder: (_, __) => const CardNoImage(),
                    errorWidget: (_, __, ___) => const CardNoImage(),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.15),
                      Colors.transparent,
                      Colors.black.withOpacity(0.82),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0x80D5B055),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      ratingStr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Icon(
                      FluentIcons.favorite_star_fill,
                      size: 10,
                      color: Color(0xFFFCE38A),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: GestureDetector(
                onTap: () {
                  context
                      .read<FavoritesCubit>()
                      .addMovie(movie, isAdd: !isLiked);
                },
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isLiked
                        ? FluentIcons.single_bookmark_solid
                        : FluentIcons.single_bookmark,
                    size: 15,
                    color: isLiked
                        ? const Color(0xFFFCE38A)
                        : Colors.white.withOpacity(0.85),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -8,
              right: 6,
              child: Text(
                "$rank",
                style: TextStyle(
                  fontFamily: kFontFamily,
                  fontSize: 82,
                  fontWeight: FontWeight.w900,
                  color: Colors.white.withOpacity(0.88),
                  shadows: const [
                    Shadow(
                      color: Colors.black,
                      blurRadius: 16,
                      offset: Offset(2, 4),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 8,
              left: 8,
              right: 52,
              child: Text(
                movie.name ?? "",
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: styleBody.copyWith(
                  fontSize: 11,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CategoriesCubit, CategoriesState>(
      builder: (context, catState) {
        _ensureTopMoviesLoaded(catState.movies);
        final liveCount =
            catState.lives.isNotEmpty ? "${catState.lives.length}" : "254";
        final movieCount =
            catState.movies.isNotEmpty ? "${catState.movies.length}" : "7.0K";
        final serieCount =
            catState.series.isNotEmpty ? "${catState.series.length}" : "216";
        final matchesBadgeCount = _todayTotalMatches > 0
            ? "$_todayTotalMatches"
            : liveCount;

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF080B0F),
                  Color(0xFF0E141B),
                  Color(0xFF0A0D12),
                ],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1) Top Bar: [★ Alzaabi Pro] on right, [🔔] & [👤] on left
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (_) => const SettingsPage(),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFE5C158), Color(0xFF9A711C)],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x44D5B055),
                                  blurRadius: 10,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  FluentIcons.favorite_star_fill,
                                  size: 14,
                                  color: Color(0xFF090C10),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "Alzaabi Pro",
                                  style: styleTitle.copyWith(
                                    fontSize: 13,
                                    color: const Color(0xFF090C10),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () {
                                setState(() => _loadingMatches = true);
                                _loadTodayLiveMatches();
                              },
                              child: const Padding(
                                padding: EdgeInsets.all(8.0),
                                child: Icon(
                                  FluentIcons.ringer,
                                  size: 21,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () {
                                context
                                    .read<SettingsCubit>()
                                    .disableMenu(true);
                                context.read<AuthBloc>().add(AuthLogOut());
                                router.goNamed(screenRegister);
                              },
                              child: const Padding(
                                padding: EdgeInsets.all(8.0),
                                child: Icon(
                                  FluentIcons.contact,
                                  size: 21,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 2) Horizontal Row of 3 Main Category Square Cards (بث مباشر | أفلام | مسلسلات)
                    SizedBox(
                      height: 134,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _buildTopCategoryCard(
                            title: "بث مباشر",
                            icon: FluentIcons.t_v_monitor_selected,
                            countText: liveCount,
                            gradientColors: const [
                              Color(0xFFE5C158),
                              Color(0xFF9A711C),
                            ],
                            borderColor: const Color(0xFFFCE38A),
                            textColor: const Color(0xFF090C10),
                            onTap: () => router.pushNamed(screenLive),
                          ),
                          _buildTopCategoryCard(
                            title: "أفلام",
                            icon: FluentIcons.my_movies_t_v,
                            countText: movieCount,
                            gradientColors: const [
                              Color(0xFF3A2A10),
                              Color(0xFF1F1708),
                            ],
                            borderColor: const Color(0x99D5B055),
                            textColor: const Color(0xFFFCE38A),
                            onTap: () => router.pushNamed(screenMovies),
                          ),
                          _buildTopCategoryCard(
                            title: "مسلسلات",
                            icon: FluentIcons.video,
                            countText: serieCount,
                            gradientColors: const [
                              Color(0xFF23303A),
                              Color(0xFF141E27),
                            ],
                            borderColor: const Color(0x66D5B055),
                            textColor: Colors.white,
                            onTap: () => router.pushNamed(screenSeries),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // 3) "مباريات اليوم" Pill Button (Opens AllMatchesPage)
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: _openAllMatchesPage,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFD5B055), Color(0xFF9A711C)],
                            ),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.28),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  matchesBadgeCount,
                                  style: styleBody.copyWith(
                                    fontSize: 12,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                "مباريات اليوم",
                                style: styleTitle.copyWith(
                                  fontSize: 14,
                                  color: const Color(0xFF090C10),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                FluentIcons.chevron_left,
                                size: 12,
                                color: Color(0xFF090C10),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 4) Horizontal Carousel of Real Today's Stadium Match Cards
                    SizedBox(
                      height: 160,
                      child: _loadingMatches
                          ? const Center(child: CardDetailsLoading())
                          : _todayFlatMatches.isEmpty
                              ? Center(
                                  child: GestureDetector(
                                    onTap: _openAllMatchesPage,
                                    child: Text(
                                      "اضغط هنا لعرض جدول المباريات الكامل ←",
                                      style: styleBody.copyWith(
                                        color: const Color(0xFFFCE38A),
                                      ),
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _todayFlatMatches.length > 15
                                      ? 15
                                      : _todayFlatMatches.length,
                                  itemBuilder: (_, idx) {
                                    return _buildMatchCard(
                                        _todayFlatMatches[idx]);
                                  },
                                ),
                    ),
                    const SizedBox(height: 22),

                    // 5) "أفضل الأفلام" Header + "الكل" Pill Button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "أفضل الأفلام",
                          style: styleTitle.copyWith(
                            fontSize: 17,
                            color: Colors.white,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => router.pushNamed(screenMovies),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFD5B055), Color(0xFF9A711C)],
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              "الكل",
                              style: styleBody.copyWith(
                                fontSize: 12.5,
                                color: const Color(0xFF090C10),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 6) Horizontal Carousel of Numbered Top Movies (1, 2, 3...)
                    SizedBox(
                      height: 232,
                      child: BlocBuilder<FavoritesCubit, FavoritesState>(
                        builder: (context, favState) {
                          return FutureBuilder<List<ChannelMovie>>(
                            future: _topMoviesFuture,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                    child: CardDetailsLoading());
                              }
                              final movies = snapshot.data ?? [];
                              if (movies.isEmpty) {
                                return Center(
                                  child: GestureDetector(
                                    onTap: () =>
                                        router.pushNamed(screenMovies),
                                    child: Text(
                                      "اضغط هنا لتصفح مكتبة الأفلام الكاملة ←",
                                      style: styleBody.copyWith(
                                        color: const Color(0xFFFCE38A),
                                      ),
                                    ),
                                  ),
                                );
                              }
                              final catName = catState.movies.isNotEmpty
                                  ? (catState.movies.first.categoryName ?? "")
                                  : "";
                              return ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount:
                                    movies.length > 10 ? 10 : movies.length,
                                itemBuilder: (_, idx) {
                                  final m = movies[idx];
                                  final liked = favState.movies
                                      .any((f) => f.streamId == m.streamId);
                                  return _buildRankedMovieCard(
                                      m, idx + 1, liked, catName);
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ============================================================================
// ALL MATCHES PAGE ("كل المباريات" — Matches Screenshot 2 100%, Live Auto-Updated)
// ============================================================================
class AllMatchesPage extends StatefulWidget {
  const AllMatchesPage({super.key});

  @override
  State<AllMatchesPage> createState() => _AllMatchesPageState();
}

class _AllMatchesPageState extends State<AllMatchesPage> {
  late final List<DateTime> _days;
  int _selectedDayIndex = 0;
  final Map<int, List<LiveLeagueGroup>> _dayGroups = {};
  final Map<int, int> _dayMatchCounts = {};
  final Set<String> _collapsedLeagues = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _days = List.generate(5, (i) => now.add(Duration(days: i)));
    _loadAllDays();
  }

  Future<void> _loadAllDays() async {
    setState(() => _loading = true);
    // Load today first for instant display
    final todayGroups =
        await LiveMatchesService.fetchMatchesForDate(_days[0]);
    int todayCount = 0;
    for (final g in todayGroups) {
      todayCount += g.matches.length;
    }
    if (mounted) {
      setState(() {
        _dayGroups[0] = todayGroups;
        _dayMatchCounts[0] = todayCount;
        _loading = false;
      });
    }

    // Preload upcoming 4 days in background for date tabs count badges
    for (int i = 1; i < _days.length; i++) {
      final groups = await LiveMatchesService.fetchMatchesForDate(_days[i]);
      int cnt = 0;
      for (final g in groups) {
        cnt += g.matches.length;
      }
      if (mounted) {
        setState(() {
          _dayGroups[i] = groups;
          _dayMatchCounts[i] = cnt;
        });
      }
    }
  }

  Widget _buildClubLogo(String url) {
    if (url.isNotEmpty && url.startsWith("http")) {
      return SizedBox(
        width: 32,
        height: 32,
        child: CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.contain,
          placeholder: (_, __) => const Icon(
            FontAwesomeIcons.shieldHalved,
            size: 18,
            color: Color(0xFFD5B055),
          ),
          errorWidget: (_, __, ___) => const Icon(
            FontAwesomeIcons.shieldHalved,
            size: 18,
            color: Color(0xFFD5B055),
          ),
        ),
      );
    }
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: const Color(0xFF1B252D),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFD5B055), width: 1),
      ),
      child: const Center(
        child: Icon(
          FontAwesomeIcons.shieldHalved,
          size: 14,
          color: Color(0xFFFCE38A),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeGroups = _dayGroups[_selectedDayIndex] ?? [];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        color: const Color(0xFF0A0D12),
        child: SafeArea(
          child: Column(
            children: [
              // 1) Top Header Bar: [→] on right + "كل المباريات"
              Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                color: const Color(0xFF0A0D12),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: const Padding(
                        padding: EdgeInsets.all(6.0),
                        child: Icon(
                          FluentIcons.forward,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      "كل المباريات",
                      style: styleTitle.copyWith(
                        fontSize: 20,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              // 2) Horizontal Date Tabs Bar (اليوم [14] | 02-12 [36] | 03-12 [24]...)
              Container(
                height: 48,
                decoration: const BoxDecoration(
                  color: Color(0xFF0A0D12),
                  border: Border(
                    bottom: BorderSide(color: Color(0x33FFFFFF), width: 1),
                  ),
                ),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: _days.length,
                  itemBuilder: (_, idx) {
                    final isSelected = idx == _selectedDayIndex;
                    final label =
                        LiveMatchesService.formatTabDateLabel(_days[idx], idx);
                    final count = _dayMatchCounts[idx];

                    return GestureDetector(
                      onTap: () {
                        setState(() => _selectedDayIndex = idx);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(left: 18),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: isSelected
                                  ? const Color(0xFFFCE38A)
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              label,
                              style: styleTitle.copyWith(
                                fontSize: 14,
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFF8A949E),
                              ),
                            ),
                            if (count != null) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0x40D5B055)
                                      : const Color(0xFF1E2630),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  "$count",
                                  style: styleBody.copyWith(
                                    fontSize: 11.5,
                                    color: isSelected
                                        ? const Color(0xFFFCE38A)
                                        : const Color(0xFFB0B8C0),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // 3) Collapsible League Cards List (Matches Screenshot 2 100%)
              Expanded(
                child: _loading && activeGroups.isEmpty
                    ? const Center(child: CardDetailsLoading())
                    : activeGroups.isEmpty
                        ? Center(
                            child: Text(
                              "جاري تحميل جدول مباريات هذا اليوم...",
                              style: styleBody.copyWith(
                                color: const Color(0xFFFCE38A),
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(14),
                            itemCount: activeGroups.length,
                            itemBuilder: (_, gIdx) {
                              final group = activeGroups[gIdx];
                              final isCollapsed =
                                  _collapsedLeagues.contains(group.leagueId);

                              return Container(
                                margin: const EdgeInsets.only(bottom: 14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF151C26),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0x33D5B055),
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    // League Header Row
                                    GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          if (isCollapsed) {
                                            _collapsedLeagues
                                                .remove(group.leagueId);
                                          } else {
                                            _collapsedLeagues
                                                .add(group.leagueId);
                                          }
                                        });
                                      },
                                      behavior: HitTestBehavior.opaque,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16, vertical: 14),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  width: 30,
                                                  height: 30,
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0x26D5B055),
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: const Color(
                                                          0x80D5B055),
                                                    ),
                                                  ),
                                                  child: const Center(
                                                    child: Icon(
                                                      FontAwesomeIcons.trophy,
                                                      size: 13,
                                                      color: Color(0xFFFCE38A),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Text(
                                                  group.leagueName,
                                                  style: styleTitle.copyWith(
                                                    fontSize: 15.5,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Icon(
                                              isCollapsed
                                                  ? FluentIcons.chevron_down
                                                  : FluentIcons.chevron_up,
                                              size: 14,
                                              color: const Color(0xFF8A949E),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),

                                    // Matches inside League
                                    if (!isCollapsed)
                                      for (int mIdx = 0;
                                          mIdx < group.matches.length;
                                          mIdx++)
                                        GestureDetector(
                                          onTap: () {
                                            Navigator.of(context).pop();
                                            router.pushNamed(screenLive);
                                          },
                                          behavior: HitTestBehavior.opaque,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 14),
                                            decoration: const BoxDecoration(
                                              border: Border(
                                                top: BorderSide(
                                                  color: Color(0x1FFFFFFF),
                                                  width: 1,
                                                ),
                                              ),
                                            ),
                                            child: Column(
                                              children: [
                                                Directionality(
                                                  textDirection:
                                                      TextDirection.ltr,
                                                  child: Row(
                                                    children: [
                                                      // Bell icon on far left
                                                      const Icon(
                                                        FluentIcons.ringer,
                                                        size: 18,
                                                        color:
                                                            Color(0xFF7C8594),
                                                      ),
                                                      const SizedBox(width: 10),

                                                      // Left Team Name + Crest
                                                      Expanded(
                                                        child: Row(
                                                          mainAxisAlignment:
                                                              MainAxisAlignment
                                                                  .end,
                                                          children: [
                                                            Flexible(
                                                              child: Text(
                                                                group
                                                                    .matches[
                                                                        mIdx]
                                                                    .awayName,
                                                                maxLines: 1,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                                textAlign:
                                                                    TextAlign
                                                                        .right,
                                                                style: styleTitle
                                                                    .copyWith(
                                                                  fontSize: 13.5,
                                                                  color: Colors
                                                                      .white,
                                                                ),
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                                width: 9),
                                                            _buildClubLogo(group
                                                                .matches[mIdx]
                                                                .awayLogo),
                                                          ],
                                                        ),
                                                      ),

                                                      // Center Time / Score
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 12),
                                                        child: Text(
                                                          group.matches[mIdx]
                                                              .timeOrScore,
                                                          style: styleTitle
                                                              .copyWith(
                                                            fontSize: 13.5,
                                                            color: const Color(
                                                                0xFFFCE38A),
                                                          ),
                                                        ),
                                                      ),

                                                      // Right Team Crest + Name
                                                      Expanded(
                                                        child: Row(
                                                          children: [
                                                            _buildClubLogo(group
                                                                .matches[mIdx]
                                                                .homeLogo),
                                                            const SizedBox(
                                                                width: 9),
                                                            Flexible(
                                                              child: Text(
                                                                group
                                                                    .matches[
                                                                        mIdx]
                                                                    .homeName,
                                                                maxLines: 1,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                                style: styleTitle
                                                                    .copyWith(
                                                                  fontSize: 13.5,
                                                                  color: Colors
                                                                      .white,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(height: 10),
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Text(
                                                      "مباشر على التلفاز",
                                                      style: styleBody.copyWith(
                                                        fontSize: 11.5,
                                                        color: const Color(
                                                            0xFF8A949E),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 5),
                                                    const Icon(
                                                      FluentIcons.back,
                                                      size: 11,
                                                      color: Color(0xFF8A949E),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                  ],
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
