import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart' as intl;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/shimmer_box.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/payment.dart';
import '../../data/models/booking.dart';
import '../../data/models/turf.dart';
import '../../data/models/turf_slot.dart';
import '../../data/providers.dart';
import '../../data/views.dart';
import '../auth/auth_controller.dart';

/// Computed platform statistics for the admin dashboard.
class AdminStats {
  const AdminStats({
    required this.turfs,
    required this.activeTurfs,
    required this.bookings,
    required this.revenue,
    required this.slotsToday,
    required this.bookedToday,
    this.weeklyRevenue = const <double>[],
    this.weeklyLabels = const <String>[],
  });

  final int turfs;
  final int activeTurfs;
  final int bookings;

  /// Sum of successful payments (Rs).
  final double revenue;
  final int slotsToday;
  final int bookedToday;

  /// Revenue for the last 7 days, oldest first (for the bar chart).
  final List<double> weeklyRevenue;
  final List<String> weeklyLabels;
}

final adminStatsProvider = FutureProvider<AdminStats>((ref) {
  if (ref.watch(sportsSyncApiProvider) != null) {
    final now = DateTime.now();
    final venuesFuture = ref.watch(turfsProvider.future);
    final bookingsFuture = ref.watch(allBookingsProvider.future);
    final slotsFuture = ref.watch(turfRepositoryProvider).getSlotsForDate(now);
    return (() async {
      final venues = await venuesFuture;
      final bookings = await bookingsFuture;
      final slots = await slotsFuture;
      final confirmed = bookings
          .where((v) => v.booking.bookingStatus == BookingStatus.confirmed)
          .toList();
      final week = <double>[];
      final labels = <String>[];
      for (var daysAgo = 6; daysAgo >= 0; daysAgo--) {
        final day = now.subtract(Duration(days: daysAgo));
        week.add(
          confirmed
              .where(
                (v) =>
                    v.booking.bookingDate.year == day.year &&
                    v.booking.bookingDate.month == day.month &&
                    v.booking.bookingDate.day == day.day,
              )
              .fold<double>(0, (sum, v) => sum + v.booking.bookingAmount),
        );
        labels.add(intl.DateFormat('EE').format(day));
      }
      return AdminStats(
        turfs: venues.length,
        activeTurfs: venues
            .where((v) => v.turf.turfStatus == TurfStatus.active)
            .length,
        bookings: bookings.length,
        revenue: confirmed.fold<double>(
          0,
          (sum, v) => sum + v.booking.bookingAmount,
        ),
        slotsToday: slots.length,
        bookedToday: slots
            .where((s) => s.slotStatus == SlotStatus.booked)
            .length,
        weeklyRevenue: week,
        weeklyLabels: labels,
      );
    })();
  }
  final store = ref.watch(mockStoreProvider);
  return Future<AdminStats>.delayed(const Duration(milliseconds: 400), () {
    final now = DateTime.now();
    final slotsToday = store.slots
        .where(
          (s) =>
              s.slotDate.year == now.year &&
              s.slotDate.month == now.month &&
              s.slotDate.day == now.day,
        )
        .toList();
    final week = <double>[];
    final labels = <String>[];
    for (int i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      double total = 0;
      for (final p in store.payments) {
        if (p.paymentStatus != PaymentStatus.success) continue;
        if (p.paymentDate.year == day.year &&
            p.paymentDate.month == day.month &&
            p.paymentDate.day == day.day) {
          total += p.amount;
        }
      }
      week.add(total);
      labels.add(intl.DateFormat('EE').format(day));
    }
    return AdminStats(
      turfs: store.turfs.length,
      activeTurfs: store.turfs
          .where((t) => t.turfStatus == TurfStatus.active)
          .length,
      bookings: store.bookings.length,
      revenue: store.payments
          .where((p) => p.paymentStatus == PaymentStatus.success)
          .fold<double>(0, (sum, p) => sum + p.amount),
      slotsToday: slotsToday.length,
      bookedToday: slotsToday
          .where((s) => s.slotStatus == SlotStatus.booked)
          .length,
      weeklyRevenue: week,
      weeklyLabels: labels,
    );
  });
});

