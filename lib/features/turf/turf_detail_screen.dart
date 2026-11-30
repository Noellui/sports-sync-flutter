import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/shimmer_box.dart';
import '../../data/models/turf.dart';
import '../../data/providers.dart';
import '../../data/views.dart';
import 'slot_picker_sheet.dart';

/// Auto-disposing provider for a single turf (joined with images + sports).
final turfDetailProvider = FutureProvider.family.autoDispose<TurfView, String>((
  ref,
  id,
) {
  return ref.watch(turfRepositoryProvider).getTurf(id);
});

/// Turf detail: image carousel, overlapping info sheet, sticky book bar.
class TurfDetailScreen extends ConsumerWidget {
  const TurfDetailScreen({
    super.key,
    required this.turfId,
    this.teamId,
    this.sportId,
  });

  final String turfId;
  final String? teamId;
  final String? sportId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncView = ref.watch(turfDetailProvider(turfId));
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: asyncView.when(
          loading: () => const _DetailSkeleton(),
          error: (e, _) => Center(
            child: EmptyState(
              icon: Iconsax.warning_2,
              title: 'Could not load turf',
              message: '$e',
              actionLabel: 'Try again',
              onAction: () => ref.invalidate(turfDetailProvider(turfId)),
            ),
          ),
          data: (view) =>
              _TurfDetailBody(view: view, teamId: teamId, sportId: sportId),
        ),
      ),
    );
  }
}

class _TurfDetailBody extends StatefulWidget {
  const _TurfDetailBody({required this.view, this.teamId, this.sportId});

  final TurfView view;
  final String? teamId;
  final String? sportId;

  @override
  State<_TurfDetailBody> createState() => _TurfDetailBodyState();
}

class _TurfDetailBodyState extends State<_TurfDetailBody> {
  final PageController _page = PageController();
  int _pageIdx = 0;
  bool _fav = false;
  bool _expanded = false;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  String _hour(int h) {
    final hour = (h % 12 == 0) ? 12 : h % 12;
    return '$hour:00 ${h >= 12 ? 'PM' : 'AM'}';
  }

