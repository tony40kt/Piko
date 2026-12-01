import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// 多語系文字。
///
/// 所有字串都存在 <code>assets/json/i18n/*.json</code>，
/// 新增語言只需加一個 JSON 檔，唔需要改 Dart 程式碼。
class AppLocalizations {
  AppLocalizations(this.locale, this._strings);

  /// 目前語系
  final Locale locale;

  /// 目前語系的字串表
  final Map<String, String> _strings;

  /// 支援的語系清單
  static const supportedLocales = <Locale>[
    Locale('en'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant', countryCode: 'TW'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans', countryCode: 'CN'),
  ];

  /// 本地化代理清單（自訂文字 + Flutter 內建元件）
  static const localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  /// 自訂文字的代理
  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// 由 context 取得目前的本地化文字。
  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations)!;

  static const List<String> _allAssets = [
    'assets/json/i18n/en.json',
    'assets/json/i18n/zh-TW.json',
    'assets/json/i18n/zh-CN.json',
  ];

  static final Map<String, Map<String, String>> _cache = {};
  static bool _preloaded = false;

  /// 預先載入所有語系字典。
  ///
  /// 預載後 [delegate] 會以同步方式提供文字，首幀即可正確顯示，
  /// 亦令 widget test 唔需要等待真實 I/O。
  static Future<void> preload({AssetBundle? bundle}) async {
    for (final asset in _allAssets) {
      if (_cache.containsKey(asset)) continue;
      try {
        _cache[asset] = await _loadStringsAsset(asset, bundle);
      } catch (_) {
        _cache[asset] = const <String, String>{};
      }
    }
    _preloaded = true;
  }

  static Map<String, String>? _cacheFor(Locale locale) {
    if (!_preloaded) return null;
    final strings = _cache[_assetFor(locale)];
    if (strings == null || strings.isEmpty) return null;
    return strings;
  }

  /// 低記憶體時清空已載入的語系字典快取。
  ///
  /// 清空後唔影響目前畫面上已建立的 [AppLocalizations] 實例
  /// （它們仍持有自己的字串表）；下一次 delegate 需要文字時會
  /// 重新由 assets 讀取。
  static void clearCache() {
    _cache.clear();
    _preloaded = false;
  }

  /// 取得字串；可用 args 代入 <code>{key}</code> 佔位符。
  ///
  /// 缺少翻譯時退回 key 本身，方便開發時一眼看出未翻譯項目。
  String t(String key, {Map<String, String>? args}) {
    var value = _strings[key] ?? key;
    if (args != null) {
      args.forEach((name, replacement) {
        value = value.replaceAll('{$name}', replacement);
      });
    }
    return value;
  }

  // 常用字串的具名存取器（讓畫面程式碼更易讀）。
  String get appTitle => t('appTitle');
  String get createProfileTitle => t('createProfileTitle');
  String get nameLabel => t('nameLabel');
  String get nameRequired => t('nameRequired');
  String get createProfileButton => t('createProfileButton');
  String get selectProfileTitle => t('selectProfileTitle');
  String get homeTitle => t('homeTitle');
  String get addProfile => t('addProfile');
  String get settingsTitle => t('settingsTitle');
  String get islandTitle => t('islandTitle');
  String get houseTitle => t('houseTitle');
  String get gamesTitle => t('gamesTitle');
  String get coinLabel => t('coinsLabel');

  /// 歡迎訊息，將 {name} 替換為名字。
  String welcome(String name) => t('welcome', args: {'name': name});
}

/// 語系對應的字典檔路徑。
String _assetFor(Locale locale) {
  if (locale.languageCode != 'zh') return 'assets/json/i18n/en.json';
  final isTraditional = locale.scriptCode == 'Hant' ||
      (locale.scriptCode == null &&
          const ['TW', 'HK', 'MO'].contains(locale.countryCode));
  return isTraditional
      ? 'assets/json/i18n/zh-TW.json'
      : 'assets/json/i18n/zh-CN.json';
}

/// 本地化代理實作。
class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      const ['en', 'zh'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) {
    final cached = AppLocalizations._cacheFor(locale);
    if (cached != null) {
      return SynchronousFuture<AppLocalizations>(
        AppLocalizations(locale, cached),
      );
    }
    return _loadAsync(locale);
  }

  static Future<AppLocalizations> _loadAsync(Locale locale) async {
    Map<String, String> strings;
    try {
      strings = await _loadStringsAsset(_assetFor(locale));
    } catch (_) {
      // 字典檔缺失時退回英文，唔好令整個 App 開唔到。
      strings = await _loadStringsAsset('assets/json/i18n/en.json');
    }
    return AppLocalizations(locale, strings);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

/// 讀取並解析單一字典檔。
Future<Map<String, String>> _loadStringsAsset(
  String asset, [
  AssetBundle? bundle,
]) async {
  final raw = await (bundle ?? rootBundle).loadString(asset);
  final decoded = jsonDecode(raw) as Map<String, dynamic>;
  return decoded.map((key, value) => MapEntry(key, value.toString()));
}
