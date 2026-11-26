import 'package:flutter/material.dart';

import 'app_colors.dart';
import '../utils/app_fonts.dart';

/// Design-system typography (see [AppFonts] for the offline-safe font
/// resolution strategy).
///
/// Headings: Outfit (700/600) — display 34 / H1 28 / H2 22 / H3 18,
/// letter-spacing -0.5 on display, line-height 1.3.
/// Body: Inter (400/500) — body 15 / caption 12.5 / button 16 (600),
/// line-height 1.5.
class AppTextStyles {
  AppTextStyles._();

  /// 34px display.
  static TextStyle display({Color? color}) =>
      AppFonts.heading(34, color: color);

  /// 28px H1.
  static TextStyle h1({Color? color}) => AppFonts.heading(28, color: color);

  /// 22px H2.
  static TextStyle h2({Color? color}) => AppFonts.heading(22, color: color);

  /// 18px H3.
  static TextStyle h3({Color? color}) =>
      AppFonts.heading(18, weight: FontWeight.w600, color: color);

  /// 15px body.
  static TextStyle body({Color? color, FontWeight? weight}) => AppFonts.body(
        15,
        weight: weight ?? FontWeight.w400,
        color: color,
      );

  /// 12.5px caption.
  static TextStyle caption({Color? color}) => AppFonts.body(
        12.5,
        color: color,
        height: 1.4,
      );

  /// 16px (600) button label.
  static TextStyle button({Color? color}) => AppFonts.body(
        16,
        weight: FontWeight.w600,
        color: color ?? AppColors.onPrimary,
        height: 1.2,
      );
}
