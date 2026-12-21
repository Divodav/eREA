import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../controller.dart' show friendlyError;
import '../../../domain.dart';
import '../../../ui.dart';

/// Avis clients du professionnel : synthèse (note moyenne, répartition,
/// points forts), filtres avec compteurs et liste des avis.
///
/// Les avis publiés sont chargés par pages ; filtrer ne relance aucune requête.
class ReviewsPage extends StatefulWidget {
  const ReviewsPage({super.key});

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  static const _filters = [
    ('all', 'Tous'),
    ('5', '5 ★'),
    ('4', '4 ★'),
    ('low', '3 ★ et moins'),
    ('comment', 'Avec commentaire'),
  ];

  String filter = 'all';
  List<Json>? _reviews;
  String? _error;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    try {
      final repository = app(context).repository;
      const pageSize = 100;
      final published = <Json>[];
      final seen = <String>{};
      var offset = 0;
      while (true) {
        final page = await repository.publishedReviewsPage(
          offset: offset,
          size: pageSize,
        );
        if (!mounted || generation != _loadGeneration) return;
        for (final review in page) {
          if (review['status'] == 'published' && seen.add('${review['id']}')) {
            published.add(review);
          }
        }
        if (page.length < pageSize) break;
        offset += page.length;
      }
      setState(() {
        _reviews = published;
        _error = null;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() => _error = friendlyError(error));
    }
  }

  static int _number(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }

  static bool _hasComment(Json review) =>
      '${review['comment'] ?? ''}'.trim().isNotEmpty;

  bool _matches(Json review, String key) {
    final rating = _number(review['rating']);
    return switch (key) {
      '5' => rating == 5,
      '4' => rating == 4,
      '3' => rating == 3,
      '2' => rating == 2,
      '1' => rating == 1,
      'low' => rating <= 3,
      'comment' => _hasComment(review),
      _ => true,
    };
  }

