import 'package:flutter/foundation.dart';

/// Ad lifecycle status.
enum AdStatus {
  active('active'),
  paused('paused'),
  scheduled('scheduled');

  const AdStatus(this.value);

  final String value;

  static AdStatus fromJson(String v) => AdStatus.values
      .firstWhere((e) => e.value == v, orElse: () => active);
}

/// A turf advertisement: text content + one or more photos.
///
/// Created and managed by admins. Displayed on the player home screen
/// as a promo banner.
@immutable
class Ad {
  const Ad({
    required this.adId,
    required this.title,
    required this.description,
    required this.imageAssets,
    required this.status,
    required this.createdAt,
  });

  final String adId;
  final String title;
  final String description;

  /// Asset paths (assets/images/…) — multiple photos per ad.
  final List<String> imageAssets;

  final AdStatus status;
  final DateTime createdAt;

  /// First image (used for the banner thumbnail).
  String? get primaryImage =>
      imageAssets.isNotEmpty ? imageAssets.first : null;

  Ad copyWith({
    String? title,
    String? description,
    List<String>? imageAssets,
    AdStatus? status,
  }) {
    return Ad(
      adId: adId,
      title: title ?? this.title,
      description: description ?? this.description,
      imageAssets: imageAssets ?? this.imageAssets,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'ad_id': adId,
        'title': title,
        'description': description,
        'image_assets': imageAssets,
        'status': status.value,
        'created_at': createdAt.toIso8601String(),
      };

  factory Ad.fromJson(Map<String, dynamic> json) => Ad(
        adId: json['ad_id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        imageAssets: (json['image_assets'] as List<dynamic>? ?? <dynamic>[])
            .map((e) => e as String)
            .toList(),
        status: AdStatus.fromJson(json['status'] as String),
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
