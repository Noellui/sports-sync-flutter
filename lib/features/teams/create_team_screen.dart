import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../data/providers.dart';
import '../auth/auth_controller.dart';

/// Create-team form: name, sport, squad size, description.
class CreateTeamScreen extends ConsumerStatefulWidget {
  const CreateTeamScreen({super.key});

  @override
  ConsumerState<CreateTeamScreen> createState() => _CreateTeamScreenState();
}

class _CreateTeamScreenState extends ConsumerState<CreateTeamScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  String? _sportId;
  int _players = 8;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final player = ref.read(authControllerProvider).player;
    if (player == null || _sportId == null) {
      _snack('Choose a sport first');
      return;
    }
    setState(() => _saving = true);
    try {
      final team = await ref.read(teamRepositoryProvider).createTeam(
            teamName: _name.text,
            sportId: _sportId!,
            requiredPlayers: _players,
            description: _description.text,
            creatorPlayerId: player.playerId,
          );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      context.goNamed('teamDetail',
          pathParameters: <String, String>{'teamId': team.teamId});
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack(e.toString());
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final sports = ref.watch(sportsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Create team')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          physics: const BouncingScrollPhysics(),
          children: <Widget>[
            AppTextField(
              label: 'Team name',
              hint: 'e.g. Saturday Strikers',
              icon: Iconsax.people,
              controller: _name,
              validator: (v) => (v == null || v.trim().length < 3)
                  ? 'Give your team a name (3+ characters)'
                  : null,
            ),
            const SizedBox(height: 22),
            Text('Sport', style: AppTextStyles.h3()),
            const SizedBox(height: 10),
            SizedBox(
              height: sports.hasValue ? 44 : 24,
              child: sports.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (all) => ListView.separated(
                  padding: const EdgeInsets.only(bottom: 4),
                  scrollDirection: Axis.horizontal,
                  itemCount: all.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final s = all[i];
                    final selected = _sportId == s.sportId;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _sportId = s.sportId);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary.withValues(alpha: 0.14)
                              : AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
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
            ),
            const SizedBox(height: 22),
            Text('Players needed', style: AppTextStyles.h3()),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                _StepButton(
                  icon: Iconsax.minus,
                  onTap: _players > 2
                      ? () => HapticFeedback.selectionClick()
                            .then((_) => setState(() => _players--))
                      : null,
                ),
                const SizedBox(width: 18),
                Text(
                  '$_players',
                  style: AppTextStyles.h1(),
                ),
                const SizedBox(width: 18),
                _StepButton(
                  icon: Iconsax.add,
                  onTap: _players < 16
                      ? () => HapticFeedback.selectionClick()
                            .then((_) => setState(() => _players++))
                      : null,
                ),
                const SizedBox(width: 18),
                Text('players', style: AppTextStyles.caption()),
              ],
            ),
            const SizedBox(height: 22),
            AppTextField(
              label: 'Description',
              hint: 'When do you play? What level?',
              icon: Iconsax.edit,
              controller: _description,
              maxLines: 3,
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              label: 'Create team',
              icon: Iconsax.tick_circle,
              loading: _saving,
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedScale(
        scale: onTap == null ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(
            icon,
            size: 20,
            color: onTap == null
                ? AppColors.textSecondary.withValues(alpha: 0.5)
                : AppColors.primary,
          ),
        ),
      ),
    );
  }
}