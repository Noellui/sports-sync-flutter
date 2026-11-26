import 'package:flutter/foundation.dart';

/// Payment method.
enum PaymentMethod {
  online('online'),
  upi('upi'),
  card('card'),
  wallet('wallet'),
  cash('cash'),
  atTurf('pay at turf');

  const PaymentMethod(this.value);

  final String value;

  static PaymentMethod fromJson(String v) => PaymentMethod.values
      .firstWhere((e) => e.value == v, orElse: () => upi);
}

/// Payment status.
enum PaymentStatus {
  success('success'),
  pending('pending'),
  failed('failed'),
  refunded('refunded');

  const PaymentStatus(this.value);

  final String value;

  static PaymentStatus fromJson(String v) => PaymentStatus.values
      .firstWhere((e) => e.value == v, orElse: () => success);
}

/// 1:1 with Booking.
@immutable
class Payment {
  const Payment({
    required this.paymentId,
    required this.bookingId,
    required this.amount,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.transactionNo,
    required this.paymentDate,
  });

  final String paymentId;
  final String bookingId;
  final double amount;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;
  final String transactionNo;
  final DateTime paymentDate;

  Payment copyWith({
    String? paymentId,
    String? bookingId,
    double? amount,
    PaymentMethod? paymentMethod,
    PaymentStatus? paymentStatus,
    String? transactionNo,
    DateTime? paymentDate,
  }) {
    return Payment(
      paymentId: paymentId ?? this.paymentId,
      bookingId: bookingId ?? this.bookingId,
      amount: amount ?? this.amount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      transactionNo: transactionNo ?? this.transactionNo,
      paymentDate: paymentDate ?? this.paymentDate,
    );
  }

  Map<String, dynamic> toJson() => {
        'payment_id': paymentId,
        'booking_id': bookingId,
        'amount': amount,
        'payment_method': paymentMethod.value,
        'payment_status': paymentStatus.value,
        'transaction_no': transactionNo,
        'payment_date': paymentDate.toIso8601String(),
      };

  factory Payment.fromJson(Map<String, dynamic> json) => Payment(
        paymentId: json['payment_id'] as String,
        bookingId: json['booking_id'] as String,
        amount: (json['amount'] as num).toDouble(),
        paymentMethod:
            PaymentMethod.fromJson(json['payment_method'] as String),
        paymentStatus:
            PaymentStatus.fromJson(json['payment_status'] as String),
        transactionNo: json['transaction_no'] as String,
        paymentDate: DateTime.parse(json['payment_date'] as String),
      );
}
