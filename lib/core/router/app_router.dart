import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/user.dart';
import '../../features/admin/admin_bookings_screen.dart';
import '../../features/admin/admin_dashboard_screen.dart';
import '../../features/admin/admin_shell.dart';
import '../../features/admin/manage_ads_screen.dart';
import '../../features/admin/manage_slots_screen.dart';
import '../../features/admin/manage_turfs_screen.dart';
import '../../features/admin/turf_form_screen.dart';
import '../../features/auth/auth_controller.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/booking/checkout_screen.dart';
import '../../features/booking/live_checkout_screen.dart';
import '../../data/api/sportssync_api.dart';
import '../../features/booking/my_bookings_screen.dart';
import '../../features/booking/payment_success_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/home/player_shell.dart';
import '../../features/profile/edit_profile_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/teams/create_team_screen.dart';
import '../../features/teams/join_requests_screen.dart';
import '../../features/teams/team_detail_screen.dart';
import '../../features/teams/teams_screen.dart';
import '../../features/turf/turf_detail_screen.dart';
import '../../features/turf/turf_list_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authControllerProvider.notifier);

  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: auth,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final isAuthRoute =
          loc == '/login' || loc == '/register' || loc == '/forgot-password';

      if (!auth.isLoggedIn && !isAuthRoute) return '/login';
      if (auth.isLoggedIn && isAuthRoute) {
        return auth.role == UserRole.admin ? '/admin' : '/home';
      }
      // Role-based separation: players can't see admin routes and vice versa.
      if (auth.role == UserRole.admin && loc == '/home') return '/admin';
      if (auth.role == UserRole.player && loc.startsWith('/admin')) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) =>
            LoginScreen(prefillEmail: state.uri.queryParameters['email']),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        name: 'forgotPassword',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      // ---- Player shell (bottom nav) ------------------------------------
      StatefulShellRoute.indexedStack(
        builder: (context, shellId, navigationShell) =>
            PlayerShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/teams',
                name: 'teams',
                builder: (context, state) => const TeamsScreen(),
                routes: [
                  // Static segment MUST be declared before the `:teamId`
                  // wildcard — otherwise go_router can match
                  // '/teams/create' as teamId="create" and build the
                  // TeamDetailScreen with a bogus id (infinite
                  // "Could not load team" on the Create-team screen).
                  GoRoute(
                    path: 'create',
                    name: 'createTeam',
                    builder: (context, state) => const CreateTeamScreen(),
                  ),
                  GoRoute(
                    path: ':teamId',
                    name: 'teamDetail',
                    builder: (context, state) => TeamDetailScreen(
                      teamId: state.pathParameters['teamId']!,
                    ),
                  ),
                  GoRoute(
                    path: ':teamId/requests',
                    name: 'joinRequests',
                    builder: (context, state) => JoinRequestsScreen(
                      teamId: state.pathParameters['teamId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/bookings',
                name: 'bookings',
                builder: (context, state) => MyBookingsScreen(
                  bookingId: state.uri.queryParameters['booking'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                name: 'profile',
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'edit',
                    name: 'editProfile',
                    builder: (context, state) => const EditProfileScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // ---- Player: push routes ------------------------------------------
      GoRoute(
        path: '/turfs',
        name: 'turfList',
        builder: (context, state) => TurfListScreen(
          query: state.uri.queryParameters['q'],
          sportId: state.uri.queryParameters['sport'],
          teamId: state.uri.queryParameters['team'],
        ),
      ),
      GoRoute(
        path: '/turf/:id',
        name: 'turfDetail',
        builder: (context, state) => TurfDetailScreen(
          turfId: state.pathParameters['id']!,
          sportId: state.uri.queryParameters['sport'],
          teamId: state.uri.queryParameters['team'],
        ),
      ),
      GoRoute(
        path: '/checkout/:slotIds',
        name: 'checkout',
        builder: (context, state) => SportsSyncApi.configuredUrl.isNotEmpty
            ? LiveCheckoutScreen(
                slotIds: state.pathParameters['slotIds']!.split(','),
                existingBookingId: state.uri.queryParameters['booking'],
                teamId: state.uri.queryParameters['team'],
              )
            : CheckoutScreen(
                slotIds: state.pathParameters['slotIds']!.split(','),
              ),
      ),
      GoRoute(
        path: '/payment-success/:bookingId',
        name: 'paymentSuccess',
        builder: (context, state) =>
            PaymentSuccessScreen(bookingId: state.pathParameters['bookingId']!),
      ),
      // ---- Admin shell (bottom nav) --------------------------------------
      StatefulShellRoute.indexedStack(
        builder: (context, shellId, navigationShell) =>
            AdminShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin',
                name: 'adminDashboard',
                builder: (context, state) => const AdminDashboardScreen(),
                routes: [
                  GoRoute(
                    path: 'ads',
                    name: 'manageAds',
                    builder: (context, state) => const ManageAdsScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/turfs',
                name: 'manageTurfs',
                builder: (context, state) => const ManageTurfsScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    name: 'turfForm',
                    builder: (context, state) => const TurfFormScreen(),
                  ),
                  GoRoute(
                    path: ':turfId/edit',
                    name: 'turfEdit',
                    builder: (context, state) =>
                        TurfFormScreen(turfId: state.pathParameters['turfId']!),
                  ),
                  GoRoute(
                    path: ':turfId/slots',
                    name: 'manageSlots',
                    builder: (context, state) => ManageSlotsScreen(
                      turfId: state.pathParameters['turfId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/bookings',
                name: 'adminBookings',
                builder: (context, state) => const AdminBookingsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/profile',
                name: 'adminProfile',
                builder: (context, state) => const ProfileScreen(isAdmin: true),
                routes: [
                  GoRoute(
                    path: 'edit',
                    name: 'editAdminProfile',
                    builder: (context, state) =>
                        const EditProfileScreen(isAdmin: true),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