  void _select(String key) {
    if (filter == key) return;
    HapticFeedback.selectionClick();
    setState(() => filter = key);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reviews = _reviews;

    Widget body;
    if (reviews == null && _error != null) {
      body = _ErrorState(message: _error!, isDark: isDark, onRetry: _load);
    } else if (reviews == null) {
      body = const _ReviewsSkeleton();
    } else {
      final visible = reviews.where((r) => _matches(r, filter)).toList();
      final services = {
        for (final order in app(context).state.orders)
          '${order['id']}': '${order['service_type'] ?? ''}',
      };
      body = RefreshIndicator(
        color: ReaColors.yellow,
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (reviews.isNotEmpty) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: _SummaryCard(
                    reviews: reviews,
                    isDark: isDark,
                    onRating: (stars) => _select('$stars'),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
                  child: Row(
                    children: [
                      for (final entry in [
                        if (const ['1', '2', '3'].contains(filter))
                          (filter, '$filter ★'),
                        ..._filters,
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _FilterChip(
                            label: entry.$2,
                            count: reviews
                                .where((r) => _matches(r, entry.$1))
                                .length,
                            selected: filter == entry.$1,
                            isDark: isDark,
                            onTap: () => _select(entry.$1),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (visible.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyReviews(
                  isDark: isDark,
                  filtered: reviews.isNotEmpty,
                  onReset: () => _select('all'),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                sliver: SliverList.separated(
                  itemCount: visible.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final review = visible[index];
                    return _ReviewCard(
                      key: ValueKey(review['id']),
                      review: review,
                      service: services['${review['order_id']}'],
                      isDark: isDark,
                    );
                  },
                ),
              ),
          ],
        ),
      );
    }

    return Screen(
      'Avis clients',
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: KeyedSubtree(
          key: ValueKey(
            reviews != null
                ? 'ready'
                : _error != null
                ? 'error'
                : 'loading',
          ),
          child: body,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Synthèse
// ─────────────────────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final List<Json> reviews;
  final bool isDark;
  final ValueChanged<int> onRating;

  const _SummaryCard({
    required this.reviews,
    required this.isDark,
    required this.onRating,
  });

  @override
  Widget build(BuildContext context) {
    final counts = List<int>.filled(6, 0);
    final tagCounts = <String, int>{};
    var sum = 0;
    for (final review in reviews) {
      final rating = _ReviewsPageState._number(review['rating']).clamp(1, 5);
      counts[rating]++;
      sum += rating;
      if (review['tags'] is List) {
        for (final tag in (review['tags'] as List).whereType<String>()) {
          tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
        }
      }
    }
    final total = reviews.length;
    final average = sum / total;
    final topTags = tagCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final averageLabel = average.toStringAsFixed(1).replaceAll('.', ',');

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: ReaColors.darkHero,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : ReaColors.darkHero,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final averageBlock = Semantics(
                label:
                    '${tr('Note moyenne')} $averageLabel ${tr('sur 5')}, $total ${tr('avis')}',
                child: ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        averageLabel,
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 44,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.5,
                          color: ReaColors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _Stars(rating: average.round(), size: 15),
                      const SizedBox(height: 6),
                      Text(
                        '$total ${tr('avis')}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: ReaColors.darkTextMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
              final distribution = Column(
                children: [
                  for (var stars = 5; stars >= 1; stars--)
                    _DistributionRow(
                      stars: stars,
                      count: counts[stars],
                      total: total,
                      onTap: () => onRating(stars),
                    ),
                ],
              );
              // Écran étroit ou grand texte : on empile les deux blocs.
              final stacked =
                  box.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(12) > 16;
              if (stacked) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    averageBlock,
                    const SizedBox(height: 14),
                    distribution,
                  ],
                );
              }
              return Row(
                children: [
                  averageBlock,
                  const SizedBox(width: 20),
                  Expanded(child: distribution),
                ],
              );
            },
          ),
          if (topTags.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(height: 1, color: ReaColors.darkRaised),
            const SizedBox(height: 14),
            Text(
              tr('Ce que vos clients apprécient'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: ReaColors.darkTextMuted,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in topTags.take(4))
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: ReaColors.yellow.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: ReaColors.yellow.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Text(
                      '${tr(_tagLabel(entry.key))} · ${entry.value}',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: ReaColors.yellow,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DistributionRow extends StatelessWidget {
  final int stars, count, total;
  final VoidCallback onTap;

  const _DistributionRow({
    required this.stars,
    required this.count,
    required this.total,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : count / total;
    return Semantics(
      button: count > 0,
      label: '$stars ${tr('étoiles')} : $count ${tr('avis')}',
      child: ExcludeSemantics(
        child: InkWell(
          onTap: count == 0 ? null : onTap,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(
                  width: 12,
                  child: Text(
                    '$stars',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ReaColors.darkTextSoft,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: Stack(
                      children: [
                        Container(height: 6, color: ReaColors.darkRaised),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: ratio),
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) => FractionallySizedBox(
                            widthFactor: value,
                            child: Container(
                              height: 6,
                              color: ReaColors.yellow,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 22,
                  child: Text(
                    '$count',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: ReaColors.darkTextMuted,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Filtres
// ─────────────────────────────────────────────────────────────────────────

class _FilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected
        ? ReaColors.black
        : (isDark ? ReaColors.darkTextSoft : ReaColors.textMuted);
    return Semantics(
      button: true,
      selected: selected,
      label: '${tr(label)}, $count',
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          // Zone tactile de 44 px autour d'une pastille visuelle compacte.
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minHeight: 36),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: selected
                    ? ReaColors.yellow
                    : (isDark ? ReaColors.darkCard : Colors.white),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: selected
                      ? ReaColors.yellow
                      : (isDark ? ReaColors.darkBorder : ReaColors.hairline),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tr(label),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: foreground,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$count',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? ReaColors.black.withValues(alpha: 0.55)
                          : ReaColors.textSubtle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// Carte d'avis
// ─────────────────────────────────────────────────────────────────────────

class _ReviewCard extends StatelessWidget {
  final Json review;
  final String? service;
  final bool isDark;

  const _ReviewCard({
    super.key,
    required this.review,
    required this.service,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final rating = _ReviewsPageState._number(review['rating']);
    final comment = '${review['comment'] ?? ''}'.trim();
    final tags = review['tags'] is List
        ? (review['tags'] as List).whereType<String>().toList()
        : <String>[];
    final muted = isDark ? ReaColors.darkTextMuted : ReaColors.textMuted;
    final accent = isDark ? ReaColors.yellow : ReaColors.accentInk;
    final serviceLabel = (service == null || service!.isEmpty)
        ? null
        : tr(serviceName(service));

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : ReaColors.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _RatingBadge(rating: rating),
              const SizedBox(width: 10),
              Flexible(
                flex: 3,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: _Stars(rating: rating, size: 15),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Text(
                  _relativeDate(review['created_at']),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: muted,
                  ),
                ),
              ),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              '« $comment »',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                height: 1.5,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
          ],
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in tags)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: ReaColors.yellow.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_rounded, size: 13, color: accent),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            tr(_tagLabel(tag)),
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                serviceLabel == null
                    ? Icons.verified_outlined
                    : Icons.content_cut_rounded,
                size: 14,
                color: muted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  serviceLabel == null
                      ? tr('Prestation vérifiée')
                      : '$serviceLabel · ${tr('Prestation vérifiée')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: muted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// « Aujourd'hui », « Hier », « Il y a 5 jours », puis la date complète.
  static String _relativeDate(dynamic value) {
    final date = DateTime.tryParse('${value ?? ''}')?.toLocal();
    if (date == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final days = today.difference(day).inDays;
    if (days <= 0) return tr('Aujourd’hui');
    if (days == 1) return tr('Hier');
    if (days < 7) return '${tr('Il y a')} $days ${tr('jours')}';
    if (days < 30) {
      final weeks = days ~/ 7;
      return '${tr('Il y a')} $weeks ${tr(weeks > 1 ? 'semaines' : 'semaine')}';
    }
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    return '$dd/$mm/${date.year}';
  }
}

class _RatingBadge extends StatelessWidget {
  final int rating;

  const _RatingBadge({required this.rating});

  @override
  Widget build(BuildContext context) {
    final color = rating >= 4
        ? ReaColors.success
        : rating == 3
        ? ReaColors.warning
        : ReaColors.error;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$rating,0',
        style: TextStyle(
          fontFamily: 'Montserrat',
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  final int rating;
  final double size;

  const _Stars({required this.rating, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: i <= rating
                ? ReaColors.yellow
                : ReaColors.yellow.withValues(alpha: 0.35),
          ),
      ],
    );
  }
}

String _tagLabel(String tag) => switch (tag) {
  'Ponctuel' => 'Ponctuel',
  'Soigné' => 'Travail soigné',
  'Propre' => 'Hygiène impeccable',
  'Aimable' => 'Très aimable',
  'Recommandé' => 'Je recommande',
  _ => tag,
};

// ─────────────────────────────────────────────────────────────────────────
// États : chargement, erreur, vide
// ─────────────────────────────────────────────────────────────────────────

class _ReviewsSkeleton extends StatelessWidget {
  const _ReviewsSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: const [
        ReaSkeletonPanel(height: 150, child: SizedBox.expand()),
        SizedBox(height: 16),
        Row(
          children: [
            ReaSkeleton(width: 72, height: 36, radius: 18),
            SizedBox(width: 8),
            ReaSkeleton(width: 64, height: 36, radius: 18),
            SizedBox(width: 8),
            ReaSkeleton(width: 64, height: 36, radius: 18),
          ],
        ),
        SizedBox(height: 14),
        ReaSkeletonPanel(height: 110, child: SizedBox.expand()),
        SizedBox(height: 10),
        ReaSkeletonPanel(height: 110, child: SizedBox.expand()),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final bool isDark;
  final Future<void> Function() onRetry;

  const _ErrorState({
    required this.message,
    required this.isDark,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 80, 24, 24),
      children: [
        Icon(
          Icons.cloud_off_rounded,
          size: 40,
          color: isDark ? ReaColors.darkTextMuted : ReaColors.textSubtle,
        ),
        const SizedBox(height: 12),
        Text(
          tr('Impossible de charger vos avis'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: isDark ? ReaColors.white : ReaColors.black,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            color: isDark ? ReaColors.darkTextMuted : ReaColors.textMuted,
          ),
        ),
        const SizedBox(height: 18),
        ReaButton(
          label: tr('Réessayer'),
          icon: Icons.refresh_rounded,
          height: 46,
          onPressed: onRetry,
        ),
      ],
    );
  }
}

class _EmptyReviews extends StatelessWidget {
  final bool isDark;
  final bool filtered;
  final VoidCallback onReset;

  const _EmptyReviews({
    required this.isDark,
    required this.filtered,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: ReaColors.yellow.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              filtered ? Icons.filter_alt_off_outlined : Icons.star_rounded,
              size: 30,
              color: isDark ? ReaColors.yellow : ReaColors.accentInk,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            tr(
              filtered
                  ? 'Aucun avis dans cette catégorie'
                  : 'Aucun avis pour le moment',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? ReaColors.white : ReaColors.black,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr(
              filtered ? 'Essayez un autre filtre pour voir vos autres avis.' : 'Après chaque prestation terminée, vos clients peuvent vous noter. Leurs avis apparaîtront ici.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              height: 1.45,
              color: isDark ? ReaColors.darkTextMuted : ReaColors.textMuted,
            ),
          ),
          if (filtered) ...[
            const SizedBox(height: 16),
            TextButton(
              onPressed: onReset,
              child: Text(tr('Voir tous les avis')),
            ),
          ],
        ],
      ),
    );
  }
}
