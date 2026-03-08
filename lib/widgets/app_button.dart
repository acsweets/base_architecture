import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 按钮类型
enum AppButtonType {
  /// 主要按钮（填充，蓝色）
  primary,

  /// 次要按钮（边框）
  secondary,

  /// 文字按钮
  text,

  /// 危险按钮（红色）
  danger,
}

/// 通用按钮组件 - iOS 胶囊风格
/// 默认高度 96.h，字体 28.sp，圆角 radius32（胶囊形）
class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final AppButtonType type;
  final bool loading;
  final bool disabled;
  final double? width;
  final double? height;
  final double? borderRadius;
  final IconData? icon;
  final double? fontSize;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.type = AppButtonType.primary,
    this.loading = false,
    this.disabled = false,
    this.width,
    this.height,
    this.borderRadius,
    this.icon,
    this.fontSize,
  });

  /// 主要按钮（蓝色填充）
  const AppButton.primary({
    super.key,
    required this.text,
    this.onPressed,
    this.loading = false,
    this.disabled = false,
    this.width,
    this.height,
    this.borderRadius,
    this.icon,
    this.fontSize,
  }) : type = AppButtonType.primary;

  /// 次要按钮（边框）
  const AppButton.secondary({
    super.key,
    required this.text,
    this.onPressed,
    this.loading = false,
    this.disabled = false,
    this.width,
    this.height,
    this.borderRadius,
    this.icon,
    this.fontSize,
  }) : type = AppButtonType.secondary;

  /// 文字按钮
  const AppButton.text({
    super.key,
    required this.text,
    this.onPressed,
    this.loading = false,
    this.disabled = false,
    this.width,
    this.height,
    this.borderRadius,
    this.icon,
    this.fontSize,
  }) : type = AppButtonType.text;

  /// 危险按钮（红色边框）
  const AppButton.danger({
    super.key,
    required this.text,
    this.onPressed,
    this.loading = false,
    this.disabled = false,
    this.width,
    this.height,
    this.borderRadius,
    this.icon,
    this.fontSize,
  }) : type = AppButtonType.danger;

  /// 实际使用的高度（默认 96.h）
  double get _height => height ?? 96.h;

  /// 实际使用的圆角（默认胶囊形 32）
  double get _borderRadius => borderRadius ?? 32.r;

  /// 实际使用的字体大小（默认 28.sp）
  double get _fontSize => fontSize ?? 28.sp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final isDisabled = disabled || loading;

    Widget child = loading
        ? SizedBox(
            width: 22.w,
            height: 22.w,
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
                Icon(icon, size: 22.w),
                SizedBox(width: 8.w),
              ],
              Text(text, style: TextStyle(fontSize: _fontSize)),
            ],
          );

    switch (type) {
      case AppButtonType.primary:
        return SizedBox(
          width: width,
          height: _height,
          child: ElevatedButton(
            onPressed: isDisabled ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              disabledBackgroundColor: primaryColor.withValues(alpha: 0.5),
              disabledForegroundColor: Colors.white70,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(_borderRadius),
              ),
            ),
            child: child,
          ),
        );

      case AppButtonType.secondary:
        return SizedBox(
          width: width,
          height: _height,
          child: OutlinedButton(
            onPressed: isDisabled ? null : onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: primaryColor,
              side: BorderSide(color: isDisabled ? Colors.grey : primaryColor),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(_borderRadius),
              ),
            ),
            child: child,
          ),
        );

      case AppButtonType.text:
        return SizedBox(
          width: width,
          height: _height,
          child: TextButton(
            onPressed: isDisabled ? null : onPressed,
            style: TextButton.styleFrom(
              foregroundColor: primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(_borderRadius),
              ),
            ),
            child: child,
          ),
        );

      case AppButtonType.danger:
        return SizedBox(
          width: width,
          height: _height,
          child: OutlinedButton(
            onPressed: isDisabled ? null : onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: BorderSide(color: isDisabled ? Colors.grey : Colors.red),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(_borderRadius),
              ),
            ),
            child: child,
          ),
        );
    }
  }
}
