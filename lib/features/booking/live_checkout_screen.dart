import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../data/api/adapters.dart';
import '../../data/api/sportssync_api.dart';
import '../../data/models/turf_slot.dart';
import '../../data/providers.dart';
import '../../data/views.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/primary_button.dart';
import 'web_checkout_stub.dart'
    if (dart.library.js_interop) 'web_checkout.dart';

/// Checkout backed by an Oracle hold and a Razorpay Standard Checkout order.
class LiveCheckoutScreen extends ConsumerStatefulWidget {
  const LiveCheckoutScreen({
    super.key,
    required this.slotIds,
    this.existingBookingId,
    this.teamId,
  });
  final List<String> slotIds;
  final String? existingBookingId;
  final String? teamId;

  @override
  ConsumerState<LiveCheckoutScreen> createState() => _LiveCheckoutScreenState();
}

class _LiveCheckoutScreenState extends ConsumerState<LiveCheckoutScreen> {
  final bool _supportsRazorpay =
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
  late final Razorpay _razorpay;
  late final Future<List<TurfSlot>> _slots;
  late final Future<List<TeamView>> _teams;
  String? _bookingId;
  String? _contributionId;
  String? _orderId;
  String? _selectedTeamId;
  bool _busy = false;
  String? _error;

  SportsSyncApi get _api => ref.read(sportsSyncApiProvider)!;

