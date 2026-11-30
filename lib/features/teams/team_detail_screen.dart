import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/booking.dart';
import '../../data/models/team.dart';
import '../../data/models/team_member.dart';
import '../../data/providers.dart';
import '../../data/views.dart';
import '../auth/auth_controller.dart';
import 'teams_screen.dart';

/// Auto-disposing provider for a single team (joined view).
final teamProvider =
    FutureProvider.family.autoDispose<TeamView, String>((ref, id) {
  return ref.watch(teamRepositoryProvider).getTeam(id);
});

/// Team detail: sport header, squad, members, join / captain actions.
class TeamDetailScreen extends ConsumerWidget {
  const TeamDetailScreen({super.key, required this.teamId});

  final String teamId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncView = ref.watch(teamProvider(teamId));
    final me = ref.watch(authControllerProvider).player;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: asyncView.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: EmptyState(
              icon: Iconsax.warning_2,
              title: 'Could not load team',
              message: '$e',
              actionLabel: 'Try again',
              onAction: () => ref.invalidate(teamProvider(teamId)),
            ),
          ),
          data: (view) => _TeamDetailBody(
            view: view,
            isCaptain:
                me != null &&
                view.members.any(
                  (member) =>
                      member.userId == me.userId &&
                      member.memberRole == MemberRole.captain,
                ),
            isMember: me != null &&
                view.members.any((m) => m.userId == me.userId),
            playerId: me?.playerId,
            meUserId: me?.userId,
          ),
        ),
      ),
    );
  }
}

class _TeamDetailBody extends ConsumerStatefulWidget {
  const _TeamDetailBody({
    required this.view,
    required this.isCaptain,
    required this.isMember,
    required this.playerId,
    required this.meUserId,
  });

  final TeamView view;
  final bool isCaptain;
  final bool isMember;
  final String? playerId;
  final String? meUserId;

  @override
  ConsumerState<_TeamDetailBody> createState() => _TeamDetailBodyState();
}

class _TeamDetailBodyState extends ConsumerState<_TeamDetailBody> {
  bool _removingMember = false;

  void _refreshTeam() {
    ref.invalidate(teamProvider(widget.view.team.teamId));
    ref.invalidate(teamSearchProvider);
    ref.invalidate(teamsForPlayerProvider);
  }

