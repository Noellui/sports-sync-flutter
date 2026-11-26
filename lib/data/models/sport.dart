import 'package:flutter/foundation.dart';

/// Sport availability.
enum SportStatus {
  active('active'),
  inactive('inactive');

  const SportStatus(this.value);

  final String value;

  static SportStatus fromJson(String v) => SportStatus.values
      .firstWhere((e) => e.value == v, orElse: () => active);
}

/// A sport offered on the platform.
@immutable
class Sport {
  const Sport({
    required this.sportId,
    required this.sportName,
    this.description = '',
    this.sportStatus = SportStatus.active,
    this.imageAsset = '',
  });

  final String sportId;
  final String sportName;
  final String description;
  final SportStatus sportStatus;

  /// Local asset used for category cards (mock data).
  final String imageAsset;

  Sport copyWith({
    String? sportId,
    String? sportName,
    String? description,
    SportStatus? sportStatus,
    String? imageAsset,
  }) {
    return Sport(
      sportId: sportId ?? this.sportId,
      sportName: sportName ?? this.sportName,
      description: description ?? this.description,
      sportStatus: sportStatus ?? this.sportStatus,
      imageAsset: imageAsset ?? this.imageAsset,
    );
  }

  Map<String, dynamic> toJson() => {
        'sport_id': sportId,
        'sport_name': sportName,
        'description': description,
        'sport_status': sportStatus.value,
        'image_asset': imageAsset,
      };

  factory Sport.fromJson(Map<String, dynamic> json) => Sport(
        sportId: json['sport_id'] as String,
        sportName: json['sport_name'] as String,
        description: json['description'] as String? ?? '',
        sportStatus:
            SportStatus.fromJson(json['sport_status'] as String? ?? 'active'),
        imageAsset: json['image_asset'] as String? ?? '',
      );
}