  @override
  void initState() {
    super.initState();
    if (!_supportsRazorpay) return;
    _bookingId = widget.existingBookingId;
    if (_bookingId == null) _selectedTeamId = widget.teamId;
    if (!kIsWeb) {
      _razorpay = Razorpay();
      _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onSuccess);
      _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onFailure);
    }
    _slots = Future.wait(
      widget.slotIds.map(ref.read(turfRepositoryProvider).getSlot),
    );
    final playerId = ref.read(authRepositoryProvider).currentPlayer?.playerId;
    _teams = playerId == null
        ? Future.value([])
        : ref.read(teamRepositoryProvider).getTeamsForPlayer(playerId);
  }

  @override
  void dispose() {
    if (!kIsWeb && _supportsRazorpay) _razorpay.clear();
    super.dispose();
  }

  void _onFailure(PaymentFailureResponse response) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = response.code == Razorpay.PAYMENT_CANCELLED
          ? 'Checkout cancelled. Your slot is held briefly; you can retry.'
          : response.message ?? 'Payment failed. Please try again.';
    });
  }

  Future<void> _onSuccess(PaymentSuccessResponse response) async {
    if (!mounted) return;
    final orderId = response.orderId;
    final paymentId = response.paymentId;
    final signature = response.signature;
    if (orderId == null ||
        orderId != _orderId ||
        paymentId == null ||
        signature == null) {
      setState(() {
        _busy = false;
        _error = 'Payment response was incomplete. Please check your bookings.';
      });
      return;
    }
    try {
      await _api.post('/payments/verify', {
        'razorpay_order_id': orderId,
        'razorpay_payment_id': paymentId,
        'razorpay_signature': signature,
      });
      final row = object((await _api.get('/bookings/$_bookingId'))['booking']);
      if (row['booking_status'] == 'pending' &&
          objects(row['contributions']).any(
            (c) =>
                c['user_id'] ==
                    ref.read(authRepositoryProvider).currentUser?.userId &&
                c['contribution_status'] == 'paid',
          )) {
        if (!mounted) return;
        ref.invalidate(myBookingsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Your share is paid. Waiting for your teammates to pay.',
            ),
          ),
        );
        context.goNamed('bookings');
        return;
      }
      if (row['booking_status'] != 'confirmed') {
        throw const ApiException(
          409,
          'Payment was received, but booking confirmation is pending. Check My bookings.',
        );
      }
      if (!mounted) return;
      ref.invalidate(myBookingsProvider);
      context.goNamed(
        'paymentSuccess',
        pathParameters: {'bookingId': _bookingId!},
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$error';
      });
    }
  }

  Iterable<TeamView> _eligibleTeams(
    List<TeamView> teams,
    List<TurfSlot> slots,
  ) {
    if (slots.isEmpty) return const [];
    final userId = ref.read(authRepositoryProvider).currentUser?.userId;
    return teams.where(
      (team) =>
          team.team.sportId == slots.first.sportId &&
          team.team.createdBy == userId &&
          (team.memberCount > 1 || team.team.teamId == widget.teamId),
    );
  }

  Future<void> _pay(List<TurfSlot> slots) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_bookingId == null &&
          slots.any((slot) => slot.slotStatus != SlotStatus.available)) {
        throw const ApiException(
          409,
          'A selected slot is unavailable. Choose slots again.',
        );
      }
      if (_bookingId == null) {
        final teamId = _selectedTeamId;
        if (teamId != null) {
          final teams = await _teams;
          if (!mounted) return;
          if (!_eligibleTeams(
            teams,
            slots,
          ).any((view) => view.team.teamId == teamId)) {
            throw const ApiException(
              409,
              'This team is unavailable for the selected slots. Choose a team and sport again.',
            );
          }
        }
        final row = object(
          (await _api.post('/bookings', {
            'slot_ids': widget.slotIds,
            'team_id': ?teamId,
          }))['booking'],
        );
        if (!mounted) return;
        ref.invalidate(myBookingsProvider);
        _bookingId = row['booking_id'] as String;
        final own = objects(row['contributions']).where(
          (c) =>
              c['user_id'] ==
              ref.read(authRepositoryProvider).currentUser?.userId,
        );
        if (own.length != 1) {
          throw const ApiException(
            500,
            'Your payment share was not found. Check My bookings.',
          );
        }
        _contributionId = own.single['contribution_id'] as String;
      } else if (_contributionId == null) {
        final row = object(
          (await _api.get('/bookings/$_bookingId'))['booking'],
        );
        if (row['booking_status'] != 'pending') {
          throw const ApiException(
            409,
            'This booking is no longer payable. Check My bookings.',
          );
        }
        final own = objects(row['contributions']).where(
          (c) =>
              c['user_id'] ==
              ref.read(authRepositoryProvider).currentUser?.userId,
        );
        if (own.length != 1) {
          throw const ApiException(500, 'Your payment share was not found.');
        }
        _contributionId = own.single['contribution_id'] as String;
      }
      final order = await _api.post(
        '/payments/contributions/$_contributionId/order',
        {},
      );
      _orderId = order['order_id'] as String;
      if (!mounted) return;
      final options = <String, dynamic>{
        'key': order['key_id'],
        'order_id': _orderId,
        'amount': order['amount_paise'],
        'currency': order['currency'],
        'name': 'SportsSync',
        'description': 'Turf booking',
        'prefill': {
          'email': ref.read(authRepositoryProvider).currentUser?.email ?? '',
        },
      };
      if (kIsWeb) {
        final response = await openWebCheckout(options);
        await _onSuccess(PaymentSuccessResponse.fromMap(response));
      } else {
        _razorpay.open(options);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(title: const Text('Checkout')),
    body: FutureBuilder<List<TurfSlot>>(
      future: _supportsRazorpay ? _slots : null,
      builder: (context, snapshot) {
        if (!_supportsRazorpay) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'To pay, open the SportsSync web app or use SportsSync on Android or iOS.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return Center(
            child: snapshot.hasError
                ? Text('Could not load slots: ${snapshot.error}')
                : const CircularProgressIndicator(),
          );
        }
        final slots = snapshot.data!;
        final amount = slots.fold<double>(0, (sum, slot) => sum + slot.price);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Review your booking', style: AppTextStyles.h2()),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                '${slots.length} selected ${slots.length == 1 ? 'slot' : 'slots'}',
                                style: AppTextStyles.h3(),
                              ),
                              const SizedBox(height: 12),
                              for (final slot in slots)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    '${slot.slotDate.day}/${slot.slotDate.month}/${slot.slotDate.year}  ${slot.rangeLabel}  ₹${slot.price.toStringAsFixed(2)}',
                                    style: AppTextStyles.body(),
                                  ),
                                ),
                              const SizedBox(height: 8),
                              Text(
                                'Total ₹${amount.toStringAsFixed(2)}',
                                style: AppTextStyles.h2(),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (widget.existingBookingId == null)
                          FutureBuilder<List<TeamView>>(
                            future: _teams,
                            builder: (context, teamSnapshot) {
                              if (!teamSnapshot.hasData) {
                                return teamSnapshot.hasError
                                    ? Text(
                                        widget.teamId == null
                                            ? 'Teams could not load. You can book for yourself.'
                                            : 'This team could not load. Go back to choose slots again.',
                                      )
                                    : const LinearProgressIndicator();
                              }
                              final eligible = _eligibleTeams(
                                teamSnapshot.data!,
                                slots,
                              );
                              if (_selectedTeamId != null &&
                                  !eligible.any(
                                    (team) =>
                                        team.team.teamId == _selectedTeamId,
                                  )) {
                                return const Text(
                                  'This team is unavailable for the selected slots.',
                                );
                              }
                              return DropdownButtonFormField<String>(
                                initialValue: _selectedTeamId,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Who is paying?',
                                ),
                                items: [
                                  const DropdownMenuItem<String>(
                                    value: null,
                                    child: Text('I will pay the full amount'),
                                  ),
                                  for (final team in eligible)
                                    DropdownMenuItem<String>(
                                      value: team.team.teamId,
                                      child: Text(
                                        '${team.team.teamName} — ${team.memberCount} shares',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: _busy
                                    ? null
                                    : (value) => setState(
                                        () => _selectedTeamId = value,
                                      ),
                              );
                            },
                          ),
                        if (_selectedTeamId != null)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text(
                              'Each active teammate pays their own share within 10 minutes.',
                            ),
                          ),
                        const Padding(
                          padding: EdgeInsets.only(top: 14),
                          child: Text(
                            'Your booking is held for 10 minutes after you continue to payment.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Text(
                              _error!,
                              style: TextStyle(color: AppColors.danger),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  onPressed: _busy ? null : () => _pay(slots),
                  loading: _busy,
                  label: _selectedTeamId == null
                      ? 'Pay ₹${amount.toStringAsFixed(2)}'
                      : 'Pay my share',
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
