part of 'screens.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen(
      {super.key, required this.child, this.shellContext, this.state});

  final Widget child;
  final BuildContext? shellContext;
  final GoRouterState? state;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with WidgetsBindingObserver {
  final viewKey = GlobalKey(debugLabel: 'Navigation View Key');
  int topIndex = 0;

  @override
  void initState() {
    initialBlocs(context);
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppOpenAdManager appOpenAdManager = AppOpenAdManager()..loadAd();
    AppLifecycleReactor(appOpenAdManager: appOpenAdManager);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Keep the app full-screen after returning from the background or the
      // keyboard, without the phone status/navigation bars.
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  void _navigateTab(int index, String routeName, bool disableMenu) {
    if (disableMenu) return;
    setState(() => topIndex = index);
    context.read<SearchCubit>().addSearch("", index, false);
    if (locationName != "/$routeName") {
      router.pushNamed(routeName);
    }
  }

  Widget _buildDockIcon({
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          gradient: active
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFE5C158), Color(0xFF9A711C)],
                )
              : null,
          borderRadius: BorderRadius.circular(15),
          boxShadow: active
              ? const [
                  BoxShadow(
                    color: Color(0x55D5B055),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Center(
          child: Icon(
            icon,
            size: 22,
            color: active ? const Color(0xFF090C10) : AppPalette.subtext,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = locationName;
    final isHome = loc == "/$screenHome" || loc == screenHome;
    final isSettings = loc.contains(screenSettings);
    final isArchive = loc.contains(screenArchive);
    final isFavorites = loc.contains(screenFavorites);
    if (loc.contains(screenHome)) {
      topIndex = 0;
    } else if (isFavorites) {
      topIndex = 1;
    } else if (loc.contains(screenMovies)) {
      topIndex = 1;
    } else if (loc.contains(screenSeries)) {
      topIndex = 2;
    } else if (loc.contains(screenLive)) {
      topIndex = 3;
    } else if (isSettings) {
      topIndex = 4;
    } else if (isArchive) {
      topIndex = 5;
    }

    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        final bool disableMenu = state.disableMenu;

        return Container(
          color: AppPalette.background,
          child: Stack(
            children: [
              Column(
                children: [
                  // Inner pages get the search bar; Home / Settings / Archive have their own headers
                  if (!isHome && !isSettings && !isArchive && !isFavorites)
                    Container(
                      height: 54,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppPalette.card,
                        border: const Border(
                          bottom:
                              BorderSide(color: Color(0x40D5B055), width: 1),
                        ),
                      ),
                      child: const AppBarMain(),
                    ),

                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 76),
                      child: FocusTraversalGroup(
                        key: viewKey,
                        child: widget.child,
                      ),
                    ),
                  ),
                ],
              ),

              // Floating Rounded Pill Bottom Navigation Bar (Matches screenshot dock, using app's golden theme colors)
              Positioned(
                left: 16,
                right: 16,
                bottom: 12,
                child: SafeArea(
                  top: false,
                  child: Container(
                    height: 64,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppPalette.isLight
                          ? const Color(0xFAFFFFFF)
                          : const Color(0xF2121820),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0x4DD5B055),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withOpacity(AppPalette.isLight ? 0.12 : 0.7),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Directionality(
                      textDirection: AppLanguage.direction,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // 1. Home (Highlighted Golden Rounded Square on the right)
                          _buildDockIcon(
                            icon: FluentIcons.home_solid,
                            active: topIndex == 0,
                            onTap: () =>
                                _navigateTab(0, screenHome, disableMenu),
                          ),

                          // 2. Bookmark / Favorites (Live & Movies)
                          _buildDockIcon(
                            icon: FluentIcons.single_bookmark_solid,
                            active: topIndex == 1,
                            onTap: () =>
                                _navigateTab(1, screenFavorites, disableMenu),
                          ),

                          // 3. Download / Refresh Playlists
                          _buildDockIcon(
                            icon: FluentIcons.download,
                            active: false,
                            onTap: () {
                              if (disableMenu) return;
                              router.pushNamed(screenDownload);
                            },
                          ),

                          // 4. Archive / History (opens أرشيف التلفاز)
                          _buildDockIcon(
                            icon: FluentIcons.history,
                            active: topIndex == 5,
                            onTap: () =>
                                _navigateTab(5, screenArchive, disableMenu),
                          ),

                          // 5. Settings Gear (on the left)
                          _buildDockIcon(
                            icon: FluentIcons.settings,
                            active: topIndex == 4,
                            onTap: () =>
                                _navigateTab(4, screenSettings, disableMenu),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
