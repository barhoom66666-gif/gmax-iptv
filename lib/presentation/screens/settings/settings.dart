part of '../screens.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // Local UI preferences (kept in memory for the session)
  int _languageIndex = 0;
  int _themeIndex = 0;
  int _formatIndex = 0;
  int _homeLayoutIndex = 0;
  int _orientationIndex = 0;
  bool _floatingPlayer = true;
  bool _hardwareAcceleration = true;
  bool _adultLock = false;
  bool _showUpdateActions = false;
  int _reminderMinutes = 10;
  int _storageLimitGb = 10;
  bool _notificationsEnabled = false;

  static const _languages = ["العربية", "English"];
  static const _themes = ["Dark", "Light"];
  static const _formats = ["Auto", "شبكة", "قائمة"];
  static const _reminderOptions = [5, 10, 15, 30];
  static const _storageOptions = [5, 10, 20, 50];

  @override
  void initState() {
    super.initState();
    _loadNotificationPrefs();
  }

  Future<void> _loadNotificationPrefs() async {
    final service = NotificationService.instance;
    try {
      await service.init();
      final minutes = await service.reminderMinutes;
      final enabled = await service.enabled;
      if (!mounted) return;
      setState(() {
        _reminderMinutes = minutes;
        _notificationsEnabled = enabled;
      });
    } catch (e) {
      debugPrint("Settings notifications load error: $e");
    }
  }

  Future<void> _toggleNotifications(bool value) async {
    final service = NotificationService.instance;
    if (value) {
      final granted = await service.requestPermission();
      if (!granted) {
        if (mounted) setState(() => _notificationsEnabled = false);
        showWarningToast(
            "لم يتم السماح بالإشعارات. فعّلها من إعدادات الهاتف ثم حاول مجددًا.");
        return;
      }
      await service.setEnabled(true);
      if (mounted) setState(() => _notificationsEnabled = true);
      showSoftToast("تم تفعيل إشعارات التطبيق");
    } else {
      await service.setEnabled(false);
      if (mounted) setState(() => _notificationsEnabled = false);
    }
  }

  void _close() {
    context.read<SearchCubit>().addSearch("", null, false);
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _showPickerDialog({
    required String title,
    required List<String> options,
    required int selected,
    required ValueChanged<int> onSelected,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Center(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Container(
              width: 300,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF12161D),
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
                  Text(
                    title,
                    style: styleTitle.copyWith(
                      fontSize: 16,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (int i = 0; i < options.length; i++)
                    GestureDetector(
                      onTap: () {
                        onSelected(i);
                        Navigator.of(dialogContext).pop();
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: i == selected
                              ? const Color(0x33D5B055)
                              : const Color(0xFF181E27),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: i == selected
                                ? const Color(0xFFD5B055)
                                : const Color(0x1FFFFFFF),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              options[i],
                              style: styleBody.copyWith(
                                fontSize: 13.5,
                                color: i == selected
                                    ? const Color(0xFFFCE38A)
                                    : Colors.white,
                              ),
                            ),
                            const Spacer(),
                            if (i == selected)
                              const Icon(
                                FluentIcons.check_mark,
                                size: 14,
                                color: Color(0xFFFCE38A),
                              ),
                          ],
                        ),
                      ),
                    ),
                  GestureDetector(
                    onTap: () => Navigator.of(dialogContext).pop(),
                    child: Center(
                      child: Text(
                        "إلغاء",
                        style: styleBody.copyWith(
                          fontSize: 13,
                          color: const Color(0xFF8A949E),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showPlaylistsDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Center(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Container(
              width: 340,
              height: 440,
              decoration: BoxDecoration(
                color: const Color(0xFF12161D),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0x33D5B055),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Text(
                          "إدارة القوائم",
                          style: styleTitle.copyWith(
                            fontSize: 16,
                            color: Colors.white,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => Navigator.of(dialogContext).pop(),
                          child: const Icon(
                            FluentIcons.chrome_close,
                            size: 14,
                            color: Color(0xFF8A949E),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Expanded(child: PlayListSetting()),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showAboutDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Center(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Container(
              width: 310,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF12161D),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: const Color(0x33D5B055),
                  width: 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      kIconSplash,
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    "Alzaabi TV",
                    style: styleTitle.copyWith(
                      fontSize: 18,
                      color: const Color(0xFFFCE38A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "النسخة الذهبية الخاصة — $kAppVersion",
                    style: styleBody.copyWith(
                      fontSize: 12,
                      color: const Color(0xFFB0B8C0),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "تطبيق بث مباشر وأفلام ومسلسلات، مع جدول مباريات محدث تلقائياً.",
                    textAlign: TextAlign.center,
                    style: styleBody.copyWith(
                      fontSize: 12.5,
                      color: const Color(0xFF8A949E),
                    ),
                  ),
                  const SizedBox(height: 18),
                  GestureDetector(
                    onTap: () => Navigator.of(dialogContext).pop(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 26, vertical: 9),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE5C158), Color(0xFF9A711C)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        "حسناً",
                        style: styleBody.copyWith(
                          fontSize: 13,
                          color: const Color(0xFF090C10),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _iconBadge(IconData icon, Color color, {double size = 36}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withOpacity(0.55), width: 1),
      ),
      child: Center(
        child: Icon(icon, size: size * 0.5, color: color),
      ),
    );
  }

  Widget _chevron() {
    return const Icon(
      FluentIcons.chevron_left,
      size: 12,
      color: Color(0xFF7C8594),
    );
  }

  Widget _settingCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final content = Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF10141B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x1FFFFFFF), width: 1),
      ),
      child: Row(
        children: [
          _iconBadge(icon, iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: styleTitle.copyWith(
                    fontSize: 14.5,
                    color: Colors.white,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: styleBody.copyWith(
                      fontSize: 11.5,
                      color: const Color(0xFF8A949E),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing,
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: content,
    );
  }

  Widget _toggle(bool value, ValueChanged<bool> onChanged) {
    return ToggleSwitch(
      checked: value,
      onChanged: onChanged,
      style: ToggleSwitchThemeData(
        checkedDecoration: ButtonState.all(
          const BoxDecoration(
            color: Color(0xFFD5B055),
            borderRadius: BorderRadius.all(Radius.circular(100)),
          ),
        ),
        uncheckedDecoration: ButtonState.all(
          const BoxDecoration(
            color: Color(0x00000000),
            border: Border.fromBorderSide(
              BorderSide(color: Color(0xFFB9C0C8), width: 1.4),
            ),
            borderRadius: BorderRadius.all(Radius.circular(100)),
          ),
        ),
        checkedKnobDecoration: ButtonState.all(
          const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.all(Radius.circular(100)),
          ),
        ),
        uncheckedKnobDecoration: ButtonState.all(
          const BoxDecoration(
            color: Color(0xFFB9C0C8),
            borderRadius: BorderRadius.all(Radius.circular(100)),
          ),
        ),
      ),
    );
  }

  Widget _segmented({
    required List<String> labels,
    required List<IconData> icons,
    required int selected,
    required ValueChanged<int> onChanged,
  }) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFF0B0E13),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x2FFFFFFF), width: 1),
      ),
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: selected == i
                        ? const LinearGradient(
                            colors: [Color(0xFFE5C158), Color(0xFF9A711C)],
                          )
                        : null,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        icons[i],
                        size: 14,
                        color: selected == i
                            ? const Color(0xFF090C10)
                            : const Color(0xFFB0B8C0),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        labels[i],
                        style: styleBody.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: selected == i
                              ? const Color(0xFF090C10)
                              : const Color(0xFFB0B8C0),
                        ),
                      ),
                      if (selected == i) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          FluentIcons.check_mark,
                          size: 11,
                          color: Color(0xFF090C10),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _segmentedCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required List<String> labels,
    required List<IconData> icons,
    required int selected,
    required ValueChanged<int> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF10141B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x1FFFFFFF), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconBadge(icon, iconColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: styleTitle.copyWith(
                        fontSize: 14.5,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: styleBody.copyWith(
                        fontSize: 11.5,
                        color: const Color(0xFF8A949E),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _segmented(
            labels: labels,
            icons: icons,
            selected: selected,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF080B0F), Color(0xFF0A0D12)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header back arrow only
              Container(
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: _close,
                  child: const Padding(
                    padding: EdgeInsets.all(6.0),
                    child: Icon(
                      FluentIcons.forward,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  children: [
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (context, authState) {
                        final subtitle = authState is AuthSuccess
                            ? "متصل: ${authState.user.accountName}"
                            : "سجل الدخول لحسابك";
                        return _settingCard(
                          icon: FluentIcons.signin,
                          iconColor: const Color(0xFFD5B055),
                          title: "دخول",
                          subtitle: subtitle,
                          trailing: _chevron(),
                          onTap: () => router.pushNamed(screenRegister),
                        );
                      },
                    ),
                    _settingCard(
                      icon: FluentIcons.list,
                      iconColor: const Color(0xFF4CA3DD),
                      title: "إدارة القوائم",
                      subtitle: "إضافة، تعديل أو حذف القوائم",
                      trailing: _chevron(),
                      onTap: _showPlaylistsDialog,
                    ),
                    _settingCard(
                      icon: FluentIcons.globe,
                      iconColor: const Color(0xFFB0B8C0),
                      title: "اللغة",
                      subtitle: "Current: ${_languages[_languageIndex]}",
                      trailing: _chevron(),
                      onTap: () => _showPickerDialog(
                        title: "اللغة",
                        options: _languages,
                        selected: _languageIndex,
                        onSelected: (i) => setState(() => _languageIndex = i),
                      ),
                    ),
                    _settingCard(
                      icon: FluentIcons.color,
                      iconColor: const Color(0xFFB0B8C0),
                      title: "مظهر التطبيق",
                      subtitle: "Current: ${_themes[_themeIndex]}",
                      trailing: _chevron(),
                      onTap: () => _showPickerDialog(
                        title: "مظهر التطبيق",
                        options: _themes,
                        selected: _themeIndex,
                        onSelected: (i) => setState(() => _themeIndex = i),
                      ),
                    ),
                    _settingCard(
                      icon: FluentIcons.picture,
                      iconColor: const Color(0xFFB0B8C0),
                      title: "مشغل عائم",
                      subtitle: "تفعيل/تعطيل المشغل العائم",
                      trailing: _toggle(
                        _floatingPlayer,
                        (v) => setState(() => _floatingPlayer = v),
                      ),
                    ),
                    _settingCard(
                      icon: FluentIcons.video,
                      iconColor: const Color(0xFFB0B8C0),
                      title: "التنسيق المفضل",
                      subtitle: "Current: ${_formats[_formatIndex]}",
                      trailing: _chevron(),
                      onTap: () => _showPickerDialog(
                        title: "التنسيق المفضل",
                        options: _formats,
                        selected: _formatIndex,
                        onSelected: (i) => setState(() => _formatIndex = i),
                      ),
                    ),
                    _segmentedCard(
                      icon: FluentIcons.tiles,
                      iconColor: const Color(0xFF9B7BE0),
                      title: "تحطيط الرئيسية",
                      subtitle: "اختر بين الشبكة الحديثة أو التحطيط الكلاسيكي.",
                      labels: const ["حديث", "كلاسيكي"],
                      icons: const [FluentIcons.view_all, FluentIcons.tiles],
                      selected: _homeLayoutIndex,
                      onChanged: (i) => setState(() => _homeLayoutIndex = i),
                    ),
                    _segmentedCard(
                      icon: FluentIcons.rotate,
                      iconColor: const Color(0xFF9B7BE0),
                      title: "اتجاه التطبيق",
                      subtitle: "اختر اتجاه الشاشة",
                      labels: const ["عمودي", "أفقي"],
                      icons: const [FluentIcons.tiles, FluentIcons.view_all],
                      selected: _orientationIndex,
                      onChanged: (i) {
                        setState(() => _orientationIndex = i);
                        SystemChrome.setPreferredOrientations(
                          i == 0
                              ? [
                                  DeviceOrientation.portraitUp,
                                  DeviceOrientation.portraitDown,
                                ]
                              : [
                                  DeviceOrientation.landscapeLeft,
                                  DeviceOrientation.landscapeRight,
                                ],
                        );
                      },
                    ),
                    _settingCard(
                      icon: FluentIcons.settings_sync,
                      iconColor: const Color(0xFFB0B8C0),
                      title: "Hardware Acceleration",
                      subtitle:
                          "Uses the device's hardware for smoother playback. Disable if you experience crashes.",
                      trailing: _toggle(
                        _hardwareAcceleration,
                        (v) => setState(() => _hardwareAcceleration = v),
                      ),
                    ),
                    _settingCard(
                      icon: FluentIcons.ringer,
                      iconColor: const Color(0xFFD5A03A),
                      title: "إشعارات التطبيق",
                      subtitle: _notificationsEnabled
                          ? "مفعّلة — ستصل إشعارات المباريات"
                          : "معطّلة — اضغط للتفعيل والسماح بالإشعارات",
                      trailing: _toggle(
                        _notificationsEnabled,
                        _toggleNotifications,
                      ),
                    ),
                    _settingCard(
                      icon: FluentIcons.ringer,
                      iconColor: const Color(0xFFB0B8C0),
                      title: "تدكير المباراة",
                      subtitle: "الحالي: $_reminderMinutes دقيقة قبل",
                      trailing: _chevron(),
                      onTap: () => _showPickerDialog(
                        title: "تدكير المباراة",
                        options:
                            _reminderOptions.map((e) => "$e دقيقة قبل").toList(),
                        selected:
                            _reminderOptions.indexOf(_reminderMinutes),
                        onSelected: (i) {
                          final minutes = _reminderOptions[i];
                          setState(() => _reminderMinutes = minutes);
                          NotificationService.instance
                              .setReminderMinutes(minutes);
                        },
                      ),
                    ),
                    _settingCard(
                      icon: FluentIcons.ringer,
                      iconColor: const Color(0xFFD5A03A),
                      title: "تجربة الإشعارات",
                      subtitle: "إرسال إشعار تجريبي للتأكد من عملها",
                      trailing: _chevron(),
                      onTap: () async {
                        final ok = await NotificationService.instance
                            .showTestNotification();
                        if (ok) {
                          showSoftToast("تم إرسال الإشعار التجريبي");
                        } else {
                          showWarningToast(
                              "يرجى تفعيل إشعارات التطبيق والسماح بها أولًا");
                        }
                      },
                    ),
                    _settingCard(
                      icon: FluentIcons.database,
                      iconColor: const Color(0xFFD5A03A),
                      title: "Storage Limit",
                      subtitle: "GB $_storageLimitGb",
                      trailing: _chevron(),
                      onTap: () => _showPickerDialog(
                        title: "Storage Limit",
                        options:
                            _storageOptions.map((e) => "GB $e").toList(),
                        selected:
                            _storageOptions.indexOf(_storageLimitGb),
                        onSelected: (i) => setState(
                            () => _storageLimitGb = _storageOptions[i]),
                      ),
                    ),
                    _settingCard(
                      icon: FluentIcons.shield,
                      iconColor: const Color(0xFFE23B3B),
                      title: "قفل فئات الكبار",
                      subtitle: "قفل فئات الكبار برمز PIN منفصل",
                      trailing: _toggle(
                        _adultLock,
                        (v) => setState(() => _adultLock = v),
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10141B),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0x2F4CA3DD),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            "يستخدم قفل الكبار رمز PIN منفصل.",
                            style: styleBody.copyWith(
                              fontSize: 12,
                              color: const Color(0xFFB0B8C0),
                            ),
                          ),
                          const Spacer(),
                          const Icon(
                            FluentIcons.info,
                            size: 15,
                            color: Color(0xFF4CA3DD),
                          ),
                        ],
                      ),
                    ),
                    _settingCard(
                      icon: FluentIcons.sync,
                      iconColor: const Color(0xFFB0B8C0),
                      title: "Update Content",
                      subtitle: "Update Live TV, Movies & Series",
                      trailing: Icon(
                        _showUpdateActions
                            ? FluentIcons.chevron_up
                            : FluentIcons.chevron_down,
                        size: 12,
                        color: const Color(0xFF7C8594),
                      ),
                      onTap: () => setState(
                          () => _showUpdateActions = !_showUpdateActions),
                    ),
                    if (_showUpdateActions)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0D1117),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0x1FFFFFFF),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            _updateAction(
                              "تحديث البث المباشر",
                              FluentIcons.t_v_monitor,
                              kUpdateLive,
                            ),
                            _updateAction(
                              "تحديث الأفلام",
                              FluentIcons.my_movies_t_v,
                              kUpdateMovies,
                            ),
                            _updateAction(
                              "تحديث المسلسلات",
                              FluentIcons.video,
                              kUpdateSeries,
                            ),
                          ],
                        ),
                      ),
                    _settingCard(
                      icon: FluentIcons.city_next,
                      iconColor: const Color(0xFFD5A03A),
                      title: "من نحن",
                      subtitle: "معلومات الشركة",
                      trailing: _chevron(),
                      onTap: _showAboutDialog,
                    ),
                    _settingCard(
                      icon: FluentIcons.settings_sync,
                      iconColor: const Color(0xFFD5B055),
                      title: "إصدار التطبيق",
                      subtitle: "Alzaabi TV — النسخة الذهبية الخاصة",
                      trailing: Text(
                        kAppVersion,
                        style: styleBody.copyWith(
                          fontSize: 12,
                          color: const Color(0xFF8A949E),
                        ),
                      ),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _runContentUpdate(String label, String type) async {
    final bloc = context.read<DownloadBloc>();
    if (bloc.state is DownloadLoading) return;

    bool dialogOpen = true;
    bool finished = false;
    final navigator = Navigator.of(context, rootNavigator: true);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _UpdateProgressDialog(title: label),
    ).whenComplete(() => dialogOpen = false);

    late final StreamSubscription<DownloadState> sub;
    sub = bloc.stream.listen((state) {
      if (state is! DownloadFinish && state is! DownloadError) return;
      if (finished) return;
      finished = true;
      sub.cancel();

      if (dialogOpen && navigator.canPop()) navigator.pop();
      if (!mounted) return;

      setState(() => _showUpdateActions = false);
      if (state is DownloadError) {
        showWarningToast("تعذر إكمال التحديث: ${state.message}");
      } else {
        showSoftToast("تم تحديث المحتوى بنجاح");
        context.read<CategoriesCubit>().initialCategories();
      }
    });

    IpTvApi.clearMemoryCaches();
    if (type == kUpdateMovies) {
      bloc.add(DownloadMoviesEvent(forceAll: false));
    } else if (type == kUpdateSeries) {
      bloc.add(DownloadSeriesEvent());
    } else {
      bloc.add(DownloadLivesEvent(forceAll: false));
    }

    // Safety net: never leave the progress dialog stuck forever.
    Future.delayed(const Duration(minutes: 10)).then((_) {
      if (finished || !mounted) return;
      finished = true;
      sub.cancel();
      if (dialogOpen && navigator.canPop()) navigator.pop();
      showWarningToast("انتهت مهلة التحديث، تحقق من الاتصال وحاول مجددًا");
    });
  }

  Widget _updateAction(String label, IconData icon, String type) {
    return BlocBuilder<DownloadBloc, DownloadState>(
      builder: (context, state) {
        final isLoading = state is DownloadLoading;
        final progress = state is DownloadLoading ? (state.progress ?? 0) : 0;
        final total = state is DownloadLoading ? (state.total ?? 0) : 0;
        return GestureDetector(
          onTap: isLoading ? null : () => _runContentUpdate(label, type),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF161C25),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0x1FFFFFFF), width: 1),
            ),
            child: Row(
              children: [
                Icon(icon, size: 17, color: const Color(0xFFD5B055)),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: styleBody.copyWith(
                    fontSize: 13,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                if (isLoading)
                  Text(
                    "($progress/$total)",
                    style: styleBody.copyWith(
                      fontSize: 11.5,
                      color: const Color(0xFFFCE38A),
                    ),
                  )
                else
                  const Icon(
                    FluentIcons.download,
                    size: 15,
                    color: Color(0xFF8A949E),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Auto-closing progress dialog shown while content is being refreshed.
class _UpdateProgressDialog extends StatelessWidget {
  final String title;

  const _UpdateProgressDialog({required this.title});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Center(
        child: Container(
          width: 300,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF12161D),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x33D5B055), width: 1),
          ),
          child: BlocBuilder<DownloadBloc, DownloadState>(
            builder: (context, state) {
              final progress =
                  state is DownloadLoading ? (state.progress ?? 0) : 0;
              final total = state is DownloadLoading ? (state.total ?? 0) : 0;
              final label =
                  state is DownloadLoading ? state.label : "جارٍ التحديث...";

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 4),
                  LoadingAnimationWidget.staggeredDotsWave(
                    size: 34,
                    color: const Color(0xFFFCE38A),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: styleTitle.copyWith(
                      fontSize: 15,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: styleBody.copyWith(
                      fontSize: 12,
                      color: const Color(0xFF8A949E),
                    ),
                  ),
                  if (total > 0) ...[
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: material.LinearProgressIndicator(
                        value: progress / total,
                        minHeight: 6,
                        backgroundColor: const Color(0xFF1E2630),
                        color: const Color(0xFFD5B055),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "$progress / $total",
                      style: styleBody.copyWith(
                        fontSize: 11,
                        color: const Color(0xFFFCE38A),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    "سيُغلق هذا الإطار تلقائيًا عند انتهاء التحديث",
                    textAlign: TextAlign.center,
                    style: styleBody.copyWith(
                      fontSize: 10.5,
                      color: const Color(0xFF6C7680),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
