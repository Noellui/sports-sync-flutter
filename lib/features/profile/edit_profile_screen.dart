import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../data/models/player.dart';
import '../../data/providers.dart';
import '../auth/auth_controller.dart';

/// Edit profile: name, phone, city, preferred sport, skill level, bio.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key, this.isAdmin = false});

  final bool isAdmin;

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _city;
  late final TextEditingController _bio;
  late SkillLevel _skill;
  String? _sport;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authControllerProvider);
    final user = auth.user;
    final player = auth.player;
    _name = TextEditingController(text: user?.fullName ?? '');
    _phone = TextEditingController(text: user?.phoneNumber ?? '');
    _city = TextEditingController(text: player?.city ?? '');
    _bio = TextEditingController(text: player?.bio ?? '');
    _skill = player?.skillLevel ?? SkillLevel.intermediate;
    _sport = player?.preferredSport;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(authControllerProvider)
          .updateProfile(
            fullName: _name.text,
            phoneNumber: _phone.text,
            city: widget.isAdmin ? null : _city.text,
            preferredSport: _sport,
            skillLevel: widget.isAdmin ? null : _skill,
            bio: widget.isAdmin ? null : _bio.text,
          );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      context.pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile updated')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final sports = widget.isAdmin ? null : ref.watch(sportsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Edit profile')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          physics: const BouncingScrollPhysics(),
          children: <Widget>[
            AppTextField(
              label: 'Full name',
              icon: Iconsax.user,
              controller: _name,
              validator: (v) =>
                  (v == null || v.trim().length < 2) ? 'Enter your name' : null,
            ),
            const SizedBox(height: 18),
            AppTextField(
              label: 'Phone',
              icon: Iconsax.bag,
              controller: _phone,
              keyboardType: TextInputType.phone,
            ),
            if (sports != null) ...[
              const SizedBox(height: 18),
              AppTextField(
                label: 'City',
                icon: Iconsax.location,
                controller: _city,
              ),
              const SizedBox(height: 22),
              Text('Preferred sport', style: AppTextStyles.h3()),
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
                      final selected = _sport == s.sportName;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _sport = s.sportName);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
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
              Text('Skill level', style: AppTextStyles.h3()),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  for (final level in SkillLevel.values) ...<Widget>[
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _SkillChip(
                          label: level.value,
                          selected: _skill == level,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _skill = level);
                          },
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 22),
              AppTextField(
                label: 'Bio',
                icon: Iconsax.edit,
                controller: _bio,
                maxLines: 3,
              ),
            ],
            const SizedBox(height: 28),
            PrimaryButton(
              label: 'Save changes',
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

class _SkillChip extends StatelessWidget {
  const _SkillChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.14)
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Text(
          label[0].toUpperCase() + label.substring(1),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
