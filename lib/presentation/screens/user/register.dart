part of '../screens.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage>
    with material.TickerProviderStateMixin {
  late material.TabController tabController;

  final int lengthTab = 3;
  final GlobalKey<CardXTREAMState> _xtreamKey = GlobalKey<CardXTREAMState>();
  final GlobalKey<CardM3UState> _m3uKey = GlobalKey<CardM3UState>();

  @override
  void initState() {
    super.initState();
    tabController = material.TabController(
      length: lengthTab,
      vsync: this,
      initialIndex: 1,
    );
  }

  @override
  void dispose() {
    tabController.dispose();
    super.dispose();
  }

  void _startAddNewCode() {
    tabController.animateTo(1);
    _xtreamKey.currentState?.clearFieldsForNewCode();
    _m3uKey.currentState?.clearFieldsForNewCode();
  }

  Future<void> _goBack() async {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }

    // No route to pop (e.g. the app opened directly on the codes page):
    // restore the most recently saved account so the user can reach home.
    final users = await AuthLocale.getListUsers();
    if (!mounted) return;
    if (users.isEmpty) {
      showWarningToast(tr("لا يوجد حساب محفوظ. أضف كودًا للمتابعة."));
      return;
    }
    final user = users.first;
    context.read<AuthBloc>().add(AuthRegister(
          user.userInfo?.username ?? "",
          user.userInfo?.password ?? "",
          user.domain,
          user.accountName,
          typeLogin: user.typeLogin,
          addToPlayList: false,
        ));
  }

  Widget _buildFormSection(BuildContext context, material.ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton(
                style: ButtonStyle(
                  backgroundColor: ButtonState.all(const Color(0xFFD5B055)),
                ),
                onPressed: _startAddNewCode,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      FluentIcons.add,
                      size: 12,
                      color: Colors.black,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      tr("إضافة كود جديد +"),
                      style: styleBody.copyWith(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: () {
                  context.read<AuthBloc>().add(AuthRegister(
                        "demo",
                        "demo",
                        "https://demo.gmax.iptv",
                        "Alzaabi TV Demo",
                        typeLogin: "XTREME",
                      ));
                },
                child: Text(
                  tr("▶ تشغيل الباقة التجريبية المباشرة (Demo)"),
                  style: styleBody.copyWith(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: getSize(context).width,
            child: Row(
              children: [
                SizedBox(
                  width: 80,
                  child: Text(
                    tr('نوع القائمة'),
                    style: styleBody,
                  ),
                ),
                Expanded(
                  child: GFSegmentTabs(
                    height: 28,
                    tabController: tabController,
                    tabBarColor: theme.scaffoldBackgroundColor,
                    labelColor: Colors.black,
                    unselectedLabelColor: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    indicator: BoxDecoration(
                      color: kColorPrimary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    border: Border.all(
                      color: kColorPrimary,
                      width: .6,
                    ),
                    length: lengthTab,
                    indicatorPadding: EdgeInsets.zero,
                    labelPadding: EdgeInsets.zero,
                    tabs: [
                      tr("رابط M3U"),
                      tr("كود XTREME"),
                      tr("الأكواد المحفوظة")
                    ]
                        .map(
                          (text) => Text(
                            text,
                            style: styleBody.copyWith(
                              fontSize: 11.5,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xD9141E27),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0x4DD5B055),
                width: 1,
              ),
            ),
            child: SizedBox(
              width: getSize(context).width,
              height: 290,
              child: BlocConsumer<AuthBloc, AuthState>(
                listener: (context, state) {
                  if (state is AuthSuccess) {
                    router.pushNamed(screenDownload);
                  }
                },
                builder: (context, state) {
                  final isLoading = state is AuthLoading;

                  return GFTabBarView(
                    controller: tabController,
                    children: [
                      CardM3U(key: _m3uKey, isLoading: isLoading),
                      CardXTREAM(key: _xtreamKey, isLoading: isLoading),
                      CardMyPlaylists(
                        isLoading: isLoading,
                        onAddNewTap: _startAddNewCode,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = material.Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isWide = size.width >= 768;

    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        return CardCHeck(
          setting: state.setting,
          child: Container(
            decoration: kDecorBackground,
            width: size.width,
            height: size.height,
            child: Stack(
              children: [
                isWide
                    ? Row(
                        children: [
                          SizedBox(
                            width: size.width * 0.38,
                            child: const IntroImageAnimated(),
                          ),
                          Expanded(
                            child: Center(
                              child: ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 620),
                                child: _buildFormSection(context, theme),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          const SizedBox(
                            height: 185,
                            width: double.infinity,
                            child: IntroImageAnimated(),
                          ),
                          Expanded(
                            child: _buildFormSection(context, theme),
                          ),
                        ],
                      ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: GestureDetector(
                        onTap: _goBack,
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(0xCC12161D),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0x66D5B055),
                              width: 1,
                            ),
                          ),
                          child: const Icon(
                            FluentIcons.forward,
                            size: 18,
                            color: Color(0xFFFCE38A),
                          ),
                        ),
                      ),
                    ),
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

class CardCHeck extends StatelessWidget {
  const CardCHeck({super.key, required this.child, required this.setting});

  final Widget child;
  final String setting;

  @override
  Widget build(BuildContext context) {
    return child;
  }
}
