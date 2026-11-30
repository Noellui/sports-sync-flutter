import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/live_repositories.dart';
import 'api/sportssync_api.dart';
import 'mock/mock_data.dart';
import 'models/ad.dart';
import 'models/sport.dart';
import 'repositories/ad_repository.dart';
import 'repositories/auth_repository.dart';
import 'repositories/booking_repository.dart';
import 'repositories/team_repository.dart';
import 'repositories/turf_repository.dart';
import 'views.dart';

/// Single shared mock store (so all repositories see the same data).
final mockStoreProvider = Provider<MockDataStore>((ref) {
  return MockDataStore.instance;
});

/// Pass SPORTSSYNC_API_URL at build time to use the shared Flask/Oracle API.
final sportsSyncApiProvider = Provider<SportsSyncApi?>((ref) {
  if (SportsSyncApi.configuredUrl.isEmpty) return null;
  final api = SportsSyncApi(baseUrl: SportsSyncApi.configuredUrl);
  ref.onDispose(api.close);
  return api;
});

/// The four repositories, ready to be swapped for real API clients.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final api = ref.watch(sportsSyncApiProvider);
  if (api != null) return ApiAuthRepository(api);
  return AuthRepository(store: ref.watch(mockStoreProvider));
});

final authSessionProvider = FutureProvider<void>(
  (ref) => ref.watch(authRepositoryProvider).restoreSession(),
  retry: (retryCount, error) => null,
);

final turfRepositoryProvider = Provider<TurfRepository>((ref) {
  final api = ref.watch(sportsSyncApiProvider);
  if (api != null) {
    return ApiTurfRepository(
      api,
      ref.watch(authRepositoryProvider) as ApiAuthRepository,
    );
  }
  return TurfRepository(store: ref.watch(mockStoreProvider));
});

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  final api = ref.watch(sportsSyncApiProvider);
  if (api != null) {
    return ApiBookingRepository(
      api,
      ref.watch(turfRepositoryProvider) as ApiTurfRepository,
      ref.watch(authRepositoryProvider) as ApiAuthRepository,
    );
  }
  return BookingRepository(store: ref.watch(mockStoreProvider));
});

final teamRepositoryProvider = Provider<TeamRepository>((ref) {
  final api = ref.watch(sportsSyncApiProvider);
  if (api != null) {
    return ApiTeamRepository(
      api,
      ref.watch(turfRepositoryProvider) as ApiTurfRepository,
      ref.watch(authRepositoryProvider) as ApiAuthRepository,
    );
  }
  return TeamRepository(store: ref.watch(mockStoreProvider));
});

final adRepositoryProvider = Provider<AdRepository>((ref) {
  return AdRepository(store: ref.watch(mockStoreProvider));
});

// -- Convenience UI providers -----------------------------------------------

/// All sports (category rows, filters).
final sportsProvider = FutureProvider<List<Sport>>((ref) {
  return ref.watch(turfRepositoryProvider).getSports();
});

/// All turfs, best-rated first.
final turfsProvider = FutureProvider<List<TurfView>>((ref) {
  return ref.watch(turfRepositoryProvider).getTurfs();
});

/// All teams.
final teamsProvider = FutureProvider<List<TeamView>>((ref) {
  return ref.watch(teamRepositoryProvider).getTeams();
});

/// Teams a player belongs to (or created), by playerId.
final teamsForPlayerProvider = FutureProvider.family<List<TeamView>, String>((
  ref,
  playerId,
) {
  return ref.watch(teamRepositoryProvider).getTeamsForPlayer(playerId);
});

/// A player's bookings, by playerId.
final myBookingsProvider = FutureProvider.family<List<BookingView>, String>((
  ref,
  playerId,
) {
  return ref.watch(bookingRepositoryProvider).getMyBookings(playerId);
});

/// All bookings (admin).
final allBookingsProvider = FutureProvider<List<BookingView>>((ref) {
  return ref.watch(bookingRepositoryProvider).getAllBookings();
});

/// Active ads (player home banner).
final adsProvider = FutureProvider<List<Ad>>((ref) {
  return ref.watch(adRepositoryProvider).getAds();
});

/// All ads (admin).
final allAdsProvider = FutureProvider<List<Ad>>((ref) {
  return ref.watch(adRepositoryProvider).getAllAds();
});
