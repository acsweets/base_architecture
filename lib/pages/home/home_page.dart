import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../base/base.dart';
import '../../l10n/generated/app_localizations.g.dart';
import '../../router/routes.dart';
import '../../utils/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import 'home_controller.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late HomeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = HomeController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return BasePage<HomeController>(
      controller: _controller,
      title: l10n.home,
      actions: [
        IconButton(
          icon: const Icon(Icons.settings),
          onPressed: () => context.push(Routes.settings),
          tooltip: l10n.settings,
        ),
      ],
      builder: (context, controller) {
        final user = controller.data;

        return SingleChildScrollView(
          padding: EdgeInsets.all(AppDimens.space24),
          child: Column(
            children: [
              // 头像
              CircleAvatar(
                radius: AppDimens.avatarLarge / 2,
                backgroundColor: context.primaryContainerColor,
                child: user?.avatar != null
                    ? ClipOval(
                        child: Image.network(
                          user!.avatar!,
                          width: AppDimens.avatarLarge,
                          height: AppDimens.avatarLarge,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.person,
                            size: AppDimens.icon32,
                            color: context.primaryColor,
                          ),
                        ),
                      )
                    : Icon(
                        Icons.person,
                        size: AppDimens.icon32,
                        color: context.primaryColor,
                      ),
              ),
              SizedBox(height: AppDimens.space24),

              // 用户名
              Text(
                user?.username ?? l10n.unknownUser,
                style: AppTextStyles.headlineSmall.primary(context),
              ),
              SizedBox(height: AppDimens.space8),

              // 邮箱
              if (user?.email != null)
                Text(
                  user!.email!,
                  style: AppTextStyles.bodyLarge.secondary(context),
                ),
              SizedBox(height: AppDimens.space32),

              // 用户信息卡片
              Card(
                color: context.cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimens.radius12),
                ),
                child: Padding(
                  padding: EdgeInsets.all(AppDimens.space16),
                  child: Column(
                    children: [
                      _buildInfoRow(context, l10n.userId, '${user?.id ?? '-'}'),
                      Divider(color: context.dividerColor),
                      _buildInfoRow(
                        context,
                        l10n.username,
                        user?.username ?? '-',
                      ),
                      Divider(color: context.dividerColor),
                      _buildInfoRow(context, l10n.email, user?.email ?? '-'),
                      Divider(color: context.dividerColor),
                      _buildInfoRow(context, l10n.phone, user?.phone ?? '-'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppDimens.space8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodyMedium.secondary(context)),
          Text(value, style: AppTextStyles.bodyMedium),
        ],
      ),
    );
  }
}
