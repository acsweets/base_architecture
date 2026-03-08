import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../l10n/app_localizations.dart';
import '../../services/user_manager.dart';
import '../../router/routes.dart';
import '../../widgets/app_button.dart';
import '../../widgets/dialog_util.dart';
import '../../utils/app_colors.dart';
import '../../theme/app_dimens.dart';

/// 设置页 - 包含个人资料、激活会员入口和退出登录
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        children: [
          SizedBox(height: AppDimens.space8),

          // 个人资料
          ListTile(
            leading: Icon(Icons.person_outline, color: context.primaryColor),
            title: Text(l10n.profile),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.profile),
          ),
          Divider(height: 1, color: context.dividerColor),

          // 激活会员
          ListTile(
            leading: Icon(Icons.card_membership, color: context.primaryColor),
            title: Text(l10n.activateMembership),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.activateMember),
          ),
          Divider(height: 1, color: context.dividerColor),

          // 免费卡密（WebView 打开金山文档）
          ListTile(
            leading: Icon(Icons.card_giftcard, color: context.primaryColor),
            title: Text(l10n.freeCardCode),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(
              Routes.freeCardCode,
              extra: <String, String>{
                'title': l10n.freeCardCode,
                'url': 'https://www.kdocs.cn/l/cjUsM8qZ5ZCO',
              },
            ),
          ),
          Divider(height: 1, color: context.dividerColor),

          SizedBox(height: AppDimens.space32),

          // 退出登录
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppDimens.space16),
            child: AppButton.danger(
              text: l10n.logout,
              icon: Icons.logout,
              width: double.infinity,
              onPressed: () => _handleLogout(context),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirm = await DialogUtil.showConfirm(
      context,
      title: l10n.logout,
      content: l10n.logoutConfirm,
      confirmColor: context.errorColor,
    );

    if (confirm == true && context.mounted) {
      await UserManager.instance.logout();
      if (context.mounted) {
        context.go(Routes.login);
      }
    }
  }
}
