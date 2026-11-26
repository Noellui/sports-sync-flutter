import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import 'empty_state.dart';
import 'shimmer_box.dart';

/// Renders an [AsyncValue] (from a [FutureProvider]) as shimmer while
/// loading, an error state with retry, and built content on success.
class Loadable<T> extends StatelessWidget {
  const Loadable({
    super.key,
    required this.value,
    required this.content,
    this.errorTitle = 'Something went wrong',
    required this.onRetry,
    this.shimmerHeights = const <double>[160, 160, 160],
  });

  /// The async value to render.
  final AsyncValue<T> value;

  /// Builds the content for the loaded data.
  final Widget Function(T data) content;

  /// Title shown in the error state.
  final String errorTitle;

  /// Retry callback (must refresh the provider).
  final VoidCallback onRetry;

  /// Heights of the shimmer placeholders shown while loading.
  final List<double> shimmerHeights;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          children: [
            for (final h in shimmerHeights) ...[
              const SizedBox(height: 12),
              ShimmerBox(height: h),
            ],
          ],
        ),
      ),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: EmptyState(
            icon: Iconsax.warning_2,
            title: errorTitle,
            message: error.toString(),
            actionLabel: 'Try again',
            onAction: onRetry,
          ),
        ),
      ),
      data: content,
    );
  }
}
