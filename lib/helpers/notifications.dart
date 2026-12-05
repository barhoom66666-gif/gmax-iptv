part of 'helpers.dart';

/// Local notifications service.
///
/// Handles permission requests, scheduled match reminders and the small set of
/// preferences that belong to notifications (reminder lead time, enabled flag).
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _channelId = "match_reminders_v1";
  static const String _channelName = "تذكير المباريات";
  static const String _channelDescription = "إشعارات قبل انطلاق المباريات";

  static const String _prefsReminders = "scheduled_match_reminders";
  static const String _prefsMinutes = "match_reminder_minutes";
  static const String _prefsEnabled = "app_notifications_enabled";

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _permissionGranted = false;
  SharedPreferences? _prefs;

  bool get permissionGranted => _permissionGranted;

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();

    try {
      tzdata.initializeTimeZones();
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      try {
        tz.setLocalLocation(tz.getLocation("Asia/Dubai"));
      } catch (_) {}
    }

    const android = AndroidInitializationSettings("ic_notification");
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(
      android: android,
      iOS: darwin,
      macOS: darwin,
    );

    try {
      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: (response) {
          // Tapping the notification simply opens the app.
        },
      );
    } catch (e) {
      debugPrint("NotificationService init error: $e");
    }

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    try {
      _permissionGranted =
          await androidImpl?.areNotificationsEnabled() ?? true;
    } catch (_) {
      _permissionGranted = true;
    }

    _initialized = true;
  }

  Future<bool> requestPermission() async {
    await init();
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    try {
      if (androidImpl != null) {
        final granted = await androidImpl.requestNotificationsPermission();
        _permissionGranted =
            granted ?? (await androidImpl.areNotificationsEnabled() ?? false);
      } else {
        _permissionGranted = true;
      }
    } catch (e) {
      debugPrint("NotificationService requestPermission error: $e");
    }
    return _permissionGranted;
  }

  Future<void> requestExactAlarmPermission() async {
    await init();
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    try {
      await androidImpl?.requestExactAlarmsPermission();
    } catch (_) {}
  }

  Future<bool> get enabled async {
    await init();
    return _prefs?.getBool(_prefsEnabled) ?? _permissionGranted;
  }

  Future<void> setEnabled(bool value) async {
    await init();
    await _prefs?.setBool(_prefsEnabled, value);
  }

  Future<int> get reminderMinutes async {
    await init();
    return _prefs?.getInt(_prefsMinutes) ?? 10;
  }

  Future<void> setReminderMinutes(int minutes) async {
    await init();
    await _prefs?.setInt(_prefsMinutes, minutes);
  }

  /// Stable id for a match so a reminder can be cancelled after an app restart.
  int stableId(String value) {
    var hash = 0;
    for (final unit in value.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return 700000 + (hash % 100000);
  }

  Map<String, dynamic> _loadReminders() {
    final raw = _prefs?.getString(_prefsReminders);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return {};
  }

  Future<void> _saveReminders(Map<String, dynamic> data) async {
    await _prefs?.setString(_prefsReminders, jsonEncode(data));
  }

  bool hasReminder(String matchId) => _loadReminders().containsKey(matchId);

  DateTime? reminderTime(String matchId) {
    final raw = _loadReminders()[matchId];
    if (raw is Map && raw["when"] != null) {
      return DateTime.tryParse(raw["when"].toString());
    }
    return null;
  }

  List<Map<String, dynamic>> get scheduledReminders {
    final all = _loadReminders();
    final list = <Map<String, dynamic>>[];
    all.forEach((key, value) {
      if (value is Map) {
        list.add({
          "matchId": key,
          "title": value["title"] ?? "",
          "body": value["body"] ?? "",
          "when": value["when"] ?? "",
        });
      }
    });
    list.sort((a, b) =>
        (a["when"] ?? "").toString().compareTo((b["when"] ?? "").toString()));
    return list;
  }

  Future<bool> scheduleMatchReminder({
    required String matchId,
    required String title,
    required String body,
    required DateTime matchTime,
    int? minutesBefore,
  }) async {
    await init();

    if (!_permissionGranted) {
      final granted = await requestPermission();
      if (!granted) return false;
    }

    final minutes = minutesBefore ?? await reminderMinutes;
    final when = matchTime.subtract(Duration(minutes: minutes));
    if (!when.isAfter(DateTime.now())) return false;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: "ic_notification",
        color: Color(0xFFD5B055),
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      macOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    final scheduled = tz.TZDateTime.from(when, tz.local);
    final id = stableId(matchId);

    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: "match:$matchId",
      );
    } on PlatformException catch (e) {
      if (e.code == "exact_alarms_not_permitted") {
        // Fall back to an inexact alarm when the system does not grant exact
        // alarm access (Android 14+).
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          scheduled,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: "match:$matchId",
        );
      } else {
        rethrow;
      }
    }

    final all = _loadReminders();
    all[matchId] = {
      "title": title,
      "body": body,
      "when": when.toIso8601String(),
    };
    await _saveReminders(all);
    return true;
  }

  Future<void> cancelMatchReminder(String matchId) async {
    await init();
    try {
      await _plugin.cancel(stableId(matchId));
    } catch (_) {}
    final all = _loadReminders();
    all.remove(matchId);
    await _saveReminders(all);
  }

  Future<void> cancelAllReminders() async {
    await init();
    try {
      await _plugin.cancelAll();
    } catch (_) {}
    await _saveReminders({});
  }

  Future<bool> showTestNotification() async {
    await init();
    if (!_permissionGranted) {
      final granted = await requestPermission();
      if (!granted) return false;
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: "ic_notification",
        color: Color(0xFFD5B055),
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      macOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    try {
      await _plugin.show(
        799999,
        "Alzaabi TV",
        tr("الإشعارات تعمل بنجاح ✅ سيصلك تذكير قبل كل مباراة تحددها."),
        details,
      );
      return true;
    } catch (e) {
      debugPrint("NotificationService showTestNotification error: $e");
      return false;
    }
  }
}
