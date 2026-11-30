import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/services/profile_photo.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/section_header.dart';
import '../../data/models/ad.dart';
import '../../data/models/sport.dart';
import '../../data/models/turf.dart';
import '../../data/providers.dart';
import '../../data/views.dart';
import '../auth/auth_controller.dart';
import '../turf/turf_card.dart';

/// Player home: greeting, search, sport categories, upcoming booking,
/// recommended turfs.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final playerId = ref.watch(authControllerProvider).player?.playerId;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : (hour < 17 ? 'Good afternoon' : 'Good evening');

    final sports = ref.watch(sportsProvider);
    final turfs = ref.watch(turfsProvider);
    final ads = ref.watch(adsProvider);
    final bookings = playerId == null
        ? const AsyncData<List<BookingView>>(<BookingView>[])
        : ref.watch(myBookingsProvider(playerId));
    final photo = profileImageProvider(user?.profileImage);

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
        physics: const BouncingScrollPhysics(),
        children: <Widget>[
          // Greeting + avatar
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('$greeting,', style: AppTextStyles.caption()),
                    const SizedBox(height: 2),
                    Text(
                      (user?.fullName ?? 'Player').split(' ').first,
                      style: AppTextStyles.h1(),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => context.goNamed('profile'),
                child: CircleAvatar(
                  radius: 21,
                  backgroundColor: AppColors.surfaceElevated,
                  foregroundImage: photo,
                  onForegroundImageError: photo == null ? null : (_, _) {},
                  child: Text(
                    (user?.fullName ?? '?')
                        .split(' ')
                        .map((s) => s.isEmpty ? '' : s.characters.first)
                        .take(2)
                        .join()
                        .toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Search
          GestureDetector(
            onTap: () => context.goNamed('turfList'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Iconsax.search_normal,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Search turfs, areas…',
                      style: TextStyle(
                        fontSize: 14.5,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 26),
          // Sports
          SectionHeader(
            title: 'Browse by sport',
            onSeeAll: () => context.goNamed('turfList'),
          ),
          sports.when(
            loading: () => const SizedBox(
              height: 92,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('$e'),
            data: (all) => SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: all.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, i) {
                  final s = all[i];
                  return _SportTile(
                    sport: s,
                    onTap: () => context.goNamed(
                      'turfList',
                      queryParameters: <String, String>{'sport': s.sportId},
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 26),
          // Ad banner
          ads.when(
            loading: () => const SizedBox(height: 120),
            error: (_, __) => const SizedBox.shrink(),
            data: (list) {
              if (list.isEmpty) return const SizedBox.shrink();
              return _AdBanner(ads: list);
            },
          ),
          const SizedBox(height: 26),
          // Upcoming booking
          _UpcomingSection(bookings: bookings),
          const SizedBox(height: 8),
          // Turfs
          SectionHeader(title: 'Top turfs near you'),
          turfs.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('$e'),
            data: (all) {
              final top = all
                  .where((v) => v.turf.turfStatus == TurfStatus.active)
                  .take(4)
                  .toList();
              if (top.isEmpty) {
                return const SizedBox.shrink();
              }
              return Column(
                children: <Widget>[
                  for (final v in top) ...<Widget>[
                    TurfCard(view: v),
                    const SizedBox(height: 14),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SportTile extends StatelessWidget {
  const _SportTile({required this.sport, required this.onTap});

  final Sport sport;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 116,
        height: 92,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset(
                sport.imageAsset.isEmpty
                    ? 'assets/images/sport_football.jpg'
                    : sport.imageAsset,
                fit: BoxFit.cover,
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      Colors.black.withValues(alpha: 0.15),
                      Colors.black.withValues(alpha: 0.78),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  sport.sportName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingSection extends StatelessWidget {
  const _UpcomingSection({required this.bookings});

  final AsyncValue<List<BookingView>> bookings;

  @override
  Widget build(BuildContext context) {
    return bookings.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (all) {
        final now = DateTime.now();
        final upcoming = all
            .where((v) => v.isUpcoming && v.slot != null)
            .toList();
        if (upcoming.isEmpty) return const SizedBox.shrink();
        final next = upcoming.first;
        final slot = next.slot!;
        final turf = next.turf;
        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SectionHeader(title: 'Your next match'),
              GlassCard(
                onTap: () => context.goNamed('bookings'),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Iconsax.calendar_2,
                        size: 24,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            turf?.turfName ?? 'Turf',
                            style: AppTextStyles.h3(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${Formatters.date(slot.slotDate)}  •  ${slot.rangeLabel}',
                            style: AppTextStyles.caption(),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            Formatters.countdown(slot.slotDate, now: now),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Iconsax.arrow_circle_right,
                      size: 24,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Horizontal auto-rotating ad banner (one page per ad).
class _AdBanner extends StatefulWidget {
  const _AdBanner({required this.ads});

  final List<Ad> ads;

  @override
  State<_AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<_AdBanner>
    with SingleTickerProviderStateMixin {
  late final PageController _controller;
  late final Timer _timer;
  int _pageIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      final next = (_pageIndex + 1) % widget.ads.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: Column(
        children: <Widget>[
          Expanded(
            child: PageView.builder(
              controller: _controller,
              onPageChanged: (i) => setState(() => _pageIndex = i),
              itemCount: widget.ads.length,
              itemBuilder: (context, i) {
                final ad = widget.ads[i];
                final img = ad.primaryImage;
                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      if (img != null)
                        Image.asset(img, fit: BoxFit.cover)
                      else
                        const ColoredBox(color: AppColors.surfaceElevated),
                      // Gradient overlay for readability
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[
                                Colors.black.withValues(alpha: 0.25),
                                Colors.black.withValues(alpha: 0.75),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Content
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'AD',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              ad.title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              ad.description,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Colors.white70,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (widget.ads.length > 1) ...<Widget>[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                for (var i = 0; i < widget.ads.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 6),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: i == _pageIndex ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _pageIndex
                          ? AppColors.primary
                          : AppColors.textSecondary.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
