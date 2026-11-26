import 'package:flutter/material.dart';


/// Circular avatar with the user's initials on a deterministic tint.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.size = 44,
    this.fontSize,
  });

  final String name;
  final double size;
  final double? fontSize;

  static const _tints = <Color>[
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFF06B6D4),
    Color(0xFFEF4444),
    Color(0xFFB6FF3B),
  ];

  String get _initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.characters.first.toUpperCase();
    if (parts.length < 2) return first;
    return first + parts.last.characters.first.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final tint = _tints[name.hashCode.abs() % _tints.length];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.18),
        shape: BoxShape.circle,
        border: Border.all(color: tint.withValues(alpha: 0.55), width: 1.2),
      ),
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: TextStyle(
          fontSize: (fontSize ?? size * 0.36).clamp(10, 28),
          fontWeight: FontWeight.w700,
          color: tint,
        ),
      ),
    );
  }
}