part of '../screens.dart';

bool kIsArabicLang = true;

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Widget _buildGlassTile({
    required Widget icon,
    required String arLabel,
    required String enLabel,
    String? arSub,
    String? enSub,
    required VoidCallback onTap,
    double fontSize = 15,
    double minHeight = 135,
  }) {
    return HoverButton(
      onPressed: onTap,
      builder: (context, states) {
        final isFocused = states.isFocused || states.isHovering;
        return Container(
          constraints: BoxConstraints(minHeight: minHeight),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isFocused
                ? const Color(0xD92C3A46)
                : const Color(0xBF1A222A),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isFocused
                  ? const Color(0xFFFCE38A)
                  : const Color(0x59D5B055),
              width: isFocused ? 2.0 : 1.0,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(height: 10),
              Text(
                kIsArabicLang ? arLabel : enLabel,
                style: styleTitle.copyWith(
                  fontSize: fontSize,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              if (arSub != null && enSub != null) ...[
                const SizedBox(height: 4),
                Text(
                  kIsArabicLang ? arSub : enSub,
                  style: styleBody.copyWith(
                    fontSize: 11.5,
                    color: const Color(0xFF8A949E),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return HoverButton(
      onPressed: onTap,
      builder: (context, states) {
        final isFocused = states.isFocused || states.isHovering;
        return Container(
          height: 54,
          decoration: BoxDecoration(
            color: isFocused
                ? const Color(0xE62C3A46)
                : const Color(0xBF1A222A),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isFocused
                  ? const Color(0xFFFCE38A)
                  : const Color(0x4DD5B055),
              width: isFocused ? 2 : 1,
            ),
          ),
          child: Center(
            child: Icon(
              icon,
              color: const Color(0xFFD5B055),
              size: 23,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isWide = size.width >= 820;

    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        final activeAccName = authState is AuthSuccess
            ? authState.user.accountName
            : "Alzaabi TV VIP";

        final liveTile = _buildGlassTile(
          icon: const Icon(
            FluentIcons.t_v_monitor_selected,
            color: Color(0xFFD5B055),
            size: 56,
          ),
          arLabel: "البث المباشر",
          enLabel: "Live TV",
          arSub: "قنوات HD و 8K مباشرة",
          enSub: "HD & 8K Live Channels",
          fontSize: 19,
          minHeight: 190,
          onTap: () => router.pushNamed(screenLive),
        );

        final moviesTile = _buildGlassTile(
          icon: const Icon(
            FluentIcons.my_movies_t_v,
            color: Color(0xFFD5B055),
            size: 38,
          ),
          arLabel: "الأفلام",
          enLabel: "Movies",
          fontSize: 15.5,
          minHeight: 135,
          onTap: () => router.pushNamed(screenMovies),
        );

        final seriesTile = _buildGlassTile(
          icon: const Icon(
            FluentIcons.video,
            color: Color(0xFFD5B055),
            size: 38,
          ),
          arLabel: "المسلسلات",
          enLabel: "Series",
          fontSize: 15.5,
          minHeight: 135,
          onTap: () => router.pushNamed(screenSeries),
        );

        final sportsTile = _buildGlassTile(
          icon: const Icon(
            FontAwesomeIcons.trophy,
            color: Color(0xFFD5B055),
            size: 34,
          ),
          arLabel: "الرياضة",
          enLabel: "Sports",
          fontSize: 15.5,
          minHeight: 135,
          onTap: () => router.pushNamed(screenLive),
        );

        final changePlTile = _buildGlassTile(
          icon: const Icon(
            FluentIcons.bulleted_list,
            color: Color(0xFFD5B055),
            size: 38,
          ),
          arLabel: "تغيير القائمة",
          enLabel: "Change Playlist",
          fontSize: 15.5,
          minHeight: 135,
          onTap: () {
            context.read<SettingsCubit>().disableMenu(true);
            context.read<AuthBloc>().add(AuthLogOut());
            router.goNamed(screenRegister);
          },
        );

        final showcaseAndActions = Column(
          children: [
            GestureDetector(
              onTap: () => router.pushNamed(screenLive),
              child: Container(
                height: isWide ? 215 : 185,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF1F1605),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0x73D5B055),
                    width: 1,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          kImageIntro,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 10,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.70),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xB3D5B055),
                          ),
                        ),
                        child: Text(
                          kIsArabicLang
                              ? "▶ اضغط للبث المباشر 8K"
                              : "▶ Tap for 8K Live TV",
                          style: styleBody.copyWith(
                            fontSize: 11.5,
                            color: const Color(0xFFFCE38A),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildActionTile(
                    icon: FluentIcons.settings,
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => const SettingsPage(),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionTile(
                    icon: FluentIcons.refresh,
                    onTap: () {
                      router.pushNamed(screenDownload);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildActionTile(
                    icon: FluentIcons.sign_out,
                    onTap: () {
                      context.read<SettingsCubit>().disableMenu(true);
                      context.read<AuthBloc>().add(AuthLogOut());
                      router.goNamed(screenRegister);
                    },
                  ),
                ),
              ],
            ),
          ],
        );

        return Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF080B0F),
                Color(0xFF151F28),
                Color(0xFF281E0D),
                Color(0xFF0A0E13),
              ],
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                // Top Header Row (matches HomeView.tsx)
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          kIsArabicLang = !kIsArabicLang;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xD923303A),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0x99D5B055)),
                        ),
                        child: Text(
                          kIsArabicLang
                              ? "🌐 اللغة: العربية (EN)"
                              : "🌐 Lang: English (عربي)",
                          style: styleBody.copyWith(
                            color: const Color(0xFFFCE38A),
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Image.asset(
                            kIconSplash,
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Alzaabi TV",
                              style: styleTitle.copyWith(
                                fontSize: 17,
                                color: const Color(0xFFFCE38A),
                              ),
                            ),
                            Text(
                              activeAccName,
                              style: styleBody.copyWith(
                                fontSize: 11,
                                color: const Color(0xFF8A949E),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Text(
                      kIsArabicLang
                          ? "صلاحية الاشتراك الحالي: غير محدود"
                          : "Current playlist expires: Unlimited",
                      style: styleBody.copyWith(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Responsive 3-Column Bento Grid
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: SizedBox(height: 282, child: liveTile),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 5,
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(child: moviesTile),
                                const SizedBox(width: 12),
                                Expanded(child: seriesTile),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(child: sportsTile),
                                const SizedBox(width: 12),
                                Expanded(child: changePlTile),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 4,
                        child: showcaseAndActions,
                      ),
                    ],
                  )
                else
                  Column(
                    children: [
                      SizedBox(width: double.infinity, child: liveTile),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: moviesTile),
                          const SizedBox(width: 12),
                          Expanded(child: seriesTile),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: sportsTile),
                          const SizedBox(width: 12),
                          Expanded(child: changePlTile),
                        ],
                      ),
                      const SizedBox(height: 12),
                      showcaseAndActions,
                    ],
                  ),

                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.only(top: 10),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: Color(0x33D5B055), width: 1),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        kIsArabicLang
                            ? "Alzaabi TV — النسخة العربية المفعلة"
                            : "Alzaabi TV — Licensed Edition",
                        style: styleBody.copyWith(
                          fontSize: 11.5,
                          color: const Color(0xFFD5B055),
                        ),
                      ),
                      Text(
                        "v$kAppVersion",
                        style: styleTitle.copyWith(
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
