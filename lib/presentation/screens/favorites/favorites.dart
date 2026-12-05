part of '../screens.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  int _tab = 0; // 0 = movies, 1 = series, 2 = live

  Widget _tabPill(String label, int index, int count) {
    final selected = _tab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = index),
        child: Container(
          height: 40,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    colors: [Color(0xFFE5C158), Color(0xFF9A711C)],
                  )
                : null,
            color: selected ? null : AppPalette.cardDark,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? const Color(0xFFFCE38A)
                  : const Color(0x33D5B055),
              width: 1,
            ),
          ),
          child: Center(
            child: Text(
              "$label ($count)",
              style: styleBody.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: selected ? const Color(0xFF090C10) : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _empty(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              FluentIcons.single_bookmark,
              size: 58,
              color: Color(0xFF2B333D),
            ),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: styleBody.copyWith(
                fontSize: 13,
                color: const Color(0xFF8A949E),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _movieGrid(List<ChannelMovie> movies) {
    if (movies.isEmpty) {
      return _empty(tr("لا توجد أفلام في المفضلة بعد.\nاضغط على أيقونة الحفظ أعلى أي فيلم لإضافته هنا."));
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.62,
        crossAxisSpacing: 8,
        mainAxisSpacing: 10,
      ),
      itemCount: movies.length,
      itemBuilder: (_, i) {
        final m = movies[i];
        final rating = (m.rating != null && m.rating!.isNotEmpty)
            ? m.rating!
            : (m.rating5based ?? "");
        return GestureDetector(
          onTap: () {
            router.pushNamed(
              screenMoviesDetails,
              queryParameters: {"channel_name": tr("المفضلة")},
              extra: m,
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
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
                            placeholder: (_, __) => const CardNoImage(),
                            errorWidget: (_, __, ___) => const CardNoImage(),
                          ),
                        ),
                      ),
                    ),
                    if (rating.isNotEmpty)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xE012151B),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                rating,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Icon(
                                FluentIcons.favorite_star_fill,
                                size: 9,
                                color: Color(0xFFF5A623),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: GestureDetector(
                        onTap: () => context
                            .read<FavoritesCubit>()
                            .addMovie(m, isAdd: false),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.55),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            FontAwesomeIcons.solidHeart,
                            size: 12,
                            color: Color(0xFFFF4D6D),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                m.name ?? "",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: styleBody.copyWith(
                  fontSize: 11,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _serieGrid(List<ChannelSerie> series) {
    if (series.isEmpty) {
      return _empty(tr("لا توجد مسلسلات في المفضلة بعد.\nاضغط على أيقونة الحفظ أعلى أي مسلسل لإضافته هنا."));
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.62,
        crossAxisSpacing: 8,
        mainAxisSpacing: 10,
      ),
      itemCount: series.length,
      itemBuilder: (_, i) {
        final s = series[i];
        return GestureDetector(
          onTap: () {
            router.pushNamed(
              screenSerieDetails,
              queryParameters: {"channel_name": tr("المفضلة")},
              extra: s,
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          color: AppPalette.cardDark,
                          child: CachedNetworkImage(
                            imageUrl: s.cover ?? "",
                            fit: BoxFit.cover,
                            placeholder: (_, __) => const CardNoImage(),
                            errorWidget: (_, __, ___) => const CardNoImage(),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: GestureDetector(
                        onTap: () => context
                            .read<FavoritesCubit>()
                            .addSerie(s, isAdd: false),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.55),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            FontAwesomeIcons.solidHeart,
                            size: 12,
                            color: Color(0xFFFF4D6D),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.name ?? "",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: styleBody.copyWith(
                  fontSize: 11,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _liveGrid(List<ChannelLive> lives) {
    if (lives.isEmpty) {
      return _empty(tr("لا توجد قنوات في المفضلة بعد.\nاضغط على أيقونة القلب أعلى أي قناة لإضافتها هنا."));
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 180,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.45,
      ),
      itemCount: lives.length,
      itemBuilder: (_, i) {
        return CardHomeFavChannelsItem(model: lives[i]);
      },
    );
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
                      tr("المفضلة"),
                      style: styleTitle.copyWith(
                        fontSize: 20,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    const Padding(
                      padding: EdgeInsets.all(6.0),
                      child: Icon(
                        FontAwesomeIcons.solidHeart,
                        size: 17,
                        color: Color(0xFFFF4D6D),
                      ),
                    ),
                  ],
                ),
              ),
              BlocBuilder<FavoritesCubit, FavoritesState>(
                builder: (context, favState) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        _tabPill(tr("أفلام"), 0, favState.movies.length),
                        _tabPill(tr("مسلسلات"), 1, favState.series.length),
                        _tabPill(tr("قنوات"), 2, favState.lives.length),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 6),
              Expanded(
                child: BlocBuilder<FavoritesCubit, FavoritesState>(
                  builder: (context, favState) {
                    if (_tab == 1) return _serieGrid(favState.series);
                    if (_tab == 2) return _liveGrid(favState.lives);
                    return _movieGrid(favState.movies);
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
