import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/locale_provider.dart';
import '../l10n/app_localizations.dart';
import '../services/user_manager.dart';
import '../http/http_config.dart';
import '../router/routes.dart';
import '../widgets/app_button.dart';
import '../widgets/dialog_util.dart';
import '../utils/app_colors.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _baseUrlController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _baseUrlController.text = HttpConfig.baseUrl;
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    super.dispose();
  }

  Future<void> _handleLogout() async {
    final l10n = AppLocalizations.of(context);
    final confirm = await DialogUtil.showConfirm(
      context,
      title: l10n.logout,
      content: l10n.logoutConfirm,
      confirmColor: context.errorColor,
    );

    if (confirm == true && mounted) {
      await UserManager.instance.logout();
      if (mounted) {
        context.go(Routes.login);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final themeProvider = context.watch<ThemeProvider>();
    final localeProvider = context.watch<LocaleProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        children: [
          // 主题颜色
          _buildSectionTitle(l10n.theme),
          RadioListTile<ThemeColor>(
            title: Text(l10n.themeBlue),
            value: ThemeColor.blue,
            groupValue: themeProvider.themeColor,
            activeColor: context.primaryColor,
            onChanged: (value) => themeProvider.setThemeColor(value!),
          ),
          RadioListTile<ThemeColor>(
            title: Text(l10n.themeGreen),
            value: ThemeColor.green,
            groupValue: themeProvider.themeColor,
            activeColor: context.primaryColor,
            onChanged: (value) => themeProvider.setThemeColor(value!),
          ),
          Divider(color: context.dividerColor),

          // 显示模式
          _buildSectionTitle(l10n.themeMode),
          RadioListTile<ThemeBrightness>(
            title: Text(l10n.themeLight),
            value: ThemeBrightness.light,
            groupValue: themeProvider.themeBrightness,
            activeColor: context.primaryColor,
            onChanged: (value) => themeProvider.setThemeBrightness(value!),
          ),
          RadioListTile<ThemeBrightness>(
            title: Text(l10n.themeDark),
            value: ThemeBrightness.dark,
            groupValue: themeProvider.themeBrightness,
            activeColor: context.primaryColor,
            onChanged: (value) => themeProvider.setThemeBrightness(value!),
          ),
          RadioListTile<ThemeBrightness>(
            title: Text(l10n.themeSystem),
            value: ThemeBrightness.system,
            groupValue: themeProvider.themeBrightness,
            activeColor: context.primaryColor,
            onChanged: (value) => themeProvider.setThemeBrightness(value!),
          ),
          Divider(color: context.dividerColor),

          // 语言设置
          _buildSectionTitle(l10n.language),
          RadioListTile<Locale>(
            title: Text(l10n.chinese),
            value: const Locale('zh'),
            groupValue: localeProvider.locale,
            activeColor: context.primaryColor,
            onChanged: (value) => localeProvider.setLocale(value!),
          ),
          RadioListTile<Locale>(
            title: Text(l10n.english),
            value: const Locale('en'),
            groupValue: localeProvider.locale,
            activeColor: context.primaryColor,
            onChanged: (value) => localeProvider.setLocale(value!),
          ),
          Divider(color: context.dividerColor),

          // Debug 模式下显示 BaseUrl 设置
          if (kDebugMode) ...[
            _buildSectionTitle(l10n.debugSettings),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _baseUrlController,
                decoration: InputDecoration(
                  labelText: l10n.baseUrl,
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(Icons.save, color: context.primaryColor),
                    onPressed: () {
                      HttpConfig.setBaseUrl(_baseUrlController.text.trim());
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${l10n.baseUrl}: ${_baseUrlController.text}',
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Divider(color: context.dividerColor),
          ],

          // 退出登录
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppButton.danger(
              text: l10n.logout,
              icon: Icons.logout,
              width: double.infinity,
              onPressed: _handleLogout,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: context.primaryColor,
        ),
      ),
    );
  }
}
