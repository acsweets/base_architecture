import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 设计规范 - 以 2 为单位
class AppDimens {
  AppDimens._();

  // ==================== 字体大小 ====================
  static double get font10 => 10.sp;
  static double get font12 => 12.sp;
  static double get font14 => 14.sp;
  static double get font16 => 16.sp;
  static double get font18 => 18.sp;
  static double get font20 => 20.sp;
  static double get font22 => 22.sp;
  static double get font24 => 24.sp;
  static double get font26 => 26.sp;
  static double get font28 => 28.sp;
  static double get font30 => 30.sp;
  static double get font32 => 32.sp;
  static double get font36 => 36.sp;
  static double get font40 => 40.sp;

  // ==================== 间距 ====================
  static double get space2 => 2.w;
  static double get space4 => 4.w;
  static double get space6 => 6.w;
  static double get space8 => 8.w;
  static double get space10 => 10.w;
  static double get space12 => 12.w;
  static double get space14 => 14.w;
  static double get space16 => 16.w;
  static double get space18 => 18.w;
  static double get space20 => 20.w;
  static double get space24 => 24.w;
  static double get space28 => 28.w;
  static double get space32 => 32.w;
  static double get space36 => 36.w;
  static double get space40 => 40.w;
  static double get space48 => 48.w;
  static double get space56 => 56.w;
  static double get space64 => 64.w;

  // ==================== 圆角 ====================
  static double get radius2 => 2.r;
  static double get radius4 => 4.r;
  static double get radius6 => 6.r;
  static double get radius8 => 8.r;
  static double get radius10 => 10.r;
  static double get radius12 => 12.r;
  static double get radius14 => 14.r;
  static double get radius16 => 16.r;
  static double get radius18 => 18.r;
  static double get radius20 => 20.r;
  static double get radius24 => 24.r;
  static double get radius28 => 28.r;
  static double get radius32 => 32.r;

  // ==================== 图标大小 ====================
  static double get icon16 => 16.w;
  static double get icon18 => 18.w;
  static double get icon20 => 20.w;
  static double get icon22 => 22.w;
  static double get icon24 => 24.w;
  static double get icon28 => 28.w;
  static double get icon32 => 32.w;
  static double get icon36 => 36.w;
  static double get icon40 => 40.w;
  static double get icon48 => 48.w;
  static double get icon56 => 56.w;
  static double get icon64 => 64.w;

  // ==================== 按钮高度 ====================
  static double get buttonSmall => 32.h;
  static double get buttonMedium => 44.h;
  static double get buttonLarge => 48.h;
  static double get buttonXLarge => 56.h;

  // ==================== 头像大小 ====================
  static double get avatarSmall => 32.w;
  static double get avatarMedium => 48.w;
  static double get avatarLarge => 64.w;
  static double get avatarXLarge => 100.w;

  // ==================== 分割线 ====================
  static double get divider => 1.h;
  static double get dividerThick => 2.h;
}

/// 字重
class AppFontWeight {
  AppFontWeight._();

  static const FontWeight thin = FontWeight.w100;
  static const FontWeight extraLight = FontWeight.w200;
  static const FontWeight light = FontWeight.w300;
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semiBold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;
  static const FontWeight extraBold = FontWeight.w800;
  static const FontWeight black = FontWeight.w900;
}
