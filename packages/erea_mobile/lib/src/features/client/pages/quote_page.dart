import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain.dart';
import '../../../ui.dart';
import '../../../order_page.dart';

class QuotePage extends StatefulWidget {
  final Json quote;
  const QuotePage(this.quote, {super.key});

  @override
  State<QuotePage> createState() => _QuotePageState();
}

class _QuotePageState extends State<QuotePage> {
  static const _warmSurface = ReaColors.warmSurface;
  static const _hairline = ReaColors.hairline;
  static const _accentInk = ReaColors.accentInk;

  bool isConfirming = false;
  bool _expired = false;
  late final DateTime _expiresAt;
  Timer? _expiryTimer;

  @override
  void initState() {
    super.initState();
    final rawExpiry = DateTime.tryParse('${widget.quote['expires_at']}');
    final createdAt = DateTime.tryParse('${widget.quote['created_at']}');
    _expiresAt =
        rawExpiry ??
        (createdAt ?? DateTime.now()).add(const Duration(seconds: 120));
    _expired = !_expiresAt.isAfter(DateTime.now());
    if (!_expired) {
      _expiryTimer = Timer(_expiresAt.difference(DateTime.now()), () {
        if (mounted) setState(() => _expired = true);
      });
    }
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (!_expiresAt.isAfter(DateTime.now())) {
      setState(() => _expired = true);
      return;
    }
    setState(() => isConfirming = true);
    final result = await app(context).perform(
      () =>
          app(context).repository
              .rpc('confirm_order', {'p_quote': widget.quote['id']}),
    );
    if (mounted) setState(() => isConfirming = false);
    if (result != null && mounted) {
      HapticFeedback.heavyImpact();
      Navigator.of(context).popUntil((route) => route.isFirst);
      open(context, OrderPage(result['id'] as String));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final quote = widget.quote;
    final nightSurcharge = num.tryParse('${quote['night_surcharge']}') ?? 0;
    final totalNum = num.tryParse('${quote['total']}') ?? 0;
    final isCdf = quote['currency'] == 'CDF';
    final roundedCdf = isCdf ? ((totalNum.toInt() + 499) ~/ 500) * 500 : null;
    final expired = _expired || !_expiresAt.isAfter(DateTime.now());
    final service = serviceName(quote['service_type']);
    final address = quote['address']?.toString().trim() ?? '';
    final atHome = quote['travel_option'] == 'pro_moves';

    return Screen(
      'Votre devis',
      child: ColoredBox(
        color: Colors.white,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _hairline),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.04),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'DEVIS EREA',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: ReaColors.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _ValidityPill(expired: expired, expiresAt: _expiresAt),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: ReaColors.yellow.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          quote['service_type'] == 'coiffure_homme'
                              ? Icons.content_cut
                              : quote['service_type'] == 'nails'
                              ? Icons.back_hand_outlined
                              : Icons.brush_outlined,
                          color: ReaColors.black,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr(service),
                              style: const TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              tr(atHome ? 'À domicile' : 'Au salon'),
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _accentInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (address.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: ReaColors.textMuted,
                        ),
                        const SizedBox(width: 5),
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
                  const Divider(height: 26, color: _hairline),
                  _PriceLine(
                    label: 'Prestation',
                    value: money(quote['base_price'], quote['currency']),
                  ),
                  _PriceLine(
                    label: 'Déplacement · ${quote['distance_km'] ?? 0} km',
                    value: money(quote['travel_price'], quote['currency']),
                  ),
                  if (nightSurcharge > 0) ...[
                    _PriceLine(
                      label: 'Majoration de nuit',
                      value: money(nightSurcharge, quote['currency']),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 2, bottom: 4),
                      child: Text(
                        'Heures de nuit : 22h–06h. Prime versée directement à l’artisan.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          height: 1.35,
                          color: ReaColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                  const Divider(height: 24, color: _hairline),
                  if (MediaQuery.textScalerOf(context).scale(1) > 1.3)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'TOTAL À RÉGLER',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: ReaColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _TotalBadge(quote: quote),
                      ],
                    )
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Expanded(
                          child: Text(
                            'TOTAL À RÉGLER',
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: ReaColors.textMuted,
                            ),
                          ),
                        ),
                        _TotalBadge(quote: quote),
                      ],
                    ),
                  if (roundedCdf != null && roundedCdf != totalNum.toInt()) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${tr('Arrondi conseillé')} : ${money(roundedCdf, 'CDF')}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: ReaColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (expired)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: ReaColors.errorLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: ReaColors.error.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.timer_off_outlined,
                      size: 19,
                      color: ReaColors.error,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        tr(
                          'Ce devis a expiré. Revenez à la carte pour recalculer le prix.',
                        ),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          height: 1.4,
                          color: Color(0xFF991B1B),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _warmSurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.payments_outlined, size: 19, color: _accentInk),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Paiement en espèces à la fin, directement auprès de l’artisan.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          height: 1.4,
                          color: ReaColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: Text(tr('Modifier le lieu ou la prestation')),
              style: TextButton.styleFrom(
                foregroundColor: ReaColors.black,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ],
        ),
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ReaButton(
            label: tr(
              expired
                  ? 'Devis expiré'
                  : isConfirming
                  ? 'Confirmation en cours…'
                  : 'Confirmer la commande',
            ),
            icon: expired || isConfirming ? null : Icons.check_circle_outline,
            isLoading: isConfirming,
            onPressed: expired || isConfirming ? null : _confirm,
          ),
          const SizedBox(height: 8),
          Text(
            tr(
              expired ? 'Recalculez le prix pour continuer.' : 'Annulation gratuite tant que la prestation n’a pas commencé.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: expired
                  ? ReaColors.error
                  : isDark
                  ? ReaColors.textSubtle
                  : ReaColors.textSubtle,
            ),
          ),
        ],
      ),
    );
  }
}

class _ValidityPill extends StatelessWidget {
  final bool expired;
  final DateTime expiresAt;

  const _ValidityPill({required this.expired, required this.expiresAt});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: expired
            ? ReaColors.error.withValues(alpha: 0.1)
            : ReaColors.yellow.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            expired ? Icons.timer_off_outlined : Icons.timer_outlined,
            size: 14,
            color: expired ? ReaColors.error : _QuotePageState._accentInk,
          ),
          const SizedBox(width: 5),
          if (expired)
            const Text(
              'Expiré',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: ReaColors.error,
              ),
            )
          else
            SizedBox(
              width: 46,
              child: Countdown(
                expiresAt.toIso8601String(),
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ReaColors.black,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PriceLine extends StatelessWidget {
  final String label;
  final String value;

  const _PriceLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    if (largeText) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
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
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: ReaColors.black,
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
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
          const SizedBox(width: 16),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: ReaColors.black,
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalBadge extends StatelessWidget {
  final Json quote;

  const _TotalBadge({required this.quote});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: ReaColors.yellow.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        money(quote['total'], quote['currency']),
        style: const TextStyle(
          fontFamily: 'Montserrat',
          fontSize: 24,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: ReaColors.black,
        ),
      ),
    );
  }
}
