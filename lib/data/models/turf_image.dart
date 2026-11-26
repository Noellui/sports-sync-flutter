import 'package:flutter/foundation.dart';

/// Weak entity: an image belonging to a turf.
@immutable
class TurfImage {
  const TurfImage({
    required this.imageId,
    required this.turfId,
    required this.imageUrl,
    this.isPrimary = false,
    required this.uploadedAt,
  });

  final String imageId;
  final String turfId;
  final String imageUrl; // asset path for mock data
  final bool isPrimary;
  final DateTime uploadedAt;

  TurfImage copyWith({
    String? imageId,
    String? turfId,
    String? imageUrl,
    bool? isPrimary,
    DateTime? uploadedAt,
  }) {
    return TurfImage(
      imageId: imageId ?? this.imageId,
      turfId: turfId ?? this.turfId,
      imageUrl: imageUrl ?? this.imageUrl,
      isPrimary: isPrimary ?? this.isPrimary,
      uploadedAt: uploadedAt ?? this.uploadedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'image_id': imageId,
        'turf_id': turfId,
        'image_url': imageUrl,
        'is_primary': isPrimary,
        'uploaded_at': uploadedAt.toIso8601String(),
      };

  factory TurfImage.fromJson(Map<String, dynamic> json) => TurfImage(
        imageId: json['image_id'] as String,
        turfId: json['turf_id'] as String,
        imageUrl: json['image_url'] as String,
        isPrimary: json['is_primary'] as bool? ?? false,
        uploadedAt: DateTime.parse(json['uploaded_at'] as String),
      );
}
