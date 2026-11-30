import 'package:uuid/uuid.dart';

import '../../core/services/slot_hold_service.dart';
import '../models/booking.dart';
import '../models/payment.dart';
import '../models/turf_slot.dart';
import '../mock/mock_data.dart';
import '../views.dart';

/// Thrown when a booking operation fails (bad slot, payment failure…).
class BookingException implements Exception {
  const BookingException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// In-memory booking + payment operations, backed by [MockDataStore].
class BookingRepository {
  BookingRepository({MockDataStore? store, SlotHoldService? slotHolds})
      : _store = store ?? MockDataStore.instance,
        _slotHolds = slotHolds ?? SlotHoldService();

  final MockDataStore _store;
  final SlotHoldService _slotHolds;
  static const _uuid = Uuid();

  /// Convenience fee in Rs, plus GST on the fee (18%).
  static const double convenienceFee = 30;
  static double gstOnFee() => convenienceFee * 0.18;

  /// Creates a pending booking for a slot.
  ///
  /// [playerCount] > 1 enables fee division: the total [bookingAmount] is
  /// split equally and the slot is held for 10 minutes while players pay
  /// their shares. If the hold expires before the last share is paid, the
  /// slot is released and the booking cancelled.
  Future<Booking> createBooking({
    required String slotId,
    required String playerId,
    int playerCount = 1,
    String? teamId,
  }) async {
    await _delay();
    if (_store.simulateError) {
      throw const BookingException('Could not create booking. Try again.');
    }

    final slot = _store.slotById(slotId);
    if (slot == null) throw const BookingException('Slot not found');
    if (slot.slotStatus == SlotStatus.booked) {
      throw const BookingException('This slot is already booked');
    }
    if (slot.slotStatus == SlotStatus.blocked) {
      throw const BookingException('This slot is not available');
    }

    final amount = slot.price + convenienceFee + gstOnFee();
    final booking = Booking(
      bookingId: _uuid.v4(),
      playerId: playerId,
      slotId: slotId,
      bookingDate: DateTime.now(),
      bookingAmount: amount,
      bookingStatus: BookingStatus.pending,
      playerCount: playerCount,
      teamId: teamId,
    );
    _store.bookings.add(booking);

    // For team bookings (playerCount > 1), hold the slot for the
    // configured window. If it expires before the last share is paid,
    // release the slot and cancel the booking.
    if (playerCount > 1) {
      _slotHolds.holdSlot(slotId, () => _releaseOnHoldExpire(slotId));
    }
    return booking;
  }

  /// When a team-booking hold expires, cancel the booking and free the slot.
  void _releaseOnHoldExpire(String slotId) {
    final idx = _store.bookings.indexWhere((b) =>
        b.slotId == slotId && b.bookingStatus == BookingStatus.pending);
    if (idx < 0) return;
    _store.bookings[idx] = _store.bookings[idx].copyWith(
      bookingStatus: BookingStatus.cancelled,
      cancellationReason: 'Payment hold expired — slot released',
    );
    final slotIdx = _store.slots.indexWhere((s) => s.slotId == slotId);
    if (slotIdx >= 0) {
      _store.slots[slotIdx] = _store.slots[slotIdx].copyWith(
        slotStatus: SlotStatus.available,
      );
    }
  }

  /// Marks the booking confirmed, the slot booked, and records a successful
  /// payment with a generated transaction number.
  ///
  /// For team bookings (playerCount > 1), cancels the pending slot hold
  /// since the last share has been paid.
  Future<Payment> pay(String bookingId, PaymentMethod method) async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (_store.simulateError) {
      throw const BookingException('Payment failed. Your slot has not been charged.');
    }

    final idx = _store.bookings.indexWhere((b) => b.bookingId == bookingId);
    if (idx < 0) throw const BookingException('Booking not found');
    final booking = _store.bookings[idx];

    // Mark the slot booked.
    final slotIdx = _store.slots.indexWhere((s) => s.slotId == booking.slotId);
    if (slotIdx >= 0) {
      _store.slots[slotIdx] = _store.slots[slotIdx].copyWith(
        slotStatus: SlotStatus.booked,
      );
    }

    _store.bookings[idx] = booking.copyWith(
      bookingStatus: BookingStatus.confirmed,
      bookingDate: DateTime.now(),
    );