/// Admin landing: key numbers plus the latest bookings.
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminStatsProvider);
    final bookings = ref.watch(allBookingsProvider);
    final adminName =
        ref.watch(authControllerProvider).user?.fullName ?? 'Admin';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: <Widget>[
          if (ref.watch(sportsSyncApiProvider) == null)
            IconButton(
              onPressed: () => context.goNamed('manageAds'),
              icon: Icon(Iconsax.tag, size: 22),
              tooltip: 'Manage ads',
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminStatsProvider);
          ref.invalidate(allBookingsProvider);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Welcome back,', style: AppTextStyles.caption()),
                    const SizedBox(height: 2),
                    Text(adminName.split(' ').first, style: AppTextStyles.h2()),
                    const SizedBox(height: 18),
                    stats.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.all(4),
                        child: Row(
                          children: <Widget>[
                            Expanded(child: ShimmerBox(height: 96, radius: 18)),
                            SizedBox(width: 12),
                            Expanded(child: ShimmerBox(height: 96, radius: 18)),
                          ],
                        ),
                      ),
                      error: (e, _) => Text(
                        e.toString(),
                        style: const TextStyle(color: AppColors.danger),
                      ),
                      data: (s) => Row(
                        children: <Widget>[
                          Expanded(
                            child: _StatCard(
                              icon: Iconsax.map,
                              label: 'Turfs',
                              value: '${s.turfs}',
                              sub: '${s.activeTurfs} active',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              icon: Iconsax.ticket,
                              label: 'Bookings',
                              value: '${s.bookings}',
                              sub: 'all time',
                            ),
                          ),
                        ],
                      ),
                    ),
                    stats.maybeWhen(
                      data: (s) => Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: _StatCard(
                                icon: Iconsax.wallet,
                                label: ref.watch(sportsSyncApiProvider) == null
                                    ? 'Revenue'
                                    : 'Confirmed booking value',
                                value: Formatters.currency(s.revenue),
                                sub: ref.watch(sportsSyncApiProvider) == null
                                    ? 'successful payments'
                                    : 'all confirmed bookings',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _StatCard(
                                icon: Iconsax.calendar,
                                label: 'Today',
                                value: '${s.bookedToday}/${s.slotsToday}',
                                sub: 'slots booked',
                              ),
                            ),
                          ],
                        ),
                      ),
                      orElse: () => const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Row(
                          children: <Widget>[
                            Expanded(child: ShimmerBox(height: 96, radius: 18)),
                            SizedBox(width: 12),
                            Expanded(child: ShimmerBox(height: 96, radius: 18)),
                          ],
                        ),
                      ),
                    ),
                    stats.maybeWhen(
                      data: (s) => Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: GlassCard(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                ref.watch(sportsSyncApiProvider) == null
                                    ? 'Revenue, last 7 days'
                                    : 'Confirmed bookings created, last 7 days',
                                style: AppTextStyles.h3(),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 120,
                                child: CustomPaint(
                                  size: const Size(double.infinity, 120),
                                  painter: _RevenueBars(
                                    values: s.weeklyRevenue,
                                    labels: s.weeklyLabels,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      orElse: () => const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: ShimmerBox(height: 170, radius: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                child: Row(
                  children: <Widget>[
                    Text('Recent bookings', style: AppTextStyles.h3()),
                    Spacer(),
                  ],
                ),
              ),
            ),
            bookings.when(
              loading: () => const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: <Widget>[
                      ShimmerBox(height: 104, radius: 18),
                      SizedBox(height: 12),
                      ShimmerBox(height: 104, radius: 18),
                    ],
                  ),
                ),
              ),
              error: (e, _) => SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    e.toString(),
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ),
              ),
              data: (list) => SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, i) {
                    final v = list[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _BookingRow(
                        view: v,
                        onTap: () => context.goNamed('adminBookings'),
                      ),
                    );
                  }, childCount: list.length < 5 ? list.length : 5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RevenueBars extends CustomPainter {
  _RevenueBars({required this.values, required this.labels});

  final List<double> values;
  final List<String> labels;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const labelHeight = 16.0;
    const gap = 10.0;
    final chartHeight = size.height - labelHeight;
    final barWidth = (size.width - gap * (values.length - 1)) / values.length;
    final max = values.fold<double>(1, (m, v) => v > m ? v : m);

    final barPaint = Paint()..color = AppColors.primary;
    final dimPaint = Paint()..color = AppColors.surfaceElevated;
    final labelPaint = TextPainter(
      textDirection: TextDirection.ltr,
      textScaleFactor: 1,
    );

    for (int i = 0; i < values.length; i++) {
      final x = i * (barWidth + gap);
      final ratio = (values[i] / max).clamp(0.0, 1.0);
      final h = (chartHeight * ratio).clamp(4.0, chartHeight);

      // Track (full-height dim bar) + lime bar with rounded top.
      final trackRect = Rect.fromLTWH(x, 0, barWidth, chartHeight);
      canvas.drawRRect(
        RRect.fromRectAndRadius(trackRect, const Radius.circular(6)),
        dimPaint,
      );
      final barRect = Rect.fromLTWH(x, chartHeight - h, barWidth, h);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          barRect,
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        ),
        barPaint,
      );

      labelPaint.text = TextSpan(
        text: labels.length > i ? labels[i] : '',
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 10),
      );
      labelPaint.layout(maxWidth: barWidth);
      labelPaint.paint(
        canvas,
        Offset(x + (barWidth - labelPaint.width) / 2, chartHeight + 2),
      );
    }
  }

  @override
  bool shouldRepaint(_RevenueBars oldDelegate) =>
      oldDelegate.values != values || oldDelegate.labels != labels;
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
  });

  final IconData icon;
  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 18, color: AppColors.primary),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.caption(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: AppTextStyles.h2(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(sub, style: AppTextStyles.caption()),
        ],
      ),
    );
  }
}

class _BookingRow extends StatelessWidget {
  const _BookingRow({required this.view, required this.onTap});

  final BookingView view;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = view.booking;
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  view.playerUser?.fullName ?? 'Player',
                  style: AppTextStyles.body(weight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  view.turf?.turfName ?? 'Turf',
                  style: AppTextStyles.caption(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (view.slot != null) ...<Widget>[
                  const SizedBox(height: 3),
                  Text(
                    '${Formatters.date(view.slot!.slotDate)} • '
                    '${view.slot!.rangeLabel}',
                    style: AppTextStyles.caption(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                Formatters.currency(b.bookingAmount),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              StatusChip(status: b.bookingStatus.value),
            ],
          ),
        ],
      ),
    );
  }
}
