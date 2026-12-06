part of 'helpers.dart';

/// Short global accessor used across the app for static UI strings.
String tr(String arabic) => AppLanguage.tr(arabic);

/// App-wide language state and the Arabic → English dictionary.
///
/// The app was originally Arabic-only. Static UI strings are passed through
/// [AppLanguage.tr]; dynamic strings are translated where they are built.
class AppLanguage {
  static const String _prefsKey = 'app_language';

  static final ValueNotifier<String> code = ValueNotifier<String>('ar');

  static bool get isArabic => code.value == 'ar';

  static ui.TextDirection get direction =>
      isArabic ? ui.TextDirection.rtl : ui.TextDirection.ltr;

  static Locale get locale => Locale(code.value);

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved == 'ar' || saved == 'en') {
        code.value = saved!;
      }
    } catch (e) {
      debugPrint('AppLanguage load error: $e');
    }
  }

  static Future<void> setCode(String value) async {
    if (value != 'ar' && value != 'en') return;
    code.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, value);
    } catch (e) {
      debugPrint('AppLanguage save error: $e');
    }
  }

  static String tr(String arabic) {
    if (isArabic) return arabic;
    return _english[arabic] ?? arabic;
  }

  static const Map<String, String> _english = <String, String>{
    // Main / PIN gate
    'بوابة الحماية الخاصة': 'Private access gate',
    'أدخل رمز المرور (PIN)': 'Enter your PIN',
    'الرمز غير صحيح، حاول مرة أخرى': 'Incorrect PIN, try again',
    'الرمز الافتراضي: 2026': 'Default PIN: 2026',
    'مسح': 'Clear',

    // Notifications
    'الإشعارات تعمل بنجاح ✅ سيصلك تذكير قبل كل مباراة تحددها.':
        'Notifications are working ✅ You will be reminded before every match you set.',

    // Auth / errors
    'الكود غير مفعل أو انتهت صلاحيته':
        'The code is inactive or has expired',
    'تعذر الاتصال بالسيرفر، تأكد من الرابط أو الكود':
        'Could not connect to the server. Check the link or code.',

    // Download / update
    'جارٍ تحميل باقات البث المباشر...': 'Loading live TV packages...',
    'تم تحميل باقات البث المباشر': 'Live TV packages loaded',
    'فشل تحديث البث المباشر': 'Failed to update live TV',
    'جارٍ تحميل باقات الأفلام...': 'Loading movie packages...',
    'تم تحميل باقات الأفلام': 'Movie packages loaded',
    'فشل تحديث الأفلام': 'Failed to update movies',
    'جارٍ تحميل باقات المسلسلات...': 'Loading series packages...',
    'تم تحميل باقات المسلسلات': 'Series packages loaded',
    'فشل تحديث المسلسلات': 'Failed to update series',

    // Register forms
    'الاسم (اختياري)': 'Name (optional)',
    'رابط M3U': 'M3U link',
    'اسم الكود (اختياري)': 'Code name (optional)',
    'السيرفر URL': 'Server URL',
    'المستخدم User': 'Username',
    'كلمة السر Pass': 'Password',
    'نوع القائمة': 'Playlist type',
    'بث مباشر • أفلام • مسلسلات بجودة عالية':
        'Live TV • Movies • Series in high quality',
    'أدخل رابط M3U أولاً': 'Enter the M3U link first',
    'الرابط غير صحيح، تأكد من نسخ الرابط كاملاً':
        'Invalid link. Make sure you copied the full link.',
    'تفريغ + جديد': 'Clear + New',
    'حفظ وتشغيل': 'Save & Play',
    'الحافظة فارغة — انسخ رسالة الكود أولاً':
        'Clipboard is empty — copy the code message first',
    'تم لصق وتعبئة بيانات الكود تلقائياً ✓':
        'Code details pasted and filled automatically ✓',
    '📋 لصق ذكي لكود الواتساب بالكامل':
        '📋 Smart paste for the full WhatsApp code',
    'أدخل رابط السيرفر واسم المستخدم وكلمة السر':
        'Enter the server URL, username and password',
    'هل تريد حذف هذا الكود المحفوظ نهائياً؟':
        'Delete this saved code permanently?',
    'إلغاء': 'Cancel',
    'حذف': 'Delete',
    'لا توجد أكواد محفوظة بعد': 'No saved codes yet',
    'إضافة كود جديد +': 'Add new code +',
    'لا يوجد حساب محفوظ. أضف كودًا للمتابعة.':
        'No saved account. Add a code to continue.',
    '▶ تشغيل الباقة التجريبية المباشرة (Demo)':
        '▶ Play the live demo package (Demo)',
    'كود XTREME': 'XTREME code',
    'الأكواد المحفوظة': 'Saved codes',

    // Movies
    'لا توجد باقات أفلام — اضغط تحديث من الإعدادات':
        'No movie packages — update from Settings',
    'الأفلام المفضلة': 'Favorite Movies',
    'لا توجد أفلام في المفضلة بعد — اضغط على علامة القلب ♥ أعلى أي فيلم لإضافته هنا':
        'No favorite movies yet — tap the heart ♥ on any movie to add it here',
    'لا توجد أفلام في هذه الباقة': 'No movies in this package',

    // Series
    'لا توجد باقات مسلسلات — اضغط تحديث من الإعدادات':
        'No series packages — update from Settings',
    'المسلسلات المفضلة': 'Favorite Series',
    'لا توجد مسلسلات في المفضلة بعد — اضغط على علامة القلب ♥ أعلى أي مسلسل لإضافته هنا':
        'No favorite series yet — tap the heart ♥ on any series to add it here',
    'لا توجد مسلسلات في هذه الباقة': 'No series in this package',

    // Live
    'لا توجد باقات بث مباشر — اضغط تحديث من الإعدادات':
        'No live TV packages — update from Settings',
    'القنوات المفضلة': 'Favorite Channels',
    'لا توجد قنوات في المفضلة بعد — اضغط على علامة القلب ♥ أعلى أي قناة لإضافتها هنا':
        'No favorite channels yet — tap the heart ♥ on any channel to add it here',
    'لا توجد قنوات في هذه الباقة': 'No channels in this package',

    // Favorites
    'المفضلة': 'Favorites',
    'أفلام': 'Movies',
    'مسلسلات': 'Series',
    'قنوات': 'Channels',
    'لا توجد أفلام في المفضلة بعد.\nاضغط على أيقونة الحفظ أعلى أي فيلم لإضافته هنا.':
        'No favorite movies yet.\nTap the save icon on any movie to add it here.',
    'لا توجد مسلسلات في المفضلة بعد.\nاضغط على أيقونة الحفظ أعلى أي مسلسل لإضافته هنا.':
        'No favorite series yet.\nTap the save icon on any series to add it here.',
    'لا توجد قنوات في المفضلة بعد.\nاضغط على أيقونة القلب أعلى أي قناة لإضافتها هنا.':
        'No favorite channels yet.\nTap the heart icon on any channel to add it here.',

    // Settings
    'لم يتم السماح بالإشعارات. فعّلها من إعدادات الهاتف ثم حاول مجددًا.':
        'Notifications are not allowed. Enable them in phone settings and try again.',
    'تم تفعيل إشعارات التطبيق': 'App notifications enabled',
    'إدارة القوائم': 'Manage playlists',
    'تطبيق بث مباشر وأفلام ومسلسلات، مع جدول مباريات محدث تلقائياً.':
        'Live TV, movies and series app with an automatically updated match schedule.',
    'حسناً': 'OK',
    'سجل الدخول لحسابك': 'Sign in to your account',
    'دخول': 'Sign in',
    'إضافة، تعديل أو حذف القوائم': 'Add, edit or delete playlists',
    'اللغة': 'Language',
    'مظهر التطبيق': 'App appearance',
    'مشغل عائم': 'Floating player',
    'تفعيل/تعطيل المشغل العائم': 'Enable/disable the floating player',
    'التنسيق المفضل': 'Preferred format',
    'تخطيط الرئيسية': 'Home layout',
    'اختر بين الشبكة الحديثة أو التخطيط الكلاسيكي.':
        'Choose between the modern grid or the classic layout.',
    'اتجاه التطبيق': 'App orientation',
    'اختر اتجاه الشاشة': 'Choose screen orientation',
    'إشعارات التطبيق': 'App notifications',
    'مفعّلة — ستصل إشعارات المباريات':
        'Enabled — match notifications will arrive',
    'معطّلة — اضغط للتفعيل والسماح بالإشعارات':
        'Disabled — tap to enable and allow notifications',
    'تذكير المباراة': 'Match reminder',
    'تجربة الإشعارات': 'Test notifications',
    'إرسال إشعار تجريبي للتأكد من عملها':
        'Send a test notification to verify it works',
    'تم إرسال الإشعار التجريبي': 'Test notification sent',
    'يرجى تفعيل إشعارات التطبيق والسماح بها أولًا':
        'Please enable and allow app notifications first',
    'قفل فئات الكبار': 'Adult categories lock',
    'قفل فئات الكبار برمز PIN منفصل':
        'Lock adult categories with a separate PIN',
    'يستخدم قفل الكبار رمز PIN منفصل.': 'Adult lock uses a separate PIN.',
    'تحديث البث المباشر': 'Update live TV',
    'تحديث الأفلام': 'Update movies',
    'تحديث المسلسلات': 'Update series',
    'من نحن': 'About us',
    'معلومات الشركة': 'Company information',
    'إصدار التطبيق': 'App version',
    'Alzaabi TV — النسخة الذهبية الخاصة':
        'Alzaabi TV — Special Gold Edition',
    'تم تحديث المحتوى بنجاح': 'Content updated successfully',
    'انتهت مهلة التحديث، تحقق من الاتصال وحاول مجددًا':
        'Update timed out. Check your connection and try again.',
    'جارٍ التحديث...': 'Updating...',
    'سيُغلق هذا الإطار تلقائيًا عند انتهاء التحديث':
        'This dialog closes automatically when the update finishes',
    'شبكة': 'Grid',
    'قائمة': 'List',
    'حديث': 'Modern',
    'كلاسيكي': 'Classic',
    'عمودي': 'Portrait',
    'أفقي': 'Landscape',
    'الحالي': 'Current',
    'داكن': 'Dark',
    'فاتح': 'Light',

    // Section search
    'ابحث في الأفلام...': 'Search movies...',
    'ابحث في المسلسلات...': 'Search series...',
    'ابحث في القنوات...': 'Search channels...',
    'مباشر': 'LIVE',
    'الحلقات': 'Episodes',
    'لا توجد نتائج مطابقة لبحثك': 'No results match your search',

    // Home
    'اليوم': 'Today',
    'تم إلغاء تذكير المباراة': 'Match reminder cancelled',
    'موعد المباراة غير متاح حاليًا': 'Match time is not available right now',
    'المباراة قريبة جدًا أو بدأت بالفعل':
        'The match is too soon or has already started',
    'يرجى السماح بالإشعارات من إعدادات الهاتف':
        'Please allow notifications in phone settings',
    'تذكيرات المباريات': 'Match reminders',
    'لا توجد تذكيرات محفوظة.\nاضغط على أيقونة الجرس في أي مباراة لإضافتها.':
        'No saved reminders.\nTap the bell icon on any match to add one.',
    'يرجى السماح بالإشعارات أولًا': 'Please allow notifications first',
    'تجربة إشعار': 'Test notification',
    'إلغاء الكل': 'Cancel all',
    'الكل': 'All',
    'مباشر على التلفاز': 'Live on TV',
    'جديد': 'New',
    'اضغط هنا لتصفح مكتبة الأفلام الكاملة ←':
        'Tap here to browse the full movie library ←',
    'لا يوجد سجل مشاهدة بعد': 'No watch history yet',
    'بث مباشر': 'Live TV',
    'مباريات اليوم': "Today's matches",
    'اضغط هنا لعرض جدول المباريات الكامل ←':
        'Tap here to view the full match schedule ←',
    'أفضل الأفلام': 'Top movies',
    'أفلام تعرض في السينما': 'Now Playing in Cinemas',
    'أضيف حديثاً': 'Recently added',
    'السجل': 'History',
    'لا توجد أفلام متاحة حالياً': 'No movies available right now',
    'أرشيف التلفاز': 'TV Archive',
    'لا توجد أرشيف فئات': 'No archive categories',
    'تحديث القنوات أو فحص القائمة': 'Update channels or check the list',
    'تحديث البيانات': 'Refresh data',
    'كل المباريات': 'All matches',
    'جاري تحميل جدول مباريات هذا اليوم...':
        "Loading today's match schedule...",
  };
}

