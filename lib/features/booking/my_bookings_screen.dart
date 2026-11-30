import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loadable.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/booking.dart';
import '../../data/models/payment.dart';
import '../../data/providers.dart';
import '../../data/views.dart';
import '../auth/auth_controller.dart';

enum _BookingsTab { upcoming, completed, cancelled }

const _methodLabels = <PaymentMethod, String>{
  PaymentMethod.online: 'Online',
  PaymentMethod.upi: 'UPI',
  PaymentMethod.card: 'Card',
  PaymentMethod.wallet: 'Wallet',
  PaymentMethod.cash: 'Cash',
  PaymentMethod.atTurf: 'Pay at turf',
};

/// My bookings: segmented tabs, booking cards, detail sheet with cancel.
class MyBookingsScreen extends ConsumerWidget {
  const MyBookingsScreen({super.key, this.bookingId});

  final String? bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerId = ref.watch(authControllerProvider).player?.playerId;
    final turfImages = ref.watch(turfsProvider).value;
    String? imageFor(String turfId) => turfImages
        ?.where((v) => v.turf.turfId == turfId)
        .firstOrNull
        ?.primaryImage;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('My bookings')),
      body: playerId == null
          ? const Center(
              child: EmptyState(
                icon: Iconsax.user,
                title: 'Signed out',
                message: 'Log in as a player to see your bookings.',
              ),
            )
          : Loadable<List<BookingView>>(
              shimmerHeights: const <double>[110, 110, 110],
              onRetry: () => ref.invalidate(myBookingsProvider(playerId)),
              value: ref.watch(myBookingsProvider(playerId)),
              content: (all) => _BookingsBody(
                playerId: playerId,
                all: all,
                imageFor: imageFor,
                bookingId: bookingId,
              ),
            ),
    );
  }
}

class _BookingsBody extends ConsumerStatefulWidget {
  const _BookingsBody({
    required this.playerId,
    required this.all,
    required this.imageFor,
    required this.bookingId,
  });

  final String playerId;
  final List<BookingView> all;
  final String? Function(String turfId) imageFor;
  final String? bookingId;

  @override
  ConsumerState<_BookingsBody> createState() => _BookingsBodyState();
}

class _BookingsBodyState extends ConsumerState<_BookingsBody> {
  _BookingsTab _tab = _BookingsTab.upcoming;

  @override
  void initState() {
    super.initState();
    _scheduleBookingDetails();
  }

