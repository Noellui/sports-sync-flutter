import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/loadable.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/providers.dart';
import '../../data/views.dart';

/// Admin list of every turf on the platform, with edit / slots / delete.
class ManageTurfsScreen extends ConsumerWidget {
  const ManageTurfsScreen({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    TurfView v,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        title: Text('Delete ${v.turf.turfName}?'),
        content: const Text(
          'This removes the turf, its slots and images from the platform. '
          'Existing bookings are kept.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await ref.read(turfRepositoryProvider).deleteTurf(v.turf.turfId);
      ref.invalidate(turfsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${v.turf.turfName} deleted')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Manage turfs')),
      floatingActionButton: ref.watch(turfsProvider).value?.isNotEmpty == true
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.goNamed('turfForm'),
              icon: const Icon(Iconsax.add, size: 20),
              label: const Text('Add turf'),
            ),
      body: Loadable<List<TurfView>>(
        onRetry: () => ref.invalidate(turfsProvider),
        value: ref.watch(turfsProvider),
        shimmerHeights: const <double>[120, 120, 120, 120],
        content: (all) {
          if (all.isEmpty) {
            return Center(
              child: EmptyState(
                icon: Iconsax.map,
                title: 'No turfs yet',
                message: 'Add your first turf to start accepting bookings.',
                actionLabel: 'Add turf',
                onAction: () => context.goNamed('turfForm'),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            physics: const BouncingScrollPhysics(),
            itemCount: all.length,
            itemBuilder: (context, i) {
              final v = all[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _TurfAdminCard(
                  view: v,
                  onEdit: () => context.goNamed(
                    'turfEdit',
                    pathParameters: <String, String>{'turfId': v.turf.turfId},
                  ),
                  onSlots: () => context.goNamed(
                    'manageSlots',
                    pathParameters: <String, String>{'turfId': v.turf.turfId},
                  ),
                  onDelete: ref.read(sportsSyncApiProvider) == null
                      ? () => _confirmDelete(context, ref, v)
                      : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _TurfAdminCard extends StatelessWidget {
  const _TurfAdminCard({
    required this.view,
    required this.onEdit,
    required this.onSlots,
    required this.onDelete,
  });

  final TurfView view;
  final VoidCallback onEdit;
  final VoidCallback onSlots;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final t = view.turf;
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  t.turfName,
                  style: AppTextStyles.h3(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusChip(status: t.turfStatus.value),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            t.address.isEmpty ? t.city : t.address,
            style: AppTextStyles.caption(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              const Icon(Iconsax.star, size: 15, color: AppColors.warning),
              const SizedBox(width: 4),
              Text(
                '${t.rating.toStringAsFixed(1)}',
                style: AppTextStyles.caption(),
              ),
              const SizedBox(width: 12),
              Text('Opens ${t.openingTime}:00', style: AppTextStyles.caption()),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              _ActionChip(
                label: 'Slots',
                icon: Iconsax.calendar,
                onTap: onSlots,
              ),
              const SizedBox(width: 8),
              _ActionChip(label: 'Edit', icon: Iconsax.edit, onTap: onEdit),
              const Spacer(),
              if (onDelete != null)
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(
                    Iconsax.trash,
                    size: 20,
                    color: AppColors.danger,
                  ),
                  tooltip: 'Delete turf',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
