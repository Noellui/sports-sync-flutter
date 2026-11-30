import 'package:flutter/foundation.dart';

/// Booking lifecycle status.
enum BookingStatus {
  confirmed('confirmed'),
  pending('pending'),
  cancelled('cancelled'),
  completed('completed');

  const BookingStatus(this.value);

  final String value;

  static BookingStatus fromJson(String v) => BookingStatus.values.firstWhere(
    (e) => e.value == v,
    orElse: () => confirmed,
  );
}

/// A booking reserves exactly one turf slot and has a 1:1 [Payment].
///
/// When [playerCount] > 1 the total [bookingAmount] is split equally
/// between all players ("split fee" / team booking). The booking is
/// confirmed once every share has been paid; the slot is released if a
/// share is not paid in time (see `core/services/slot_hold_service.dart`).
@immutable
class Booking {
  const Booking({
    required this.bookingId,
    required this.playerId,
    required this.slotId,
    required this.bookingDate,
    required this.bookingAmount,
    required this.bookingStatus,
    this.cancellationReason,
    this.playerCount = 1,
    this.teamId,
  });

  final String bookingId;
  final String playerId;
  final String slotId;
  final DateTime bookingDate;
  final double bookingAmount;
  final BookingStatus bookingStatus;
  final String? cancellationReason; // nullable
  final String? teamId;

  /// How many players the fee is split between. 1 = normal single-player
  /// booking; >1 = shared / team booking (fee division).
  final int playerCount;

  /// Per-player share of [bookingAmount] (rounded to the nearest rupee).
  double get perPlayerShare => playerCount <= 1
      ? bookingAmount
      : (bookingAmount / playerCount).roundToDouble();

  Booking copyWith({
    String? bookingId,
    String? playerId,
    String? slotId,
    DateTime? bookingDate,
    double? bookingAmount,
    BookingStatus? bookingStatus,
    String? cancellationReason,
    bool clearCancellationReason = false,
    int? playerCount,
    String? teamId,
  }) {
    return Booking(
      bookingId: bookingId ?? this.bookingId,
      playerId: playerId ?? this.playerId,
      slotId: slotId ?? this.slotId,
      bookingDate: bookingDate ?? this.bookingDate,
      bookingAmount: bookingAmount ?? this.bookingAmount,
      bookingStatus: bookingStatus ?? this.bookingStatus,
      cancellationReason: clearCancellationReason
          ? null
          : (cancellationReason ?? this.cancellationReason),
      playerCount: playerCount ?? this.playerCount,
      teamId: teamId ?? this.teamId,
    );
  }

  Map<String, dynamic> toJson() => {
    'booking_id': bookingId,
    'player_id': playerId,
    'slot_id': slotId,
    'booking_date': bookingDate.toIso8601String(),
    'booking_amount': bookingAmount,
    'booking_status': bookingStatus.value,
    'cancellation_reason': cancellationReason,
    'player_count': playerCount,
    'team_id': teamId,
  };

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
    bookingId: json['booking_id'] as String,
    playerId: json['player_id'] as String,
    slotId: json['slot_id'] as String,
    bookingDate: DateTime.parse(json['booking_date'] as String),
    bookingAmount: (json['booking_amount'] as num).toDouble(),
    bookingStatus: BookingStatus.fromJson(json['booking_status'] as String),
    cancellationReason: json['cancellation_reason'] as String?,
    playerCount: (json['player_count'] as num?)?.toInt() ?? 1,
    teamId: json['team_id'] as String?,
  );
}
