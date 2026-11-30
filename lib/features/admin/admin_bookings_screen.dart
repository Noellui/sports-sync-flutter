import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/loadable.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/booking.dart';
import '../../data/providers.dart';
import '../../data/views.dart';

/// Search and filter bookings, or cancel a booking on behalf of a player.
class AdminBookingsScreen extends ConsumerStatefulWidget {
  const AdminBookingsScreen({super.key});

  @override
  ConsumerState<AdminBookingsScreen> createState() =>
      _AdminBookingsScreenState();
}

enum _BookingDateFilter {
  all('All dates'),
  today('Today'),
  week('This week'),
  month('This month');

  const _BookingDateFilter(this.label);

  final String label;

  bool includes(DateTime? date, DateTime today) {
    if (date == null) return this == all;
    final monday = today.day - today.weekday + 1;
    return switch (this) {
      all => true,
      _BookingDateFilter.today => DateUtils.isSameDay(date, today),
      week =>
        !date.isBefore(DateTime(today.year, today.month, monday)) &&
            date.isBefore(DateTime(today.year, today.month, monday + 7)),
      month => date.year == today.year && date.month == today.month,
    };
  }
}

class _AdminBookingsScreenState extends ConsumerState<AdminBookingsScreen> {
  final _search = TextEditingController();
  BookingStatus? _filter;
  _BookingDateFilter _dateFilter = _BookingDateFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Bookings')),
      body: Loadable<List<BookingView>>(
        onRetry: () => ref.invalidate(allBookingsProvider),
        value: ref.watch(allBookingsProvider),
        shimmerHeights: const <double>[110, 110, 110],
        content: (all) {
          final today = DateTime.now();
          final query = _search.text.trim().toLowerCase();
          final filtered = all.where((v) {
            return (_filter == null || v.booking.bookingStatus == _filter) &&
                _dateFilter.includes(v.slot?.slotDate, today) &&
                (query.isEmpty ||
                    (v.turf?.turfName.toLowerCase().contains(query) ?? false) ||
                    (v.sport?.sportName.toLowerCase().contains(query) ??
                        false));
          }).toList();
          return Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Search turf or sport',
                    prefixIcon: Icon(Iconsax.search_normal, size: 20),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: DropdownButton<_BookingDateFilter>(
                        value: _dateFilter,
                        isExpanded: true,
                        items: [
                          for (final dateFilter in _BookingDateFilter.values)
                            DropdownMenuItem(
                              value: dateFilter,
                              child: Text(dateFilter.label),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _dateFilter = value);
                          }
                        },
                      ),
                    ),
                    if (_filter != null ||
                        _dateFilter != _BookingDateFilter.all ||
                        _search.text.isNotEmpty)
                      TextButton(
                        onPressed: () => setState(() {
                          _search.clear();
                          _filter = null;
                          _dateFilter = _BookingDateFilter.all;
                        }),
                        child: const Text('Clear filters'),
                      ),
                  ],
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: <Widget>[
                    _FilterChip(
                      label: 'All',
                      selected: _filter == null,
                      onTap: () => setState(() => _filter = null),
                    ),
                    for (final s in BookingStatus.values)
                      _FilterChip(
                        label: s.value[0].toUpperCase() + s.value.substring(1),
                        selected: _filter == s,
                        onTap: () => setState(() => _filter = s),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(
                        child: EmptyState(
                          icon: Iconsax.ticket,
                          title: 'No bookings here',
                          message: 'Nothing matches this filter yet.',
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        physics: const BouncingScrollPhysics(),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final v = filtered[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _AdminBookingCard(
                              view: v,
                              onDetails: () => _showDetails(v),
                              onCancel:
                                  v.booking.bookingStatus ==
                                      BookingStatus.confirmed
                                  ? () => _confirmCancel(v)
                                  : null,
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDetails(BookingView v) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      builder: (sheetContext) {
        final b = v.booking;
        final pay = v.payment;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (context, scrollController) => SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Booking details', style: AppTextStyles.h3()),
                const SizedBox(height: 14),
                _DetailRow(
                  label: 'Player',
                  value: v.playerUser?.fullName ?? 'Player',
                ),
                _DetailRow(
                  label: 'Contact',
                  value: v.playerUser?.phoneNumber ?? '—',
                ),
                const SizedBox(height: 12),
                _DetailRow(label: 'Turf', value: v.turf?.turfName ?? '—'),
                _DetailRow(label: 'Sport', value: v.sport?.sportName ?? '—'),
                if (v.slot != null) ...<Widget>[
                  const SizedBox(height: 12),
                  _DetailRow(
                    label: 'Slot',
                    value:
                        '${Formatters.date(v.slot!.slotDate)} • ${v.slot!.rangeLabel}',
                  ),
                ],
                const SizedBox(height: 12),
                _DetailRow(
                  label: 'Amount',
                  value: Formatters.currency(b.bookingAmount),
                ),
                _DetailRow(
                  label: 'Booked on',
                  value: Formatters.dateTime(b.bookingDate),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Text('Status', style: AppTextStyles.caption()),
                    const SizedBox(width: 8),
                    StatusChip(status: b.bookingStatus.value),
                    const Spacer(),
                    if (pay != null) ...<Widget>[
                      Text(
                        pay.paymentMethod.value,
                        style: AppTextStyles.caption(),
                      ),
                      const SizedBox(width: 8),
                      StatusChip(status: pay.paymentStatus.value),
                    ],
                  ],
                ),
                if (b.cancellationReason != null &&
                    b.cancellationReason!.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  Text('Cancellation reason', style: AppTextStyles.caption()),
                  const SizedBox(height: 4),
                  Text(b.cancellationReason!, style: AppTextStyles.body()),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmCancel(BookingView v) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: const Text('Cancel this booking?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '${v.playerUser?.fullName ?? 'Player'} • '
              '${v.turf?.turfName ?? 'Turf'}',
              style: AppTextStyles.caption(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                hintText: 'Reason (shown to the player)',
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Cancel booking',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    final cancellationReason = reasonCtrl.text.trim();
    reasonCtrl.dispose();
    if (confirmed != true || !mounted) return;
    try {
      await ref
          .read(bookingRepositoryProvider)
          .cancel(
            v.booking.bookingId,
            cancellationReason.isEmpty
                ? 'Cancelled by admin'
                : cancellationReason,
          );
      ref.invalidate(allBookingsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking cancelled. Check refund status separately.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: AppColors.primary,
        labelStyle: TextStyle(
          fontSize: 13,
          color: selected ? AppColors.onPrimary : AppColors.textPrimary,
        ),
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(width: 90, child: Text(label, style: AppTextStyles.caption())),
        Expanded(
          child: Text(
            value,
            style: AppTextStyles.body(weight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _AdminBookingCard extends StatelessWidget {
  const _AdminBookingCard({
    required this.view,
    required this.onDetails,
    this.onCancel,
  });

  final BookingView view;
  final VoidCallback onDetails;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final b = view.booking;
    return GlassCard(
      onTap: onDetails,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: <Widget>[
          Row(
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
                  ],
                ),
              ),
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
          if (view.slot != null) ...<Widget>[
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                const Icon(
                  Iconsax.clock,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '${Formatters.date(view.slot!.slotDate)} • '
                    '${view.slot!.rangeLabel} • '
                    '${view.sport?.sportName ?? ''}',
                    style: AppTextStyles.caption(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onCancel != null)
                  TextButton(
                    onPressed: onCancel,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Cancel'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
