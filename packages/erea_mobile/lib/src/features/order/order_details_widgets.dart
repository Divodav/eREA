part of 'order_page_view.dart';

class _OrderSummary extends StatelessWidget {
  final Json order;
  final Json? location;
  final Json? salon;
  final bool professional;

  const _OrderSummary({
    required this.order,
    required this.location,
    required this.salon,
    required this.professional,
  });

  @override
  Widget build(BuildContext context) {
    final currency = '${order['currency']}';
    final night = num.tryParse('${order['night_surcharge']}') ?? 0;
    final total = num.tryParse('${order['estimated_price']}') ?? 0;
    final commission = num.tryParse('${order['commission_amount']}') ?? 0;
    final address = salon?['address']?.toString().trim().isNotEmpty == true
        ? '${salon!['address']}'
        : '${location?['address'] ?? ''}'.trim();
    final hours = _salonHours(salon);
    final clientMoves = order['travel_option'] == 'client_moves';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _OrderPageState._hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DÉTAILS',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: ReaColors.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  tr(serviceName(order['service_type'])),
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                tr(clientMoves ? 'Au salon' : 'À domicile'),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _OrderPageState._accentInk,
                ),
              ),
            ],
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: ReaColors.textMuted,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    address,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      height: 1.35,
                      color: ReaColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (hours != null) ...[
            const SizedBox(height: 4),
            Text(
              hours,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: ReaColors.textMuted,
              ),
            ),
          ],
          const Divider(height: 24, color: _OrderPageState._hairline),
          _Line('Prestation', money(order['base_price'], currency)),
          _Line('Déplacement', money(order['travel_price'], currency)),
          if (night > 0) _Line('Majoration de nuit', money(night, currency)),
          if (professional) ...[
            _Line('Commission eREA', money(commission, currency)),
            _Line(
              'Gain net',
              money(total - commission, currency),
              strong: true,
            ),
          ],
          const Divider(height: 22, color: _OrderPageState._hairline),
          if (MediaQuery.textScalerOf(context).scale(1) > 1.3)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(professional ? 'Montant client' : 'Total en espèces'),
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: ReaColors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  money(total, currency),
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: ReaColors.black,
                  ),
                ),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    tr(professional ? 'Montant client' : 'Total en espèces'),
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: ReaColors.textMuted,
                    ),
                  ),
                ),
                Text(
                  money(total, currency),
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: ReaColors.black,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String? _salonHours(Json? salon) {
    if (salon == null || salon['share_opening'] != true) return null;
    final hours = salon['hours'];
    if (hours is! Map || hours.isEmpty) return null;
    final now = DateTime.now().toUtc().add(const Duration(hours: 1));
    const days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    final day = hours[days[now.weekday - 1]];
    if (day is! Map) return null;
    if (day['open'] != true) return tr('Fermé aujourd’hui');
    final start = day['start'];
    final end = day['end'];
    if (start == null || end == null) return null;
    return '${tr('Ouvert')} · $start–$end';
  }
}

class _Line extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;

  const _Line(this.label, this.value, {this.strong = false});

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    if (largeText) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(label),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: ReaColors.textMuted,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
                color: ReaColors.black,
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              tr(label),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: ReaColors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
              color: ReaColors.black,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletedActions extends StatelessWidget {
  final Json order;

  const _CompletedActions({required this.order});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: () =>
            open(context, RequestPage(service: '${order['service_type']}')),
        child: Text(tr('Commander à nouveau')),
      ),
    );
  }
}

class _CancelledCard extends StatelessWidget {
  final Json order;

  const _CancelledCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final reason = '${order['cancel_reason'] ?? ''}'.trim();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ReaColors.errorLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ReaColors.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: ReaColors.error),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              reason.isEmpty
                  ? tr('Aucun montant ne vous a été débité.')
                  : '$reason\n${tr('Aucun montant ne vous a été débité.')}',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.45,
                color: Color(0xFF991B1B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SecondaryActions extends StatelessWidget {
  final Json order;
  final bool professional;
  final String status;

  const _SecondaryActions({
    required this.order,
    required this.professional,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final canCancel = ['pending', 'accepted'].contains(status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canCancel)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => open(
                context,
                CancelPage(
                  '${order['id']}',
                  professional: professional,
                  order: order,
                ),
              ),
              child: Text(
                tr(professional ? 'Annuler la course' : 'Annuler la commande'),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: ReaColors.textMuted,
                ),
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () =>
                open(context, DisputePage(orderId: '${order['id']}')),
            icon: const Icon(Icons.flag_outlined, size: 15),
            label: Text(
              tr('Signaler un problème'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: ReaColors.textMuted,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  final List<Json> events;

  const _Timeline({required this.events});

  @override
  Widget build(BuildContext context) {
    final sorted = [...events]
      ..sort((a, b) {
        final da = DateTime.tryParse('${a['created_at']}');
        final db = DateTime.tryParse('${b['created_at']}');
        if (da == null || db == null) return 0;
        return da.compareTo(db);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'CHRONOLOGIE',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
            color: ReaColors.textMuted,
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < sorted.length; i++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: const BoxDecoration(
                      color: ReaColors.yellow,
                      shape: BoxShape.circle,
                    ),
                  ),
                  if (i < sorted.length - 1)
                    Container(
                      width: 1,
                      height: 30,
                      color: _OrderPageState._hairline,
                    ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(statusName(sorted[i]['status'])),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        displayDate(sorted[i]['created_at']),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: ReaColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _InlineError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: ReaColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ReaColors.warning.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 16,
            color: ReaColors.warning,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              tr('Mise à jour impossible pour le moment.'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: Color(0xFF92400E),
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF92400E),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 48),
            ),
            child: Text(tr('Réessayer')),
          ),
        ],
      ),
    );
  }
}

/// Feuille d'informations qui glisse au-dessus de la carte.
class _OrderSheet extends StatelessWidget {
  final ScrollController controller;
  final List<Widget> children;

  const _OrderSheet({required this.controller, required this.children});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        children: [
          Center(
            child: Semantics(
              label: tr('Faire glisser pour voir les détails'),
              child: Container(
                width: 42,
                height: 5,
                margin: const EdgeInsets.only(top: 10, bottom: 14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF3F3F46)
                      : const Color(0xFFD9D5CC),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _OrderLoading extends StatelessWidget {
  const _OrderLoading();

  @override
  Widget build(BuildContext context) => const ReaSkeletonForm(
    fieldCount: 4,
    padding: EdgeInsets.fromLTRB(16, 14, 16, 28),
  );
}
