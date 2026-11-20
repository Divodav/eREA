import 'package:flutter/material.dart';

import '../../../domain.dart';
import '../../../ui.dart';
import 'estimate_map_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  static const _hairline = Color(0xFFE8E4DA);
  static const _warmSurface = Color(0xFFF7F4EC);

  String filter = 'all';
  int page = 0, lastCount = 0, reloadToken = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pro = app(context).product == Product.pro;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final title = pro ? 'Historique' : 'Activité';
    final subtitle = pro
        ? 'Vos courses et prestations passées.'
        : 'Retrouvez vos prestations et commandes.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(title),
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                  color: isDark ? ReaColors.white : ReaColors.black,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                tr(subtitle),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Row(
            children: [
              _filterChip(
                context,
                key: 'all',
                label: 'Toutes',
                icon: Icons.history_rounded,
                isDark: isDark,
              ),
              const SizedBox(width: 8),
              _filterChip(
                context,
                key: 'completed',
                label: 'Terminées',
                icon: Icons.check_circle_outline_rounded,
                isDark: isDark,
              ),
              const SizedBox(width: 8),
              _filterChip(
                context,
                key: 'cancelled',
                label: 'Annulées',
                icon: Icons.cancel_outlined,
                isDark: isDark,
              ),
            ],
          ),
        ),
        Expanded(
          child: RemoteList(
            key: ValueKey('$filter:$page:$reloadToken'),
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
            empty: filter == 'completed'
                ? 'Vos prestations terminées apparaîtront ici.'
                : filter == 'cancelled'
                ? 'Aucune commande annulée pour le moment.'
                : 'Vos prestations et commandes apparaîtront ici.',
            emptyChild: _HistoryEmpty(
              filter: filter,
              isDark: isDark,
              onRefresh: () => setState(() {
                reloadToken++;
                lastCount = 0;
              }),
            ),
            item: (context, order) => _HistoryCard(
              order: order,
              isDark: isDark,
              // Seules les commandes en cours mènent au suivi sur la carte.
              onTap: activeOrder(order)
                  ? () => open(
                        context,
                        EstimateMapPage(
                          service:
                              '${order['service_type'] ?? 'coiffure_homme'}',
                          travel:
                              '${order['travel_option'] ?? 'pro_moves'}',
                          currency: '${order['currency'] ?? 'CDF'}',
                          orderId: '${order['id']}',
                        ),
                      )
                  : null,
            ),
          ),
        ),
        if (page > 0 || lastCount == 50)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: isDark ? ReaColors.darkBorder : _hairline,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: largeText
                  ? [
                      IconButton(
                        onPressed: page == 0
                            ? null
                            : () => setState(() {
                                page--;
                                lastCount = 0;
                              }),
                        tooltip: tr('Précédent'),
                        icon: const Icon(Icons.chevron_left, size: 20),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isDark ? ReaColors.darkCard : _warmSurface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${tr('Page')} ${page + 1}',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isDark ? ReaColors.white : ReaColors.black,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: lastCount < 50
                            ? null
                            : () => setState(() {
                                page++;
                                lastCount = 0;
                              }),
                        tooltip: tr('Suivant'),
                        icon: const Icon(Icons.chevron_right, size: 20),
                      ),
                    ]
                  : [
                      TextButton.icon(
                        onPressed: page == 0
                            ? null
                            : () => setState(() {
                                page--;
                                lastCount = 0;
                              }),
                        icon: const Icon(Icons.chevron_left, size: 18),
                        label: Text(tr('Précédent')),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isDark ? ReaColors.darkCard : _warmSurface,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${tr('Page')} ${page + 1}',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isDark ? ReaColors.white : ReaColors.black,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: lastCount < 50
                            ? null
                            : () => setState(() {
                                page++;
                                lastCount = 0;
                              }),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(tr('Suivant')),
                            const SizedBox(width: 2),
                            const Icon(Icons.chevron_right, size: 18),
                          ],
                        ),
                      ),
                    ],
            ),
          ),
      ],
    );
  }

  Widget _filterChip(
    BuildContext context, {
    required String key,
    required String label,
    required IconData icon,
    required bool isDark,
  }) {
    final active = filter == key;
    return Material(
      color: active
          ? ReaColors.yellow
          : (isDark ? ReaColors.darkCard : Colors.white),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: () => setState(() {
          filter = key;
          page = 0;
          lastCount = 0;
        }),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active
                  ? ReaColors.yellow
                  : (isDark ? ReaColors.darkBorder : _hairline),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 15,
                color: active
                    ? ReaColors.black
                    : (isDark ? const Color(0xFFD4D4D8) : ReaColors.textMuted),
              ),
              const SizedBox(width: 6),
              Text(
                tr(label),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active
                      ? ReaColors.black
                      : (isDark
                            ? const Color(0xFFD4D4D8)
                            : ReaColors.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryEmpty extends StatelessWidget {
  final String filter;
  final bool isDark;
  final VoidCallback onRefresh;

  const _HistoryEmpty({
    required this.filter,
    required this.isDark,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final title = switch (filter) {
      'completed' => 'Aucune prestation terminée',
      'cancelled' => 'Aucune annulation',
      _ => 'Aucune activité pour l’instant',
    };
    final message = switch (filter) {
      'completed' => 'Vos prestations terminées apparaîtront ici.',
      'cancelled' => 'Vos commandes annulées apparaîtront ici.',
      _ => 'Vos prestations et commandes apparaîtront ici.',
    };

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: ReaColors.yellow.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                filter == 'cancelled'
                    ? Icons.cancel_outlined
                    : filter == 'completed'
                    ? Icons.check_circle_outline_rounded
                    : Icons.history_rounded,
                color: isDark ? ReaColors.yellow : ReaColors.black,
                size: 30,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              tr(title),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              tr(message),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.4,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: Text(tr('Actualiser')),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final Json order;
  final bool isDark;
  final VoidCallback? onTap;

  const _HistoryCard({
    required this.order,
    required this.isDark,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final service = '${order['service_type']}';
    final status = '${order['status']}';
    final isHome = order['travel_option'] == 'pro_moves';
    final active = activeOrder(order);
    final cancelledReason = '${order['cancel_reason'] ?? ''}'.trim();
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return Material(
      color: isDark ? ReaColors.darkCard : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? ReaColors.darkBorder
                  : _HistoryPageState._hairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: ReaColors.yellow.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      _serviceIcon(service),
                      color: isDark ? ReaColors.yellow : ReaColors.black,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: largeText
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _serviceTitle(service, isDark),
                                        const SizedBox(height: 2),
                                        _price(order, isDark),
                                      ],
                                    )
                                  : Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _serviceTitle(service, isDark),
                                        ),
                                        const SizedBox(width: 8),
                                        _price(order, isDark),
                                      ],
                                    ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 5,
                          runSpacing: 3,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Icon(
                              isHome
                                  ? Icons.home_outlined
                                  : Icons.storefront_outlined,
                              size: 13,
                              color: isDark
                                  ? const Color(0xFF9CA3AF)
                                  : ReaColors.textMuted,
                            ),
                            Text(
                              tr(isHome ? 'À domicile' : 'Au salon'),
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11.5,
                                color: isDark
                                    ? const Color(0xFF9CA3AF)
                                    : ReaColors.textMuted,
                              ),
                            ),
                            Text(
                              '·',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: isDark
                                    ? const Color(0xFF71717A)
                                    : ReaColors.textSubtle,
                              ),
                            ),
                            Text(
                              displayDate(order['created_at']),
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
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
              if (status == 'cancelled' && cancelledReason.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  cancelledReason,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    color: isDark ? const Color(0xFFFCA5A5) : ReaColors.error,
                  ),
                ),
              ],
              const SizedBox(height: 11),
              Divider(
                height: 1,
                color: isDark
                    ? ReaColors.darkBorder
                    : _HistoryPageState._hairline,
              ),
              const SizedBox(height: 9),
              if (largeText)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusBadge(status),
                    const SizedBox(height: 7),
                    _detailLink(active, isDark),
                  ],
                )
              else
                Row(
                  children: [
                    StatusBadge(status),
                    const Spacer(),
                    _detailLink(active, isDark),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _serviceTitle(String service, bool isDark) {
    return Text(
      tr(serviceName(service)),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: isDark ? ReaColors.white : ReaColors.black,
      ),
    );
  }

  Widget _price(Json order, bool isDark) {
    return Text(
      money(order['estimated_price'], '${order['currency']}'),
      style: TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 14.5,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
        color: isDark ? ReaColors.white : ReaColors.black,
      ),
    );
  }

  Widget _detailLink(bool active, bool isDark) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          tr(active ? 'Suivre' : 'Détails'),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: isDark ? ReaColors.yellow : ReaColors.black,
          ),
        ),
        const SizedBox(width: 2),
        Icon(
          Icons.chevron_right_rounded,
          size: 17,
          color: isDark ? ReaColors.yellow : ReaColors.black,
        ),
      ],
    );
  }

  IconData _serviceIcon(String service) => switch (service) {
    'coiffure_homme' => Icons.content_cut,
    'nails' => Icons.back_hand_outlined,
    _ => Icons.brush_outlined,
  };
}
