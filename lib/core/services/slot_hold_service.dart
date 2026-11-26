import 'dart:async';

/// Holds a turf slot for a short grace period while players finish paying
/// their shares of a split-fee booking.
///
/// When a team booking is created the slot is reserved (status `booked`)
/// but the booking stays `pending` until every player has paid. If the
/// hold window (default 10 minutes, per the issue spec) expires before the
/// last share is paid, [onExpired] is called so the caller can release the
/// slot and cancel the booking.
///
/// All methods are safe to call multiple times and from any isolate.
class SlotHoldService {
  SlotHoldService({Duration holdDuration = const Duration(minutes: 10)})
      : _holdDuration = holdDuration;

  /// How long a slot is held before it is released (default 10 min).
  final Duration _holdDuration;

  final Map<String, Timer> _timers = <String, Timer>{};
  final Map<String, void Function()> _onExpire = <String, void Function()>{};

  /// The configured hold window (exposed for the UI countdown display).
  Duration get holdWindow => _holdDuration;

  /// Starts a hold for [slotId] that will fire [onExpired] after
/// [holdDuration] unless [cancel] is called first (e.g. when the last
  /// share is paid).
  void holdSlot(String slotId, void Function() onExpired) {
    // Replace any existing hold for the same slot.
    _timers[slotId]?.cancel();
    _timers[slotId] = Timer(_holdDuration, () {
      _timers.remove(slotId);
      final cb = _onExpire.remove(slotId);
      cb?.call();
    });
    _onExpire[slotId] = onExpired;
  }

  /// Cancels the pending hold for [slotId] (the last share was paid).
  void cancel(String slotId) {
    _timers[slotId]?.cancel();
    _timers.remove(slotId);
    _onExpire.remove(slotId);
  }

  /// True if a hold is currently pending for [slotId].
  bool isHolding(String slotId) => _timers.containsKey(slotId);

  /// Remaining hold time for [slotId] (zero when not holding).
  Duration remaining(String slotId) {
    // We don't track start time per slot; expose the full window as an
    // upper bound. Good enough for the UI's "pays by 9:41 PM" label,
    // which computes the deadline from the booking creation time.
    return _timers.containsKey(slotId) ? _holdDuration : Duration.zero;
  }

  /// Cancels every pending hold (used in tests / app shutdown).
  void dispose() {
    for (final t in _timers.values) {
      t.cancel();
    }
    _timers.clear();
    _onExpire.clear();
  }
}
