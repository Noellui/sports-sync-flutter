import 'package:flutter/foundation.dart';

/// Turf operational status.
enum TurfStatus {
  active('active'),
  inactive('inactive'),
  maintenance('maintenance');

  const TurfStatus(this.value);

  final String value;

  static TurfStatus fromJson(String v) =>
      TurfStatus.values.firstWhere((e) => e.value == v, orElse: () => active);
}

/// A sports turf.
@immutable
class Turf {
  const Turf({
    required this.turfId,
    required this.adminId,
    required this.turfName,
    required this.description,
    required this.openingTime,
    required this.closingTime,
    this.turfStatus = TurfStatus.active,
    this.address = '',
    this.city = '',
    this.rating = 4.5,
  });

  final String turfId;
  final String adminId;
  final String turfName;
  final String description;
  final int openingTime; // hour, 24h (e.g. 6 == 6:00 AM)
  final int closingTime; // hour, 24h (e.g. 23 == 11:00 PM)
  final TurfStatus turfStatus;
  final String address;
  final String city;
  final double rating; // mock rating for UI

  Turf copyWith({
    String? turfId,
    String? adminId,
    String? turfName,
    String? description,
    int? openingTime,
    int? closingTime,
    TurfStatus? turfStatus,
    String? address,
    String? city,
    double? rating,
  }) {
    return Turf(
      turfId: turfId ?? this.turfId,
      adminId: adminId ?? this.adminId,
      turfName: turfName ?? this.turfName,
      description: description ?? this.description,
      openingTime: openingTime ?? this.openingTime,
      closingTime: closingTime ?? this.closingTime,
      turfStatus: turfStatus ?? this.turfStatus,
      address: address ?? this.address,
      city: city ?? this.city,
      rating: rating ?? this.rating,
    );
  }

  Map<String, dynamic> toJson() => {
        'turf_id': turfId,
        'admin_id': adminId,
        'turf_name': turfName,
        'description': description,
        'opening_time': openingTime,
        'closing_time': closingTime,
        'turf_status': turfStatus.value,
        'address': address,
        'city': city,
        'rating': rating,
      };

  factory Turf.fromJson(Map<String, dynamic> json) => Turf(
        turfId: json['turf_id'] as String,
        adminId: json['admin_id'] as String,
        turfName: json['turf_name'] as String,
        description: json['description'] as String,
        openingTime: json['opening_time'] as int? ?? 6,
        closingTime: json['closing_time'] as int? ?? 23,
        turfStatus:
            TurfStatus.fromJson(json['turf_status'] as String? ?? 'active'),
        address: json['address'] as String? ?? '',
        city: json['city'] as String? ?? '',
        rating: (json['rating'] as num? ?? 4.5).toDouble(),
      );
}
