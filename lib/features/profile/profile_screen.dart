import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/services/profile_photo.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/initials_avatar.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/payment.dart';
import '../../data/providers.dart';
import '../../data/views.dart';
import '../auth/auth_controller.dart';

/// Profile (shared by player and admin): identity, stats, menu, logout.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, this.isAdmin = false});

  final bool isAdmin;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _notifications = true;
  bool _changingPhoto = false;
  bool _signingOut = false;

  void _editProfile() {
    if (_changingPhoto || _signingOut) return;
    context.pushNamed(widget.isAdmin ? 'editAdminProfile' : 'editProfile');
  }

  Future<void> _changePhoto() async {
    setState(() => _changingPhoto = true);
    try {
      final photo = await pickProfilePhoto();
      if (!mounted || photo == null) return;
      await ref.read(authControllerProvider).updateProfile(profileImage: photo);
      if (mounted) _snack('Profile photo updated');
    } on FormatException catch (error) {
      if (mounted) _snack(error.message);
    } catch (_) {
      if (mounted) _snack('Could not update your photo. Try another image.');
    } finally {
      if (mounted) setState(() => _changingPhoto = false);
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Stay'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _signingOut = true);
      await ref.read(authControllerProvider).logout();
      if (mounted) setState(() => _signingOut = false);
    }
  }

  void _showPayments() {
    final playerId = ref.read(authControllerProvider).player?.playerId;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        final controller = ProviderScope.containerOf(context);
        final value = playerId == null
            ? const AsyncData<List<BookingView>>(<BookingView>[])
            : controller.read(myBookingsProvider(playerId));
        return SizedBox(
          height: MediaQuery.of(context).size.height * 0.6,
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Payment history', style: AppTextStyles.h2()),
                ),
              ),
              Expanded(
                child: value.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('$e')),
                  data: (all) {
                    final rows = all
                        .where((v) => v.payment != null)
                        .map((v) => (v.booking, v.payment!))
                        .toList();
                    if (rows.isEmpty) {
                      return Center(
                        child: Text(
                          'No payments yet',
                          style: AppTextStyles.caption(),
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      itemCount: rows.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final (booking, payment) = rows[i];
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      Formatters.currency(
                                        booking.bookingAmount,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${Formatters.date(payment.paymentDate)} • ${_methodLabel(payment.paymentMethod)} • ${payment.transactionNo}',
                                      style: AppTextStyles.caption(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              StatusChip(status: payment.paymentStatus.value),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _methodLabel(PaymentMethod m) {
    switch (m) {
      case PaymentMethod.online:
        return 'Online';
      case PaymentMethod.upi:
        return 'UPI';
      case PaymentMethod.card:
        return 'Card';
      case PaymentMethod.wallet:
        return 'Wallet';
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.atTurf:
        return 'Pay at turf';
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final user = auth.user;
    final player = auth.player;
    final playerId = player?.playerId;
    final bookings = playerId == null
        ? const AsyncData<List<BookingView>>(<BookingView>[])
        : ref.watch(myBookingsProvider(playerId));
    final teams = playerId == null
        ? const AsyncData<List<TeamView>>(<TeamView>[])
        : ref.watch(teamsForPlayerProvider(playerId));

    final name = user?.fullName ?? 'Player';
    final photo = profileImageProvider(user?.profileImage);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        physics: const BouncingScrollPhysics(),
        children: <Widget>[
          // Identity block.
          Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                CircleAvatar(
                  radius: 44,
                  backgroundColor: AppColors.surfaceElevated,
                  foregroundImage: photo,
                  onForegroundImageError: photo == null ? null : (_, _) {},
                  backgroundImage: widget.isAdmin || player == null
                      ? null
                      : const AssetImage('assets/images/avatar_1.jpg'),
                  child: player == null && widget.isAdmin
                      ? InitialsAvatar(name: name, size: 88, fontSize: 30)
                      : null,
                ),
                Positioned(
                  right: 2,
                  bottom: 2,
                  child: GestureDetector(
                    onTap: _editProfile,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.fromBorderSide(
                          BorderSide(color: AppColors.background, width: 2),
                        ),
                      ),
                      child: const Icon(
                        Iconsax.edit,
                        size: 14,
                        color: AppColors.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Center(child: Text(name, style: AppTextStyles.h2())),
          const SizedBox(height: 4),
          Center(
            child: Text(user?.email ?? '', style: AppTextStyles.caption()),
          ),
          Center(
            child: TextButton.icon(
              onPressed: _changingPhoto || _signingOut || user == null
                  ? null
                  : _changePhoto,
              icon: const Icon(Icons.photo_library_outlined, size: 16),
              label: Text(_changingPhoto ? 'Saving photo…' : 'Change photo'),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                widget.isAdmin
                    ? 'Admin'
                    : _cap(player?.skillLevel.value ?? 'player') + ' player',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Stats.
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: <Widget>[
                _Stat(
                  value: '${bookings.value?.length ?? 0}',
                  label: 'Bookings',
                ),
                _divider(),
                _Stat(value: '${teams.value?.length ?? 0}', label: 'Teams'),
                _divider(),
                const _Stat(value: '4.6', label: 'Rating'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Menu.
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(
              children: <Widget>[
                _MenuRow(
                  icon: Iconsax.edit,
                  label: 'Edit profile',
                  onTap: _editProfile,
                ),
                if (!widget.isAdmin)
                  _MenuRow(
                    icon: Iconsax.people,
                    label: 'My teams',
                    onTap: () => context.goNamed('teams'),
                  ),
                _MenuRow(
                  icon: Iconsax.wallet,
                  label: 'Payment history',
                  onTap: _showPayments,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Iconsax.notification_1,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text(
                          'Notifications',
                          style: TextStyle(
                            fontSize: 14.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Switch(
                        value: _notifications,
                        activeColor: AppColors.onPrimary,
                        activeTrackColor: AppColors.primary,
                        onChanged: (v) => setState(() => _notifications = v),
                      ),
                    ],
                  ),
                ),
                _dividerFull(),
                _MenuRow(
                  icon: Iconsax.info_circle,
                  label: 'Help & support',
                  onTap: () => _snack('Support: support@turfarena.com (demo)'),
                ),
                _dividerFull(),
                _MenuRow(
                  icon: Iconsax.logout,
                  label: _signingOut ? 'Signing out…' : 'Log out',
                  danger: true,
                  onTap: _signingOut || _changingPhoto ? null : _confirmLogout,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: <Widget>[
          Text(value, style: AppTextStyles.h2(color: AppColors.primary)),
          const SizedBox(height: 4),
          Text(label, style: AppTextStyles.caption()),
        ],
      ),
    );
  }
}

Widget _divider() {
  return Container(
    width: 1,
    height: 36,
    color: AppColors.border,
    margin: const EdgeInsets.symmetric(horizontal: 16),
  );
}

Widget _dividerFull() {
  return Container(height: 1, color: AppColors.border);
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(
        icon,
        size: 20,
        color: danger ? AppColors.danger : AppColors.textSecondary,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14.5,
          color: danger ? AppColors.danger : AppColors.textPrimary,
        ),
      ),
      trailing: const Icon(
        Iconsax.arrow_right,
        size: 16,
        color: AppColors.textSecondary,
      ),
    );
  }
}
