import 'package:flutter/material.dart';

/// 按钮类型
enum AppButtonType {
  /// 主要按钮（填充）
  primary,

  /// 次要按钮（边框）
  secondary,

  /// 文字按钮
  text,

  /// 危险按钮（红色）
  danger,
}

/// 通用按钮组件
class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final AppButtonType type;
  final bool loading;
  final bool disabled;
  final double? width;
  final double height;
  final double borderRadius;
  final IconData? icon;
  final double fontSize;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.type = AppButtonType.primary,
    this.loading = false,
    this.disabled = false,
    this.width,
    this.height = 48,
    this.borderRadius = 8,
    this.icon,
    this.fontSize = 16,
  });

  /// 主要按钮
  const AppButton.primary({
    super.key,
    required this.text,
    this.onPressed,
    this.loading = false,
    this.disabled = false,
    this.width,
    this.height = 48,
    this.borderRadius = 8,
    this.icon,
    this.fontSize = 16,
  }) : type = AppButtonType.primary;

  /// 次要按钮
  const AppButton.secondary({
    super.key,
    required this.text,
    this.onPressed,
    this.loading = false,
    this.disabled = false,
    this.width,
    this.height = 48,
    this.borderRadius = 8,
    this.icon,
    this.fontSize = 16,
  }) : type = AppButtonType.secondary;

  /// 文字按钮
  const AppButton.text({
    super.key,
    required this.text,
    this.onPressed,
    this.loading = false,
    this.disabled = false,
    this.width,
    this.height = 48,
    this.borderRadius = 8,
    this.icon,
    this.fontSize = 16,
  }) : type = AppButtonType.text;

  /// 危险按钮
  const AppButton.danger({
    super.key,
    required this.text,
    this.onPressed,
    this.loading = false,
    this.disabled = false,
    this.width,
    this.height = 48,
    this.borderRadius = 8,
    this.icon,
    this.fontSize = 16,
  }) : type = AppButtonType.danger;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final isDisabled = disabled || loading;

    Widget child = loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: type == AppButtonType.primary
                  ? Colors.white
                  : primaryColor,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: 8),
              ],
              Text(text, style: TextStyle(fontSize: fontSize)),
            ],
          );

    switch (type) {
      case AppButtonType.primary:
        return SizedBox(
          width: width,
          height: height,
          child: ElevatedButton(
            onPressed: isDisabled ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              disabledBackgroundColor: primaryColor.withOpacity(0.5),
              disabledForegroundColor: Colors.white70,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(borderRadius),
              ),
            ),
            child: child,
          ),
        );

      case AppButtonType.secondary:
        return SizedBox(
          width: width,
          height: height,
          child: OutlinedButton(
            onPressed: isDisabled ? null : onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: primaryColor,
              side: BorderSide(color: isDisabled ? Colors.grey : primaryColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(borderRadius),
              ),
            ),
            child: child,
          ),
        );

      case AppButtonType.text:
        return SizedBox(
          width: width,
          height: height,
          child: TextButton(
            onPressed: isDisabled ? null : onPressed,
            style: TextButton.styleFrom(
              foregroundColor: primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(borderRadius),
              ),
            ),
            child: child,
          ),
        );

      case AppButtonType.danger:
        return SizedBox(
          width: width,
          height: height,
          child: OutlinedButton(
            onPressed: isDisabled ? null : onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: BorderSide(color: isDisabled ? Colors.grey : Colors.red),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(borderRadius),
              ),
            ),
            child: child,
          ),
        );
    }
  }
}
