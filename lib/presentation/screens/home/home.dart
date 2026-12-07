part of '../screens.dart';

bool kIsArabicLang = true;

/// Normalizes provider category names so small spelling/Unicode differences
/// do not stop us from finding the cinema category.
String _normalizeCategoryName(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[\u200b-\u200f\u202a-\u202e\u2060\ufeff]'), '')
    .replaceAll('أ', 'ا')
    .replaceAll('إ', 'ا')
    .replaceAll('آ', 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll(RegExp(r'[^\u0600-\u06FFa-z0-9]+'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// True for names that explicitly describe currently-showing cinema movies.
/// Generic names such as "سينما" are intentionally excluded: they may point
/// at a classic-cinema category and should trigger a fresh category fetch.
bool _isStrongCinemaName(String value) {
  final n = _normalizeCategoryName(value);
  return n.contains('افلام تعرض في السينما') ||
      n.contains('تعرض في السينما') ||
      n.contains('افلام تعرض') ||
      n.contains('تعرض حاليا') ||
      n.contains('قاعات السينما') ||
      n.contains('افلام السينما') ||
      n.contains('now playing') ||
      n.contains('now showing') ||
      n.contains('in theaters') ||
      n.contains('in cinemas') ||
      n.contains('cinema movies') ||
      n.contains('box office') ||
      n.contains('boxoffice');
}

/// Finds the provider category that represents movies currently in cinemas.
/// Falls back to the first movie category when the provider uses a different
/// naming scheme.
CategoryModel? _findCinemaCategory(List<CategoryModel> categories) {
  if (categories.isEmpty) return null;

  String norm(String value) => _normalizeCategoryName(value);

  const prioritized = [
    'افلام تعرض في السينما',
    'تعرض في السينما',
    'افلام تعرض',
    'تعرض حاليا',
    'افلام السينما',
    'قاعات السينما',
    'now playing',
    'now showing',
    'in theaters',
    'in cinemas',
    'cinema movies',
    'theater',
    'theatre',
    'box office',
    'boxoffice',
    'السينما',
    'سينما',
    'cinema',
  ];

  final names = categories.map((c) => norm(c.categoryName ?? '')).toList();
  for (final key in prioritized) {
    for (var i = 0; i < names.length; i++) {
      if (names[i].contains(key)) return categories[i];
    }
  }

  // Last resort: accept a category that mentions both movies and cinema even
  // when the provider uses a different word order.
  for (var i = 0; i < names.length; i++) {
    final name = names[i];
    if (name.contains('افلام') && name.contains('سينما')) {
      return categories[i];
    }
    if (name.contains('movie') &&
        (name.contains('cinema') || name.contains('theater'))) {
      return categories[i];
    }
  }
  return null;
}

/// Loads the provider's cinema category, then keeps only movies that are
/// currently showing in a UAE cinema. Fetching the full category first is
/// important: the provider often puts movies that already ended at the top.
Future<List<ChannelMovie>> _loadCinemaNowShowing(
  String categoryId, {
  int limit = 90,
}) async {
  try {
    final all = await MoviesLocale.getMoviesByCaty(categoryId);
    final filtered = await UaeCinemaService.instance.filterNowShowing(all);
    if (limit > 0 && filtered.length > limit) {
      return filtered.take(limit).toList();
    }
    return filtered;
  } catch (e) {
    debugPrint('Cinema now-showing filter error: $e');
    return MoviesLocale.getMoviesByCaty(
      categoryId,
      page: 1,
      pageSize: limit,
    );
  }
}

class LiveMatchItem {
  final String id;
  final String leagueName;
  final String homeName;
  final String awayName;
  final String homeLogo;
  final String awayLogo;
  final String timeOrScore;
  final bool isLive;
  final DateTime? kickoff;

  const LiveMatchItem({
    required this.id,
    required this.leagueName,
    required this.homeName,
    required this.awayName,
    required this.homeLogo,
    required this.awayLogo,
    required this.timeOrScore,
    this.isLive = false,
    this.kickoff,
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
    if (index == 0) return tr("اليوم");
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
                DateTime? kickoff;
                final rawDate = (ev['date'] ?? '').toString();
                if (rawDate.isNotEmpty) {
                  kickoff = DateTime.tryParse(rawDate)?.toLocal();
                }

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
                    kickoff: kickoff,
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

Future<bool> toggleMatchReminder(LiveMatchItem match) async {
  final service = NotificationService.instance;

  if (service.hasReminder(match.id)) {
    await service.cancelMatchReminder(match.id);
    showSoftToast(tr("تم إلغاء تذكير المباراة"));
    return true;
  }

  final kickoff = match.kickoff;
  if (kickoff == null) {
    showWarningToast(tr("موعد المباراة غير متاح حاليًا"));
    return false;
  }

  final minutes = await service.reminderMinutes;
  final when = kickoff.subtract(Duration(minutes: minutes));
  if (!when.isAfter(DateTime.now())) {
    showWarningToast(tr("المباراة قريبة جدًا أو بدأت بالفعل"));
    return false;
  }

  final ok = await service.scheduleMatchReminder(
    matchId: match.id,
    title: "${match.homeName} × ${match.awayName}",
    body: AppLanguage.isArabic
        ? "${match.leagueName} — تبدأ الساعة ${match.timeOrScore}"
        : "${match.leagueName} — Kick-off ${match.timeOrScore}",
    matchTime: kickoff,
    minutesBefore: minutes,
  );

  if (ok) {
    showSoftToast(AppLanguage.isArabic
        ? "سيتم تذكيرك قبل المباراة بـ $minutes دقيقة"
        : "You will be reminded $minutes minutes before the match");
  } else {
    showWarningToast(tr("يرجى السماح بالإشعارات من إعدادات الهاتف"));
  }
  return ok;
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Future<List<ChannelMovie>>? _topMoviesFuture;
  Future<List<ChannelMovie>>? _recentMoviesFuture;
  String? _loadedMovieCatId;
  String? _loadedRecentCatId;
  String _topMovieCatName = "";
  String _recentMovieCatName = "";
  bool _requestedFreshCategories = false;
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

  Future<void> _toggleMatchReminder(LiveMatchItem match) async {
    final changed = await toggleMatchReminder(match);
    if (changed && mounted) setState(() {});
  }

  String _formatReminderDate(DateTime? when) {
    if (when == null) return "";
    final hh = when.hour.toString().padLeft(2, '0');
    final mm = when.minute.toString().padLeft(2, '0');
    return "${when.day}/${when.month} — $hh:$mm";
  }

  Future<void> _showRemindersDialog() async {
    final service = NotificationService.instance;
    await service.init();
    final minutes = await service.reminderMinutes;
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final reminders = service.scheduledReminders;
            return Directionality(
              textDirection: AppLanguage.direction,
              child: Center(
                child: Container(
                  width: 340,
                  constraints: const BoxConstraints(maxHeight: 500),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppPalette.dialog,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0x33D5B055),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            FluentIcons.ringer,
                            size: 18,
                            color: Color(0xFFFCE38A),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            tr("تذكيرات المباريات"),
                            style: styleTitle.copyWith(
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: () => Navigator.of(dialogContext).pop(),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                FluentIcons.chrome_close,
                                size: 14,
                                color: Color(0xFF8A949E),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        AppLanguage.isArabic
                            ? "يصلك إشعار قبل $minutes دقيقة من كل مباراة تحددها."
                            : "You will be notified $minutes minutes before every match you select.",
                        style: styleBody.copyWith(
                          fontSize: 11.5,
                          color: AppPalette.subtext,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (reminders.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          child: Text(
                            tr("لا توجد تذكيرات محفوظة.\nاضغط على أيقونة الجرس في أي مباراة لإضافتها."),
                            textAlign: TextAlign.center,
                            style: styleBody.copyWith(
                              fontSize: 12.5,
                              color: const Color(0xB3FFFFFF),
                            ),
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: reminders.length,
                            itemBuilder: (_, i) {
                              final r = reminders[i];
                              final when =
                                  DateTime.tryParse(r["when"].toString());
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF181E27),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0x1FFFFFFF),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            r["title"].toString(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: styleBody.copyWith(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                          if ((r["body"] ?? "")
                                              .toString()
                                              .isNotEmpty) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              r["body"].toString(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: styleBody.copyWith(
                                                fontSize: 10.5,
                                                color: const Color(0xFFB0B8C0),
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 3),
                                          Text(
                                            AppLanguage.isArabic
                                                ? "التذكير: ${_formatReminderDate(when)}"
                                                : "Reminder: ${_formatReminderDate(when)}",
                                            style: styleBody.copyWith(
                                              fontSize: 10.5,
                                              color: AppPalette.goldText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () async {
                                        await service.cancelMatchReminder(
                                            r["matchId"].toString());
                                        setDialogState(() {});
                                        if (mounted) setState(() {});
                                      },
                                      child: const Padding(
                                        padding: EdgeInsets.all(6),
                                        child: Icon(
                                          FluentIcons.delete,
                                          size: 14,
                                          color: Color(0xFFFF6B6B),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () async {
                                final ok =
                                    await service.showTestNotification();
                                if (!ok) {
                                  showWarningToast(
                                      tr("يرجى السماح بالإشعارات أولًا"));
                                }
                              },
                              child: Container(
                                height: 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF181E27),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0x33D5B055),
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    tr("تجربة إشعار"),
                                    style: styleBody.copyWith(
                                      fontSize: 12,
                                      color: const Color(0xFFFCE38A),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (reminders.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: GestureDetector(
                                onTap: () async {
                                  await service.cancelAllReminders();
                                  setDialogState(() {});
                                  if (mounted) setState(() {});
                                },
                                child: Container(
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2A1518),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0x66FF6B6B),
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      tr("إلغاء الكل"),
                                      style: styleBody.copyWith(
                                        fontSize: 12,
                                        color: const Color(0xFFFF9A9A),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _ensureMoviesLoaded(List<CategoryModel> movieCats) {
    if (movieCats.isEmpty) return;
    final foundCinema = _findCinemaCategory(movieCats);
    final strongMatch = foundCinema != null &&
        _isStrongCinemaName(foundCinema.categoryName ?? '');
    if (!strongMatch && !_requestedFreshCategories) {
      _requestedFreshCategories = true;
      Future.microtask(() {
        if (mounted) {
          context.read<CategoriesCubit>().refreshMovies();
        }
      });
    }
    final cinema = foundCinema ?? movieCats.first;
    final firstId = cinema.categoryId.toString();
    _topMovieCatName = cinema.categoryName ?? "";
    if (_topMoviesFuture == null || _loadedMovieCatId != firstId) {
      _loadedMovieCatId = firstId;
      _topMoviesFuture = _loadCinemaNowShowing(firstId, limit: 12);
    }
    final recentCat = movieCats.firstWhere(
      (c) => c.categoryId.toString() != firstId,
      orElse: () => cinema,
    );
    _recentMovieCatName = recentCat.categoryName ?? "";
    final recentId = recentCat.categoryId.toString();
    if (_recentMoviesFuture == null || _loadedRecentCatId != recentId) {
      _loadedRecentCatId = recentId;
      _recentMoviesFuture =
          MoviesLocale.getMoviesByCaty(recentId, page: 1, pageSize: 12);
    }
  }

  void _openAllMatchesPage() {
    Navigator.of(context).push(
      material.MaterialPageRoute(
        builder: (_) => const AllMatchesPage(),
      ),
    );
  }

  void _openBestMoviesPage() {
    Navigator.of(context).push(
      material.MaterialPageRoute(
        builder: (_) => const BestMoviesPage(),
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

  Widget _buildTopCategoryCard({
    required String title,
    required IconData icon,
    required String countText,
    required List<Color> gradientColors,
    required Color borderColor,
    required Color textColor,
    required bool filledCount,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 120,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: gradientColors,
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor, width: 1.1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: styleTitle.copyWith(
                    fontSize: 17,
                    color: textColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Icon(
                  icon,
                  size: 22,
                  color: textColor.withOpacity(0.9),
                ),
              ],
            ),
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                decoration: BoxDecoration(
                  color: filledCount
                      ? Colors.black.withOpacity(0.22)
                      : Colors.black.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  countText,
                  style: styleBody.copyWith(
                    fontSize: 11.5,
                    color: filledCount ? const Color(0xFF12100A) : Colors.white,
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

  Widget _buildSectionHeader(String title, VoidCallback onAll) {
    return Row(
      children: [
        Text(
          title,
          style: styleTitle.copyWith(fontSize: 17, color: Colors.white),
        ),
        const Spacer(),
        GestureDetector(
          onTap: onAll,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE5C158), Color(0xFF9A711C)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              tr("الكل"),
              style: styleBody.copyWith(
                fontSize: 12.5,
                color: const Color(0xFF090C10),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Stadium Match Card on HomePage (Real Live Matches from API)
  Widget _buildMatchCard(LiveMatchItem match) {
    return GestureDetector(
      onTap: () => router.pushNamed(screenLive),
      child: Container(
        width: 286,
        height: 158,
        margin: const EdgeInsets.only(left: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0x59D5B055), width: 1),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF17243A),
              Color(0xFF1A2533),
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
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 68,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(9),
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
                  GestureDetector(
                    onTap: () => _toggleMatchReminder(match),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: NotificationService.instance.hasReminder(match.id)
                            ? const Color(0x33D5B055)
                            : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        FluentIcons.ringer,
                        size: 17,
                        color: NotificationService.instance.hasReminder(match.id)
                            ? const Color(0xFFFCE38A)
                            : const Color(0x80FCE38A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 56,
              left: 12,
              right: 12,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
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
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    tr("مباشر على التلفاز"),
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

  Widget _buildPosterCard({
    required ChannelMovie movie,
    required String catName,
    required bool isLiked,
    required double width,
    bool isNew = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap ??
          () {
            router.pushNamed(
              screenMoviesDetails,
              queryParameters: {"channel_name": catName},
              extra: movie,
            );
          },
      child: Container(
        width: width,
        height: width * 1.72,
        margin: const EdgeInsets.only(left: 10),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  color: const Color(0xFF1B252D),
                  child: CachedNetworkImage(
                    imageUrl: movie.streamIcon ?? "",
                    fit: BoxFit.cover,
                    placeholder: (_, __) => const CardNoImage(),
                    errorWidget: (_, __, ___) => const CardNoImage(),
                  ),
                ),
              ),
            ),
            // Rating badge + optional "جديد" badge (top-left)
            Positioned(
              top: 7,
              left: 7,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                  if (isNew) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE23B3B),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        tr("جديد"),
                        style: styleBody.copyWith(
                          fontSize: 9.5,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  _ImdbRatingBadge(
                    title: movie.title ?? movie.name,
                    year: movie.year,
                    fallback: movie.rating,
                  ),
                  ],
                ),
              ),
            ),
            // Bookmark (top-right)
            Positioned(
              top: 7,
              right: 7,
              child: GestureDetector(
                onTap: () {
                  context
                      .read<FavoritesCubit>()
                      .addMovie(movie, isAdd: !isLiked);
                },
                child: Icon(
                  isLiked
                      ? FluentIcons.single_bookmark_solid
                      : FluentIcons.single_bookmark,
                  size: 19,
                  color: isLiked
                      ? const Color(0xFFFCE38A)
                      : Colors.white.withOpacity(0.9),
                  shadows: const [
                    Shadow(color: Colors.black, blurRadius: 6),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPosterRow(Future<List<ChannelMovie>>? future,
      {required String catName, bool markNew = false}) {
    return SizedBox(
      height: ((getSize(context).width - 28 - 20) / 3) * 1.72,
      child: BlocBuilder<FavoritesCubit, FavoritesState>(
        builder: (context, favState) {
          return FutureBuilder<List<ChannelMovie>>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CardDetailsLoading());
              }
              final movies = snapshot.data ?? [];
              if (movies.isEmpty) {
                return Center(
                  child: GestureDetector(
                    onTap: _openBestMoviesPage,
                    child: Text(
                      tr("اضغط هنا لتصفح مكتبة الأفلام الكاملة ←"),
                      style: styleBody.copyWith(color: const Color(0xFFFCE38A)),
                    ),
                  ),
                );
              }
              final cardWidth = (getSize(context).width - 28 - 20) / 3;
              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.zero,
                itemCount: movies.length > 10 ? 10 : movies.length,
                itemBuilder: (_, idx) {
                  final m = movies[idx];
                  final liked = favState.movies
                      .any((f) => f.streamId == m.streamId);
                  return _buildPosterCard(
                    movie: m,
                    catName: catName,
                    isLiked: liked,
                    width: cardWidth,
                    isNew: markNew && idx < 3,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHistoryCircles() {
    return BlocBuilder<WatchingCubit, WatchingState>(
      builder: (context, watchState) {
        final lives = watchState.videos;
        if (lives.isEmpty) {
          return Container(
            height: 96,
            alignment: Alignment.centerRight,
            child: Text(
              tr("لا يوجد سجل مشاهدة بعد"),
              style: styleBody.copyWith(color: const Color(0xFF8A949E)),
            ),
          );
        }
        final items = lives.length > 10 ? lives.take(10).toList() : lives;
        return SizedBox(
          height: 104,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: items.length,
            itemBuilder: (_, idx) {
              final ch = items[idx];
              return GestureDetector(
                onTap: () => router.pushNamed(screenLive),
                child: Container(
                  width: 82,
                  margin: const EdgeInsets.only(left: 10),
                  child: Column(
                    children: [
                      Container(
                        width: 66,
                        height: 66,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppPalette.cardDark,
                          border: Border.all(
                            color: const Color(0x66D5B055),
                            width: 1.4,
                          ),
                        ),
                        padding: const EdgeInsets.all(6),
                        child: ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: ch.image ?? "",
                            fit: BoxFit.cover,
                            placeholder: (_, __) => const Icon(
                              FluentIcons.t_v_monitor,
                              size: 22,
                              color: Color(0xFFD5B055),
                            ),
                            errorWidget: (_, __, ___) => const Icon(
                              FluentIcons.t_v_monitor,
                              size: 22,
                              color: Color(0xFFD5B055),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ch.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: styleBody.copyWith(
                          fontSize: 10.5,
                          color: const Color(0xFFB0B8C0),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CategoriesCubit, CategoriesState>(
      builder: (context, catState) {
        _ensureMoviesLoaded(catState.movies);
        final liveCount =
            catState.lives.isNotEmpty ? "${catState.lives.length}" : "254";
        final movieCount =
            catState.movies.isNotEmpty ? "${catState.movies.length}" : "7.0K";
        final serieCount =
            catState.series.isNotEmpty ? "${catState.series.length}" : "216";
        final matchesBadgeCount = _todayTotalMatches > 0
            ? "$_todayTotalMatches"
            : liveCount;
        final movieCatName = _topMovieCatName.isNotEmpty
            ? _topMovieCatName
            : (catState.movies.isNotEmpty
                ? (catState.movies.first.categoryName ?? "")
                : "");
        final recentMovieCatName = _recentMovieCatName.isNotEmpty
            ? _recentMovieCatName
            : movieCatName;
        final cardWidth = (getSize(context).width - 28 - 20) / 3;

        return Directionality(
          textDirection: AppLanguage.direction,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppPalette.background,
                  AppPalette.backgroundEnd,
                  AppPalette.backgroundEnd,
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
                    // 1) Top Bar: [👤] & [🔔] on left
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: () {
                                  router.pushNamed(screenRegister);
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
                              GestureDetector(
                                onTap: _showRemindersDialog,
                                child: const Padding(
                                  padding: EdgeInsets.all(8.0),
                                  child: Icon(
                                    FluentIcons.ringer,
                                    size: 21,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 2) 3 Main Category Cards (بث مباشر | أفلام | مسلسلات)
                    Row(
                      children: [
                        Expanded(
                          child: _buildTopCategoryCard(
                            title: tr("بث مباشر"),
                            icon: FluentIcons.t_v_monitor,
                            countText: liveCount,
                            gradientColors: const [
                              Color(0xFFE5C158),
                              Color(0xFF9A711C),
                            ],
                            borderColor: const Color(0xFFFCE38A),
                            textColor: const Color(0xFF12100A),
                            filledCount: true,
                            onTap: () => router.pushNamed(screenLive),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildTopCategoryCard(
                            title: tr("أفلام"),
                            icon: FluentIcons.my_movies_t_v,
                            countText: movieCount,
                            gradientColors: const [
                              Color(0xFF3A2A10),
                              Color(0xFF1F1708),
                            ],
                            borderColor: const Color(0x80D5B055),
                            textColor: const Color(0xFFFCE38A),
                            filledCount: false,
                            onTap: () => router.pushNamed(screenMovies),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildTopCategoryCard(
                            title: tr("مسلسلات"),
                            icon: FluentIcons.video,
                            countText: serieCount,
                            gradientColors: const [
                              Color(0xFF23303A),
                              Color(0xFF141E27),
                            ],
                            borderColor: const Color(0x66D5B055),
                            textColor: Colors.white,
                            filledCount: false,
                            onTap: () => router.pushNamed(screenSeries),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // 3) "مباريات اليوم" Pill Button
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: _openAllMatchesPage,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE5C158), Color(0xFF9A711C)],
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
                                  color: Colors.white.withOpacity(0.85),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  matchesBadgeCount,
                                  style: styleBody.copyWith(
                                    fontSize: 12,
                                    color: const Color(0xFF5A4310),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                tr("مباريات اليوم"),
                                style: styleTitle.copyWith(
                                  fontSize: 14,
                                  color: const Color(0xFF090C10),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                FluentIcons.chevron_left,
                                size: 13,
                                color: Color(0xFF090C10),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 4) Real Today's Match Cards
                    SizedBox(
                      height: 160,
                      child: _loadingMatches
                          ? const Center(child: CardDetailsLoading())
                          : _todayFlatMatches.isEmpty
                              ? Center(
                                  child: GestureDetector(
                                    onTap: _openAllMatchesPage,
                                    child: Text(
                                      tr("اضغط هنا لعرض جدول المباريات الكامل ←"),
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

                    // 5) أفلام تعرض في السينما
                    _buildSectionHeader(
                        tr("أفلام تعرض في السينما"), _openBestMoviesPage),
                    const SizedBox(height: 12),
                    _buildPosterRow(
                      _topMoviesFuture,
                      catName: movieCatName,
                    ),
                    const SizedBox(height: 22),

                    // 6) أضيف حديثاً
                    _buildSectionHeader(tr("أضيف حديثاً"), _openBestMoviesPage),
                    const SizedBox(height: 12),
                    _buildPosterRow(
                      _recentMoviesFuture,
                      catName: recentMovieCatName,
                      markNew: true,
                    ),
                    const SizedBox(height: 22),

                    // 7) السجل
                    _buildSectionHeader(
                      tr("السجل"),
                      () => router.pushNamed(screenArchive),
                    ),
                    const SizedBox(height: 10),
                    _buildHistoryCircles(),
                    const SizedBox(height: 96),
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
// CINEMA MOVIES PAGE ("أفلام تعرض في السينما" — 3-column poster grid)
// ============================================================================
class BestMoviesPage extends StatefulWidget {
  const BestMoviesPage({super.key});

  @override
  State<BestMoviesPage> createState() => _BestMoviesPageState();
}

class _BestMoviesPageState extends State<BestMoviesPage> {
  Future<List<ChannelMovie>>? _future;
  String? _catId;
  String _catName = "";
  int _refreshKey = 0;

  Future<List<ChannelMovie>> _load() async {
    var movies = context.read<CategoriesCubit>().state.movies;
    final initial = _findCinemaCategory(movies);
    final strongMatch =
        initial != null && _isStrongCinemaName(initial.categoryName ?? '');
    if (!strongMatch) {
      await context.read<CategoriesCubit>().refreshMovies();
      if (!mounted) return [];
      movies = context.read<CategoriesCubit>().state.movies;
    }
    if (movies.isEmpty) return [];
    final cat = _findCinemaCategory(movies) ?? movies.first;
    _catId = cat.categoryId.toString();
    _catName = cat.categoryName ?? "";
    return _loadCinemaNowShowing(_catId!, limit: 90);
  }

  @override
  void initState() {
    super.initState();
    _future = Future.microtask(_load);
  }

  void _refresh() {
    setState(() {
      _refreshKey++;
      _future = Future.microtask(_load);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLanguage.direction,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppPalette.background, AppPalette.backgroundEnd],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header: [→] right, title center, [↻] left
              Container(
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 12),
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
                    const Spacer(),
                    Text(
                      tr("أفلام تعرض في السينما"),
                      style: styleTitle.copyWith(
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _refresh,
                      child: const Padding(
                        padding: EdgeInsets.all(6.0),
                        child: Icon(
                          FluentIcons.refresh,
                          size: 19,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: BlocBuilder<FavoritesCubit, FavoritesState>(
                  builder: (context, favState) {
                    return FutureBuilder<List<ChannelMovie>>(
                      key: ValueKey(_refreshKey),
                      future: _future,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(child: CardDetailsLoading());
                        }
                        final movies = snapshot.data ?? [];
                        if (movies.isEmpty) {
                          return Center(
                            child: Text(
                              tr("لا توجد أفلام متاحة حالياً"),
                              style: styleBody.copyWith(
                                color: const Color(0xFF8A949E),
                              ),
                            ),
                          );
                        }
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 6, 12, 90),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 0.57,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                          itemCount: movies.length,
                          itemBuilder: (_, idx) {
                            final m = movies[idx];
                            final liked =
                                favState.movies.any((f) => f.streamId == m.streamId);
                            return GestureDetector(
                              onTap: () {
                                router.pushNamed(
                                  screenMoviesDetails,
                                  queryParameters: {"channel_name": _catName},
                                  extra: m,
                                );
                              },
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        color: AppPalette.cardDark,
                                        child: CachedNetworkImage(
                                          imageUrl: m.streamIcon ?? "",
                                          fit: BoxFit.cover,
                                          placeholder: (_, __) =>
                                              const CardNoImage(),
                                          errorWidget: (_, __, ___) =>
                                              const CardNoImage(),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 6,
                                    left: 6,
                                    child: _ImdbRatingBadge(
                                      title: m.title ?? m.name,
                                      year: m.year,
                                      fallback: m.rating,
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 6,
                                    left: 0,
                                    right: 0,
                                    child: Center(
                                      child: GestureDetector(
                                        onTap: () {
                                          context
                                              .read<FavoritesCubit>()
                                              .addMovie(m, isAdd: !liked);
                                        },
                                        child: Icon(
                                          liked
                                              ? FluentIcons
                                                  .single_bookmark_solid
                                              : FluentIcons.single_bookmark,
                                          size: 20,
                                          color: liked
                                              ? const Color(0xFFFCE38A)
                                              : Colors.white.withOpacity(0.85),
                                          shadows: const [
                                            Shadow(
                                                color: Colors.black,
                                                blurRadius: 6),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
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

// ============================================================================
// TV ARCHIVE PAGE ("أرشيف التلفاز" — empty state + refresh)
// ============================================================================
class ArchivePage extends StatefulWidget {
  const ArchivePage({super.key});

  @override
  State<ArchivePage> createState() => _ArchivePageState();
}

class _ArchivePageState extends State<ArchivePage> {
  bool _refreshing = false;

  void _refreshData() {
    setState(() => _refreshing = true);
    context
        .read<DownloadBloc>()
        .add(DownloadLivesEvent(forceAll: false));
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _refreshing = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: AppLanguage.direction,
      child: Container(
        color: const Color(0xFF07090D),
        child: SafeArea(
          child: Column(
            children: [
              // Header: [→] right, title center, grid icon, search icon left
              Container(
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 12),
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
                    const Spacer(),
                    Text(
                      tr("أرشيف التلفاز"),
                      style: styleTitle.copyWith(
                        fontSize: 20,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    const Padding(
                      padding: EdgeInsets.all(6.0),
                      child: Icon(
                        FluentIcons.view_all,
                        size: 19,
                        color: Colors.white,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => router.pushNamed(screenLive),
                      child: const Padding(
                        padding: EdgeInsets.all(6.0),
                        child: Icon(
                          FluentIcons.search,
                          size: 19,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        FluentIcons.history,
                        size: 66,
                        color: Color(0xFF2B333D),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        tr("لا توجد أرشيف فئات"),
                        style: styleTitle.copyWith(
                          fontSize: 17,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        tr("تحديث القنوات أو فحص القائمة"),
                        style: styleBody.copyWith(
                          fontSize: 12.5,
                          color: const Color(0xFF8A949E),
                        ),
                      ),
                      const SizedBox(height: 26),
                      GestureDetector(
                        onTap: _refreshData,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 22, vertical: 11),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A2029),
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: const Color(0x33D5B055),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                tr("تحديث البيانات"),
                                style: styleBody.copyWith(
                                  fontSize: 13.5,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _refreshing
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: ProgressRing(
                                        strokeWidth: 2,
                                        activeColor: Color(0xFFD5B055),
                                      ),
                                    )
                                  : const Icon(
                                      FluentIcons.refresh,
                                      size: 15,
                                      color: Color(0xFFD5B055),
                                    ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 100),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// ALL MATCHES PAGE ("كل المباريات" — live auto-updated ESPN scoreboard)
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

  Future<void> _toggleReminder(LiveMatchItem match) async {
    final changed = await toggleMatchReminder(match);
    if (changed && mounted) setState(() {});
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
      textDirection: AppLanguage.direction,
      child: Container(
        color: AppPalette.background,
        child: SafeArea(
          child: Column(
            children: [
              Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                color: AppPalette.background,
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
                      tr("كل المباريات"),
                      style: styleTitle.copyWith(
                        fontSize: 20,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: AppPalette.background,
                  border: const Border(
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
              Expanded(
                child: _loading && activeGroups.isEmpty
                    ? const Center(child: CardDetailsLoading())
                    : activeGroups.isEmpty
                        ? Center(
                            child: Text(
                              tr("جاري تحميل جدول مباريات هذا اليوم..."),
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
                                                      GestureDetector(
                                                        onTap: () =>
                                                            _toggleReminder(
                                                                group.matches[
                                                                    mIdx]),
                                                        behavior: HitTestBehavior
                                                            .opaque,
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .all(4),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: NotificationService
                                                                    .instance
                                                                    .hasReminder(group
                                                                        .matches[
                                                                            mIdx]
                                                                        .id)
                                                                ? const Color(
                                                                    0x33D5B055)
                                                                : Colors
                                                                    .transparent,
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                          child: Icon(
                                                            FluentIcons.ringer,
                                                            size: 18,
                                                            color: NotificationService
                                                                    .instance
                                                                    .hasReminder(group
                                                                        .matches[
                                                                            mIdx]
                                                                        .id)
                                                                ? const Color(
                                                                    0xFFFCE38A)
                                                                : const Color(
                                                                    0xFF7C8594),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 10),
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
                                                      tr("مباشر على التلفاز"),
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

/// Small rating badge used on movie posters.
///
/// The score is sourced from IMDb, but no IMDb logo or branding is displayed.
/// While the lookup is in progress it shows a star with an ellipsis. If the
/// lookup fails it falls back to the provider rating so the card never loses
/// its rating completely.
class _ImdbRatingBadge extends StatefulWidget {
  const _ImdbRatingBadge({
    this.title,
    this.year,
    this.fallback,
  });

  final String? title;
  final String? year;
  final String? fallback;

  @override
  State<_ImdbRatingBadge> createState() => _ImdbRatingBadgeState();
}

class _ImdbRatingBadgeState extends State<_ImdbRatingBadge> {
  Future<double?>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _ImdbRatingBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.title != widget.title || oldWidget.year != widget.year) {
      _load();
    }
  }

  void _load() {
    _future = ImdbRatingService.instance.ratingFor(widget.title, widget.year);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<double?>(
      future: _future,
      builder: (context, snapshot) {
        final rating = snapshot.data;
        if (rating != null) return _ratingBadge(rating);
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _ratingBadge(null);
        }
        final fallback = _parseFallback(widget.fallback);
        if (fallback != null) return _ratingBadge(fallback);
        return const SizedBox.shrink();
      },
    );
  }

  double? _parseFallback(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final match = RegExp(r'\d+(?:\.\d+)?').firstMatch(raw);
    if (match == null) return null;
    final value = double.tryParse(match.group(0)!);
    if (value == null || value <= 0) return null;
    return value;
  }

  Widget _ratingBadge(double? rating) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xE012151B),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            FluentIcons.favorite_star_fill,
            size: 9,
            color: Color(0xFFF5A623),
          ),
          const SizedBox(width: 3),
          Text(
            rating == null ? '…' : rating.toStringAsFixed(1),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
