import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../data/models/sport.dart';
import '../../data/models/user.dart';
import '../../data/providers.dart';
import '../auth/auth_controller.dart';

/// Account creation: role picker + player details, then handoff to login.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  UserRole _role = UserRole.player;
  Sport? _sport;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _loading = true;
    });
    final err = await ref.read(authControllerProvider).register(
          fullName: _name.text,
          email: _email.text,
          phone: _phone.text,
          password: _password.text,
          role: _role,
          preferredSport: _sport?.sportName,
          city: _city.text,
        );
    if (!mounted) return;
    setState(() => _loading = false);
    if (err != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Account created — sign in to continue')),
    );
    context.goNamed('login', queryParameters: <String, String>{
      'email': _email.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final sports = ref.watch(sportsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create account'),
        leading: IconButton(
          icon: const Icon(Iconsax.arrow_circle_left, size: 28),
          onPressed: () => context.goNamed('login'),
        ),
      ),
      body: sports.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Could not load sports: $e')),
        data: (allSports) {
          final activeSports =
              allSports.where((s) => s.sportStatus == SportStatus.active);
          return Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _label('I am joining as'),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _RoleCard(
                          icon: Iconsax.people,
                          title: 'Player',
                          subtitle: 'Book slots, join teams',
                          selected: _role == UserRole.player,
                          onTap: () => setState(() => _role = UserRole.player),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _RoleCard(
                          icon: Iconsax.shield_security,
                          title: 'Admin',
                          subtitle: 'Manage turfs & slots',
                          selected: _role == UserRole.admin,
                          onTap: () => setState(() => _role = UserRole.admin),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  AppTextField(
                    label: 'Full name',
                    hint: 'Your name',
                    icon: Iconsax.user,
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    validator: Validators.required,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Email',
                    hint: 'you@example.com',
                    icon: Icons.mail_outline,
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Phone',
                    hint: '+91 98765 43210',
                    icon: Iconsax.call,
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    validator: Validators.phone,
                  ),
                  if (_role == UserRole.player) ...<Widget>[
                    const SizedBox(height: 22),
                    _label('Preferred sport'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final s in activeSports)
                          _SportChip(
                            sport: s,
                            selected: _sport?.sportId == s.sportId,
                            onTap: () => setState(() =>
                                _sport = _sport?.sportId == s.sportId ? null : s),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'City',
                      hint: 'Ahmedabad',
                      icon: Iconsax.location,
                      controller: _city,
                      textInputAction: TextInputAction.next,
                    ),
                  ],
                  const SizedBox(height: 22),
                  AppTextField(
                    label: 'Password',
                    hint: 'At least 4 characters',
                    icon: Iconsax.lock_1,
                    obscureText: true,
                    controller: _password,
                    textInputAction: TextInputAction.next,
                    validator: (v) => Validators.password(v),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Confirm password',
                    hint: 'Repeat your password',
                    icon: Iconsax.lock,
                    obscureText: true,
                    controller: _confirm,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    validator: (v) =>
                        Validators.match(v, _password.text,
                            'Passwords do not match'),
                  ),
                  const SizedBox(height: 26),
                  PrimaryButton(
                    label: 'Create account',
                    loading: _loading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: TextButton(
                      onPressed: () => context.goNamed('login'),
                      child: const Text('Already have an account? Sign in'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10, left: 4),
        child: Text(text,
            style: AppTextStyles.h3(color: AppColors.textPrimary)),
      );
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.12)
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, size: 22,
                color: selected ? AppColors.primary : AppColors.textSecondary),
            const SizedBox(height: 8),
            Text(title,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 2),
            Text(subtitle,
                style: const TextStyle(
                    fontSize: 11.5, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _SportChip extends StatelessWidget {
  const _SportChip({
    required this.sport,
    required this.selected,
    required this.onTap,
  });

  final Sport sport;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.14)
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          sport.sportName,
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