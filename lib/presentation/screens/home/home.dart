part of '../screens.dart';

bool kIsArabicLang = true;

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Future<List<ChannelMovie>>? _topMoviesFuture;
  String? _loadedMovieCatId;

  final List<Map<String, String>> _todayMatches = const [
    {
      "league": "دوري أبطال أوروبا",
      "team1": "Inter Milan",
      "team2": "Genoa",
      "time": "22:00",
      "t1Color": "0xFF00529F",
      "t2Color": "0xFFA50044",
    },
    {
      "league": "Premier League",
      "team1": "Arsenal",
      "team2": "Coventry City",
      "time": "20:30",
      "t1Color": "0xFFEF0107",
      "t2Color": "0xFF6CABDD",
    },
    {
      "league": "دوري روشن السعودي",
      "team1": "الهلال",
      "team2": "النصر",
      "time": "21:00",
      "t1Color": "0xFF004B9B",
      "t2Color": "0xFFF5C400",
    },
    {
      "league": "دوري أدنوك للمحترفين",
      "team1": "العين",
      "team2": "الوصل",
      "time": "19:45",
      "t1Color": "0xFF5B2C83",
      "t2Color": "0xFFD4AF37",
    },
  ];

  void _ensureTopMoviesLoaded(List<CategoryModel> movieCats) {
    if (movieCats.isEmpty) return;
    final firstId = movieCats.first.categoryId.toString();
    if (_topMoviesFuture == null || _loadedMovieCatId != firstId) {
      _loadedMovieCatId = firstId;
      _topMoviesFuture = MoviesLocale.getMoviesByCaty(firstId, page: 1, pageSize: 12);
    }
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

  // 2) Stadium Match Card (Matches screenshot stadium card layout with app's golden/dark theme)
  Widget _buildMatchCard(Map<String, String> match) {
    return GestureDetector(
      onTap: () => router.pushNamed(screenLive),
      child: Container(
        width: 278,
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
            // Pitch turf stripes effect at bottom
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
                        Text(
                          match["league"] ?? "",
                          style: styleBody.copyWith(
                            fontSize: 11,
                            color: Colors.white,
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

            // Center row: Team 1 vs Team 2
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
                              match["team2"] ?? "",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: styleTitle.copyWith(
                                fontSize: 13.5,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Container(
                            width: 30,
                            height: 34,
                            decoration: BoxDecoration(
                              color: const Color(0xFF9A711C),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: const Color(0xFFFCE38A),
                                width: 1.5,
                              ),
                            ),
                            child: const Center(
                              child: Icon(
                                FontAwesomeIcons.shieldHalved,
                                size: 15,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Match Time
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        match["time"] ?? "00:00",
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
                          Container(
                            width: 30,
                            height: 34,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1B252D),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: const Color(0xFFD5B055),
                                width: 1.5,
                              ),
                            ),
                            child: const Center(
                              child: Icon(
                                FontAwesomeIcons.futbol,
                                size: 15,
                                color: Color(0xFFFCE38A),
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              match["team1"] ?? "",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: styleTitle.copyWith(
                                fontSize: 13.5,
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
            // Poster Image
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

            // Subtle dark bottom gradient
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

            // Top Rating Pill (e.g. 8.6 ★)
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

            // Top-left Bookmark / Favorite icon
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

            // Giant 3D Rank Number (1, 2, 3...) at bottom-right just like the screenshot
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

            // Movie title at bottom-left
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
                    // 1) Top Bar: [★ احصل على Pro / Alzaabi VIP] on right, [🔔] & [👤] on left
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Right Pill Button: ★ Alzaabi Pro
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

                        // Left Icons: Notification Bell & User Profile (Switch Playlist)
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => router.pushNamed(screenDownload),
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
                          // بث مباشر (Bright Gold Accent Card)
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

                          // أفلام (Rich Warm Amber-Gold Card)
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

                          // مسلسلات (Deep Obsidian Slate-Gold Card)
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

                    // 3) "مباريات اليوم" Pill Button (Right-aligned)
                    Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: () => router.pushNamed(screenLive),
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
                                  liveCount,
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

                    // 4) Horizontal Carousel of Stadium Match Cards
                    SizedBox(
                      height: 160,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _todayMatches.length,
                        itemBuilder: (_, idx) {
                          return _buildMatchCard(_todayMatches[idx]);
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
