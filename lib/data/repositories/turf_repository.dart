import 'package:uuid/uuid.dart';

import '../models/sport.dart';
import '../models/turf.dart';
import '../models/turf_image.dart';
import '../models/turf_slot.dart';
import '../mock/mock_data.dart';
import '../views.dart';

/// Thrown by the turf repository when a turf is not found or a write fails.
class TurfException implements Exception {
  const TurfException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// In-memory turf catalogue + slot operations, backed by [MockDataStore].
class TurfRepository {
  TurfRepository({MockDataStore? store}) : _store = store ?? MockDataStore.instance;

  final MockDataStore _store;
  static const _uuid = Uuid();

  // -- Player reads --------------------------------------------------------

  /// Sports offered on the platform (category row).
  Future<List<Sport>> getSports() async {
    await _delay();
    if (_store.simulateError) throw const TurfException('Could not load sports');
    return List.of(_store.sports);
  }

  /// Turfs filtered by sport, city and a free-text query.
  Future<List<TurfView>> getTurfs({
    String? sportId,
    String? city,
    String? query,
  }) async {
    await _delay();
    if (_store.simulateError) throw const TurfException('Could not load turfs');

    final q = query?.trim().toLowerCase();
    final out = <TurfView>[];
    for (final turf in _store.turfs) {
      if (city != null &&
          city.isNotEmpty &&
          !turf.city.toLowerCase().contains(city.toLowerCase())) {
        continue;
      }
      if (sportId != null &&
          !(_store.sportIdsForTurf(turf.turfId).contains(sportId))) {
        continue;
      }
      if (q != null &&
          q.isNotEmpty &&
          !turf.turfName.toLowerCase().contains(q) &&
          !turf.address.toLowerCase().contains(q) &&
          !turf.city.toLowerCase().contains(q)) {
        continue;
      }
      out.add(_toView(turf));
    }
    out.sort((a, b) => b.turf.rating.compareTo(a.turf.rating));
    return out;
  }

  Future<TurfView> getTurf(String id) async {
    await _delay();
    if (_store.simulateError) throw const TurfException('Could not load turf');
    final turf = _store.turfById(id);
    if (turf == null) throw TurfException('Turf not found');
    return _toView(turf);
  }

  /// A single slot by id (used by the checkout flow).
  Future<TurfSlot> getSlot(String slotId) async {
    await _delay();
    if (_store.simulateError) throw const TurfException('Could not load slot');
    final slot = _store.slotById(slotId);
    if (slot == null) throw const TurfException('Slot not found');
    return slot;
  }

