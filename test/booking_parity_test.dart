import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:turf_arena/data/api/live_repositories.dart';
import 'package:turf_arena/data/api/sportssync_api.dart';
import 'package:turf_arena/data/models/booking.dart';
import 'package:turf_arena/data/models/player.dart';
import 'package:turf_arena/data/models/sport.dart';
import 'package:turf_arena/data/models/turf.dart';
import 'package:turf_arena/data/models/turf_slot.dart';
import 'package:turf_arena/data/providers.dart';
import 'package:turf_arena/data/repositories/auth_repository.dart';
import 'package:turf_arena/data/views.dart';
import 'package:turf_arena/features/admin/admin_bookings_screen.dart';
import 'package:turf_arena/features/booking/my_bookings_screen.dart';

void main() {
  test(
    'live bookings expose the account contribution and team progress',
    () async {
      final api = SportsSyncApi(
        baseUrl: 'http://localhost/api/v1',
        client: MockClient((request) async {
          if (request.url.path == '/api/v1/turfs/archived-turf') {
            return http.Response('{"error":{"message":"Turf not found"}}', 404);
          }
          final result = switch (request.url.path) {
            '/api/v1/auth/login' => {
              'token': 'token',
              'user': {
                'user_id': 'player-1',
                'full_name': 'Player One',
                'email': 'player@example.com',
                'role': 'player',
              },
            },
            '/api/v1/turfs/sports' => {'sports': []},
            '/api/v1/bookings' => {
              'bookings': [
                {
                  'booking_id': 'booking-1',
                  'player_user_id': 'player-2',
                  'team_id': 'team-1',
                  'slots': [
                    {
                      'slot_id': 'slot-1',
                      'turf_id': 'archived-turf',
                      'sport_id': 'football',
                      'slot_date': '2026-11-28',
                      'start_time': '18:00',
                      'end_time': '19:00',
                      'price_paise': 38175,
                    },
                  ],
                  'created_at': '2026-11-28T09:30:00',
                  'amount_paise': 38175,
                  'booking_status': 'cancelled',
                  'contributions': [
                    {
                      'user_id': 'player-1',
                      'amount_paise': 12725,
                      'contribution_status': 'refund_due',
                    },
                    {
                      'user_id': 'player-2',
                      'amount_paise': 12725,
                      'contribution_status': 'paid',
                    },
                    {
                      'user_id': 'player-3',
                      'amount_paise': 12725,
                      'contribution_status': 'unpaid',
                    },
                  ],
                },
              ],
            },
            _ => throw StateError('Unexpected request: ${request.url}'),
          };
          return http.Response(jsonEncode(result), 200);
        }),
      );
      addTearDown(api.close);
      final auth = ApiAuthRepository(api);
      await auth.login('player@example.com', 'password');
      final repository = ApiBookingRepository(
        api,
        ApiTurfRepository(api, auth),
        auth,
      );

      final view = (await repository.getMyBookings('player-1')).single;

      expect(view.turf, isNull);
      expect(view.slot?.turfId, 'archived-turf');
      expect(view.contribution?.amount, 127.25);
      expect(view.contribution?.status, 'refund_due');
      expect(view.contributionCount, 3);
      expect(view.paidContributionCount, 1);
      expect(view.hasPendingRefund, isTrue);
      expect(view.canPay, isFalse);
    },
  );

  testWidgets('admin booking filters combine search, date and status', (
    tester,
  ) async {
    final today = DateTime.now();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allBookingsProvider.overrideWith(
            (ref) async => [
              _booking('Central Turf', 'Football', today),
              _booking(
                'North Turf',
                'Football',
                today.subtract(const Duration(days: 10)),
              ),
              _booking('East Turf', 'Cricket', today),
              _booking(
                'West Turf',
                'Football',
                today,
                status: BookingStatus.pending,
              ),
            ],
          ),
        ],
        child: const MaterialApp(home: AdminBookingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), ' FOOTBALL ');
    await tester.pumpAndSettle();
    expect(find.text('Central Turf'), findsOneWidget);
    expect(find.text('North Turf'), findsOneWidget);
    expect(find.text('East Turf'), findsNothing);

    await tester.tap(find.text('All dates'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Today').last);
    await tester.pumpAndSettle();
    expect(find.text('North Turf'), findsNothing);
    expect(find.text('West Turf'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Confirmed'));
    await tester.pumpAndSettle();
    expect(find.text('Central Turf'), findsOneWidget);
    expect(find.text('West Turf'), findsNothing);
  });

  testWidgets('booking links open payment details and can be selected again', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/bookings?booking=team-booking',
      routes: [
        GoRoute(
          path: '/bookings',
          name: 'bookings',
          builder: (context, state) =>
              MyBookingsScreen(bookingId: state.uri.queryParameters['booking']),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_SignedInPlayer()),
          turfsProvider.overrideWith((ref) async => []),
          myBookingsProvider('player-1').overrideWith(
            (ref) async => [
              BookingView(
                booking: Booking(
                  bookingId: 'team-booking',
                  playerId: 'player-1',
                  slotId: 'slot-1',
                  bookingDate: DateTime(2026, 11, 28),
                  bookingAmount: 381.75,
                  bookingStatus: BookingStatus.cancelled,
                  teamId: 'team-1',
                ),
                contribution: const BookingContribution(
                  amount: 127.25,
                  status: 'refund_due',
                ),
                contributionCount: 3,
                paidContributionCount: 1,
                hasPendingRefund: true,
              ),
            ],
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Booking details'), findsOneWidget);
    expect(find.text('₹127.25 · Refund due'), findsOneWidget);
    expect(find.text('1 of 3 members'), findsOneWidget);
    expect(find.text('Awaiting gateway processing'), findsOneWidget);

    await tester.tap(find.byIcon(Iconsax.close_circle));
    await tester.pumpAndSettle();
    expect(find.text('Booking details'), findsNothing);
    expect(router.routeInformationProvider.value.uri.query, isEmpty);

    router.goNamed('bookings', queryParameters: {'booking': 'team-booking'});
    await tester.pumpAndSettle();
    expect(find.text('Booking details'), findsOneWidget);
  });
}

class _SignedInPlayer extends AuthRepository {
  @override
  Player get currentPlayer =>
      const Player(playerId: 'player-1', userId: 'player-1');
}

BookingView _booking(
  String turf,
  String sport,
  DateTime date, {
  BookingStatus status = BookingStatus.confirmed,
}) => BookingView(
  booking: Booking(
    bookingId: turf,
    playerId: 'player-1',
    slotId: turf,
    bookingDate: date,
    bookingAmount: 100,
    bookingStatus: status,
  ),
  turf: Turf(
    turfId: turf,
    adminId: 'admin-1',
    turfName: turf,
    description: '',
    openingTime: 6,
    closingTime: 23,
  ),
  sport: Sport(sportId: sport, sportName: sport),
  slot: TurfSlot(
    slotId: turf,
    turfId: turf,
    sportId: sport,
    slotDate: date,
    startTime: 17,
    endTime: 18,
    price: 100,
  ),
);
