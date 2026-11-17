import 'package:flutter/material.dart';

import '../../../domain.dart';
import '../../../ui.dart';

class ReviewsPage extends StatefulWidget {
  const ReviewsPage({super.key});

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  static const _hairline = Color(0xFFE8E4DA);
  static const _accent = Color(0xFF7A5200);
  static const _filters = [
    ('all', 'Tous'),
    ('5', '5 ★'),
    ('4', '4 ★'),
    ('low', '3 ★ et moins'),
  ];

  String filter = 'all';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Screen(
      'Avis clients',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                tr('Les retours de vos clients.'),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  color: isDark ? const Color(0xFFA1A1AA) : ReaColors.textMuted,
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 11, 16, 10),
              child: Row(
                children: [
                  for (final entry in _filters)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _FilterPill(
                        label: entry.$2,
                        selected: filter == entry.$1,
                        isDark: isDark,
                        onTap: () => setState(() => filter = entry.$1),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: RemoteList(
              key: ValueKey(filter),
              load: () => app(context).repository.rows(
                'reviews',
                field: 'pro_id',
                value: app(context).repository.uid,
              ),
              transform: (rows) => rows.where((review) {
                if (review['status'] != 'published') return false;
                final rating = _number(review['rating']);
                return switch (filter) {
                  '5' => rating == 5,
                  '4' => rating == 4,
                  'low' => rating <= 3,
                  _ => true,
                };
              }).toList(),
              emptyChild: _EmptyReviews(isDark: isDark, filter: filter),
              item: (context, review) =>
                  _ReviewCard(review: review, isDark: isDark),
            ),
          ),
        ],
      ),
    );
  }

  static int _number(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? ReaColors.yellow
              : (isDark ? ReaColors.darkCard : Colors.white),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? ReaColors.yellow
                : (isDark ? ReaColors.darkBorder : _ReviewsPageState._hairline),
          ),
        ),
        child: Text(
          tr(label),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? ReaColors.black
                : (isDark ? const Color(0xFFD4D4D8) : ReaColors.textMuted),
          ),
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Json review;
  final bool isDark;

  const _ReviewCard({required this.review, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final rating = _ReviewsPageState._number(review['rating']);
    final comment = '${review['comment'] ?? ''}'.trim();
    final tags = review['tags'] is List
        ? (review['tags'] as List).whereType<String>().toList()
        : <String>[];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : _ReviewsPageState._hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Stars(rating: rating),
              Text(
                '$rating/5',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDark ? ReaColors.yellow : _ReviewsPageState._accent,
                ),
              ),
              Text(
                displayDate(review['created_at']),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 9.5,
                  color: isDark
                      ? const Color(0xFF71717A)
                      : ReaColors.textSubtle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            comment.isEmpty ? tr('Aucun commentaire') : comment,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.45,
              fontStyle: comment.isEmpty ? FontStyle.italic : FontStyle.normal,
              color: comment.isEmpty
                  ? (isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted)
                  : (isDark ? ReaColors.white : ReaColors.black),
            ),
          ),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in tags)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: ReaColors.yellow.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      tr(_tagLabel(tag)),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? const Color(0xFFFCD34D)
                            : _ReviewsPageState._accent,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Divider(
            height: 1,
            color: isDark ? ReaColors.darkBorder : _ReviewsPageState._hairline,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.person_outline_rounded,
                size: 14,
                color: isDark ? const Color(0xFF71717A) : ReaColors.textSubtle,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  tr('Client eREA · Prestation terminée'),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9.5,
                    color: isDark
                        ? const Color(0xFF71717A)
                        : ReaColors.textSubtle,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _tagLabel(String tag) => switch (tag) {
    'Ponctuel' => 'Ponctuel',
    'Soigné' => 'Travail soigné',
    'Propre' => 'Hygiène impeccable',
    'Aimable' => 'Très aimable',
    'Recommandé' => 'Je recommande',
    _ => tag,
  };
}

class _Stars extends StatelessWidget {
  final int rating;

  const _Stars({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
            size: 16,
            color: ReaColors.yellow,
          ),
      ],
    );
  }
}

class _EmptyReviews extends StatelessWidget {
  final bool isDark;
  final String filter;

  const _EmptyReviews({required this.isDark, required this.filter});

  @override
  Widget build(BuildContext context) {
    final filtered = filter != 'all';
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
      children: [
        Icon(
          Icons.star_outline_rounded,
          size: 38,
          color: isDark ? const Color(0xFF52525B) : ReaColors.textSubtle,
        ),
        const SizedBox(height: 12),
        Text(
          tr(
            filtered
                ? 'Aucun avis dans cette catégorie'
                : 'Aucun avis pour le moment',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: isDark ? ReaColors.white : ReaColors.black,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          tr(
            filtered ? 'Essayez un autre filtre.' : 'Les avis de vos clients apparaîtront ici après une prestation terminée.',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.5,
            height: 1.4,
            color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
          ),
        ),
      ],
    );
  }
}
