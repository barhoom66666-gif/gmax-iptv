part of '../screens.dart';

class SeasonPage extends StatefulWidget {
  final List<Episode?> episodes;
  final String season;
  final String image;

  const SeasonPage({
    super.key,
    required this.episodes,
    required this.season,
    required this.image,
  });

  @override
  State<SeasonPage> createState() => _SeasonPageState();
}

class _SeasonPageState extends State<SeasonPage> {
  int selectedEpisode = 0;

  VideoController? _controller;
  Player player = Player();
  bool _episodesOpen = false;

  Future<void> _init() async {
    final state = context.read<AuthBloc>().state;

    if (state is AuthSuccess) {
      final userAuth = state.user;

      final videos = widget.episodes
          .map((e) => Media((e?.directSource ?? "").startsWith("http")
              ? e!.directSource!
              : "${userAuth.domain}/series/${userAuth.userInfo!.username}/${userAuth.userInfo!.password}/${e!.id}.${e.containerExtension}"))
          .toList();

      final playable = Playlist(
        videos,
        index: 0,
      );

      if (!mounted) return;
      setState(() {
        _controller = VideoController(player);
      });
      await player.open(playable);
    }
  }

  @override
  void initState() {
    super.initState();
    goFullScreen(true);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      _init();
    });
  }

  @override
  void dispose() {
    player.stop();
    player.dispose();
    goFullScreen(false);
    super.dispose();
  }

  String get _currentTitle {
    final episode = selectedEpisode < widget.episodes.length
        ? widget.episodes[selectedEpisode]
        : null;
    if (episode == null) return widget.season;
    return episode.title ??
        (AppLanguage.isArabic
            ? "الحلقة ${episode.episodeNum ?? selectedEpisode + 1}"
            : "Episode ${episode.episodeNum ?? selectedEpisode + 1}");
  }

  String _episodeLabel(Episode episode, int index) {
    return episode.title ??
        (AppLanguage.isArabic
            ? "الحلقة ${episode.episodeNum ?? index + 1}"
            : "Episode ${episode.episodeNum ?? index + 1}");
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (_controller == null)
          const ColoredBox(
            color: Colors.black,
            child: Center(
              child: ProgressRing(
                strokeWidth: 3,
                activeColor: Color(0xFFD5B055),
              ),
            ),
          )
        else
          AlzaabiPlayerView(
            player: player,
            controller: _controller!,
            title: _currentTitle,
            onClose: () => context.pop(),
            topBarAction: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _episodesOpen = !_episodesOpen),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  FluentIcons.list,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),

        if (_episodesOpen)
          Positioned.fill(
            child: GestureDetector(
              onTap: () => setState(() => _episodesOpen = false),
              child: Container(
                color: const Color(0x8A000000),
                alignment: AlignmentDirectional.centerEnd,
                child: GestureDetector(
                  onTap: () {},
                  child: Container(
                    width: MediaQuery.of(context).size.width < 600
                        ? MediaQuery.of(context).size.width * 0.8
                        : 360,
                    height: double.infinity,
                    decoration: BoxDecoration(
                      color: AppPalette.background,
                      border: Border(
                        left: BorderSide(
                          color: const Color(0x66D5B055),
                          width: 1,
                        ),
                      ),
                    ),
                    child: SafeArea(
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    tr("الحلقات"),
                                    style: styleTitle.copyWith(
                                      fontSize: 16,
                                      color: AppPalette.text,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    FluentIcons.chrome_close,
                                    size: 16,
                                    color: AppPalette.subtext,
                                  ),
                                  onPressed: () =>
                                      setState(() => _episodesOpen = false),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
                              itemCount: widget.episodes.length,
                              itemBuilder: (_, i) {
                                final episode = widget.episodes[i];
                                if (episode == null) {
                                  return const SizedBox();
                                }
                                final isSelected = selectedEpisode == i;
                                return GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    setState(() {
                                      selectedEpisode = i;
                                      _episodesOpen = false;
                                    });
                                    player.jump(i);
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 6),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(0x33D5B055)
                                          : AppPalette.card,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isSelected
                                            ? const Color(0xFFD5B055)
                                            : AppPalette.border,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 28,
                                          height: 28,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: isSelected
                                                ? const Color(0xFFD5B055)
                                                : AppPalette.cardDark,
                                          ),
                                          child: Text(
                                            "${episode.episodeNum ?? i + 1}",
                                            style: styleBody.copyWith(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: isSelected
                                                  ? const Color(0xFF20170A)
                                                  : AppPalette.text,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            _episodeLabel(episode, i),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: styleBody.copyWith(
                                              fontSize: 12.5,
                                              color: AppPalette.text,
                                            ),
                                          ),
                                        ),
                                        if (isSelected)
                                          const Icon(
                                            FluentIcons.play_solid,
                                            size: 14,
                                            color: Color(0xFFD5B055),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
