import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../data/models/team_join_request.dart';
import '../../data/providers.dart';
import 'team_detail_screen.dart';

/// Captain view: pending join requests with accept / reject.
class JoinRequestsScreen extends ConsumerStatefulWidget {
  const JoinRequestsScreen({super.key, required this.teamId});

  final String teamId;

  @override
  ConsumerState<JoinRequestsScreen> createState() => _JoinRequestsScreenState();
}

class _JoinRequestsScreenState extends ConsumerState<JoinRequestsScreen> {
  String? _busyRequestId;

  Future<void> _respond(TeamJoinRequest request, bool accept) async {
    setState(() => _busyRequestId = request.requestId);
    try {
      await ref
          .read(teamRepositoryProvider)
          .respondToRequest(request.requestId, accept);
      if (!mounted) return;
      ref.invalidate(teamProvider(widget.teamId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept ? 'Accepted — added to the squad' : 'Request declined',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyRequestId = null);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncView = ref.watch(teamProvider(widget.teamId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Join requests')),
      body: asyncView.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: EmptyState(
            icon: Iconsax.warning_2,
            title: 'Could not load requests',
            message: '$e',
            actionLabel: 'Try again',
            onAction: () => ref.invalidate(teamProvider(widget.teamId)),
          ),
        ),
        data: (view) {
          final requests = view.pendingRequests;
          if (requests.isEmpty) {
            return const Center(
              child: EmptyState(
                icon: Iconsax.people,
                title: 'No pending requests',
                message: 'When players ask to join, they will appear here.',
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            itemCount: requests.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, i) {
              final r = requests[i];
              final requester = view.requesterUsers[r.playerId];
              final player = ref.read(sportsSyncApiProvider) == null
                  ? ref.read(mockStoreProvider).playerById(r.playerId)
                  : null;
              final busy = _busyRequestId == r.requestId;
              return GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        InitialsAvatar(
                          name: requester?.fullName ?? 'Player',
                          size: 44,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                requester?.fullName ?? 'Player',
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${player?.skillLevel.value ?? 'player'} • asked ${Formatters.date(r.requestedAt)}',
                                style: AppTextStyles.caption(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (r.message.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          r.message,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: OutlinedButton.icon(
                              onPressed: busy ? null : () => _respond(r, false),
                              icon: const Icon(Iconsax.close_circle, size: 16),
                              label: const Text('Reject'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.danger,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 44,
                            child: ElevatedButton.icon(
                              onPressed: busy ? null : () => _respond(r, true),
                              icon: const Icon(Iconsax.tick_circle, size: 16),
                              label: const Text('Accept'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