  Future<void> _editTeam() async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          _EditTeamDialog(view: widget.view, actorUserId: widget.meUserId!),
    );
    if (!mounted || saved != true) return;
    _refreshTeam();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Team updated')));
  }

  Future<void> _removeMember(String name, TeamMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove $name?'),
        content: const Text('They will no longer be a member of this team.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _removingMember = true);
    try {
      await ref
          .read(teamRepositoryProvider)
          .removeMember(
            teamId: widget.view.team.teamId,
            actorUserId: widget.meUserId!,
            memberUserId: member.userId,
          );
      if (!mounted) return;
      _refreshTeam();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$name removed from team')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _removingMember = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final isCaptain = widget.isCaptain;
    final isMember = widget.isMember;
    final playerId = widget.playerId;
    final team = view.team;
    final captain = view.captain;
    final open = team.teamStatus == TeamStatus.open;
    final bookings = isMember && playerId != null
        ? ref.watch(myBookingsProvider(playerId))
        : null;
    final activeBookings =
        bookings?.value
            ?.where(
              (booking) =>
                  booking.booking.teamId == team.teamId &&
                  (booking.booking.bookingStatus == BookingStatus.pending ||
                      booking.isUpcoming),
            )
            .toList() ??
        const <BookingView>[];

    return Column(
      children: <Widget>[
        // Sport header.
        SizedBox(
          height: 190,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Image.asset(
                view.sport.imageAsset.isEmpty
                    ? 'assets/images/sport_football.jpg'
                    : view.sport.imageAsset,
                fit: BoxFit.cover,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: <Color>[Color(0xFF0B1210), Color(0x000B1210)],
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 16,
                right: 16,
                child: Row(
                  children: <Widget>[
                    Material(
                      color: Colors.black.withValues(alpha: 0.45),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => context.pop(),
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(Iconsax.arrow_left,
                              size: 20, color: Colors.white),
                        ),
                      ),
                    ),
                    const Spacer(),
                    StatusChip(status: team.teamStatus.value),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Overlapping content (Transform-based: a negative Container margin
        // trips the `margin.isNonNegative` assertion).
        Expanded(
          child: Transform.translate(
            offset: const Offset(0, -20),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(28)),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(team.teamName, style: AppTextStyles.h1()),
                    const SizedBox(height: 6),
                    Text(
                      'by ${captain?.fullName ?? 'Unknown'} • created '
                      '${Formatters.dateYear(team.createdDate)}',
                      style: AppTextStyles.caption(),
                    ),
                    const SizedBox(height: 16),
                    Text(team.description.isEmpty ? 'No description.' : team.description,
                        style: AppTextStyles.body()),
                    if (isCaptain) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: _editTeam,
                            child: const Text('Edit team details'),
                          ),
                          OutlinedButton(
                            onPressed: () => context.pushNamed(
                              'turfList',
                              queryParameters: {
                                'sport': team.sportId,
                                'team': team.teamId,
                              },
                            ),
                            child: const Text('Book a turf for this team'),
                          ),
                        ],
                      ),
                    ],
                    if (activeBookings.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      Text('Team bookings', style: AppTextStyles.h3()),
                      for (final booking in activeBookings)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: _TeamBookingCard(view: booking),
                        ),
                    ],
                    const SizedBox(height: 22),
                    // Squad fill.
                    Row(
                      children: <Widget>[
                        Text('Squad', style: AppTextStyles.h3()),
                        const Spacer(),
                        Text(
                          '${view.memberCount} / ${team.requiredPlayers}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: view.fillRatio,
                        minHeight: 8,
                        backgroundColor: AppColors.surfaceElevated,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text('MEMBERS'.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: AppColors.textSecondary,
                        )),
                    const SizedBox(height: 8),
                    for (final member in view.members) _memberRow(member),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Bottom action bar.
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: isCaptain
              ? SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => context.goNamed(
                      'joinRequests',
                      pathParameters: <String, String>{
                        'teamId': team.teamId
                      },
                    ),
                    icon: const Icon(Iconsax.people, size: 18),
                    label: Text(
                        'Join requests${view.pendingRequests.isNotEmpty ? ' (${view.pendingRequests.length})' : ''}'),
                  ),
                )
              : isMember
              ? Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Text(
                      'You are in this team',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                )
              : SizedBox(
                  width: double.infinity,
                  child: PrimaryButton(
                    label: open
                        ? 'Request to join'
                        : (team.teamStatus == TeamStatus.full
                              ? 'Team is full'
                              : 'Team is closed'),
                    icon: Iconsax.user_add,
                    onPressed: open
                        ? () {
                            final id = widget.playerId;
                            if (id == null) return;
                            showJoinRequestSheet(
                              context,
                              team.teamName,
                              team.teamId,
                              id,
                            );
                          }
                        : null,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _memberRow(TeamMember member) {
    final name =
        widget.view.memberUsers
            .where((user) => user.userId == member.userId)
            .firstOrNull
            ?.fullName ??
        'Player';
    final isCaptain = member.memberRole == MemberRole.captain;
    return _MemberRow(
      name: name,
      isCaptain: isCaptain,
      joinedAt: member.joinedAt,
      isMe: member.userId == widget.meUserId,
      onRemove: widget.isCaptain && !isCaptain && !_removingMember
          ? () => _removeMember(name, member)
          : null,
    );
  }
}

class _TeamBookingCard extends StatelessWidget {
  const _TeamBookingCard({required this.view});

  final BookingView view;

  @override
  Widget build(BuildContext context) {
    final booking = view.booking;
    final share = view.contribution?.amount ?? booking.perPlayerShare;
    final payable =
        booking.bookingStatus == BookingStatus.pending && view.canPay;
    final paid = view.contribution?.status == 'paid' || view.payment != null;
    final date = view.slot?.slotDate;
    return GlassCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(Iconsax.calendar_2, color: AppColors.primary),
        title: Text(view.turf?.turfName ?? 'Team booking'),
        subtitle: Text(
          [
            if (date != null) Formatters.date(date),
            'Your share ${Formatters.currency(share)}',
            if (payable)
              'Tap to pay'
            else if (paid)
              'Paid'
            else
              booking.bookingStatus.value,
          ].join(' • '),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.goNamed(
          'bookings',
          queryParameters: {'booking': booking.bookingId},
        ),
      ),
    );
  }
}

class _EditTeamDialog extends ConsumerStatefulWidget {
  const _EditTeamDialog({required this.view, required this.actorUserId});

  final TeamView view;
  final String actorUserId;

  @override
  ConsumerState<_EditTeamDialog> createState() => _EditTeamDialogState();
}

class _EditTeamDialogState extends ConsumerState<_EditTeamDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.view.team.teamName);
  late final _description = TextEditingController(
    text: widget.view.team.description,
  );
  late final _size = TextEditingController(
    text: '${widget.view.team.requiredPlayers}',
  );
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _size.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(teamRepositoryProvider)
          .updateTeam(
            teamId: widget.view.team.teamId,
            actorUserId: widget.actorUserId,
            name: _name.text,
            description: _description.text,
            requiredPlayers: int.parse(_size.text.trim()),
          );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final minPlayers = widget.view.memberCount < 2
        ? 2
        : widget.view.memberCount;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Edit team details'),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Team name',
                controller: _name,
                validator: (value) {
                  final name = value?.trim() ?? '';
                  if (name.isEmpty || name.length > 120) {
                    return 'Enter a name of 1–120 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Description',
                controller: _description,
                maxLines: 3,
                validator: (value) => (value?.trim().length ?? 0) > 1000
                    ? 'Use up to 1,000 characters'
                    : null,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Required players',
                controller: _size,
                keyboardType: TextInputType.number,
                validator: (value) {
                  final size = int.tryParse(value?.trim() ?? '');
                  if (size == null || size < minPlayers || size > 99) {
                    return 'Enter $minPlayers–99 players';
                  }
                  return null;
                },
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save changes'),
          ),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.name,
    required this.isCaptain,
    required this.joinedAt,
    required this.isMe,
    this.onRemove,
  });

  final String name;
  final bool isCaptain;
  final DateTime joinedAt;
  final bool isMe;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: <Widget>[
          InitialsAvatar(name: name, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  isMe ? '$name (you)' : name,
                  style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  'Joined ${Formatters.date(joinedAt)}',
                  style: AppTextStyles.caption(),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isCaptain
                  ? AppColors.primary.withValues(alpha: 0.14)
                  : AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isCaptain
                    ? AppColors.primary.withValues(alpha: 0.6)
                    : AppColors.border,
              ),
            ),
            child: Text(
              isCaptain ? 'captain' : 'member',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isCaptain ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ),
          if (onRemove != null)
            IconButton(
              tooltip: 'Remove $name',
              onPressed: onRemove,
              icon: const Icon(
                Icons.person_remove_outlined,
                color: AppColors.danger,
              ),
            ),
        ],
      ),
    );
  }
}
