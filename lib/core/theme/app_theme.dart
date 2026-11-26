import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

class AppTheme {
  AppTheme._();

  static const double buttonHeight = 56;
  static const double inputRadius = 16;
  static const double cardRadius = 20;

  /// The one and only TurfArena theme.
  static ThemeData get dark {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        secondary: AppColors.secondary,
        onSecondary: AppColors.onPrimary,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        error: AppColors.danger,
      ),
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        centerTitle: false,
        foregroundColor: AppColors.textPrimary,
        titleTextStyle: AppTextStyles.h3(),
      ),
      inputDecorationTheme: _inputDecoration(),
      cardTheme: const CardThemeData(
        elevation: 0,
        color: AppColors.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(cardRadius)),
          side: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(inputRadius),
          ),
          textStyle: AppTextStyles.button(),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(120, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(inputRadius),
            side: const BorderSide(color: AppColors.border),
          ),
          foregroundColor: AppColors.textPrimary,
          textStyle: AppTextStyles.button(color: AppColors.textPrimary),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: AppTextStyles.button(color: AppColors.primary),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceElevated,
        contentTextStyle:
            TextStyle(color: AppColors.textPrimary, fontSize: 14),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(24)),
        ),
      ),
      pageTransitionsTheme: _fadeThroughTransitions,
    );
  }

  static InputDecorationTheme _inputDecoration() {
    return const InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceElevated,
      isDense: false,
      contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      hintStyle: TextStyle(color: AppColors.textSecondary, fontSize: 15),
      labelStyle: TextStyle(color: AppColors.textSecondary, fontSize: 13),
      prefixIconColor: AppColors.textSecondary,
      suffixIconColor: AppColors.textSecondary,
      errorStyle: TextStyle(color: AppColors.danger, fontSize: 12.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(inputRadius)),
        borderSide: BorderSide(color: AppColors.border, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(inputRadius)),
        borderSide: BorderSide(color: AppColors.border, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(inputRadius)),
        borderSide: BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(inputRadius)),
        borderSide: BorderSide(color: AppColors.danger, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(inputRadius)),
        borderSide: BorderSide(color: AppColors.danger, width: 1.5),
      ),
    );
  }

  /// Fade-through with a subtle slide, 300ms easeOutCubic.
  static const PageTransitionsTheme _fadeThroughTransitions =
      PageTransitionsTheme(
    builders: {
      TargetPlatform.android: _FadeThroughPageTransitionsBuilder(),
      TargetPlatform.iOS: _FadeThroughPageTransitionsBuilder(),
      TargetPlatform.fuchsia: _FadeThroughPageTransitionsBuilder(),
      TargetPlatform.linux: _FadeThroughPageTransitionsBuilder(),
      TargetPlatform.macOS: _FadeThroughPageTransitionsBuilder(),
      TargetPlatform.windows: _FadeThroughPageTransitionsBuilder(),
    },
  );

  /// Transparent status bar with light icons.
  static void applySystemChrome() {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );
  }
}

/// Fade + subtle upward slide (300ms easeOutCubic).
class _FadeThroughPageTransitionsBuilder extends PageTransitionsBuilder {
  const _FadeThroughPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T>? route,
    BuildContext? context,
    Animation<double> animation,
    Animation<double>? secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        ),
        child: child,
      ),
    );
  }
}
