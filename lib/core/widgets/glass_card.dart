import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Soft glass card: surface at 70% opacity, backdrop blur 14,
/// 1px white-10% border, 20px radius.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 1),
          ),
          padding: padding,
          child: child,
        ),
      ),
    );

    final wrapped = onTap != null
        ? GestureDetector(
            onTap: onTap,
            child: card,
          )
        : card;

    return margin != null ? Padding(padding: margin!, child: wrapped) : wrapped;
  }
}
