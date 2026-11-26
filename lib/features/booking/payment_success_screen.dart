import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/primary_button.dart';
import '../../data/providers.dart';
import '../../data/views.dart';

/// Auto-disposing provider for the booking shown on the success screen.
final successBookingProvider =
    FutureProvider.family.autoDispose<BookingView, String>((ref, id) {
  return ref.watch(bookingRepositoryProvider).getBooking(id);
});

/// Post-payment confirmation with an animated check and a ticket card.
class PaymentSuccessScreen extends ConsumerWidget {
  const PaymentSuccessScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncView = ref.watch(successBookingProvider(bookingId));
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: asyncView.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: EmptyState(
              icon: Iconsax.warning_2,
              title: 'Could not load booking',
              message: '$e',
              actionLabel: 'Try again',
              onAction: () => ref.invalidate(successBookingProvider(bookingId)),
            ),
          ),
          data: (view) => _SuccessBody(view: view),
        ),
      ),
    );
  }
}

class _SuccessBody extends StatelessWidget {
  const _SuccessBody({required this.view});

  final BookingView view;

  @override
  Widget build(BuildContext context) {
    final slot = view.slot;
    final turf = view.turf;
    final payment = view.payment;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
      children: <Widget>[
        // Animated check.
        Center(
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 2),
                ),
              )
                  .animate()
                  .scale(
                    begin: const Offset(1.0, 1.0),
                    end: const Offset(1.6, 1.6),
                    duration: const Duration(milliseconds: 650),
                    delay: const Duration(milliseconds: 250),
                  )
                  .fade(begin: 0.9, end: 0.0),
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Iconsax.check,
                    size: 46, color: AppColors.onPrimary),
              )
                  .animate()
                  .scale(
                    begin: const Offset(0.4, 0.4),
                    end: const Offset(1.0, 1.0),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.elasticOut,
                  ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Center(
          child: Text('Booking confirmed!', style: AppTextStyles.h1()),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'Your turf is reserved — see you on the pitch.',
            style: AppTextStyles.caption(),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 28),
        // Ticket card.
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Text(
                    'TICKET',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.4,
                      color: AppColors.primary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    view.booking.bookingId.substring(0, 8).toUpperCase(),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const _DashedLine(),
              const SizedBox(height: 14),
              _ticketRow('Turf', turf?.turfName ?? '—'),
              _ticketRow('Sport', view.sport?.sportName ?? '—'),
              _ticketRow(
                  'Date', slot == null ? '—' : Formatters.dateYear(slot.slotDate)),
              _ticketRow('Time', slot?.rangeLabel ?? '—'),
              _ticketRow('Amount', Formatters.currency(view.booking.bookingAmount)),
              _ticketRow(
                'Transaction',
                payment?.transactionNo ?? '—',
                valueColor: AppColors.primary,
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        PrimaryButton(
          label: 'View my bookings',
          icon: Iconsax.calendar_2,
          onPressed: () => context.goNamed('bookings'),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 52,
          child: OutlinedButton(
            onPressed: () => context.goNamed('home'),
            child: const Text('Back to home'),
          ),
        ),
      ],
    );
  }

  Widget _ticketRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: <Widget>[
          Flexible(
            child: Text(label, style: AppTextStyles.caption()),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 2,
      child: CustomPaint(
        size: Size(double.infinity, 2),
        painter: _DashPainter(),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1.6;
    for (double x = 0; x < size.width; x += 14) {
      canvas.drawLine(Offset(x, 1), Offset((x + 7).clamp(0.0, size.width), 1),
          paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}