  /// All slots across all turfs on [date] (admin occupancy stats).
  Future<List<TurfSlot>> getSlotsForDate(DateTime date) async {
    await _delay();
    if (_store.simulateError) throw const TurfException('Could not load slots');
    return _store.slots
        .where((s) =>
            s.slotDate.year == date.year &&
            s.slotDate.month == date.month &&
            s.slotDate.day == date.day)
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  /// Slots for a turf on a date, optionally filtered by sport.
  /// Returned in start-time order.
  Future<List<TurfSlot>> getSlots(String turfId, DateTime date,
      {String? sportId}) async {
    await _delay();
    if (_store.simulateError) throw const TurfException('Could not load slots');

    final out = _store.slots
        .where((s) =>
            s.turfId == turfId &&
            _sameDay(s.slotDate, date) &&
            (sportId == null || s.sportId == sportId))
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    return out;
  }

  TurfView _toView(Turf turf) {
    final images = _store.imagesForTurf(turf.turfId);
    final sports = _store
        .sportIdsForTurf(turf.turfId)
        .map((id) => _store.sportById(id))
        .whereType<Sport>()
        .toList();
    double minPrice = double.infinity;
    final now = DateTime.now();
    for (final s in _store.slots) {
      if (s.turfId != turf.turfId || s.slotStatus != SlotStatus.available) {
        continue;
      }
      if (s.slotDate.isBefore(DateTime(now.year, now.month, now.day))) {
        continue;
      }
      if (s.price < minPrice) minPrice = s.price;
    }
    if (minPrice == double.infinity) minPrice = 800;
    return TurfView(
      turf: turf,
      images: images,
      sports: sports,
      minPrice: minPrice,
    );
  }

  // -- Admin writes --------------------------------------------------------

  Future<Turf> createTurf({
    required String turfName,
    required String description,
    required String address,
    required String city,
    required int openingTime,
    required int closingTime,
    required List<String> sportIds,
    required List<String> imageAssets,
    required String adminId,
  }) async {
    await _delay();
    if (_store.simulateError) throw const TurfException('Could not save turf');

    final turf = Turf(
      turfId: _uuid.v4(),
      adminId: adminId,
      turfName: turfName.trim(),
      description: description.trim(),
      openingTime: openingTime,
      closingTime: closingTime,
      turfStatus: TurfStatus.active,
      address: address.trim(),
      city: city.trim(),
      rating: 4.5,
    );
    _store.turfs.add(turf);
    _store.turfSports[turf.turfId] = sportIds;
    for (int i = 0; i < imageAssets.length; i++) {
      _store.turfImages.add(TurfImage(
        imageId: '${turf.turfId}_img$i',
        turfId: turf.turfId,
        imageUrl: imageAssets[i],
        isPrimary: i == 0,
        uploadedAt: DateTime.now(),
      ));
    }
    return turf;
  }

  Future<Turf> updateTurf(
    String id, {
    String? turfName,
    String? description,
    String? address,
    String? city,
    int? openingTime,
    int? closingTime,
    TurfStatus? turfStatus,
    List<String>? sportIds,
  }) async {
    await _delay();
    if (_store.simulateError) throw const TurfException('Could not update turf');

    final idx = _store.turfs.indexWhere((t) => t.turfId == id);
    if (idx < 0) throw const TurfException('Turf not found');
    final updated = _store.turfs[idx].copyWith(
      turfName: turfName,
      description: description,
      address: address,
      city: city,
      openingTime: openingTime,
      closingTime: closingTime,
      turfStatus: turfStatus,
    );
    _store.turfs[idx] = updated;
    if (sportIds != null) _store.turfSports[id] = sportIds;
    return updated;
  }

  Future<void> deleteTurf(String id) async {
    await _delay();
    if (_store.simulateError) throw const TurfException('Could not delete turf');

    _store.turfs.removeWhere((t) => t.turfId == id);
    _store.turfSports.remove(id);
    _store.turfImages.removeWhere((i) => i.turfId == id);
    _store.slots.removeWhere((s) => s.turfId == id);
  }

  Future<TurfSlot> createSlot({
    required String turfId,
    required String sportId,
    required DateTime slotDate,
    required int startTime,
    required int endTime,
    required double price,
  }) async {
    await _delay();
    if (_store.simulateError) throw const TurfException('Could not create slot');

    final slot = TurfSlot(
      slotId: _uuid.v4(),
      turfId: turfId,
      sportId: sportId,
      slotDate: slotDate,
      startTime: startTime,
      endTime: endTime,
      price: price,
      slotStatus: SlotStatus.available,
    );
    _store.slots.add(slot);
    return slot;
  }

  /// Blocks a slot, or unblocks it when already blocked.
  Future<TurfSlot> toggleBlockSlot(String slotId) async {
    await _delay();
    if (_store.simulateError) throw const TurfException('Could not update slot');

    final idx = _store.slots.indexWhere((s) => s.slotId == slotId);
    if (idx < 0) throw const TurfException('Slot not found');
    final slot = _store.slots[idx];
    final next = slot.slotStatus == SlotStatus.blocked
        ? SlotStatus.available
        : SlotStatus.blocked;
    _store.slots[idx] = slot.copyWith(slotStatus: next);
    return _store.slots[idx];
  }

  /// Creates one-hour slots for [turfId]/[sportId] on [date],
  /// from [startHour] to [endHour] (exclusive).
  Future<int> generateSlots({
    required String turfId,
    required String sportId,
    required DateTime date,
    required int startHour,
    required int endHour,
    required double price,
  }) async {
    await _delay();
    if (_store.simulateError) throw const TurfException('Could not generate slots');

    var created = 0;
    for (int h = startHour; h < endHour; h++) {
      if (_slotExistsFor(turfId, sportId, date, h)) continue;
      _store.slots.add(TurfSlot(
        slotId: _uuid.v4(),
        turfId: turfId,
        sportId: sportId,
        slotDate: DateTime(date.year, date.month, date.day, h),
        startTime: h,
        endTime: h + 1,
        price: price,
        slotStatus: SlotStatus.available,
      ));
      created++;
    }
    return created;
  }

  bool _slotExistsFor(String turfId, String sportId, DateTime date, int hour) {
    for (final s in _store.slots) {
      if (s.turfId == turfId &&
          s.sportId == sportId &&
          s.startTime == hour &&
          _sameDay(s.slotDate, date)) {
        return true;
      }
    }
    return false;
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _delay() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
}
