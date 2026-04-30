import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../config/env_config.dart';
import '../providers/theme_provider.dart';
import '../providers/locale_provider.dart';
import '../l10n/generated/app_localizations.g.dart';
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

          // 非生产环境下显示调试设置
          if (EnvConfig.isDebugAllowed) ...[
            _buildSectionTitle(l10n.debugSettings),

            // 当前环境信息
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildEnvRow('ENV', EnvConfig.envName),
                      _buildEnvRow('BASE_URL', HttpConfig.baseUrl),
                      _buildEnvRow('DEFAULT_URL', EnvConfig.baseUrl),
                      _buildEnvRow('LOG', EnvConfig.enableLog ? 'ON' : 'OFF'),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // BaseUrl 修改
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _baseUrlController,
                decoration: InputDecoration(
                  labelText: l10n.baseUrl,
                  border: const OutlineInputBorder(),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 保存按钮
                      IconButton(
                        icon: Icon(Icons.save, color: context.primaryColor),
                        tooltip: l10n.save,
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
                      // 重置按钮
                      IconButton(
                        icon: Icon(Icons.restore, color: context.textHintColor),
                        tooltip: 'Reset',
                        onPressed: () {
                          HttpConfig.resetBaseUrl();
                          setState(() {
                            _baseUrlController.text = HttpConfig.baseUrl;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Reset to default: ${HttpConfig.baseUrl}',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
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

  Widget _buildEnvRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.textSecondaryColor,
                fontFamily: 'monospace',
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                color: context.textPrimaryColor,
                fontFamily: 'monospace',
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
