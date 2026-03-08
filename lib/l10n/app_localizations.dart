import 'package:flutter/material.dart';
import 'langs/zh.dart';
import 'langs/en.dart';

/// 国际化文本
class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// 语言包映射
  static final Map<String, Map<String, String>> _localizedValues = {
    'zh': zh,
    'en': en,
  };

  String get(String key) {
    return _localizedValues[locale.languageCode]?[key] ?? key;
  }

  // ==================== 通用 ====================
  String get appName => get('app_name');
  String get cancel => get('cancel');
  String get confirm => get('confirm');
  String get save => get('save');
  String get loading => get('loading');
  String get success => get('success');
  String get error => get('error');
  String get retry => get('retry');
  String get noData => get('no_data');
  String get tapToRetry => get('tap_to_retry');
  String get tapToRefresh => get('tap_to_refresh');
  String get noMore => get('no_more');
  String get pullToRefresh => get('pull_to_refresh');
  String get releaseToRefresh => get('release_to_refresh');
  String get refreshing => get('refreshing');
  String get refreshComplete => get('refresh_complete');
  String get refreshFailed => get('refresh_failed');
  String get pullToLoad => get('pull_to_load');
  String get releaseToLoad => get('release_to_load');
  String get loadingMore => get('loading_more');
  String get loadComplete => get('load_complete');
  String get loadFailed => get('load_failed');
  String get lastUpdate => get('last_update');

  // ==================== 认证 ====================
  String get login => get('login');
  String get logout => get('logout');
  String get logoutConfirm => get('logout_confirm');
  String get username => get('username');
  String get password => get('password');
  String get pleaseInputUsername => get('please_input_username');
  String get pleaseInputPassword => get('please_input_password');
  String get welcome => get('welcome');
  String get rememberMe => get('remember_me');

  // ==================== 设置 ====================
  String get settings => get('settings');
  String get theme => get('theme');
  String get themeBlue => get('theme_blue');
  String get themeGreen => get('theme_green');
  String get themeMode => get('theme_mode');
  String get themeLight => get('theme_light');
  String get themeDark => get('theme_dark');
  String get themeSystem => get('theme_system');
  String get language => get('language');
  String get chinese => get('chinese');
  String get english => get('english');
  String get debugSettings => get('debug_settings');
  String get baseUrl => get('base_url');
  String get activateMembership => get('activate_membership');
  String get cardCode => get('card_code');
  String get pleaseInputCardCode => get('please_input_card_code');
  String get activate => get('activate');
  String get freeCardCode => get('free_card_code');

  // ==================== 用户 ====================
  String get home => get('home');
  String get userId => get('user_id');
  String get email => get('email');
  String get phone => get('phone');
  String get unknownUser => get('unknown_user');
  String get profile => get('profile');
  String get storyLink => get('story_link');
  String get storyLinkHint => get('story_link_hint');
  String get startReading => get('start_reading');
  String get readingLoading => get('reading_loading');
  String get readFailed => get('read_failed');
  String get decryptFailed => get('decrypt_failed');
  String get pleaseInputLink => get('please_input_link');
  String get vipStatus => get('vip_status');
  String get vipExpiry => get('vip_expiry');
  String get joinDate => get('join_date');
  String get lastLogin => get('last_login');
  String get readingHistory => get('reading_history');
  String get storiesCount => get('stories_count');
  String get reread => get('reread');
  String get unknownTime => get('unknown_time');
  String get clipboardLinkDetected => get('clipboard_link_detected');
  String get clipboardUseLink => get('clipboard_use_link');
  String get clipboardConfirm => get('clipboard_confirm');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['zh', 'en'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
