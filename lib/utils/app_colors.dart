import 'package:flutter/material.dart';

/// 应用颜色工具类 - 根据主题动态获取颜色
class AppColors {
  AppColors._();

  /// 主色
  static Color primary(BuildContext context) =>
      Theme.of(context).colorScheme.primary;

  /// 主色容器
  static Color primaryContainer(BuildContext context) =>
      Theme.of(context).colorScheme.primaryContainer;

  /// 主色上的文字颜色
  static Color onPrimary(BuildContext context) =>
      Theme.of(context).colorScheme.onPrimary;

  /// 次要色
  static Color secondary(BuildContext context) =>
      Theme.of(context).colorScheme.secondary;

  /// 次要色容器
  static Color secondaryContainer(BuildContext context) =>
      Theme.of(context).colorScheme.secondaryContainer;

  /// 背景色
  static Color background(BuildContext context) =>
      Theme.of(context).colorScheme.surface;

  /// 表面色
  static Color surface(BuildContext context) =>
      Theme.of(context).colorScheme.surface;

  /// 表面容器色
  static Color surfaceContainer(BuildContext context) =>
      Theme.of(context).colorScheme.surfaceContainerHighest;

  /// 错误色
  static Color error(BuildContext context) =>
      Theme.of(context).colorScheme.error;

  /// 轮廓色
  static Color outline(BuildContext context) =>
      Theme.of(context).colorScheme.outline;

  /// 主文字颜色
  static Color textPrimary(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;

  /// 次要文字颜色
  static Color textSecondary(BuildContext context) =>
      Theme.of(context).colorScheme.onSurfaceVariant;

  /// 提示文字颜色
  static Color textHint(BuildContext context) =>
      Theme.of(context).colorScheme.outline;

  /// 禁用颜色
  static Color disabled(BuildContext context) =>
      Theme.of(context).disabledColor;

  /// 分割线颜色
  static Color divider(BuildContext context) => Theme.of(context).dividerColor;

  /// 卡片颜色
  static Color card(BuildContext context) => Theme.of(context).cardColor;

  /// 图标颜色
  static Color icon(BuildContext context) =>
      Theme.of(context).iconTheme.color ?? primary(context);

  /// 阴影颜色
  static Color shadow(BuildContext context) => Theme.of(context).shadowColor;

  /// 是否是暗色模式
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// 根据暗色模式返回不同颜色
  static Color adaptive(
    BuildContext context, {
    required Color light,
    required Color dark,
  }) => isDark(context) ? dark : light;
}

/// BuildContext 扩展，方便获取颜色
extension AppColorsExtension on BuildContext {
  /// 主色
  Color get primaryColor => AppColors.primary(this);

  /// 主色容器
  Color get primaryContainerColor => AppColors.primaryContainer(this);

  /// 背景色
  Color get backgroundColor => AppColors.background(this);

  /// 表面色
  Color get surfaceColor => AppColors.surface(this);

  /// 错误色
  Color get errorColor => AppColors.error(this);

  /// 主文字颜色
  Color get textPrimaryColor => AppColors.textPrimary(this);

  /// 次要文字颜色
  Color get textSecondaryColor => AppColors.textSecondary(this);

  /// 提示文字颜色
  Color get textHintColor => AppColors.textHint(this);

  /// 分割线颜色
  Color get dividerColor => AppColors.divider(this);

  /// 卡片颜色
  Color get cardColor => AppColors.card(this);

  /// 是否是暗色模式
  bool get isDarkMode => AppColors.isDark(this);
}
