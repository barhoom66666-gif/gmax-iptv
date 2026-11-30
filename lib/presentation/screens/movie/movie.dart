part of '../screens.dart';

class MoviePage extends StatefulWidget {
  const MoviePage({super.key});

  @override
  State<MoviePage> createState() => _MoviePageState();
}

class _MoviePageState extends State<MoviePage> {
  static const String _kFavCategoryId = "__FAV_MOVIE__";
  String? _selectedCategoryId;
  String _selectedCategoryName = "";
  Future<List<ChannelMovie>>? _moviesFuture;

  void _selectCategory(String cid, String cname) {
    if (_selectedCategoryId == cid &&
        cid != _kFavCategoryId &&
        _moviesFuture != null) {
      return;
    }
    setState(() {
      _selectedCategoryId = cid;
      _selectedCategoryName = cname;
      if (cid != _kFavCategoryId) {
        _moviesFuture = MoviesLocale.getMoviesByCaty(cid);
      }
    });
  }

  Widget _buildCatItem({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    bool isFav = false,
    bool isHorizontal = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: isHorizontal
            ? const EdgeInsets.only(right: 6)
            : const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFFE5C158), Color(0xFF9A711C)],
                )
              : null,
          color: isSelected
              ? null
              : isFav
                  ? const Color(0xFF261D0B)
                  : const Color(0xFF1A232C),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected || isFav
                ? const Color(0xFFFCE38A)
                : const Color(0x26D5B055),
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: isHorizontal ? MainAxisSize.min : MainAxisSize.max,
          children: [
            if (isFav) ...[
              Icon(
                FontAwesomeIcons.solidHeart,
                size: 13,
                color: isSelected
                    ? const Color(0xFF090C10)
                    : const Color(0xFFFF4D6D),
              ),
              const SizedBox(width: 6),
            ],
            if (isHorizontal)
              Text(
                label,
                style: TextStyle(
                  fontFamily: kFontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isSelected
                      ? const Color(0xFF090C10)
                      : isFav
                          ? const Color(0xFFFCE38A)
                          : Colors.white,
                ),
              )
            else
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: kFontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isSelected
                        ? const Color(0xFF090C10)
                        : isFav
                            ? const Color(0xFFFCE38A)
                            : Colors.white,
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
    final isWide = MediaQuery.of(context).size.width >= 768;

    return BlocBuilder<CategoriesCubit, CategoriesState>(
      builder: (context, state) {
        final categories = state.movies;
        if (categories.isEmpty) {
          return Center(
            child: Text(
              "لا توجد باقات أفلام — اضغط تحديث من الإعدادات",
              style: styleTitle.copyWith(fontSize: 14),
            ),
          );
        }

        if (_selectedCategoryId == null ||
            (_selectedCategoryId != _kFavCategoryId &&
                !categories.any((c) => c.categoryId == _selectedCategoryId))) {
          _selectedCategoryId = categories.first.categoryId.toString();
          _selectedCategoryName = categories.first.categoryName ?? "";
          _moviesFuture = MoviesLocale.getMoviesByCaty(_selectedCategoryId!);
        }

        return BlocBuilder<FavoritesCubit, FavoritesState>(
          builder: (context, favState) {
            return BlocBuilder<SearchCubit, SearchState>(
              builder: (context, stateSearch) {
                final searchKey = stateSearch.searchKey.trim().toLowerCase();
                final isFavSelected = _selectedCategoryId == _kFavCategoryId;

                final gridArea = Expanded(
                  child: isFavSelected
                      ? _buildMovieGrid(
                          favState.movies, favState.movies, searchKey,
                          isFavTab: true)
                      : FutureBuilder<List<ChannelMovie>>(
                          future: _moviesFuture,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                  child: CardDetailsLoading());
                            }
                            return _buildMovieGrid(snapshot.data ?? [],
                                favState.movies, searchKey);
                          },
                        ),
                );

                if (isWide) {
                  return Row(
                    children: [
                      Container(
                        width: 240,
                        decoration: const BoxDecoration(
                          color: Color(0xFF0D1217),
                          border: Border(
                            right:
                                BorderSide(color: Color(0x40D5B055), width: 1),
                          ),
                        ),
                        child: ListView.builder(
                          itemCount: categories.length + 1,
                          padding: const EdgeInsets.all(8),
                          itemBuilder: (_, idx) {
                            if (idx == 0) {
                              return _buildCatItem(
                                label:
                                    "الأفلام المفضلة (${favState.movies.length})",
                                isSelected: isFavSelected,
                                isFav: true,
                                onTap: () => _selectCategory(
                                    _kFavCategoryId, "الأفلام المفضلة"),
                              );
                            }
                            final cat = categories[idx - 1];
                            return _buildCatItem(
                              label: cat.categoryName ?? "",
                              isSelected: cat.categoryId.toString() ==
                                  _selectedCategoryId,
                              onTap: () => _selectCategory(
                                  cat.categoryId.toString(),
                                  cat.categoryName ?? ""),
                            );
                          },
                        ),
                      ),
                      gridArea,
                    ],
                  );
                }

                return Column(
                  children: [
                    Container(
                      height: 52,
                      decoration: const BoxDecoration(
                        color: Color(0xFF0D1217),
                        border: Border(
                          bottom:
                              BorderSide(color: Color(0x40D5B055), width: 1),
                        ),
                      ),
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length + 1,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 7),
                        itemBuilder: (_, idx) {
                          if (idx == 0) {
                            return _buildCatItem(
                              label:
                                  "الأفلام المفضلة (${favState.movies.length})",
                              isSelected: isFavSelected,
                              isFav: true,
                              isHorizontal: true,
                              onTap: () => _selectCategory(
                                  _kFavCategoryId, "الأفلام المفضلة"),
                            );
                          }
                          final cat = categories[idx - 1];
                          return _buildCatItem(
                            label: cat.categoryName ?? "",
                            isSelected: cat.categoryId.toString() ==
                                _selectedCategoryId,
                            isHorizontal: true,
                            onTap: () => _selectCategory(
                                cat.categoryId.toString(),
                                cat.categoryName ?? ""),
                          );
                        },
                      ),
                    ),
                    gridArea,
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildMovieGrid(List<ChannelMovie> allMovies,
      List<ChannelMovie> favMovies, String searchKey,
      {bool isFavTab = false}) {
    final filtered = searchKey.isEmpty
        ? allMovies
        : allMovies
            .where((m) => (m.name ?? "").toLowerCase().contains(searchKey))
            .toList();

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            isFavTab
                ? "لا توجد أفلام في المفضلة بعد — اضغط على علامة القلب ♥ أعلى أي فيلم لإضافته هنا"
                : "لا توجد أفلام في هذه الباقة",
            style:
                styleBody.copyWith(fontSize: 13, color: const Color(0xFFFCE38A)),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 155,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.68,
      ),
      itemCount: filtered.length,
      itemBuilder: (_, i) {
        final model = filtered[i];
        final isLiked = favMovies.any((f) => f.streamId == model.streamId);
        return CardMovieItem(
          image: model.streamIcon ?? "",
          name: model.name ?? "",
          rate: double.tryParse(model.rating5based ?? "0") ?? 0.0,
          isFavorite: isLiked,
          onFavoriteToggle: () {
            context.read<FavoritesCubit>().addMovie(model, isAdd: !isLiked);
          },
          onTap: () {
            router.pushNamed(
              screenMoviesDetails,
              queryParameters: {
                "channel_name": _selectedCategoryName,
              },
              extra: model,
            );
          },
        );
      },
    );
  }
}