/// Persisted light/dark appearance preference.
class AppAppearance {
  static const String _prefsKey = 'app_theme_light';

  static final ValueNotifier<bool> light = ValueNotifier<bool>(false);

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      light.value = prefs.getBool(_prefsKey) ?? false;
    } catch (e) {
      debugPrint('AppAppearance load error: $e');
    }
  }

  static Future<void> setLight(bool value) async {
    light.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, value);
    } catch (e) {
      debugPrint('AppAppearance save error: $e');
    }
  }
}

/// Palette that adapts the custom (non-Fluent) surfaces to light/dark mode.
class AppPalette {
  static bool get isLight => AppAppearance.light.value;

  // The app keeps its dark/gold identity in both modes; "Light" is a softer,
  // lighter charcoal palette so text and posters stay readable.
  static Color get background =>
      isLight ? const Color(0xFF232B36) : const Color(0xFF080B0F);

  static Color get backgroundEnd =>
      isLight ? const Color(0xFF1A212A) : const Color(0xFF0A0D12);

  static Color get card =>
      isLight ? const Color(0xFF2C3744) : const Color(0xFF10141B);

  static Color get cardDark =>
      isLight ? const Color(0xFF27303B) : const Color(0xFF0D1217);

  static Color get dialog =>
      isLight ? const Color(0xFF2C3744) : const Color(0xFF12161D);

  static Color get text =>
      isLight ? const Color(0xFFF7F9FC) : Colors.white;

  static Color get subtext =>
      isLight ? const Color(0xFFC0C8D2) : const Color(0xFF8A949E);

  static Color get hint =>
      isLight ? const Color(0xFF9AA4B0) : const Color(0xFF6C7680);

  static Color get border =>
      isLight ? const Color(0x33FFFFFF) : const Color(0x1FFFFFFF);

  static Color get goldText =>
      isLight ? const Color(0xFFFFE08A) : const Color(0xFFFCE38A);
}