  @override
  void didUpdateWidget(covariant _BookingsBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.bookingId != oldWidget.bookingId) _scheduleBookingDetails();
  }

  void _scheduleBookingDetails() {
    final bookingId = widget.bookingId;
    if (bookingId == null) return;
    final view = widget.all
        .where((item) => item.booking.bookingId == bookingId)
        .firstOrNull;
    if (view == null) return;
    _tab = switch (view.booking.bookingStatus) {
      BookingStatus.cancelled => _BookingsTab.cancelled,
      BookingStatus.completed => _BookingsTab.completed,
      _ => _BookingsTab.upcoming,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || widget.bookingId != bookingId) return;
      await _showDetail(view);
      if (!mounted) return;
      final router = GoRouter.maybeOf(context);
      final query = router?.routeInformationProvider.value.uri.queryParameters;
      if (router != null && query?['booking'] == bookingId) {
        Router.neglect(context, () => router.goNamed('bookings'));
      }
    });
  }

  List<BookingView> get _filtered {
    switch (_tab) {
      case _BookingsTab.upcoming:
        return widget.all
            .where(
              (v) =>
                  v.isUpcoming ||
                  v.booking.bookingStatus == BookingStatus.pending,
            )
            .toList();
      case _BookingsTab.completed:
        return widget.all
            .where((v) => v.booking.bookingStatus == BookingStatus.completed)
            .toList();
      case _BookingsTab.cancelled:
        return widget.all
            .where((v) => v.booking.bookingStatus == BookingStatus.cancelled)
            .toList();
    }
  }

  Future<void> _cancel(BookingView v, String reason) async {
    try {
      await ref
          .read(bookingRepositoryProvider)
          .cancel(v.booking.bookingId, reason);
      if (!mounted) return;
      ref.invalidate(myBookingsProvider(widget.playerId));
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Booking cancelled. Check your payment status for any refund.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <_BookingsTab, String>{
      _BookingsTab.upcoming: 'Upcoming',
      _BookingsTab.completed: 'Completed',
      _BookingsTab.cancelled: 'Cancelled',
    };
    final items = _filtered;

    return Column(
      children: <Widget>[
        // Segmented pill control.
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: <Widget>[
                for (final entry in tabs.entries)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _tab = entry.key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _tab == entry.key
                              ? AppColors.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          entry.value,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: _tab == entry.key
                                ? AppColors.onPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: EmptyState(
                    icon: Iconsax.calendar_2,
                    title: _emptyTitle,
                    message: _emptyMessage,
                    actionLabel: 'Book a turf',
                    onAction: () => context.goNamed('turfList'),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, i) => _BookingCard(
                    view: items[i],
                    image: widget.imageFor(items[i].turf?.turfId ?? ''),
                    onTap: () => _showDetail(items[i]),
                  ),
                ),
        ),
      ],
    );
  }

  String get _emptyTitle {
    switch (_tab) {
      case _BookingsTab.upcoming:
        return 'No upcoming bookings';
      case _BookingsTab.completed:
        return 'No completed bookings';
      case _BookingsTab.cancelled:
        return 'No cancelled bookings';
    }
  }

  String get _emptyMessage {
    switch (_tab) {
      case _BookingsTab.upcoming:
        return 'Grab a slot and your next match will show up here.';
      case _BookingsTab.completed:
        return 'Games you have played will appear here.';
      case _BookingsTab.cancelled:
        return 'Cancelled bookings will appear here.';
    }
  }

  Future<void> _showDetail(BookingView v) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: _DetailSheet(view: v, onCancel: _cancel),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.view,
    required this.image,
    required this.onTap,
  });

  final BookingView view;
  final String? image;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final booking = view.booking;
    final slot = view.slot;
    final contribution = view.contribution;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 64,
                height: 64,
                child: image == null
                    ? Container(
                        color: AppColors.surfaceElevated,
                        child: const Center(
                          child: Icon(
                            Iconsax.game,
                            size: 26,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    : Image.asset(image!, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    view.turf?.turfName ?? 'Turf',
                    style: AppTextStyles.h3(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    view.sport?.sportName ?? 'Sport',
                    style: AppTextStyles.caption(),
                  ),
                  if (slot != null) ...<Widget>[
                    const SizedBox(height: 3),
                    Text(
                      '${Formatters.date(slot.slotDate)}  •  ${slot.rangeLabel}',
                      style: AppTextStyles.caption(),
                    ),
                  ],
                  if (contribution != null) ...<Widget>[
                    const SizedBox(height: 3),
                    Text(
                      'Your share · ${Formatters.currency(contribution.amount)} · ${contribution.statusLabel}',
                      style: AppTextStyles.caption(),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      StatusChip(status: booking.bookingStatus.value),
                      const Spacer(),
                      Text(
                        Formatters.currency(booking.bookingAmount),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailSheet extends StatefulWidget {
  const _DetailSheet({required this.view, required this.onCancel});

  final BookingView view;
  final Future<void> Function(BookingView, String) onCancel;

  @override
  State<_DetailSheet> createState() => _DetailSheetState();
}

class _DetailSheetState extends State<_DetailSheet> {
  static const _reasons = <String>[
    'Rain forecast',
    'Schedule conflict',
    'Not feeling up to it',
    'Other',
  ];
  String? _reason;
  final TextEditingController _extra = TextEditingController();
  bool _cancelling = false;
  bool _showReasons = false;

  bool get _canCancel =>
      widget.view.canCancel &&
      (widget.view.booking.bookingStatus == BookingStatus.confirmed ||
          widget.view.booking.bookingStatus == BookingStatus.pending) &&
      (widget.view.slotStart?.isAfter(DateTime.now()) ?? true);

  @override
  void dispose() {
    _extra.dispose();
    super.dispose();
  }

  Future<void> _confirmCancel() async {
    if (_reason == null) return;
    final reason = _reason == 'Other'
        ? (_extra.text.trim().isEmpty ? 'Other' : _extra.text.trim())
        : _reason!;
    setState(() => _cancelling = true);
    await widget.onCancel(widget.view, reason);
    if (mounted) setState(() => _cancelling = false);
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.view;
    final payment = v.payment;
    final contribution = v.contribution;
    final booking = v.booking;
    final slot = v.slot;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            const SizedBox(width: 20),
            Expanded(child: Text('Booking details', style: AppTextStyles.h2())),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Iconsax.close_circle,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            children: <Widget>[
              _infoRow('Turf', v.turf?.turfName ?? '—'),
              _infoRow('Sport', v.sport?.sportName ?? '—'),
              if (slot != null)
                _infoRow(
                  'When',
                  '${Formatters.date(slot.slotDate)}, ${slot.rangeLabel}',
                ),
              _infoRow('Amount', Formatters.currency(booking.bookingAmount)),
              const SizedBox(height: 14),
              // Payment info.
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Icon(
                          Iconsax.wallet,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Text('Payment', style: AppTextStyles.h3()),
                        const Spacer(),
                        if (payment != null && contribution == null)
                          StatusChip(status: payment.paymentStatus.value),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (contribution != null)
                      _infoRow(
                        'Your share',
                        '${Formatters.currency(contribution.amount)} · ${contribution.statusLabel}',
                      ),
                    if (booking.teamId != null && v.contributionCount > 0)
                      _infoRow(
                        'Team paid',
                        '${v.paidContributionCount} of ${v.contributionCount} members',
                      ),
                    if (v.hasPendingRefund)
                      _infoRow('Refund', 'Awaiting gateway processing'),
                    if (payment != null) ...<Widget>[
                      _infoRow(
                        'Method',
                        _methodLabels[payment.paymentMethod] ?? '—',
                      ),
                      _infoRow('Transaction', payment.transactionNo),
                      _infoRow('Date', Formatters.date(payment.paymentDate)),
                    ],
                  ],
                ),
              ),
              if (booking.bookingStatus == BookingStatus.cancelled &&
                  booking.cancellationReason != null) ...<Widget>[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Iconsax.info_circle,
                        size: 18,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Cancelled: ${booking.cancellationReason}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (booking.bookingStatus == BookingStatus.pending &&
                  v.canPay &&
                  v.slotIds.isNotEmpty) ...<Widget>[
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    final router = GoRouter.of(context);
                    Navigator.of(context).pop();
                    router.goNamed(
                      'checkout',
                      pathParameters: {'slotIds': v.slotIds.join(',')},
                      queryParameters: {'booking': booking.bookingId},
                    );
                  },
                  child: Text(
                    contribution == null
                        ? 'Retry payment'
                        : 'Pay ${Formatters.currency(contribution.amount)} with Razorpay',
                  ),
                ),
              ],
              if (_canCancel) ...<Widget>[
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: _cancelling
                      ? null
                      : () => setState(() => _showReasons = !_showReasons),
                  icon: _cancelling
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Iconsax.close_circle, size: 18),
                  label: const Text('Cancel booking'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                ),
                if (_showReasons) ...<Widget>[
                  const SizedBox(height: 14),
                  for (final r in _reasons)
                    RadioListTile<String>(
                      title: Text(
                        r,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      value: r,
                      onChanged: (val) => setState(() => _reason = val),
                      activeColor: AppColors.primary,
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  if (_reason == 'Other') ...<Widget>[
                    const SizedBox(height: 8),
                    TextField(
                      controller: _extra,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'Tell us why…',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _reason == null || _cancelling
                          ? null
                          : _confirmCancel,
                      icon: const Icon(Iconsax.tick_circle, size: 18),
                      label: const Text('Confirm cancellation'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 90,
            child: Text(label, style: AppTextStyles.caption()),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
