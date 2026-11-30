import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loadable.dart';
import '../../data/models/sport.dart';
import '../../data/providers.dart';
import '../../data/views.dart';
import 'turf_card.dart';

/// Filterable/searchable turf list.
class TurfListScreen extends ConsumerStatefulWidget {
  const TurfListScreen({super.key, this.query, this.sportId, this.teamId});

  final String? query;
  final String? sportId;
  final String? teamId;

  @override
  ConsumerState<TurfListScreen> createState() => _TurfListScreenState();
}

class _TurfListScreenState extends ConsumerState<TurfListScreen> {
  final TextEditingController _search = TextEditingController();
  String? _sportFilter;
  String _query = '';
  String? _initialSportName;

  @override
  void initState() {
    super.initState();
    _search.text = widget.query ?? '';
    _query = widget.query ?? '';
    _sportFilter = widget.sportId;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sports = ref.watch(sportsProvider);
    _initialSportName =
        _initialSportName ??
        (widget.sportId != null
            ? sports.value
                  ?.firstWhere(
                    (s) => s.sportId == widget.sportId,
                    orElse: () => const Sport(sportId: '', sportName: ''),
                  )
                  .sportName
            : null);

    return Scaffold(
      appBar: AppBar(title: Text(_initialSportName ?? 'Find a turf')),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Search by name or area',
                      prefixIcon: const Icon(Iconsax.search_normal, size: 20),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                if (widget.teamId == null) ...[
                  const SizedBox(width: 10),
                  _FilterButton(onFilter: () => _showSportFilter(context)),
                ],
              ],
            ),
          ),
          Expanded(
            child: Loadable<List<TurfView>>(
              shimmerHeights: const <double>[170, 170, 170],
              onRetry: () => ref.invalidate(turfsProvider),
              value: ref.watch(_turfResultsProvider),
              content: (results) {
                if (results.isEmpty) {
                  return const Center(
                    child: EmptyState(
                      icon: Iconsax.search_normal,
                      title: 'No turfs found',
                      message: 'Try a different sport, name or area.',
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(0, 4, 0, 32),
                  itemCount: results.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, i) => TurfCard(
                    view: results[i],
                    teamId: widget.teamId,
                    sportId: widget.teamId == null ? null : _sportFilter,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Reactive query over the shared turf list using the current filters.
  FutureProvider<List<TurfView>> get _turfResultsProvider {
    return _buildResultsProvider();
  }

  FutureProvider<List<TurfView>> _buildResultsProvider() {
    // A new provider instance per filter state is fine for this mock app:
    // Riverpod caches by identity, so we key it through a simple provider map.
    final key = '$_sportFilter|$_query';
    return _cachedResults(key);
  }

  final Map<String, FutureProvider<List<TurfView>>> _resultsCache = {};

  FutureProvider<List<TurfView>> _cachedResults(String key) {
    return _resultsCache.putIfAbsent(
      key,
      () => FutureProvider<List<TurfView>>((ref) {
        return ref
            .watch(turfRepositoryProvider)
            .getTurfs(
              query: _query.isEmpty ? null : _query,
              sportId: _sportFilter,
            );
      }),
    );
  }

  void _showSportFilter(BuildContext context) {
    final sports = ref.read(sportsProvider);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return sports.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) =>
              Padding(padding: const EdgeInsets.all(32), child: Text('$e')),
          data: (all) {
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: <Widget>[
                        const Text(
                          'Filter by sport',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            setState(() => _sportFilter = null);
                            Navigator.of(sheetContext).pop();
                          },
                          child: const Text('Clear'),
                        ),
                      ],
                    ),
                  ),
                  for (final s in all)
                    _FilterRow(
                      label: s.sportName,
                      selected: _sportFilter == s.sportId,
                      onTap: () {
                        setState(() => _sportFilter = s.sportId);
                        Navigator.of(sheetContext).pop();
                      },
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.onFilter});

  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onFilter,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Iconsax.filter, size: 18, color: AppColors.textSecondary),
              SizedBox(width: 6),
              Text(
                'Sport',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
            ),
            if (selected)
              const Icon(
                Iconsax.tick_circle,
                size: 20,
                color: AppColors.primary,
              ),
          ],
        ),
      ),
    );
  }
}
