import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/shimmer_box.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/ad.dart';
import '../../data/providers.dart';
import '../../core/utils/formatters.dart';

/// Photo assets the admin can attach to an ad (assets/images/).
const List<String> _kImageOptions = <String>[
  'assets/images/turf_1.jpg',
  'assets/images/turf_2.jpg',
  'assets/images/turf_3.jpg',
  'assets/images/turf_4.jpg',
  'assets/images/turf_5.jpg',
  'assets/images/turf_6.jpg',
  'assets/images/sport_football.jpg',
  'assets/images/sport_cricket.jpg',
  'assets/images/sport_basketball.jpg',
  'assets/images/sport_tennis.jpg',
  'assets/images/sport_badminton.jpg',
];

/// Admin screen: list all ads, create new, edit, delete, toggle status.
class ManageAdsScreen extends ConsumerStatefulWidget {
  const ManageAdsScreen({super.key});

  @override
  ConsumerState<ManageAdsScreen> createState() => _ManageAdsScreenState();
}

class _ManageAdsScreenState extends ConsumerState<ManageAdsScreen> {
  late Future<List<Ad>> _adsFuture;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _adsFuture = ref.read(adRepositoryProvider).getAllAds();
  }

  void _refresh() {
    setState(() {
      _gen++;
      _adsFuture = ref.read(adRepositoryProvider).getAllAds();
    });
  }

  Future<void> _showForm({Ad? existing}) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.88,
        child: _AdFormSheet(
          existing: existing,
          onSaved: _refresh,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Ad ad) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Delete ad', style: AppTextStyles.h2()),
        content: Text(
          'Remove "${ad.title}"? This cannot be undone.',
          style: AppTextStyles.body(),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(adRepositoryProvider).deleteAd(ad.adId);
    _refresh();
  }

  Future<void> _toggleStatus(Ad ad) async {
    final newStatus =
        ad.status == AdStatus.active ? AdStatus.paused : AdStatus.active;
    await ref
        .read(adRepositoryProvider)
        .updateAd(ad.adId, status: newStatus);
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Ads')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        icon: const Icon(Iconsax.add, size: 20),
        label: const Text('New ad'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      body: FutureBuilder<List<Ad>>(
        key: ValueKey(_gen),
        future: _adsFuture,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                children: <Widget>[
                  ShimmerBox(height: 120, radius: 20),
                  SizedBox(height: 14),
                  ShimmerBox(height: 120, radius: 20),
                ],
              ),
            );
          }
          if (snap.hasError || snap.data == null) {
            return Center(
              child: Text(
                snap.hasError ? snap.error.toString() : 'No ads yet',
                style: AppTextStyles.body(color: AppColors.textSecondary),
              ),
            );
          }
          final ads = snap.data!;
          if (ads.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(Iconsax.image,
                      size: 48, color: AppColors.textSecondary),
                  const SizedBox(height: 12),
                  Text('No ads yet', style: AppTextStyles.h3()),
                  const SizedBox(height: 4),
                  Text(
                    'Create your first ad to promote turfs and offers.',
                    style: AppTextStyles.caption(),
                  ),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            itemCount: ads.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, i) => _AdCard(
              ad: ads[i],
              onEdit: () => _showForm(existing: ads[i]),
              onDelete: () => _confirmDelete(ads[i]),
              onToggle: () => _toggleStatus(ads[i]),
            ),
          );
        },
      ),
    );
  }
}

class _AdCard extends StatelessWidget {
  const _AdCard({
    required this.ad,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  final Ad ad;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final isActive = ad.status == AdStatus.active;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Image row
          Row(
            children: <Widget>[
              for (final asset in ad.imageAssets.take(3)) ...<Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 72,
                    height: 54,
                    child: Image.asset(asset, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (ad.imageAssets.length > 3)
                Container(
                  width: 72,
                  height: 54,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '+${ad.imageAssets.length - 3}',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary),
                  ),
                ),
              const Spacer(),
              StatusChip(
                status: isActive ? 'active' : 'paused',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(ad.title, style: AppTextStyles.h3()),
          const SizedBox(height: 4),
          Text(
            ad.description,
            style: AppTextStyles.caption(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${ad.imageAssets.length} photo${ad.imageAssets.length > 1 ? 's' : ''} • '
                  '${Formatters.date(ad.createdAt)}',
                  style: AppTextStyles.caption(),
                ),
              ),
              IconButton(
                onPressed: onToggle,
                icon: Icon(
                  isActive ? Iconsax.pause_circle : Iconsax.play_circle,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                tooltip: isActive ? 'Pause' : 'Resume',
              ),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Iconsax.edit,
                    size: 20, color: AppColors.textSecondary),
                tooltip: 'Edit',
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Iconsax.trash,
                    size: 20, color: AppColors.danger),
                tooltip: 'Delete',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bottom-sheet form for creating or editing an ad.
class _AdFormSheet extends ConsumerStatefulWidget {
  const _AdFormSheet({this.existing, required this.onSaved});

  final Ad? existing;
  final VoidCallback onSaved;

  @override
  ConsumerState<_AdFormSheet> createState() => _AdFormSheetState();
}

class _AdFormSheetState extends ConsumerState<_AdFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late Set<String> _images;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.existing?.title ?? '');
    _description =
        TextEditingController(text: widget.existing?.description ?? '');
    _images = <String>{...?widget.existing?.imageAssets};
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one photo')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final repo = ref.read(adRepositoryProvider);
      if (_isEdit) {
        await repo.updateAd(
          widget.existing!.adId,
          title: _title.text.trim(),
          description: _description.text.trim(),
          imageAssets: _images.toList(),
        );
      } else {
        await repo.createAd(
          title: _title.text.trim(),
          description: _description.text.trim(),
          imageAssets: _images.toList(),
        );
      }
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop();
      widget.onSaved();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        children: <Widget>[
          const SizedBox(height: 16),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              physics: const BouncingScrollPhysics(),
              children: <Widget>[
                Text(
                  _isEdit ? 'Edit ad' : 'New ad',
                  style: AppTextStyles.h2(),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Title',
                  hint: 'e.g. 20% off your first booking',
                  icon: Iconsax.tag,
                  controller: _title,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Description',
                  hint: 'What is this ad promoting?',
                  icon: Iconsax.text,
                  controller: _description,
                  maxLines: 3,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 20),
                Text('Photos', style: AppTextStyles.h3()),
                const SizedBox(height: 4),
                Text(
                  'Select one or more images to display in the ad banner.',
                  style: AppTextStyles.caption(),
                ),
                const SizedBox(height: 8),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.92,
                  children: <Widget>[
                    for (final asset in _kImageOptions)
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            if (_images.contains(asset)) {
                              _images.remove(asset);
                            } else {
                              _images.add(asset);
                            }
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _images.contains(asset)
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: _images.contains(asset) ? 2 : 1,
                            ),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: <Widget>[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.asset(asset, fit: BoxFit.cover),
                              ),
                              if (_images.contains(asset))
                                const Positioned(
                                  top: 6,
                                  right: 6,
                                  child: Icon(Iconsax.tick_circle,
                                      size: 22, color: AppColors.primary),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: _isEdit ? 'Save changes' : 'Create ad',
                  icon: Iconsax.check,
                  loading: _saving,
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
