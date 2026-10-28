import 'package:flutter/material.dart';

import '../../../domain.dart';
import '../../../ui.dart';
import '../../../order_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  String filter = 'all';
  int page = 0, lastCount = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // Onglets de filtre avec style moderne
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          decoration: BoxDecoration(
            color: isDark ? ReaColors.black : ReaColors.grey,
          ),
          child: Row(
            children: [
              _chip('all', 'Toutes'),
              const SizedBox(width: 8),
              _chip('completed', 'Terminées'),
              const SizedBox(width: 8),
              _chip('cancelled', 'Annulées'),
            ],
          ),
        ),

        Expanded(
          child: RemoteList(
            key: ValueKey('$filter:$page'),
            fallback: page == 0
                ? app(context).state.orders
                    .where((o) => filter == 'all' || o['status'] == filter)
                    .toList()
                : const [],
            load: () async {
              final requestedPage = page, requestedFilter = filter;
              final rows = await app(context).repository.history(
                size: 50,
                offset: page * 50,
                status: filter == 'all' ? null : filter,
              );
              if (mounted &&
                  requestedPage == page &&
                  requestedFilter == filter) {
                setState(() => lastCount = rows.length);
              }
              return rows;
            },
            empty: 'Vos prestations apparaîtront ici.',
            item: (context, o) {
              final isHome = o['travel_option'] == 'pro_moves';
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E22) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color:
                          Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: InkWell(
                  onTap: () => open(context, OrderPage(o['id'])),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: ReaColors.yellow.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              o['service_type'] == 'coiffure_homme'
                                  ? Icons.content_cut
                                  : o['service_type'] == 'nails'
                                      ? Icons.back_hand_outlined
                                      : Icons.brush_outlined,
                              color: ReaColors.yellow,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        tr(serviceName(o['service_type'])),
                                        style: const TextStyle(
                                          fontFamily: 'Montserrat',
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      money(
                                        o['estimated_price'],
                                        o['currency'],
                                      ),
                                      style: const TextStyle(
                                        fontFamily: 'Montserrat',
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14.5,
                                        color: ReaColors.yellow,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      isHome
                                          ? Icons.home_outlined
                                          : Icons.storefront_outlined,
                                      size: 13,
                                      color: ReaColors.textMuted,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      tr(isHome ? 'À domicile' : 'Au salon'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark
                                            ? const Color(0xFF9CA3AF)
                                            : ReaColors.textMuted,
                                      ),
                                    ),
                                    const Text(' · ',
                                        style: TextStyle(
                                            color: ReaColors.textMuted)),
                                    Text(
                                      displayDate(o['created_at']),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: isDark
                                            ? const Color(0xFF71717A)
                                            : ReaColors.textSubtle,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          StatusBadge(o['status']),
                          Row(
                            children: [
                              Text(
                                tr('Détails'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: ReaColors.yellow,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.chevron_right,
                                size: 16,
                                color: ReaColors.yellow,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Pagination
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: page == 0
                    ? null
                    : () => setState(() {
                          page--;
                          lastCount = 0;
                        }),
                child: Text(tr('Précédent')),
              ),
              Text(
                '${tr('Page')} ${page + 1}',
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              TextButton(
                onPressed: lastCount < 50
                    ? null
                    : () => setState(() {
                          page++;
                          lastCount = 0;
                        }),
                child: Text(tr('Suivant')),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _chip(String key, String label) {
    final active = filter == key;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => setState(() {
        filter = key;
        page = 0;
        lastCount = 0;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active
              ? ReaColors.yellow
              : (isDark ? const Color(0xFF222226) : const Color(0xFFF3F4F6)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active
                ? ReaColors.yellow
                : (isDark ? ReaColors.darkBorder : ReaColors.greyBorder),
            width: 1,
          ),
        ),
        child: Text(
          tr(label),
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active
                ? ReaColors.black
                : (isDark ? const Color(0xFFD4D4D8) : ReaColors.textMuted),
          ),
        ),
      ),
    );
  }
}
