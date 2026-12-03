import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Bahasa yang didukung aplikasi KOSTARA.
enum KostaraLanguage {
  id(code: 'id', localeTag: 'id_ID', label: 'Indonesia', nativeSubtitle: 'Bahasa Indonesia (Default)'),
  en(code: 'en', localeTag: 'en_US', label: 'English', nativeSubtitle: 'English (International)');

  const KostaraLanguage({
    required this.code,
    required this.localeTag,
    required this.label,
    required this.nativeSubtitle,
  });

  final String code;
  final String localeTag;
  final String label;
  final String nativeSubtitle;

  static KostaraLanguage fromCode(String? raw) {
    if (raw == 'en') return KostaraLanguage.en;
    return KostaraLanguage.id;
  }
}

/// Layanan bahasa persisten (`SharedPreferences`) yang reaktif memperbarui
/// antarmuka aplikasi KOSTARA secara langsung saat bahasa diubah.
class KostaraLocaleService extends ChangeNotifier {
  KostaraLocaleService._();

  static final KostaraLocaleService instance = KostaraLocaleService._();

  static const String _prefKey = 'kostara_app_language';

  KostaraLanguage _language = KostaraLanguage.id;
  bool _loaded = false;

  KostaraLanguage get language => _language;
  bool get isEnglish => _language == KostaraLanguage.en;
  String get displayLabel => _language.label;

  /// Mengembalikan teks Indonesia atau Inggris sesuai bahasa aktif saat ini.
  String tr(String idText, String enText) {
    return isEnglish ? enText : idText;
  }

  /// Memuat bahasa tersimpan dari perangkat saat startup.
  Future<KostaraLanguage> load({bool forceReload = false}) async {
    if (_loaded && !forceReload) return _language;
    try {
      final sp = await SharedPreferences.getInstance();
      final saved = sp.getString(_prefKey);
      _language = KostaraLanguage.fromCode(saved);
      _loaded = true;
      await _applyIntlLocale(_language);
      notifyListeners();
    } catch (e) {
      debugPrint('KostaraLocaleService.load error: $e');
    }
    return _language;
  }

  /// Mengubah bahasa aktif, menyimpannya secara permanen, dan memicu rebuild UI.
  Future<void> setLanguage(KostaraLanguage next) async {
    if (_language == next && _loaded) return;
    _language = next;
    _loaded = true;

    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_prefKey, next.code);
    } catch (e) {
      debugPrint('KostaraLocaleService.setLanguage save error: $e');
    }

    await _applyIntlLocale(next);
    notifyListeners();
  }

  Future<void> _applyIntlLocale(KostaraLanguage lang) async {
    try {
      Intl.defaultLocale = lang.localeTag;
      await initializeDateFormatting(lang.localeTag);
    } catch (e) {
      debugPrint('KostaraLocaleService._applyIntlLocale error: $e');
    }
  }

  @visibleForTesting
  void resetForTest() {
    _language = KostaraLanguage.id;
    _loaded = false;
    notifyListeners();
  }
}

/// InheritedNotifier yang menyiarkan perubahan bahasa ke seluruh route dan
/// widget turunan di dalam `MaterialApp` secara real-time.
class KostaraLocaleScope extends InheritedNotifier<KostaraLocaleService> {
  const KostaraLocaleScope({
    super.key,
    required super.child,
    required KostaraLocaleService notifier,
  }) : super(notifier: notifier);

  static KostaraLocaleService of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<KostaraLocaleScope>();
    return scope?.notifier ?? KostaraLocaleService.instance;
  }
}

/// Helper ergonomis agar widget mana pun dapat menerjemahkan teks sekaligus
/// berlangganan otomatis terhadap perubahan bahasa aktif melalui `context`.
extension KostaraTrExtension on BuildContext {
  String tr(String idText, String enText) {
    return KostaraLocaleScope.of(this).tr(idText, enText);
  }

  bool get isEnglish => KostaraLocaleScope.of(this).isEnglish;
}

/// Helper non-context untuk callback async, SnackBar, atau helper tanpa BuildContext.
String kostaraTr(String idText, String enText) {
  return KostaraLocaleService.instance.tr(idText, enText);
}
