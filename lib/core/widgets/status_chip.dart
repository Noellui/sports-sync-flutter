import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Small status pill, colored by semantic status
/// (or an explicit [color]).
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.color});

  final String status;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withValues(alpha: 0.45), width: 1),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: c,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
