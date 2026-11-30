import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/rating_badge.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/views.dart';

/// Turf list card: photo, name, rating, location, sports, from-price.
class TurfCard extends StatelessWidget {
  const TurfCard({
    super.key,
    required this.view,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
    this.teamId,
    this.sportId,
  });

  final TurfView view;
  final EdgeInsets padding;
  final String? teamId;
  final String? sportId;

  @override
  Widget build(BuildContext context) {
    final turf = view.turf;
    final path = {'id': turf.turfId};
    final team = teamId;
    final sport = sportId;
    return Padding(
      padding: padding,
      child: GlassCard(
        padding: EdgeInsets.zero,
        onTap: () {
          if (team == null) {
            context.goNamed('turfDetail', pathParameters: path);
          } else {
            context.pushNamed(
              'turfDetail',
              pathParameters: path,
              queryParameters: {
                'team': team,
                'sport': ?sport,
              },
            );
          }
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              child: SizedBox(
                height: 150,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    Image.asset(
                      view.primaryImage ?? 'assets/images/turf_1.jpg',
                      fit: BoxFit.cover,
                    ),
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: <Color>[
                              Color(0x660B1210),
                              Color(0x000B1210),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 12,
                      right: 12,
                      child: RatingBadge(rating: turf.rating),
                    ),
                    Positioned(
                      left: 12,
                      bottom: 10,
                      child: StatusChip(status: turf.turfStatus.value),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    turf.turfName,
                    style: AppTextStyles.h3(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      const Icon(
                        Iconsax.location,
                        size: 14,
                        color: AppColors.secondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          turf.city.isEmpty
                              ? turf.address
                              : '${turf.address}, ${turf.city}',
                          style: AppTextStyles.caption(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: <Widget>[
                              for (final sport in view.sports.take(
                                2,
                              )) ...<Widget>[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceElevated,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Text(
                                    sport.sportName,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'From ${Formatters.currency(view.minPrice)}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Text('/hr', style: AppTextStyles.caption()),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
