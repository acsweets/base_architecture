import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../base/base.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../models/user_model.dart';
import 'profile_controller.dart';

/// 个人资料页 - 展示从 /profile HTML 解析的用户信息
/// 包含：用户基本信息、VIP 状态、阅读历史
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late ProfileController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ProfileController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return BasePage<ProfileController>(
      controller: _controller,
      title: l10n.profile,
      builder: (context, controller) {
        final user = controller.data;
        if (user == null) {
          return const EmptyWidget();
        }
        return _buildContent(context, l10n, user);
      },
    );
  }

  Widget _buildContent(
    BuildContext context,
    AppLocalizations l10n,
    UserModel user,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppDimens.space24),
      child: Column(
        children: [
          // 头像 + 用户名
          _buildProfileHeader(context, user),
          SizedBox(height: 24.h),

          // VIP 状态卡片
          if (user.vipStatus != null && (user.vipStatus ?? '').isNotEmpty)
            _buildVipCard(context, l10n, user),

          SizedBox(height: 16.h),

          // 基本信息卡片
          _buildInfoCard(context, l10n, user),

          SizedBox(height: 24.h),

          // 阅读历史
          if (user.readingHistory.isNotEmpty)
            _buildHistorySection(context, l10n, user),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context, UserModel user) {
    return Column(
      children: [
        CircleAvatar(
          radius: 40.w,
          backgroundColor: context.primaryContainerColor,
          child: Icon(Icons.person, size: 40.w, color: context.primaryColor),
        ),
        SizedBox(height: 16.h),
        Text(
          user.username,
          style: TextStyle(
            fontSize: 32.sp,
            fontWeight: FontWeight.w600,
            color: context.textPrimaryColor,
          ),
        ),
        if (user.email != null && (user.email ?? '').isNotEmpty) ...[
          SizedBox(height: 4.h),
          Text(
            user.email ?? '',
            style: TextStyle(
              fontSize: 24.sp,
              color: context.textSecondaryColor,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildVipCard(
    BuildContext context,
    AppLocalizations l10n,
    UserModel user,
  ) {
    return Card(
      color: context.primaryContainerColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radius12),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppDimens.space16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.star, color: Colors.amber, size: 22.w),
                SizedBox(width: 8.w),
                Text(
                  l10n.vipStatus,
                  style: TextStyle(
                    fontSize: 28.sp,
                    color: context.textSecondaryColor,
                  ),
                ),
                const Spacer(),
                Text(
                  user.vipStatus ?? '',
                  style: TextStyle(
                    fontSize: 28.sp,
                    fontWeight: FontWeight.w500,
                    color: context.primaryColor,
                  ),
                ),
              ],
            ),
            if (user.vipExpiry != null &&
                (user.vipExpiry ?? '').isNotEmpty) ...[
              SizedBox(height: 8.h),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    color: context.textHintColor,
                    size: 18.w,
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    '${l10n.vipExpiry}: ${user.vipExpiry}',
                    style: TextStyle(
                      fontSize: 24.sp,
                      color: context.textSecondaryColor,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(
    BuildContext context,
    AppLocalizations l10n,
    UserModel user,
  ) {
    return Card(
      color: context.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radius12),
      ),
      child: Padding(
        padding: EdgeInsets.all(AppDimens.space16),
        child: Column(
          children: [
            _buildInfoRow(
              context,
              Icons.person_outline,
              l10n.username,
              user.username,
            ),
            Divider(color: context.dividerColor),
            if (user.email != null) ...[
              _buildInfoRow(
                context,
                Icons.email_outlined,
                l10n.email,
                user.email ?? '-',
              ),
              Divider(color: context.dividerColor),
            ],
            if (user.joinDate != null) ...[
              _buildInfoRow(
                context,
                Icons.calendar_month_outlined,
                l10n.joinDate,
                user.joinDate ?? '-',
              ),
              Divider(color: context.dividerColor),
            ],
            if (user.lastLogin != null)
              _buildInfoRow(
                context,
                Icons.access_time,
                l10n.lastLogin,
                user.lastLogin ?? '-',
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        children: [
          Icon(icon, size: 20.w, color: context.textHintColor),
          SizedBox(width: 12.w),
          Text(
            label,
            style: TextStyle(
              fontSize: 28.sp,
              color: context.textSecondaryColor,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              style: TextStyle(fontSize: 28.sp),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection(
    BuildContext context,
    AppLocalizations l10n,
    UserModel user,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 标题行
        Row(
          children: [
            Icon(Icons.history, size: 22.w, color: context.primaryColor),
            SizedBox(width: 8.w),
            Text(
              l10n.readingHistory,
              style: TextStyle(fontSize: 28.sp, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            Text(
              '${user.readingHistory.length} ${l10n.storiesCount}',
              style: TextStyle(
                fontSize: 24.sp,
                color: context.textSecondaryColor,
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),

        // 历史列表
        ...user.readingHistory.map(
          (item) => _buildHistoryItem(context, l10n, item),
        ),
      ],
    );
  }

  Widget _buildHistoryItem(
    BuildContext context,
    AppLocalizations l10n,
    ReadingHistory item,
  ) {
    return Card(
      color: context.cardColor,
      margin: EdgeInsets.only(bottom: 8.h),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radius8),
      ),
      child: Padding(
        padding: EdgeInsets.all(12.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题
            Text(
              item.title,
              style: TextStyle(fontSize: 28.sp, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 4.h),
            // URL（截断显示）
            Text(
              item.url,
              style: TextStyle(fontSize: 22.sp, color: context.textHintColor),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 4.h),
            // 时间
            Row(
              children: [
                Icon(
                  Icons.access_time,
                  size: 14.w,
                  color: context.textHintColor,
                ),
                SizedBox(width: 4.w),
                Text(
                  item.time ?? l10n.unknownTime,
                  style: TextStyle(
                    fontSize: 22.sp,
                    color: context.textHintColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
