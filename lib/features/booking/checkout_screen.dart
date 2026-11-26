import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/shimmer_box.dart';
import '../../data/models/payment.dart';
import '../../data/providers.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/views.dart';

/// Checkout: booking summary, price breakdown, payment method, pay action.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key, required this.slotIds});

  final List<String> slotIds;

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  PaymentMethod _method = PaymentMethod.upi;
  bool _processing = false;
  final TextEditingController _promo = TextEditingController();
  late Future<List<BookingView>> _bookingsFuture;
  Future<String?>? _imageFuture;
  int _playerCount = 1;

  @override
  void initState() {
    super.initState();
    // Player count is passed from the slot picker as a query parameter.
    final repo = ref.read(bookingRepositoryProvider);
    _bookingsFuture = Future.wait<BookingView>(
        widget.slotIds.map((id) => repo.getCheckoutForSlot(id)));
  }

  @override
  void dispose() {
    _promo.dispose();
    super.dispose();
  }

  Future<String?> _imageFor(BookingView first) {
    if (first.turf == null) return Future.value(null);
    return _imageFuture ??= ref
        .read(turfRepositoryProvider)
        .getTurf(first.turf!.turfId)
        .then((view) => view.primaryImage);
  }

  void _applyPromo() {
    _promo.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Promo codes are disabled in this demo')),
    );
  }

  Future<void> _pay(List<BookingView> bookings) async {
    setState(() => _processing = true);
    try {
      final repo = ref.read(bookingRepositoryProvider);
      for (final v in bookings) {
        await repo.pay(v.booking.bookingId, _method);
      }
      if (!mounted) return;
      context.goNamed('paymentSuccess',
          pathParameters: <String, String>{
            'bookingId': bookings.first.booking.bookingId
          });
    } catch (e) {
      if (!mounted) return;
      setState(() => _processing = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Checkout'),
        leading: IconButton(
          icon: const Icon(Iconsax.arrow_left, size: 22),
          onPressed: _processing ? null : () => context.pop(),
        ),
      ),
      body: Stack(
        children: <Widget>[
          FutureBuilder<List<BookingView>>(
            future: _bookingsFuture,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Column(
                    children: <Widget>[
                      ShimmerBox(height: 120, radius: 20),
                      SizedBox(height: 14),
                      ShimmerBox(height: 150, radius: 20),
                      SizedBox(height: 14),
                      ShimmerBox(height: 200, radius: 20),
                    ],
                  ),
                );
              }
              if (snap.hasError || snap.data == null) {
                return Center(
                  child: EmptyState(
                    icon: Iconsax.warning_2,
                    title: 'This slot is no longer available',
                    message: snap.hasError ? snap.error.toString() : null,
                    actionLabel: 'Back to turfs',
                    onAction: () => context.goNamed('turfList'),
                  ),
                );
              }
              final bookings = snap.data!;
              final first = bookings.first;
              final slotTotal =
                  bookings.fold<double>(0, (sum, v) => sum + (v.slot?.price ?? 0));
              final total = bookings.fold<double>(
                  0, (sum, v) => sum + v.booking.bookingAmount);
              // Player count from the booking (set by the slot picker).
              _playerCount = first.booking.playerCount;

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                physics: const BouncingScrollPhysics(),
                children: <Widget>[
                  SectionHeader(title: 'Your booking'),
                  _summaryCard(first, imageFuture: _imageFor(first),
                      hours: bookings.length),
                  const SizedBox(height: 14),
                  _breakdownCard(slotTotal, total),
                  const SizedBox(height: 22),
                  SectionHeader(title: 'Payment method'),
                  const SizedBox(height: 4),
                  _methodGrid(),
                  const SizedBox(height: 18),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _promo,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            hintText: 'Promo code',
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 13),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 72,
                        child: OutlinedButton(
                          onPressed: _applyPromo,
                          child: const Text('Apply'),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          if (_processing) const Positioned.fill(child: _ProcessingOverlay()),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildBottomBar() {
    return FutureBuilder<List<BookingView>>(
      future: _bookingsFuture,
      builder: (context, snap) {
        final bookings = snap.data;
        if (bookings == null) return const SizedBox.shrink();
        final total = bookings.fold<double>(
            0, (sum, v) => sum + v.booking.bookingAmount);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: PrimaryButton(
            label: 'Pay ${Formatters.currency(total)}',
            icon: Iconsax.wallet_check,
            loading: _processing,
            onPressed: _processing ? null : () => _pay(bookings),
          ),
        );
      },
    );
  }

  Widget _summaryCard(BookingView v,
      {required Future<String?> imageFuture, required int hours}) {
    final slot = v.slot;
    final turf = v.turf;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 72,
            height: 72,
            child: FutureBuilder<String?>(
              future: imageFuture,
              builder: (context, img) {
                final url = img.data;
                return ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: url == null
                      ? Container(
                          color: AppColors.surfaceElevated,
                          child: const Center(
                            child: Icon(Iconsax.game,
                                size: 28, color: AppColors.textSecondary),
                          ),
                        )
                      : Image.asset(url, fit: BoxFit.cover),
                );
              },
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  turf?.turfName ?? 'Turf',
                  style: AppTextStyles.h3(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  v.sport?.sportName ?? 'Sport',
                  style: AppTextStyles.caption(),
                ),
                if (slot != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    '${Formatters.date(slot.slotDate)}  •  ${slot.rangeLabel}',
                    style: AppTextStyles.caption(),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$hours hour${hours > 1 ? 's' : ''}',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.secondary),
                  ),
                ],
              ],
            ),
          ),
          Text(
            Formatters.currency(v.booking.bookingAmount),
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _breakdownCard(double slotTotal, double total) {
    final fee = BookingRepository.convenienceFee;
    final gst = BookingRepository.gstOnFee();
    final perPlayer = _playerCount > 1
        ? (total / _playerCount).roundToDouble()
        : null;
    final deadline = DateTime.now().add(const Duration(minutes: 10));
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: <Widget>[
          _row('Slot price', Formatters.currency(slotTotal)),
          const SizedBox(height: 10),
          _row('Convenience fee', Formatters.currency(fee)),
          const SizedBox(height: 10),
          _row('GST (18% on fee)', Formatters.currency(gst)),
          if (perPlayer != null) ...<Widget>[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Icon(Iconsax.people,
                          size: 16, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Split among $_playerCount players',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      Text('Per player: ',
                          style: AppTextStyles.caption()),
                      Text(
                        Formatters.currency(perPlayer),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Pay by '
                        '${_formatTime(deadline.hour, deadline.minute)}',
                        style: AppTextStyles.caption(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Text('Total', style: AppTextStyles.h3()),
              const Spacer(),
              Text(
                Formatters.currency(total),
                style: AppTextStyles.h2(color: AppColors.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatTime(int hour, int minute) {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final ampm = hour >= 12 ? 'PM' : 'AM';
    return '$h:${minute.toString().padLeft(2, '0')} $ampm';
  }

  Widget _row(String label, String value) {
    return Row(
      children: <Widget>[
        Text(label, style: AppTextStyles.body()),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary),
        ),
      ],
    );
  }

  Widget _methodGrid() {
    final methods = <(PaymentMethod, String, IconData)>[
      (PaymentMethod.upi, 'UPI', Iconsax.wallet_2),
      (PaymentMethod.card, 'Card', Iconsax.card),
      (PaymentMethod.wallet, 'Wallet', Iconsax.wallet),
      (PaymentMethod.atTurf, 'Pay at turf', Iconsax.money_2),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.35,
      children: <Widget>[
        for (final m in methods)
          _MethodTile(
            label: m.$2,
            icon: m.$3,
            selected: _method == m.$1,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _method = m.$1);
            },
          ),
      ],
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              icon,
              size: 20,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                  width: 1.6,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProcessingOverlay extends StatelessWidget {
  const _ProcessingOverlay();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 3),
              ),
              child: const Center(
                child: SizedBox(
                  width: 14,
                  height: 14,
                  child: DecoratedBox(
                    decoration:
                        BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                  ),
                ),
              ),
            )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scale(
                  begin: const Offset(1.0, 1.0),
                  end: const Offset(1.18, 1.18),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeInOut,
                ),
            const SizedBox(height: 28),
            const Text(
              'Securing your slot…',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            const Text(
              'Do not close the app',
              style: TextStyle(
                  fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