    // Team booking: the last share is paid, cancel the hold timer.
    if (booking.playerCount > 1) {
      _slotHolds.cancel(booking.slotId);
    }

    final payment = Payment(
      paymentId: _uuid.v4(),
      bookingId: bookingId,
      amount: booking.bookingAmount,
      paymentMethod: method,
      paymentStatus: PaymentStatus.success,
      transactionNo: 'TXN${_uuid.v4().substring(0, 9).toUpperCase()}',
      paymentDate: DateTime.now(),
    );
    _store.payments.add(payment);
    return payment;
  }

  /// Cancels a booking, stores the reason, refunds the payment and frees
  /// the slot.
  Future<Booking> cancel(String bookingId, String reason) async {
    await _delay();
    if (_store.simulateError) {
      throw const BookingException('Could not cancel booking. Try again.');
    }

    final idx = _store.bookings.indexWhere((b) => b.bookingId == bookingId);
    if (idx < 0) throw const BookingException('Booking not found');
    final booking = _store.bookings[idx];
    if (booking.bookingStatus == BookingStatus.cancelled) {
      throw const BookingException('This booking is already cancelled');
    }

    _store.bookings[idx] = booking.copyWith(
      bookingStatus: BookingStatus.cancelled,
      cancellationReason: reason.trim(),
    );

    // Refund the payment.
    final payIdx = _store.payments.indexWhere((p) => p.bookingId == bookingId);
    if (payIdx >= 0) {
      _store.payments[payIdx] = _store.payments[payIdx].copyWith(
        paymentStatus: PaymentStatus.refunded,
      );
    }

    // Free the slot.
    final slotIdx = _store.slots.indexWhere((s) => s.slotId == booking.slotId);
    if (slotIdx >= 0 && _store.slots[slotIdx].slotStatus == SlotStatus.booked) {
      _store.slots[slotIdx] = _store.slots[slotIdx].copyWith(
        slotStatus: SlotStatus.available,
      );
    }

    return _store.bookings[idx];
  }

  /// Bookings for a player, newest first, joined with slot/turf/payment.
  Future<List<BookingView>> getMyBookings(String playerId) async {
    await _delay();
    if (_store.simulateError) {
      throw const BookingException('Could not load bookings. Try again.');
    }

    return _viewsFor(_store.bookings.where((b) => b.playerId == playerId));
  }

  /// All bookings (admin), newest first.
  Future<List<BookingView>> getAllBookings() async {
    await _delay();
    if (_store.simulateError) {
      throw const BookingException('Could not load bookings. Try again.');
    }

    return _viewsFor(_store.bookings);
  }

  /// A single booking with its payment (for the success screen).
  Future<BookingView> getBooking(String bookingId) async {
    await _delay();
    if (_store.simulateError) {
      throw const BookingException('Could not load booking. Try again.');
    }

    final b = _store.bookingById(bookingId);
    if (b == null) throw const BookingException('Booking not found');
    return _viewsFor(_store.bookings.where((x) => x.bookingId == bookingId)).first;
  }

  /// The pending booking for [slotId] with full context (checkout flow).
  Future<BookingView> getCheckoutForSlot(String slotId) async {
    await _delay();
    if (_store.simulateError) {
      throw const BookingException('Could not load booking. Try again.');
    }

    final match = _store.bookings
        .where((b) =>
            b.slotId == slotId && b.bookingStatus == BookingStatus.pending)
        .toList();
    if (match.isEmpty) {
      throw const BookingException('This slot is no longer available for checkout');
    }
    return _viewsFor(match).first;
  }

  List<BookingView> _viewsFor(Iterable<Booking> bookings) {
    final out = bookings
        .map((b) {
          final slot = _store.slotById(b.slotId);
          final turf = slot == null ? null : _store.turfById(slot.turfId);
          final sport = slot == null ? null : _store.sportById(slot.sportId);
          final player = _store.playerById(b.playerId);
          return BookingView(
            booking: b,
            slot: slot,
            turf: turf,
            sport: sport,
            payment: _store.paymentForBooking(b.bookingId),
            player: player,
            playerUser: player == null ? null : _store.userById(player.userId),
          );
        })
        .toList()
      ..sort((a, b) => b.booking.bookingDate.compareTo(a.booking.bookingDate));
    return out;
  }

  Future<void> _delay() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
}
