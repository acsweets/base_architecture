import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../l10n/app_localizations.dart';
import '../../http/http.dart';
import '../../utils/app_colors.dart';
import '../../theme/app_dimens.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_button.dart';
import '../../utils/toast_util.dart';

/// 激活会员页 - 输入卡密激活 VIP
/// 服务端使用 X-Sig-Token 防护，需要先从激活页面 HTML 中提取 sigToken，
/// 然后在激活请求中携带该 token。
class ActivateMemberPage extends StatefulWidget {
  const ActivateMemberPage({super.key});

  @override
  State<ActivateMemberPage> createState() => _ActivateMemberPageState();
}

class _ActivateMemberPageState extends State<ActivateMemberPage> {
  final _cardCodeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isPageLoading = true;

  /// 从激活页面 HTML 中提取的 sig token
  String? _sigToken;

  /// 当前 VIP 状态描述
  String? _vipStatus;

  @override
  void initState() {
    super.initState();
    _loadActivatePage();
  }

  @override
  void dispose() {
    _cardCodeController.dispose();
    super.dispose();
  }

  /// 加载激活页面 HTML，提取 sigToken 和 VIP 状态
  Future<void> _loadActivatePage() async {
    try {
      final response = await Http.userApi.getActivateVipPage();
      final html = response.data?.toString() ?? '';

      if (html.isNotEmpty) {
        // 提取 sigToken（格式：let sigToken = 'xxx';）
        final tokenRegex = RegExp(r"sigToken\s*=\s*'([^']+)'");
        final tokenMatch = tokenRegex.firstMatch(html);
        _sigToken = tokenMatch?.group(1);

        // 提取 VIP 状态信息
        // HTML 结构：<span class="status-badge time-limited">0天</span>
        // 到期时间：<span>到期时间：2026年03月09日 00:00</span>
        final badgeRegex = RegExp(r'status-badge[^>]*>([^<]+)<');
        final badgeMatch = badgeRegex.firstMatch(html);
        final expiryRegex = RegExp(r'到期时间[：:]\s*([^<]+)<');
        final expiryMatch = expiryRegex.firstMatch(html);

        if (badgeMatch != null || expiryMatch != null) {
          final days = badgeMatch?.group(1)?.trim() ?? '';
          final expiry = expiryMatch?.group(1)?.trim() ?? '';
          _vipStatus = [
            if (days.isNotEmpty) days,
            if (expiry.isNotEmpty) 'Expires: $expiry',
          ].join(' · ');
        }
      }
    } catch (e) {
      // 页面加载失败不阻塞，sigToken 为空时激活请求可能失败
      // TODO(agent): 如果 sigToken 必须存在，需要在此处提示用户
    }

    if (mounted) {
      setState(() => _isPageLoading = false);
    }
  }

  Future<void> _handleActivate() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await Http.userApi.activateVip(
        _cardCodeController.text.trim(),
        sigToken: _sigToken,
      );

      if (!mounted) return;

      // 解析 JSON 响应
      final data = _parseResponse(response.data);
      if (data == null) {
        ToastUtil.error('Unexpected response');
        return;
      }

      // 更新 sigToken（服务端可能返回新的）
      final newToken = data['sig_token'];
      if (newToken is String && newToken.isNotEmpty) {
        _sigToken = newToken;
      }

      final success = data['success'] == true;
      if (success) {
        final message = data['message']?.toString() ?? 'Activated successfully';
        ToastUtil.success(message);
        _cardCodeController.clear();
        // 重新加载页面获取最新 VIP 状态
        _loadActivatePage();
      } else {
        final error =
            data['error']?.toString() ??
            data['detail']?.toString() ??
            'Activation failed';
        ToastUtil.error(error);
      }
    } catch (e) {
      if (mounted) {
        ToastUtil.error(e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// 安全解析响应数据为 Map
  Map<String, dynamic>? _parseResponse(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is String) {
      try {
        final decoded = json.decode(data);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      } catch (_) {
        // 非 JSON 响应
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.activateMembership)),
      body: _isPageLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(AppDimens.space24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: AppDimens.space32),

                    // 图标
                    Icon(
                      Icons.card_membership,
                      size: AppDimens.icon64,
                      color: context.primaryColor,
                    ),
                    SizedBox(height: AppDimens.space24),

                    // 标题
                    Text(
                      l10n.activateMembership,
                      style: AppTextStyles.headlineSmall.primary(context),
                      textAlign: TextAlign.center,
                    ),

                    // VIP 状态
                    if (_vipStatus != null &&
                        (_vipStatus ?? '').isNotEmpty) ...[
                      SizedBox(height: AppDimens.space16),
                      Card(
                        color: context.primaryContainerColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimens.radius8,
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(AppDimens.space16),
                          child: Row(
                            children: [
                              Icon(Icons.star, color: context.primaryColor),
                              SizedBox(width: AppDimens.space8),
                              Expanded(
                                child: Text(
                                  _vipStatus ?? '',
                                  style: AppTextStyles.bodyMedium.primary(
                                    context,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    SizedBox(height: AppDimens.space32),

                    // 卡密输入框（胶囊风格，与登录页一致）
                    TextFormField(
                      controller: _cardCodeController,
                      style: TextStyle(fontSize: 28.sp),
                      decoration: InputDecoration(
                        hintText: l10n.pleaseInputCardCode,
                        hintStyle: TextStyle(
                          fontSize: 28.sp,
                          color: context.textHintColor,
                        ),
                        filled: false,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: AppDimens.space24,
                          vertical: 18.h,
                        ),
                        prefixIcon: Icon(
                          Icons.vpn_key_outlined,
                          color: context.textHintColor,
                          size: 22.w,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimens.radius32,
                          ),
                          borderSide: BorderSide(color: context.dividerColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimens.radius32,
                          ),
                          borderSide: BorderSide(color: context.dividerColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimens.radius32,
                          ),
                          borderSide: BorderSide(
                            color: context.primaryColor,
                            width: 1.5,
                          ),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimens.radius32,
                          ),
                          borderSide: BorderSide(color: context.errorColor),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppDimens.radius32,
                          ),
                          borderSide: BorderSide(
                            color: context.errorColor,
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return l10n.pleaseInputCardCode;
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: AppDimens.space24),

                    // 激活按钮（使用 AppButton 默认值：96.h 高度、28.sp 字体、胶囊圆角）
                    AppButton.primary(
                      text: l10n.activate,
                      loading: _isLoading,
                      width: double.infinity,
                      onPressed: _handleActivate,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
