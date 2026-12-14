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
    final tone = _Tone.of(context);
    final currency = '${order['currency']}';
    final night = num.tryParse('${order['night_surcharge']}') ?? 0;
    final total = num.tryParse('${order['estimated_price']}') ?? 0;
    final commission = num.tryParse('${order['commission_amount']}') ?? 0;
    final address = salon?['address']?.toString().trim().isNotEmpty == true
        ? '${salon!['address']}'
        : '${location?['address'] ?? ''}'.trim();
    final hours = _salonHours(salon);
    final clientMoves = order['travel_option'] == 'client_moves';
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tone.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tone.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('DÉTAILS'),
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: tone.muted,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                tr(serviceName(order['service_type'])),
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: tone.text,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: ReaColors.yellow.withValues(
                    alpha: tone.dark ? 0.18 : 0.22,
                  ),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  tr(clientMoves ? 'Au salon' : 'À domicile'),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: tone.accent,
                  ),
                ),
              ),
            ],
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_on_outlined, size: 16, color: tone.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    address,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      height: 1.35,
                      color: tone.muted,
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
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: tone.muted,
              ),
            ),
          ],
          Divider(height: 24, color: tone.border),
          _Line('Prestation', money(order['base_price'], currency)),
          _Line('Déplacement', money(order['travel_price'], currency)),
          if (night > 0) _Line('Majoration de nuit', money(night, currency)),
          if (professional) ...[
            _Line(
              'Montant payé par le client',
              money(total, currency),
              strong: true,
            ),
            _Line('Commission eREA', '− ${money(commission, currency)}'),
          ],
          Divider(height: 22, color: tone.border),
          _TotalLine(
            label: tr(professional ? 'Votre gain net' : 'Total en espèces'),
            value: money(professional ? total - commission : total, currency),
            stacked: largeText,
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

class _TotalLine extends StatelessWidget {
  final String label;
  final String value;
  final bool stacked;

  const _TotalLine({
    required this.label,
    required this.value,
    required this.stacked,
  });

  @override
  Widget build(BuildContext context) {
    final tone = _Tone.of(context);
    final labelText = Text(
      label,
      style: TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: tone.muted,
      ),
    );
    final valueText = Text(
      value,
      style: TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: tone.text,
      ),
    );
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [labelText, const SizedBox(height: 4), valueText],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: labelText),
        const SizedBox(width: 12),
        valueText,
      ],
    );
  }
}

class _Line extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;

  const _Line(this.label, this.value, {this.strong = false});

  @override
  Widget build(BuildContext context) {
    final tone = _Tone.of(context);
    final labelStyle = TextStyle(
      fontFamily: 'Inter',
      fontSize: 13,
      color: tone.muted,
    );
    final valueStyle = TextStyle(
      fontFamily: 'Inter',
      fontSize: 13,
      fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
      color: tone.text,
    );
    if (MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr(label), style: labelStyle),
            const SizedBox(height: 1),
            Text(value, style: valueStyle),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(tr(label), style: labelStyle)),
          const SizedBox(width: 14),
          Text(value, style: valueStyle),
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
      child: TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: _Tone.of(context).accent),
        onPressed: () =>
            open(context, RequestPage(service: '${order['service_type']}')),
        icon: const Icon(Icons.replay_rounded, size: 18),
        label: Text(tr('Commander à nouveau')),
      ),
    );
  }
}

class _CancelledCard extends StatelessWidget {
  final Json order;

  const _CancelledCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final tone = _Tone.of(context);
    final reason = '${order['cancel_reason'] ?? ''}'.trim();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tone.tint(ReaColors.error, ReaColors.errorLight),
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
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                height: 1.45,
                color: tone.dark
                    ? const Color(0xFFFCA5A5)
                    : const Color(0xFF991B1B),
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
    final tone = _Tone.of(context);
    final canCancel = ['pending', 'accepted'].contains(status);
    final style = TextButton.styleFrom(
      foregroundColor: tone.muted,
      minimumSize: const Size(0, 44),
    );
    return Wrap(
      spacing: 4,
      children: [
        if (canCancel)
          TextButton.icon(
            style: style,
            onPressed: () => open(
              context,
              CancelPage(
                '${order['id']}',
                professional: professional,
                order: order,
              ),
            ),
            icon: const Icon(Icons.close_rounded, size: 16),
            label: Text(
              tr(professional ? 'Annuler la course' : 'Annuler la commande'),
              style: const TextStyle(fontFamily: 'Inter', fontSize: 13),
            ),
          ),
        TextButton.icon(
          style: style,
          onPressed: () =>
              open(context, DisputePage(orderId: '${order['id']}')),
          icon: const Icon(Icons.flag_outlined, size: 16),
          label: Text(
            tr('Signaler un problème'),
            style: const TextStyle(fontFamily: 'Inter', fontSize: 13),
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
    final tone = _Tone.of(context);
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
        Text(
          tr('CHRONOLOGIE'),
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
            color: tone.muted,
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < sorted.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      Expanded(child: Container(width: 1, color: tone.border)),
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
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: tone.text,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          displayDate(sorted[i]['created_at']),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: tone.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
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
    final tone = _Tone.of(context);
    final ink = tone.dark ? const Color(0xFFFDBA74) : const Color(0xFF92400E);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
              style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: ink),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: ink,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 44),
            ),
            child: Text(tr('Réessayer')),
          ),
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
