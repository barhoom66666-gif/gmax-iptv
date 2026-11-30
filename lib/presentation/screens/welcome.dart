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

class _WelcomeScreenState extends State<WelcomeScreen> {
  final viewKey = GlobalKey(debugLabel: 'Navigation View Key');
  int topIndex = 0;

  @override
  void initState() {
    initialBlocs(context);
    super.initState();
    AppOpenAdManager appOpenAdManager = AppOpenAdManager()..loadAd();
    AppLifecycleReactor(appOpenAdManager: appOpenAdManager);
  }

  void _navigateTab(int index, String routeName, bool disableMenu) {
    if (disableMenu) return;
    setState(() => topIndex = index);
    context.read<SearchCubit>().addSearch("", index, false);
    if (locationName != "/$routeName") {
      router.pushNamed(routeName);
    }
  }

  Widget _buildNavButton({
    required IconData icon,
    required String arLabel,
    required String enLabel,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0x599A711C) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: active
              ? Border.all(color: const Color(0x99D5B055), width: 1)
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 19,
              color: active ? const Color(0xFFFCE38A) : const Color(0xFF8A949E),
            ),
            const SizedBox(height: 3),
            Text(
              kIsArabicLang ? arLabel : enLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: kFontFamily,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color:
                    active ? const Color(0xFFFCE38A) : const Color(0xFF8A949E),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = locationName;
    if (loc.contains(screenHome)) topIndex = 0;
    else if (loc.contains(screenMovies)) topIndex = 1;
    else if (loc.contains(screenSeries)) topIndex = 2;
    else if (loc.contains(screenLive)) topIndex = 3;

    final isWide = MediaQuery.of(context).size.width >= 768;

    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        final bool disableMenu = state.disableMenu;

        return Container(
          color: kBackgroundScaffold,
          child: Column(
            children: [
              // Sticky Top App Bar (matches src/App.tsx header)
              Container(
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: const BoxDecoration(
                  color: Color(0xF20A0D12),
                  border: Border(
                    bottom: BorderSide(color: Color(0x40D5B055), width: 1),
                  ),
                ),
                child: const AppBarMain(),
              ),

              // Main Content + Desktop/TV Side Rail
              Expanded(
                child: Row(
                  children: [
                    if (isWide)
                      Container(
                        width: 76,
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 6),
                        decoration: const BoxDecoration(
                          color: Color(0xFF0A0D12),
                          border: Border(
                            right:
                                BorderSide(color: Color(0x33D5B055), width: 1),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              children: [
                                _buildNavButton(
                                  icon: FluentIcons.home,
                                  arLabel: "الرئيسية",
                                  enLabel: "Home",
                                  active: topIndex == 0,
                                  onTap: () =>
                                      _navigateTab(0, screenHome, disableMenu),
                                ),
                                _buildNavButton(
                                  icon: FluentIcons.my_movies_t_v,
                                  arLabel: "الأفلام",
                                  enLabel: "Movies",
                                  active: topIndex == 1,
                                  onTap: () => _navigateTab(
                                      1, screenMovies, disableMenu),
                                ),
                                _buildNavButton(
                                  icon: FluentIcons.t_v_monitor_selected,
                                  arLabel: "المسلسلات",
                                  enLabel: "Series",
                                  active: topIndex == 2,
                                  onTap: () => _navigateTab(
                                      2, screenSeries, disableMenu),
                                ),
                                _buildNavButton(
                                  icon: FluentIcons.streaming,
                                  arLabel: "مباشر",
                                  enLabel: "Live TV",
                                  active: topIndex == 3,
                                  onTap: () =>
                                      _navigateTab(3, screenLive, disableMenu),
                                ),
                              ],
                            ),
                            _buildNavButton(
                              icon: FluentIcons.settings,
                              arLabel: "الإعدادات",
                              enLabel: "Settings",
                              active: false,
                              onTap: () {
                                if (disableMenu) return;
                                showDialog(
                                  context: context,
                                  builder: (_) => const SettingsPage(),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: FocusTraversalGroup(
                        key: viewKey,
                        child: widget.child,
                      ),
                    ),
                  ],
                ),
              ),

              // Fixed Bottom Navigation Bar on Mobile Portrait (< 768px)
              if (!isWide)
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: const BoxDecoration(
                    color: Color(0xF20A0D12),
                    border: Border(
                      top: BorderSide(color: Color(0x4DD5B055), width: 1),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Expanded(
                        child: _buildNavButton(
                          icon: FluentIcons.home,
                          arLabel: "الرئيسية",
                          enLabel: "Home",
                          active: topIndex == 0,
                          onTap: () =>
                              _navigateTab(0, screenHome, disableMenu),
                        ),
                      ),
                      Expanded(
                        child: _buildNavButton(
                          icon: FluentIcons.my_movies_t_v,
                          arLabel: "الأفلام",
                          enLabel: "Movies",
                          active: topIndex == 1,
                          onTap: () =>
                              _navigateTab(1, screenMovies, disableMenu),
                        ),
                      ),
                      Expanded(
                        child: _buildNavButton(
                          icon: FluentIcons.t_v_monitor_selected,
                          arLabel: "المسلسلات",
                          enLabel: "Series",
                          active: topIndex == 2,
                          onTap: () =>
                              _navigateTab(2, screenSeries, disableMenu),
                        ),
                      ),
                      Expanded(
                        child: _buildNavButton(
                          icon: FluentIcons.streaming,
                          arLabel: "مباشر",
                          enLabel: "Live TV",
                          active: topIndex == 3,
                          onTap: () =>
                              _navigateTab(3, screenLive, disableMenu),
                        ),
                      ),
                      Expanded(
                        child: _buildNavButton(
                          icon: FluentIcons.settings,
                          arLabel: "الإعدادات",
                          enLabel: "Settings",
                          active: false,
                          onTap: () {
                            if (disableMenu) return;
                            showDialog(
                              context: context,
                              builder: (_) => const SettingsPage(),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
