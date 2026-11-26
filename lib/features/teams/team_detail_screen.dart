import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/status_chip.dart';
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
            isCaptain: me != null && view.team.createdBy == me.playerId,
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

class _TeamDetailBody extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final team = view.team;
    final captain = view.captain;
    final open = team.teamStatus == TeamStatus.open;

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
                    for (var i = 0; i < view.members.length; i++)
                      _MemberRow(
                        name: i < view.memberUsers.length
                            ? view.memberUsers[i].fullName
                            : 'Player',
                        isCaptain: view.members[i].memberRole ==
                            MemberRole.captain,
                        joinedAt: view.members[i].joinedAt,
                        isMe: meUserId != null &&
                            view.members[i].userId == meUserId,
                      ),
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
                            horizontal: 20, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.5)),
                        ),
                        child: const Text(
                          'You are in this team',
                          style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary),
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
                                final id = playerId;
                                if (id == null) return;
                                showJoinRequestSheet(
                                    context, team.teamName, team.teamId, id);
                              }
                            : null,
                      ),
                    ),
        ),
      ],
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.name,
    required this.isCaptain,
    required this.joinedAt,
    required this.isMe,
  });

  final String name;
  final bool isCaptain;
  final DateTime joinedAt;
  final bool isMe;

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
        ],
      ),
    );
  }
}
