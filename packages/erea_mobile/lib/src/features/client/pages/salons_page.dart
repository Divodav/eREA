import 'package:flutter/material.dart';

import '../../../domain.dart';
import '../../../ui.dart';

class SalonsPage extends StatefulWidget {
  final String service, currency;
  const SalonsPage({super.key, required this.service, required this.currency});

  @override
  State<SalonsPage> createState() => _SalonsPageState();
}

class _SalonsPageState extends State<SalonsPage> {
  final searchController = TextEditingController();
  String filter = 'all';
  String query = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Screen(
      'Salons partenaires',
      child: Column(
        children: [
          // Barre de recherche par nom ou commune
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: searchController,
              onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: tr('Rechercher un salon ou une commune…'),
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          searchController.clear();
                          setState(() => query = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: isDark ? ReaColors.darkCard : const Color(0xFFF3F4F6),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Puces de filtre
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                _filterChip('all', 'Tous les salons'),
                const SizedBox(width: 8),
                _filterChip('open', 'Ouverts maintenant'),
              ],
            ),
          ),
          const SizedBox(height: 4),

          // Liste des Salons
          Expanded(
            child: RemoteList(
              load: () async {
                final result =
                    await app(context).repository.rpc('discover_salons', {
                  'p_service': widget.service,
                  'p_currency': widget.currency,
                });
                var list = (result as List)
                    .map((v) => Json.from(v as Map))
                    .toList();

                if (query.isNotEmpty) {
                  list = list.where((s) {
                    final name = s['name']?.toString().toLowerCase() ?? '';
                    final addr = s['address']?.toString().toLowerCase() ?? '';
                    return name.contains(query) || addr.contains(query);
                  }).toList();
                }

                if (filter == 'open') {
                  list = list.where((s) => s['available'] == true).toList();
                }

                return list;
              },
              empty: query.isNotEmpty
                  ? 'Aucun salon ne correspond à votre recherche.'
                  : 'Aucun salon partenaire disponible pour ce service actuellement.',
              item: (context, s) => _salonCard(context, s, isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String key, String label) {
    final active = filter == key;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => setState(() => filter = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? ReaColors.yellow
              : (isDark ? const Color(0xFF222226) : const Color(0xFFF3F4F6)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active
                ? ReaColors.yellow
                : (isDark ? ReaColors.darkBorder : ReaColors.greyBorder),
          ),
        ),
        child: Text(
          tr(label),
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active
                ? ReaColors.black
                : (isDark ? const Color(0xFFD4D4D8) : ReaColors.textMuted),
          ),
        ),
      ),
    );
  }

  Widget _salonCard(BuildContext context, Json s, bool isDark) {
    final isOpen = s['available'] == true;
    final photos = (s['photos'] as List?) ?? [];

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E22) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '${s['name']}',
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.verified,
                          size: 16,
                          color: ReaColors.yellow,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: ReaColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${s['address']}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? const Color(0xFF9CA3AF)
                                  : ReaColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isOpen
                      ? ReaColors.success.withValues(alpha: 0.15)
                      : const Color(0xFF6B7280).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isOpen ? ReaColors.success : const Color(0xFF6B7280),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      tr(isOpen ? 'Ouvert' : 'Fermé'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isOpen ? ReaColors.success : const Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Galerie de photos du salon
          if (photos.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 115,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final p = photos[idx];
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      app(context)
                          .repository
                          .db
                          .storage
                          .from('salons')
                          .getPublicUrl('$p'),
                      width: 160,
                      height: 115,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 160,
                        height: 115,
                        color: isDark
                            ? const Color(0xFF28282E)
                            : const Color(0xFFE5E7EB),
                        child: const Icon(
                          Icons.storefront_outlined,
                          color: ReaColors.textMuted,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Ligne Note + Tarif
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.star, size: 16, color: ReaColors.yellow),
                  const SizedBox(width: 4),
                  Text(
                    s['rating'] == null
                        ? tr('Nouveau salon')
                        : '${s['rating']} (${s['review_count']} avis)',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Text(
                    tr('Dès '),
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? const Color(0xFF9CA3AF)
                          : ReaColors.textMuted,
                    ),
                  ),
                  Text(
                    money(s['base_price'], widget.currency),
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: ReaColors.yellow,
                    ),
                  ),
                ],
              ),
            ],
          ),

          if (s['hours'] != null) ...[
            const SizedBox(height: 6),
            Text(
              '${s['hours']}',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? const Color(0xFF71717A) : ReaColors.textSubtle,
              ),
            ),
          ],
          const SizedBox(height: 14),

          ReaButton(
            label: tr(isOpen ? 'Sélectionner ce salon' : 'Actuellement fermé'),
            icon: isOpen ? Icons.check_circle_outline : Icons.schedule,
            isSecondary: !isOpen,
            onPressed: isOpen ? () => Navigator.pop(context, s) : null,
          ),
        ],
      ),
    );
  }
}
