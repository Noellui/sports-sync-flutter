import 'package:uuid/uuid.dart';

import '../mock/mock_data.dart';
import '../models/ad.dart';

/// Thrown when an ad operation fails.
class AdException implements Exception {
  const AdException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// In-memory ad operations, backed by [MockDataStore].
class AdRepository {
  AdRepository({MockDataStore? store})
      : _store = store ?? MockDataStore.instance;

  final MockDataStore _store;
  static const _uuid = Uuid();

  /// Active ads, newest first.
  Future<List<Ad>> getAds() async {
    await _delay();
    if (_store.simulateError) {
      throw const AdException('Could not load ads');
    }
    return _store.ads
        .where((a) => a.status == AdStatus.active)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// All ads (admin), newest first.
  Future<List<Ad>> getAllAds() async {
    await _delay();
    if (_store.simulateError) {
      throw const AdException('Could not load ads');
    }
    return _store.ads.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<Ad> getAd(String adId) async {
    await _delay();
    if (_store.simulateError) {
      throw const AdException('Could not load ad');
    }
    final ad = _store.adById(adId);
    if (ad == null) throw const AdException('Ad not found');
    return ad;
  }

  /// Creates a new ad with the given title, description and photo assets.
  Future<Ad> createAd({
    required String title,
    required String description,
    required List<String> imageAssets,
  }) async {
    await _delay();
    if (_store.simulateError) {
      throw const AdException('Could not create ad');
    }
    if (imageAssets.isEmpty) {
      throw const AdException('Select at least one photo');
    }
    final ad = Ad(
      adId: _uuid.v4(),
      title: title.trim(),
      description: description.trim(),
      imageAssets: imageAssets,
      status: AdStatus.active,
      createdAt: DateTime.now(),
    );
    _store.ads.add(ad);
    return ad;
  }

  Future<Ad> updateAd(
    String adId, {
    String? title,
    String? description,
    List<String>? imageAssets,
    AdStatus? status,
  }) async {
    await _delay();
    if (_store.simulateError) {
      throw const AdException('Could not update ad');
    }
    final idx = _store.ads.indexWhere((a) => a.adId == adId);
    if (idx < 0) throw const AdException('Ad not found');
    final updated = _store.ads[idx].copyWith(
      title: title,
      description: description,
      imageAssets: imageAssets,
      status: status,
    );
    _store.ads[idx] = updated;
    return updated;
  }

  Future<void> deleteAd(String adId) async {
    await _delay();
    if (_store.simulateError) {
      throw const AdException('Could not delete ad');
    }
    _store.ads.removeWhere((a) => a.adId == adId);
  }

  Future<void> _delay() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
}
