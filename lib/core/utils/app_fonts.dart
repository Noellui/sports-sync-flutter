import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Typography built from locally bundled fonts (see `assets/fonts/` in
/// `pubspec.yaml`).
///
/// The original implementation resolved families through the
/// `google_fonts` package, which downloads TTFs from Google's CDN at
/// runtime. Behind restrictive networks (macOS sandbox, corporate
/// proxies, offline demos) every `getFont` call threw a
/// `SocketException` and spammed the console. The fonts are now
/// shipped inside the app bundle, so text always renders with the
/// intended faces and no network I/O happens.
class AppFonts {
  AppFonts._();

  /// Heading family: Outfit (700/600).
  static const String headingFamily = 'Outfit';

  /// Body family: Inter (400/500/600).
  static const String bodyFamily = 'Inter';

  /// Outfit (700/600) headings; display 34 / H1 28 / H2 22 / H3 18,
  /// letter-spacing -0.5 on display, line-height 1.3.
  static TextStyle heading(
    double size, {
    FontWeight weight = FontWeight.w700,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: headingFamily,
      fontSize: size,
      fontWeight: weight,
      color: color ?? AppColors.textPrimary,
      letterSpacing: size >= 28 ? -0.5 : 0,
      height: 1.3,
    );
  }

  /// Inter (400/500/600) body text: 15px body, 12.5px caption, 16px button.
  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color? color,
    double height = 1.5,
  }) {
    return TextStyle(
      fontFamily: bodyFamily,
      fontSize: size,
      fontWeight: weight,
      color: color ?? AppColors.textSecondary,
      height: height,
    );
  }
}