  @override
  Widget build(BuildContext context) {
    final turf = widget.view.turf;
    final images = widget.view.images;
    final now = DateTime.now();
    final isOpen = now.hour >= turf.openingTime && now.hour < turf.closingTime;
    final maintenance = turf.turfStatus == TurfStatus.maintenance;
    final reviews = (turf.rating * 30).round();

    return Column(
      children: <Widget>[
        // ---- Hero image carousel ------------------------------------------
        SizedBox(
          height: 340,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (images.isEmpty)
                const ColoredBox(color: AppColors.surfaceElevated)
              else
                PageView.builder(
                  controller: _page,
                  itemCount: images.length,
                  onPageChanged: (i) => setState(() => _pageIdx = i),
                  itemBuilder: (context, i) =>
                      Image.asset(images[i].imageUrl, fit: BoxFit.cover),
                ),
              // Fade into the background below.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 90,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: <Color>[Color(0xFF0B1210), Color(0x000B1210)],
                    ),
                  ),
                ),
              ),
              // Top bar: back + favorite in glass circles.
              Positioned(
                top: 0,
                left: 16,
                right: 16,
                child: Row(
                  children: <Widget>[
                    _GlassCircle(
                      icon: Iconsax.arrow_left,
                      onTap: () => context.pop(),
                    ),
                    const Spacer(),
                    _GlassCircle(
                      icon: Iconsax.heart,
                      tint: _fav ? AppColors.danger : null,
                      onTap: () {
                        HapticFeedback.lightImpact();
                        setState(() => _fav = !_fav);
                      },
                    ),
                  ],
                ),
              ),
              // Page dots.
              Positioned(
                left: 0,
                right: 0,
                bottom: 14,
                child: images.length > 1
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          for (var i = 0; i < images.length; i++) ...<Widget>[
                            if (i > 0) const SizedBox(width: 6),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: i == _pageIdx ? 18 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: i == _pageIdx
                                    ? AppColors.primary
                                    : Colors.white54,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ],
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
        // ---- Overlapping info sheet (Transform-based: a negative
        // Container margin trips the `margin.isNonNegative` assertion) ----
        Expanded(
          child: Transform.translate(
            offset: const Offset(0, -24),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 16),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  border: Border.all(color: AppColors.border, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(turf.turfName, style: AppTextStyles.h1()),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Iconsax.star,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          turf.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '($reviews reviews)',
                          style: AppTextStyles.caption(),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (isOpen ? AppColors.success : AppColors.warning)
                                    .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color:
                                  (isOpen
                                          ? AppColors.success
                                          : AppColors.warning)
                                      .withValues(alpha: 0.5),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            isOpen
                                ? 'Open • closes ${_hour(turf.closingTime)}'
                                : 'Closed • opens ${_hour(turf.openingTime)}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: isOpen
                                  ? AppColors.success
                                  : AppColors.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Iconsax.location,
                          size: 16,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            turf.city.isEmpty
                                ? turf.address
                                : '${turf.address}, ${turf.city}',
                            style: AppTextStyles.caption(),
                          ),
                        ),
                      ],
                    ),
                    if (maintenance) ...<Widget>[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            const Icon(
                              Iconsax.warning_2,
                              size: 18,
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'This turf is under maintenance and not accepting bookings.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    if (!_expanded)
                      Text(
                        turf.description,
                        style: AppTextStyles.body(),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      )
                    else
                      Text(turf.description, style: AppTextStyles.body()),
                    TextButton(
                      onPressed: () => setState(() => _expanded = !_expanded),
                      child: Text(
                        _expanded ? 'Read less' : 'Read more',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _Label('Sports offered'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final s in widget.view.sports)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              s.sportName,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _Label('Amenities'),
                    const SizedBox(height: 12),
                    Row(
                      children: const <Widget>[
                        _AmenityTile(icon: Iconsax.car, label: 'Parking'),
                        _AmenityTile(icon: Iconsax.user, label: 'Washroom'),
                        _AmenityTile(icon: Iconsax.lamp_on, label: 'Lights'),
                        _AmenityTile(icon: Iconsax.drop, label: 'Water'),
                        _AmenityTile(icon: Iconsax.bag, label: 'Lockers'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // ---- Sticky booking bar --------------------------------------------
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'From ${Formatters.currency(widget.view.minPrice)}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const Text('/hr', style: TextStyle(fontSize: 12)),
                  ],
                ),
                const Spacer(),
                SizedBox(
                  width: 170,
                  child: PrimaryButton(
                    label: maintenance ? 'Maintenance' : 'Book a slot',
                    icon: Iconsax.calendar_2,
                    height: 48,
                    onPressed: maintenance
                        ? null
                        : () => showSlotPickerSheet(
                            context,
                            widget.view,
                            teamId: widget.teamId,
                            sportId: widget.sportId,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _AmenityTile extends StatelessWidget {
  const _AmenityTile({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, size: 20, color: AppColors.primary),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle({required this.icon, required this.onTap, this.tint});

  final IconData icon;
  final VoidCallback onTap;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 20, color: tint ?? Colors.white),
        ),
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        const SizedBox(height: 340, child: ShimmerBox(radius: 0)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            children: const <Widget>[
              ShimmerBox(width: 220, height: 30, radius: 10),
              SizedBox(height: 12),
              ShimmerBox(width: 320, height: 16, radius: 8),
              SizedBox(height: 24),
              ShimmerBox(height: 70, radius: 14),
              SizedBox(height: 12),
              ShimmerBox(width: 160, height: 32, radius: 10),
            ],
          ),
        ),
        const SizedBox(height: 88),
      ],
    );
  }
}
