import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/primary_button.dart';
import '../../data/models/team_member.dart';
import '../../data/models/turf_slot.dart';
import '../../data/providers.dart';
import '../../data/views.dart';
import '../auth/auth_controller.dart';

/// Opens the slot picker (85% height) for [view].
Future<void> showSlotPickerSheet(
  BuildContext context,
  TurfView view, {
  String? teamId,
  String? sportId,
}) {
  final hostContext = context;
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.of(hostContext).size.height * 0.85,
      child: SlotPickerSheet(
        hostContext: hostContext,
        view: view,
        teamId: teamId,
        sportId: sportId,
      ),
    ),
  );
}

/// 7-day date strip, sport chips, 3-column slot grid with consecutive
/// multi-select and a live total.
class SlotPickerSheet extends ConsumerStatefulWidget {
  const SlotPickerSheet({
    super.key,
    required this.hostContext,
    required this.view,
    this.teamId,
    this.sportId,
  });

  final BuildContext hostContext;
  final TurfView view;
  final String? teamId;
  final String? sportId;

  @override
  ConsumerState<SlotPickerSheet> createState() => _SlotPickerSheetState();
}

class _SlotPickerSheetState extends ConsumerState<SlotPickerSheet> {
  late DateTime _date;
  late String _sportId;
  List<TurfSlot> _selected = <TurfSlot>[];
  int _gen = 0;
  bool _continuing = false;
  int _playerCount = 1;

