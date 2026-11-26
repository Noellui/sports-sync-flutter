import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/shimmer_box.dart';
import '../../data/models/turf.dart';
import '../../data/providers.dart';
import '../auth/auth_controller.dart';

/// Photo assets the admin can attach to a turf (assets/images/).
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

/// Create a new turf (no turfId) or edit an existing one (turfId set).
class TurfFormScreen extends ConsumerStatefulWidget {
  const TurfFormScreen({super.key, this.turfId});

  final String? turfId;

  @override
  ConsumerState<TurfFormScreen> createState() => _TurfFormScreenState();
}

class _TurfFormScreenState extends ConsumerState<TurfFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _address;
  late final TextEditingController _city;
  late int _opening;
  late int _closing;
  late Set<String> _sports;
  late Set<String> _images;
  TurfStatus _status = TurfStatus.active;
  bool _saving = false;

  bool get _isEdit => widget.turfId != null;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _description = TextEditingController();
    _address = TextEditingController();
    _city = TextEditingController();
    _opening = 6;
    _closing = 23;
    _sports = <String>{};
    _images = <String>{'assets/images/turf_1.jpg'};
    if (widget.turfId != null) {
      _loadExisting();
    }
  }

  Future<void> _loadExisting() async {
    final view = await ref.read(turfRepositoryProvider).getTurf(widget.turfId!);
    if (!mounted) return;
    setState(() {
      final t = view.turf;
      _name.text = t.turfName;
      _description.text = t.description;
      _address.text = t.address;
      _city.text = t.city;
      _opening = t.openingTime;
      _closing = t.closingTime;
      _status = t.turfStatus;
      _sports = view.sports.map((s) => s.sportId).toSet();
      final imgs = view.images.map((i) => i.imageUrl).toSet();
      if (imgs.isNotEmpty) _images = imgs;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _address.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_sports.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pick at least one sport')));
      return;
    }
    if (ref.read(sportsSyncApiProvider) == null && _images.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pick at least one photo')));
      return;
    }
    setState(() => _saving = true);
    try {
      final repo = ref.read(turfRepositoryProvider);
      if (_isEdit) {
        await repo.updateTurf(
          widget.turfId!,
          turfName: _name.text.trim(),
          description: _description.text.trim(),
          address: _address.text.trim(),
          city: _city.text.trim(),
          openingTime: _opening,
          closingTime: _closing,
          turfStatus: _status,
          sportIds: _sports.toList()..sort(),
        );
      } else {
        final isLive = ref.read(sportsSyncApiProvider) != null;
        final store = ref.read(mockStoreProvider);
        final adminId = isLive
            ? ref.read(authControllerProvider).user!.userId
            : store.admins.values
                  .firstWhere(
                    (a) =>
                        a.userId ==
                        ref.read(authControllerProvider).user?.userId,
                    orElse: () => store.admins.values.first,
                  )
                  .adminId;
        await repo.createTurf(
          turfName: _name.text.trim(),
          description: _description.text.trim(),
          address: _address.text.trim(),
          city: _city.text.trim(),
          openingTime: _opening,
          closingTime: _closing,
          sportIds: _sports.toList()..sort(),
          imageAssets: _kImageOptions
              .where((a) => _images.contains(a))
              .toList(),
          adminId: adminId,
        );
      }
      ref.invalidate(turfsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit ? 'Turf updated' : 'Turf added to the platform',
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Widget _timeDropdown(
    int value,
    String label,
    ValueChanged<int> onChanged, {
    required bool isClosing,
  }) {
    final options = <int>[];
    if (isClosing) {
      for (int h = value < _opening + 1 ? _opening + 1 : value; h <= 24; h++) {
        options.add(h);
      }
    } else {
      for (int h = 0; h < 24; h++) {
        options.add(h);
      }
    }
    String labelFor(int h) =>
        h == 24 ? 'Midnight' : (h % 12 == 0 ? '12:00' : '${h % 12}:00');
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: AppTextStyles.caption()),
          const SizedBox(height: 6),
          DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: options.contains(value) ? value : options.first,
              isDense: true,
              items: <DropdownMenuItem<int>>[
                for (final h in options)
                  DropdownMenuItem<int>(
                    value: h,
                    child: Text(
                      labelFor(h),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
              ],
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sports = ref.watch(sportsProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(_isEdit ? 'Edit turf' : 'Add turf')),
      body: sports.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            children: <Widget>[
              ShimmerBox(height: 56, radius: 16),
              SizedBox(height: 12),
              ShimmerBox(height: 90, radius: 16),
              SizedBox(height: 12),
              ShimmerBox(height: 56, radius: 16),
            ],
          ),
        ),
        error: (e, _) => Center(
          child: Text(
            e.toString(),
            style: const TextStyle(color: AppColors.danger),
          ),
        ),
        data: (allSports) => Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
            physics: const BouncingScrollPhysics(),
            children: <Widget>[
              AppTextField(
                label: 'Turf name',
                hint: 'e.g. Thunder Grass Arena',
                icon: Iconsax.map,
                controller: _name,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Description',
                hint: 'Surface, floodlights, parking…',
                icon: Iconsax.text,
                controller: _description,
                maxLines: 3,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Address',
                hint: 'Street and area',
                icon: Iconsax.location,
                controller: _address,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'City',
                hint: 'Ahmedabad',
                icon: Iconsax.location,
                controller: _city,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 20),
              Text('Opening hours', style: AppTextStyles.h3()),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _timeDropdown(
                      _opening,
                      'Opens',
                      (v) => setState(() => _opening = v),
                      isClosing: false,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _timeDropdown(
                      _closing,
                      'Closes',
                      (v) => setState(() => _closing = v),
                      isClosing: true,
                    ),
                  ),
                ],
              ),
              if (_isEdit) ...<Widget>[
                const SizedBox(height: 20),
                Text('Status', style: AppTextStyles.h3()),
                const SizedBox(height: 8),
                SegmentedButton<TurfStatus>(
                  segments: <ButtonSegment<TurfStatus>>[
                    for (final s in TurfStatus.values.where(
                      (s) =>
                          ref.read(sportsSyncApiProvider) == null ||
                          s != TurfStatus.maintenance,
                    ))
                      ButtonSegment<TurfStatus>(
                        value: s,
                        label: Text(
                          s.value[0].toUpperCase() + s.value.substring(1),
                        ),
                      ),
                  ],
                  selected: {_status},
                  onSelectionChanged: (sel) =>
                      setState(() => _status = sel.first),
                ),
              ],
              const SizedBox(height: 20),
              Text('Sports', style: AppTextStyles.h3()),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final s in allSports)
                    ChoiceChip(
                      label: Text(s.sportName),
                      selected: _sports.contains(s.sportId),
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: _sports.contains(s.sportId)
                            ? AppColors.onPrimary
                            : AppColors.textPrimary,
                      ),
                      onSelected: (sel) => setState(() {
                        if (sel) {
                          _sports.add(s.sportId);
                        } else {
                          _sports.remove(s.sportId);
                        }
                      }),
                    ),
                ],
              ),
              if (ref.watch(sportsSyncApiProvider) == null) ...<Widget>[
                const SizedBox(height: 20),
                Text('Photos', style: AppTextStyles.h3()),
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
                      _ImageOption(
                        asset: asset,
                        selected: _images.contains(asset),
                        onTap: () => setState(() {
                          if (_images.contains(asset)) {
                            _images.remove(asset);
                          } else {
                            _images.add(asset);
                          }
                        }),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: _isEdit ? 'Save changes' : 'Add turf',
                icon: Iconsax.check,
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImageOption extends StatelessWidget {
  const _ImageOption({
    required this.asset,
    required this.selected,
    required this.onTap,
  });

  final String asset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = asset.split('/').last.replaceAll('.jpg', '');
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(asset, fit: BoxFit.cover),
            ),
            Positioned(
              left: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  label.split('_').last.toUpperCase(),
                  style: const TextStyle(fontSize: 9, letterSpacing: 0.5),
                ),
              ),
            ),
            if (selected)
              const Positioned(
                top: 6,
                right: 6,
                child: const Icon(
                  Iconsax.tick_circle,
                  size: 22,
                  color: AppColors.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
