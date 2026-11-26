import 'package:flutter/foundation.dart';

/// Availability of a bookable slot.
enum SlotStatus {
  available('available'),
  booked('booked'),
  blocked('blocked');

  const SlotStatus(this.value);

  final String value;

  static SlotStatus fromJson(String v) => SlotStatus.values
      .firstWhere((e) => e.value == v, orElse: () => available);
}

/// A bookable 1-hour slot a turf offers.
@immutable
class TurfSlot {
  const TurfSlot({
    required this.slotId,
    required this.turfId,
    required this.sportId,
    required this.slotDate,
    required this.startTime,
    required this.endTime,
    required this.price,
    this.slotStatus = SlotStatus.available,
  });

  final String slotId;
  final String turfId;
  final String sportId;
  final DateTime slotDate;
  final int startTime; // hour, 24h
  final int endTime; // hour, 24h
  final double price;
  final SlotStatus slotStatus;

  TurfSlot copyWith({
    String? slotId,
    String? turfId,
    String? sportId,
    DateTime? slotDate,
    int? startTime,
    int? endTime,
    double? price,
    SlotStatus? slotStatus,
  }) {
    return TurfSlot(
      slotId: slotId ?? this.slotId,
      turfId: turfId ?? this.turfId,
      sportId: sportId ?? this.sportId,
      slotDate: slotDate ?? this.slotDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      price: price ?? this.price,
      slotStatus: slotStatus ?? this.slotStatus,
    );
  }

  /// `6:00 – 7:00 PM`
  String get rangeLabel {
    String fmt(int h) {
      final ampm = h >= 12 ? 'PM' : 'AM';
      final hour = (h % 12 == 0) ? 12 : h % 12;
      return '$hour:00 $ampm';
    }

    return '${fmt(startTime)} – ${fmt(endTime)}';
  }

  Map<String, dynamic> toJson() => {
        'slot_id': slotId,
        'turf_id': turfId,
        'sport_id': sportId,
        'slot_date': slotDate.toIso8601String(),
        'start_time': startTime,
        'end_time': endTime,
        'price': price,
        'slot_status': slotStatus.value,
      };

  factory TurfSlot.fromJson(Map<String, dynamic> json) => TurfSlot(
        slotId: json['slot_id'] as String,
        turfId: json['turf_id'] as String,
        sportId: json['sport_id'] as String,
        slotDate: DateTime.parse(json['slot_date'] as String),
        startTime: json['start_time'] as int,
        endTime: json['end_time'] as int,
        price: (json['price'] as num).toDouble(),
        slotStatus: SlotStatus.fromJson(json['slot_status'] as String),
      );
}
