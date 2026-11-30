import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../core/widgets/loadable.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/team.dart';
import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../../data/views.dart';
import '../auth/auth_controller.dart';

/// Opens the "request to join" sheet with a message box.
Future<void> showJoinRequestSheet(
  BuildContext context,
  String teamName,
  String teamId,
  String playerId,
) {
  final controller = TextEditingController();
  final ref = ProviderScope.containerOf(context);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      var sending = false;
      return StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.surfaceElevated,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text('Join $teamName', style: AppTextStyles.h2()),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Say a word about your game — the captain sees this.',
                  style: AppTextStyles.caption(),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: controller,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'e.g. I play striker, free most evenings…',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: sending
                    ? null
                    : () => Navigator.of(dialogContext).pop(),
                child: const Text('Back'),
              ),
              SizedBox(
                width: 170,
                height: 44,
                child: ElevatedButton(
                  onPressed: sending
                      ? null
                      : () async {
                          setDialogState(() => sending = true);
                          try {
                            await ref
                                .read(teamRepositoryProvider)
                                .sendJoinRequest(
                                  teamId: teamId,
                                  playerId: playerId,
                                  message: controller.text,
                                );
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop();
                            }
                            HapticFeedback.mediumImpact();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Request sent to the captain'),
                                ),
                              );
                            }
                          } catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() => sending = false);
                              ScaffoldMessenger.of(dialogContext).showSnackBar(
                                SnackBar(content: Text(e.toString())),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : const Text('Send request'),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

/// Teams discovery: search, sport chips, team cards, create-team FAB.
final teamSearchProvider = FutureProvider.autoDispose
    .family<List<TeamView>, ({String? sportId, String query})>((ref, filters) {
      return ref
          .watch(teamRepositoryProvider)
          .getTeams(
            sportId: filters.sportId,
            query: filters.query.isEmpty ? null : filters.query,
          );
    });

class TeamsScreen extends ConsumerStatefulWidget {
  const TeamsScreen({super.key});

  @override
  ConsumerState<TeamsScreen> createState() => _TeamsScreenState();
}

class _TeamsScreenState extends ConsumerState<TeamsScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  String? _sportId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(authControllerProvider).player;
    final playerId = me?.playerId;
    final meUserId = me?.userId;
    final sports = ref.watch(sportsProvider);
    final results = teamSearchProvider((sportId: _sportId, query: _query));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Teams')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.goNamed('createTeam'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        icon: const Icon(Iconsax.add, size: 20),
        label: const Text('Create team'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search teams…',
                prefixIcon: const Icon(Iconsax.search_normal, size: 20),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          // Sport filter chips.
          SizedBox(
            height: 42,
            child: sports.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (all) => ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: all.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return _chip(
                      'All sports',
                      _sportId == null,
                      () => setState(() => _sportId = null),
                    );
                  }
                  final s = all[i - 1];
                  return _chip(
                    s.sportName,
                    _sportId == s.sportId,
                    () => setState(() => _sportId = s.sportId),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Loadable<List<TeamView>>(
              shimmerHeights: const <double>[150, 150, 150],
              onRetry: () => ref.invalidate(results),
              value: ref.watch(results),
              content: (all) {
                if (all.isEmpty) {
                  return Center(
                    child: EmptyState(
                      icon: Iconsax.people,
                      title: 'No teams found',
                      message: 'Try another sport, or start a team yourself.',
                      actionLabel: 'Create team',
                      onAction: () => context.goNamed('createTeam'),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                  itemCount: all.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, i) => _TeamCard(
                    view: all[i],
                    playerId: playerId,
                    meUserId: meUserId,
                    onJoin: () {
                      if (playerId == null) return;
                      showJoinRequestSheet(
                        context,
                        all[i].team.teamName,
                        all[i].team.teamId,
                        playerId,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _TeamCard extends StatelessWidget {
  const _TeamCard({
    required this.view,
    required this.playerId,
    required this.meUserId,
    required this.onJoin,
  });

  final TeamView view;
  final String? playerId;
  final String? meUserId;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final isMember = meUserId == null
        ? false
        : view.members.any((m) => m.userId == meUserId);
    final team = view.team;
    final canJoin = team.teamStatus == TeamStatus.open && !isMember;

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: Image.asset(
                    view.sport.imageAsset.isEmpty
                        ? 'assets/images/sport_football.jpg'
                        : view.sport.imageAsset,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      team.teamName,
                      style: AppTextStyles.h3(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(view.sport.sportName, style: AppTextStyles.caption()),
                  ],
                ),
              ),
              StatusChip(status: team.teamStatus.value),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              _AvatarStack(members: view.memberUsers),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${view.memberCount} / ${team.requiredPlayers} players',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: view.fillRatio,
                        minHeight: 6,
                        backgroundColor: AppColors.surfaceElevated,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _joinButton(
                canJoin: canJoin,
                isMember: isMember,
                team: team,
                onJoin: onJoin,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _joinButton({
    required bool canJoin,
    required bool isMember,
    required Team team,
    required VoidCallback onJoin,
  }) {
    if (isMember) {
      return const _MiniButton(label: 'In team', enabled: false);
    }
    if (team.teamStatus == TeamStatus.full) {
      return const _MiniButton(label: 'Full', enabled: false);
    }
    if (team.teamStatus == TeamStatus.closed) {
      return const _MiniButton(label: 'Closed', enabled: false);
    }
    return _MiniButton(label: 'Join', enabled: canJoin, onTap: onJoin);
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({required this.label, required this.enabled, this.onTap});

  final String label;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: enabled ? AppColors.primary : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: enabled ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: enabled ? AppColors.onPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.members});

  final List<User> members;

  @override
  Widget build(BuildContext context) {
    final shown = members.take(4).toList();
    final extra = members.length - shown.length;
    return Row(
      children: <Widget>[
        for (var i = 0; i < shown.length; i++)
          Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 2),
              ),
              child: InitialsAvatar(
                name: shown[i].fullName,
                size: 28,
                fontSize: 10,
              ),
            ),
          ),
        if (extra > 0)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border, width: 2),
              ),
              alignment: Alignment.center,
              child: Text(
                '+$extra',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