  String _cacheKey = '';
  List<TurfSlot>? _cache;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _date = DateTime(now.year, now.month, now.day);
    _sportId = widget.sportId ?? widget.view.sports.firstOrNull?.sportId ?? '';
  }

  Future<List<TurfSlot>> _slotsFor(String key) {
    if (key == _cacheKey) return Future.value(_cache ?? <TurfSlot>[]);
    _cacheKey = key;
    return ref
        .read(turfRepositoryProvider)
        .getSlots(widget.view.turf.turfId, _date, sportId: _sportId)
        .then((slots) {
      _cache = slots;
      return slots;
    });
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  double get _total => _selected.fold(0.0, (sum, s) => sum + s.price);

  void _selectDate(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    if (_sameDay(day, _date)) return;
    setState(() {
      _date = day;
      _selected = <TurfSlot>[];
    });
  }

  void _selectSport(String sportId) {
    if (sportId == _sportId) return;
    setState(() {
      _sportId = sportId;
      _selected = <TurfSlot>[];
    });
  }

  void _toggle(TurfSlot slot) {
    HapticFeedback.lightImpact();
    setState(() {
      final i = _selected.indexWhere((x) => x.slotId == slot.slotId);
      if (i >= 0) {
        _selected.removeAt(i);
        return;
      }
      if (_selected.isNotEmpty) {
        final adjacent = _selected.any(
            (x) => _sameDay(x.slotDate, slot.slotDate) &&
                (x.startTime - slot.startTime).abs() == 1);
        if (!adjacent) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text(
                    'You can only add hours right next to your current pick')),
          );
          return;
        }
      }
      _selected.add(slot);
      _selected.sort((a, b) => a.startTime.compareTo(b.startTime));
    });
  }

  Future<void> _continue() async {
    final player = ref.read(authControllerProvider).player;
    if (player == null) {
      _snack('Sign in as a player to book slots');
      return;
    }
    if (_selected.isEmpty) return;
    // Capture the contexts we need before awaiting: `context` becomes
    // unusable across the gap once this State could be unmounted.
    final hostContext = widget.hostContext;
    final router = GoRouter.of(hostContext);
    final sheetNavigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _continuing = true);
    try {
      final ids = _selected.map((slot) => slot.slotId).toList();
      final teamId = widget.teamId;
      var playerCount = _playerCount;
      if (ref.read(sportsSyncApiProvider) == null) {
        final repo = ref.read(bookingRepositoryProvider);
        if (teamId != null) {
          final team = await ref.read(teamRepositoryProvider).getTeam(teamId);
          if (!mounted) return;
          final isCaptain = team.members.any(
            (member) =>
                member.userId == player.userId &&
                member.memberRole == MemberRole.captain,
          );
          if (!isCaptain || team.team.sportId != _sportId) {
            _snack('Choose an available sport for a team you captain.');
            setState(() => _continuing = false);
            return;
          }
          playerCount = team.memberCount;
        }
        for (final slot in _selected) {
          await repo.createBooking(
            slotId: slot.slotId,
            playerId: player.playerId,
            playerCount: playerCount,
            teamId: teamId,
          );
        }
      }
      if (!mounted) return;
      sheetNavigator.pop();
      final path = {'slotIds': ids.join(',')};
      final query = {'players': '$playerCount'};
      if (teamId == null) {
        router.goNamed(
          'checkout',
          pathParameters: path,
          queryParameters: query,
        );
      } else {
        router.pushNamed(
          'checkout',
          pathParameters: path,
          queryParameters: {...query, 'team': teamId},
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _continuing = false);
      messenger
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final sports = widget.teamId == null
        ? widget.view.sports
        : widget.view.sports
              .where((sport) => sport.sportId == _sportId)
              .toList();
    final now = DateTime.now();
    final key =
        '${_date.toIso8601String()}|$_sportId|${widget.view.turf.turfId}|$_gen';

    return Column(
      children: <Widget>[
        const SizedBox(height: 12),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Pick a time slot', style: AppTextStyles.h2()),
                    const SizedBox(height: 2),
                    Text(
                      widget.view.turf.turfName,
                      style: AppTextStyles.caption(),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                  ),
                  child:
                      const Icon(Iconsax.close_circle, size: 20, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
        // Date strip (next 7 days)
        SizedBox(
          height: 88,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: 7,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final d = DateTime(now.year, now.month, now.day + i);
              final selected = _sameDay(d, _date);
              final dayNames = <String>[
                'Sun',
                'Mon',
                'Tue',
                'Wed',
                'Thu',
                'Fri',
                'Sat'
              ];
              final monthNames = <String>[
                'Jan',
                'Feb',
                'Mar',
                'Apr',
                'May',
                'Jun',
                'Jul',
                'Aug',
                'Sep',
                'Oct',
                'Nov',
                'Dec'
              ];
              return GestureDetector(
                onTap: () => _selectDate(d),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 62,
                  height: 80,
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary
                        : AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        dayNames[d.weekday % 7],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? AppColors.onPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${d.day}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? AppColors.onPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        monthNames[d.month - 1],
                        style: TextStyle(
                          fontSize: 10.5,
                          color: selected
                              ? AppColors.onPrimary.withValues(alpha: 0.75)
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        // Sport chips
        SizedBox(
          height: 40,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: sports.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final s = sports[i];
              final selected = s.sportId == _sportId;
              return GestureDetector(
                onTap: () => _selectSport(s.sportId),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary.withValues(alpha: 0.14)
                        : AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: selected ? AppColors.primary : AppColors.border,
                      width: selected ? 1.6 : 1,
                    ),
                  ),
                  child: Text(
                    s.sportName,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        // In live mode, the selected team determines the paying members.
        if (ref.watch(sportsSyncApiProvider) == null && widget.teamId == null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Players sharing this booking',
                    style: AppTextStyles.caption(),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _Stepper(
                      icon: Iconsax.minus,
                      enabled: _playerCount > 1,
                      onTap: _playerCount > 1
                          ? () => setState(() => _playerCount--)
                          : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        '$_playerCount',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _Stepper(
                      icon: Iconsax.add,
                      enabled: _playerCount < 12,
                      onTap: _playerCount < 12
                          ? () => setState(() => _playerCount++)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (ref.watch(sportsSyncApiProvider) == null && _playerCount > 1)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  const Icon(Iconsax.people,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Fee will be split equally among $_playerCount players. '
                      'Slot held for 10 min to collect all shares.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        // Legend
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: const <Widget>[
              _LegendDot(color: AppColors.surfaceElevated, label: 'Free'),
              SizedBox(width: 14),
              _LegendDot(color: AppColors.primary, label: 'Selected'),
              SizedBox(width: 14),
              _LegendDot(color: AppColors.border, label: 'Booked'),
              SizedBox(width: 14),
              _LegendDot(color: AppColors.danger, label: 'Blocked'),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Slot grid
        Expanded(
          child: FutureBuilder<List<TurfSlot>>(
            key: ValueKey(key),
            future: _slotsFor(key),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: EmptyState(
                    icon: Iconsax.warning_2,
                    title: 'Could not load slots',
                    message: snap.error.toString(),
                    actionLabel: 'Try again',
                    onAction: () => setState(() => _gen++),
                  ),
                );
              }
              final slots = snap.data ?? <TurfSlot>[];
              if (slots.isEmpty) {
                return const Center(
                  child: EmptyState(
                    icon: Iconsax.calendar_2,
                    title: 'No slots this day',
                    message: 'Try another day or sport.',
                  ),
                );
              }
              return GridView.builder(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 4),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.72,
                ),
                itemCount: slots.length,
                itemBuilder: (context, i) => _tile(slots[i]),
              );
            },
          ),
        ),
        // Footer with live total
        Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Total', style: AppTextStyles.caption()),
                  const SizedBox(height: 2),
                  Text(
                    Formatters.currency(_total),
                    style: AppTextStyles.h2(color: AppColors.primary),
                  ),
                ],
              ),
              const Spacer(),
              SizedBox(
                width: 185,
                child: PrimaryButton(
                  label: 'Continue to pay',
                  icon: Iconsax.arrow_right,
                  height: 50,
                  loading: _continuing,
                  onPressed:
                      _selected.isEmpty || _continuing ? null : _continue,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tile(TurfSlot slot) {
    final selected =
        _selected.any((x) => x.slotId == slot.slotId);
    final booked = slot.slotStatus == SlotStatus.booked;
    final blocked = slot.slotStatus == SlotStatus.blocked;
    final dimmed = booked || blocked;

    return GestureDetector(
      onTap: dimmed ? null : () => _toggle(slot),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : (dimmed
                  ? AppColors.surface
                  : AppColors.surfaceElevated),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (blocked) ...<Widget>[
                  const Icon(Iconsax.lock,
                      size: 11, color: AppColors.textSecondary),
                  const SizedBox(width: 3),
                ],
                Flexible(
                  child: Text(
                    slot.rangeLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? AppColors.onPrimary
                          : (dimmed
                              ? AppColors.textSecondary
                              : AppColors.textPrimary),
                      decoration: booked
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              booked ? 'Booked' : Formatters.currency(slot.price),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: selected
                    ? AppColors.onPrimary.withValues(alpha: 0.8)
                    : (dimmed
                        ? AppColors.textSecondary
                        : AppColors.secondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.icon,
    required this.enabled,
    this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          shape: BoxShape.circle,
          border: Border.all(color: enabled ? AppColors.border : AppColors.border.withValues(alpha: 0.4)),
        ),
        child: Icon(
          icon,
          size: 14,
          color: enabled ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
