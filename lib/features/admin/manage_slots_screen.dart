import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/shimmer_box.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/sport.dart';
import '../../data/models/turf_slot.dart';
import '../../data/providers.dart';
import '../../data/views.dart';

/// Slot list for one turf + date, with block/unblock and slot generation.
class ManageSlotsScreen extends ConsumerStatefulWidget {
  const ManageSlotsScreen({super.key, required this.turfId});

  final String turfId;

  @override
  ConsumerState<ManageSlotsScreen> createState() => _ManageSlotsScreenState();
}

class _ManageSlotsScreenState extends ConsumerState<ManageSlotsScreen> {
  late DateTime _date;
  String? _sportId;
  bool _generating = false;

  @override
  void initState() {
    super.initState();
    _date = DateTime.now();
  }

  String get _key =>
      '${widget.turfId}|${_date.year}-${_date.month}-${_date.day}|${_sportId ?? 'all'}';

  @override
  Widget build(BuildContext context) {
    final turf = ref.watch(_turfProvider(widget.turfId));
    final slots = ref.watch(_slotsProvider(_key));
    final sports = ref.watch(sportsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: TurfTitle(view: turf),
        actions: <Widget>[
          IconButton(
            tooltip: 'Pick date',
            icon: const Icon(Iconsax.calendar, size: 22),
            onPressed: () => _pickDate(),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _DatePill(
                    date: _date,
                    onTap: _pickDate,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SportFilter(
                    sports: sports,
                    selected: _sportId,
                    onSelected: (id) => setState(() => _sportId = id),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: slots.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: <Widget>[
                    ShimmerBox(height: 84, radius: 16),
                    SizedBox(height: 10),
                    ShimmerBox(height: 84, radius: 16),
                    SizedBox(height: 10),
                    ShimmerBox(height: 84, radius: 16),
                  ],
                ),
              ),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(e.toString(),
                      style:
                          const TextStyle(color: AppColors.danger)),
                ),
              ),
              data: (list) {
                final sportList =
                    ref.read(sportsProvider).value ?? const <Sport>[];
                if (list.isEmpty) {
                  return Center(
                    child: EmptyState(
                      icon: Iconsax.calendar,
                      title: 'No slots on this day',
                      message: 'Generate slots to let players book this '
                          'turf on the selected date.',
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
                  physics: const BouncingScrollPhysics(),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final s = list[i];
                    String sportName = 'Sport';
                    for (final x in sportList) {
                      if (x.sportId == s.sportId) {
                        sportName = x.sportName;
                        break;
                      }
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _SlotRow(
                        slot: s,
                        sportName: sportName,
                        onToggle: () => _toggleBlock(s),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _generating
            ? null
            : () => _openGenerateSheet(sports, context: context),
        icon: _generating
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Iconsax.add, size: 20),
        label: const Text('Generate slots'),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _toggleBlock(TurfSlot s) async {
    try {
      await ref.read(turfRepositoryProvider).toggleBlockSlot(s.slotId);
      ref.invalidate(_slotsProvider(_key));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _openGenerateSheet(
      AsyncValue<List<Sport>> sports, {required BuildContext context}) async {
    final all = sports.value;
    if (all == null || all.isEmpty) return;
    String? sportId = _sportId ?? all.first.sportId;
    int start = 6;
    int end = 12;
    final priceCtrl = TextEditingController(text: '800');

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, 20 + MediaQuery.of(sheetContext).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Generate slots', style: AppTextStyles.h3()),
              const SizedBox(height: 6),
              Text(Formatters.date(_date),
                  style: AppTextStyles.caption()),
              const SizedBox(height: 16),
              Text('Sport', style: AppTextStyles.caption()),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final s in all)
                    ChoiceChip(
                      label: Text(s.sportName),
                      selected: sportId == s.sportId,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                          color: sportId == s.sportId
                              ? AppColors.onPrimary
                              : AppColors.textPrimary),
                      onSelected: (_) =>
                          setSheetState(() => sportId = s.sportId),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _HourDropdown(
                      label: 'From',
                      value: start,
                      min: 0,
                      max: 24,
                      onChanged: (v) {
                        if (v == null) return;
                        setSheetState(() => start = v.clamp(0, end - 1));
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _HourDropdown(
                      label: 'To',
                      value: end,
                      min: 1,
                      max: 24,
                      onChanged: (v) {
                        if (v == null) return;
                        setSheetState(() => end = v.clamp(start + 1, 24));
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: priceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Rs / hr',
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: PrimaryButtonLocal(
                  label:
                      'Create ${end - start} slot${end - start == 1 ? '' : 's'}',
                  onPressed: () async {
                    final parsed = double.tryParse(priceCtrl.text);
                    if (parsed == null || parsed <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Enter a valid price')));
                      return;
                    }
                    setSheetState(() => _generating = true);
                    try {
                      final created = await ref
                          .read(turfRepositoryProvider)
                          .generateSlots(
                            turfId: widget.turfId,
                            sportId: sportId!,
                            date: _date,
                            startHour: start,
                            endHour: end,
                            price: parsed,
                          );
                      ref.invalidate(_slotsProvider(_key));
                      if (sheetContext.mounted) {
                        Navigator.of(sheetContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(
                                    '$created slot(s) created')));
                      }
                    } catch (e) {
                      if (sheetContext.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(e.toString())));
                      }
                    } finally {
                      if (mounted) setSheetState(() => _generating = false);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Loads one turf by id (for the app-bar title).
final _turfProvider =
    FutureProvider.family<TurfView, String>((ref, id) async {
  return ref.watch(turfRepositoryProvider).getTurf(id);
});

/// Slots for (turfId, date, sport) — keyed so each combination caches.
final _slotsProvider =
    FutureProvider.family<List<TurfSlot>, String>((ref, key) async {
  final parts = key.split('|');
  final turfId = parts[0];
  final d = parts[1].split('-');
  final date =
      DateTime(int.parse(d[0]), int.parse(d[1]), int.parse(d[2]));
  final sportId = parts[2] == 'all' ? null : parts[2];
  return ref
      .watch(turfRepositoryProvider)
      .getSlots(turfId, date, sportId: sportId);
});

class TurfTitle extends StatelessWidget {
  const TurfTitle({super.key, required this.view});

  final AsyncValue<TurfView> view;

  @override
  Widget build(BuildContext context) {
    return view.when(
      loading: () => const SizedBox(
        width: 140,
        height: 16,
        child: ShimmerBox(height: 16, radius: 8),
      ),
      error: (_, __) => const Text('Slots'),
      data: (v) => Text(
        v.turf.turfName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _DatePill extends StatelessWidget {
  const _DatePill({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: GlassCard(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: <Widget>[
            const Icon(Iconsax.calendar,
                size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                Formatters.date(date),
                style:
                    const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SportFilter extends StatelessWidget {
  const _SportFilter({
    required this.sports,
    required this.selected,
    required this.onSelected,
  });

  final AsyncValue<List<Sport>> sports;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final all = sports.value ?? const <Sport>[];
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: selected,
          isDense: true,
          hint: const Text('All sports',
              style: TextStyle(fontSize: 13.5)),
          icon: const Icon(Iconsax.arrow_down,
            size: 16, color: AppColors.textSecondary),
          items: <DropdownMenuItem<String?>>[
            const DropdownMenuItem<String?>(
                value: null, child: Text('All sports')),
            for (final s in all)
              DropdownMenuItem<String?>(
                value: s.sportId,
                child: Text(s.sportName, style: const TextStyle(fontSize: 13.5)),
              ),
          ],
          onChanged: (v) => onSelected(v),
        ),
      ),
    );
  }
}

class _HourDropdown extends StatelessWidget {
  const _HourDropdown({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int?> onChanged;

  String fmt(int h) =>
      h == 24 ? 'Midnight' : (h % 12 == 0 ? '12' : '${h % 12}');

  @override
  Widget build(BuildContext context) {
    final options = <int>[
      for (int h = min; h <= max; h++) h,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppTextStyles.caption()),
        const SizedBox(height: 6),
        DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            value: options.contains(value) ? value : options.first,
            isDense: true,
            items: <DropdownMenuItem<int>>[
              for (final h in options)
                DropdownMenuItem<int>(
                  value: h,
                  child: Text(fmt(h), style: const TextStyle(fontSize: 14)),
                ),
            ],
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.slot,
    required this.sportName,
    required this.onToggle,
  });

  final TurfSlot slot;
  final String sportName;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final canToggle = slot.slotStatus != SlotStatus.booked;
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(slot.rangeLabel, style: AppTextStyles.body(weight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(sportName, style: AppTextStyles.caption()),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                Formatters.currency(slot.price),
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary),
              ),
              const SizedBox(height: 6),
              StatusChip(status: slot.slotStatus.value),
            ],
          ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: canToggle
                ? (slot.slotStatus == SlotStatus.blocked
                    ? 'Unblock'
                    : 'Block')
                : 'Booked slots cannot be blocked',
            onPressed: canToggle ? onToggle : null,
            icon: Icon(
              slot.slotStatus == SlotStatus.blocked
                  ? Iconsax.lock_slash
                  : Iconsax.lock,
              size: 20,
              color: canToggle
                  ? (slot.slotStatus == SlotStatus.blocked
                      ? AppColors.warning
                      : AppColors.textSecondary)
                  : AppColors.border,
            ),
          ),
        ],
      ),
    );
  }
}

/// Thin local PrimaryButton so the bottom sheet doesn't need go_router.
class PrimaryButtonLocal extends StatelessWidget {
  const PrimaryButtonLocal({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: Text(label,
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w700)),
      ),
    );
  }
}