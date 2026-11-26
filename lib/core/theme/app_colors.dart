import 'package:flutter/material.dart';

/// Design-system color tokens for TurfArena.
///
/// Dark, sporty, premium: deep green-black backgrounds, electric lime accent,
/// mint secondary, soft glass cards.
class AppColors {
  AppColors._();

  // Backgrounds
  static const Color background = Color(0xFF0B1210);
  static const Color surface = Color(0xFF121C18);
  static const Color surfaceElevated = Color(0xFF1A2722);
  static const Color border = Color(0xFF26362F);

  // Accents
  static const Color primary = Color(0xFFB6FF3B);
  static const Color primaryDark = Color(0xFF8ACF1E);
  static const Color onPrimary = Color(0xFF0B1210);
  static const Color secondary = Color(0xFF2EE6A6);

  // Text
  static const Color textPrimary = Color(0xFFF2F7F4);
  static const Color textSecondary = Color(0xFF9FB3AA);

  // Status
  static const Color success = Color(0xFF3DDC84);
  static const Color warning = Color(0xFFFFB84D);
  static const Color danger = Color(0xFFFF5C5C);

  /// Lime -> mint gradient (top-left to bottom-right) for primary actions.
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, secondary],
  );

  /// Transparent -> background, used to fade over photos.
  static const LinearGradient heroOverlay = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.6, 1.0],
    colors: [Color(0x000B1210), Color(0x990B1210), Color(0xFF0B1210)],
  );

  /// Login-style overlay: 55% dark at top, transparent in the middle,
  /// near-solid at the bottom so the form stays readable.
  static const LinearGradient loginOverlay = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.4, 0.9, 1.0],
    colors: [
      Color(0x8C0B1210), // ~55%
      Color(0x000B1210), // transparent
      Color(0xE60B1210), // ~90%
      Color(0xFF0B1210), // 100%
    ],
  );

  /// Maps a generic status to a semantic color.
  static Color statusColor(String status) {
    switch (status) {
      case 'confirmed':
      case 'active':
      case 'success':
      case 'open':
      case 'available':
        return success;
      case 'pending':
      case 'blocked':
      case 'maintenance':
      case 'full':
      case 'cancelled':
        return warning;
      case 'completed':
        return secondary;
      case 'suspended':
      case 'failed':
      case 'refunded':
        return danger;
      default:
        return textSecondary;
    }
  }
}
