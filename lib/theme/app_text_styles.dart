import 'package:flutter/material.dart';
import 'app_dimens.dart';

/// 文本样式
class AppTextStyles {
  AppTextStyles._();

  // ==================== 标题样式 ====================

  /// 大标题 - 32sp 粗体
  static TextStyle get headlineLarge =>
      TextStyle(fontSize: AppDimens.font32, fontWeight: AppFontWeight.bold);

  /// 中标题 - 28sp 粗体
  static TextStyle get headlineMedium =>
      TextStyle(fontSize: AppDimens.font28, fontWeight: AppFontWeight.bold);

  /// 小标题 - 24sp 粗体
  static TextStyle get headlineSmall =>
      TextStyle(fontSize: AppDimens.font24, fontWeight: AppFontWeight.bold);

  // ==================== 标题样式 ====================

  /// 大标题 - 22sp 半粗
  static TextStyle get titleLarge =>
      TextStyle(fontSize: AppDimens.font22, fontWeight: AppFontWeight.semiBold);

  /// 中标题 - 18sp 半粗
  static TextStyle get titleMedium =>
      TextStyle(fontSize: AppDimens.font18, fontWeight: AppFontWeight.semiBold);

  /// 小标题 - 16sp 半粗
  static TextStyle get titleSmall =>
      TextStyle(fontSize: AppDimens.font16, fontWeight: AppFontWeight.semiBold);

  // ==================== 正文样式 ====================

  /// 大正文 - 16sp 常规
  static TextStyle get bodyLarge =>
      TextStyle(fontSize: AppDimens.font16, fontWeight: AppFontWeight.regular);

  /// 中正文 - 14sp 常规
  static TextStyle get bodyMedium =>
      TextStyle(fontSize: AppDimens.font14, fontWeight: AppFontWeight.regular);

  /// 小正文 - 12sp 常规
  static TextStyle get bodySmall =>
      TextStyle(fontSize: AppDimens.font12, fontWeight: AppFontWeight.regular);

  // ==================== 标签样式 ====================

  /// 大标签 - 14sp 中等
  static TextStyle get labelLarge =>
      TextStyle(fontSize: AppDimens.font14, fontWeight: AppFontWeight.medium);

  /// 中标签 - 12sp 中等
  static TextStyle get labelMedium =>
      TextStyle(fontSize: AppDimens.font12, fontWeight: AppFontWeight.medium);

  /// 小标签 - 10sp 中等
  static TextStyle get labelSmall =>
      TextStyle(fontSize: AppDimens.font10, fontWeight: AppFontWeight.medium);

  // ==================== 按钮样式 ====================

  /// 大按钮文字 - 18sp 中等
  static TextStyle get buttonLarge =>
      TextStyle(fontSize: AppDimens.font18, fontWeight: AppFontWeight.medium);

  /// 中按钮文字 - 16sp 中等
  static TextStyle get buttonMedium =>
      TextStyle(fontSize: AppDimens.font16, fontWeight: AppFontWeight.medium);

  /// 小按钮文字 - 14sp 中等
  static TextStyle get buttonSmall =>
      TextStyle(fontSize: AppDimens.font14, fontWeight: AppFontWeight.medium);

  // ==================== 特殊样式 ====================

  /// 提示文字 - 12sp 常规 灰色
  static TextStyle hint(BuildContext context) => TextStyle(
    fontSize: AppDimens.font12,
    fontWeight: AppFontWeight.regular,
    color: Theme.of(context).colorScheme.outline,
  );

  /// 错误文字 - 12sp 常规 红色
  static TextStyle error(BuildContext context) => TextStyle(
    fontSize: AppDimens.font12,
    fontWeight: AppFontWeight.regular,
    color: Theme.of(context).colorScheme.error,
  );

  /// 链接文字 - 14sp 常规 主题色
  static TextStyle link(BuildContext context) => TextStyle(
    fontSize: AppDimens.font14,
    fontWeight: AppFontWeight.regular,
    color: Theme.of(context).colorScheme.primary,
  );
}

/// TextStyle 扩展
extension TextStyleExtension on TextStyle {
  /// 设置颜色
  TextStyle withColor(Color color) => copyWith(color: color);

  /// 设置主色
  TextStyle primary(BuildContext context) =>
      copyWith(color: Theme.of(context).colorScheme.primary);

  /// 设置次要色
  TextStyle secondary(BuildContext context) =>
      copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

  /// 设置提示色
  TextStyle hint(BuildContext context) =>
      copyWith(color: Theme.of(context).colorScheme.outline);

  /// 设置错误色
  TextStyle error(BuildContext context) =>
      copyWith(color: Theme.of(context).colorScheme.error);

  /// 设置粗体
  TextStyle get bold => copyWith(fontWeight: AppFontWeight.bold);

  /// 设置半粗
  TextStyle get semiBold => copyWith(fontWeight: AppFontWeight.semiBold);

  /// 设置中等
  TextStyle get medium => copyWith(fontWeight: AppFontWeight.medium);

  /// 设置常规
  TextStyle get regular => copyWith(fontWeight: AppFontWeight.regular);
}
