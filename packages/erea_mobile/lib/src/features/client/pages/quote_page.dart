import 'package:flutter/material.dart';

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
  bool isConfirming = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final quote = widget.quote;
    final nightSurcharge = num.tryParse('${quote['night_surcharge']}') ?? 0;
    final totalNum = num.tryParse('${quote['total']}') ?? 0;
    final isCdf = quote['currency'] == 'CDF';
    final roundedCdf = isCdf ? ((totalNum.toInt() + 499) ~/ 500) * 500 : null;
    final createdAt =
        DateTime.tryParse('${quote['created_at']}') ?? DateTime.now();
    final expiresAt =
        createdAt.add(const Duration(seconds: 120)).toIso8601String();

    return Screen(
      'Récapitulatif de la commande',
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        children: [
          // Carte Ticket de Caisse Stylisée
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E22) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      tr('DEVIS OFFICIEL eREA'),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : ReaColors.textMuted,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: ReaColors.yellow.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        tr(
                          quote['travel_option'] == 'pro_moves'
                              ? 'À domicile'
                              : 'Au salon',
                        ),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: ReaColors.yellow,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: ReaColors.yellow.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        quote['service_type'] == 'coiffure_homme'
                            ? Icons.content_cut
                            : quote['service_type'] == 'nails'
                                ? Icons.back_hand_outlined
                                : Icons.brush_outlined,
                        color: ReaColors.yellow,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr(serviceName(quote['service_type'])),
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            quote['address']?.toString() ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? const Color(0xFF9CA3AF)
                                  : ReaColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 28),

                Detail(
                  'Prestation (prix de base)',
                  money(quote['base_price'], quote['currency']),
                ),
                Detail(
                  'Déplacement (${quote['distance_km']} km)',
                  money(quote['travel_price'], quote['currency']),
                ),
                if (nightSurcharge > 0) ...[
                  Detail(
                    'Majoration de nuit (+25 %)',
                    money(quote['night_surcharge'], quote['currency']),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      tr('Heures de nuit (22h–06h) : prime directe pour la sécurité de votre artisan.'),
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : ReaColors.textMuted,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
                const Divider(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('TOTAL À RÉGLER'),
                          style: const TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          tr('Paiement direct en espèces'),
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? const Color(0xFF9CA3AF)
                                : ReaColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      money(quote['total'], quote['currency']),
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: ReaColors.yellow,
                      ),
                    ),
                  ],
                ),
                if (roundedCdf != null && roundedCdf != totalNum.toInt()) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF26262B)
                          : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tr('Arrondi conseillé (espèces) :'),
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFFD4D4D8)
                                : ReaColors.textMuted,
                          ),
                        ),
                        Text(
                          money(roundedCdf, 'CDF'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ReaColors.yellow,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Compte à rebours de validité du devis (120 secondes)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E22) : const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? ReaColors.darkBorder : const Color(0xFFFCD34D),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.timer_outlined,
                  size: 20,
                  color: ReaColors.yellow,
                ),
                const SizedBox(width: 8),
                Text(
                  tr('Tarif garanti pendant : '),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: isDark ? Colors.white : const Color(0xFF78350F),
                  ),
                ),
                Countdown(expiresAt),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Encart d'information espèces
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E22) : const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: ReaColors.yellow.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.payments_outlined,
                    color: ReaColors.yellow,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Règlement 100% en espèces'),
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(
                          'Vous ne payez rien en ligne. Donnez le montant exact directement à l’artisan après vérification de votre coiffure ou soin.',
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? const Color(0xFFD4D4D8)
                              : ReaColors.textMuted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ReaButton(
            label: tr(isConfirming ? 'Confirmation en cours…' : 'Confirmer la commande'),
            icon: isConfirming ? null : Icons.check_circle_outline,
            isLoading: isConfirming,
            onPressed: isConfirming
                ? null
                : () async {
                    setState(() => isConfirming = true);
                    final result = await app(context).perform(
                      () => app(context).repository.rpc(
                        'confirm_order',
                        {'p_quote': quote['id']},
                      ),
                    );
                    if (mounted) setState(() => isConfirming = false);
                    if (result != null && context.mounted) {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                      open(context, OrderPage(result['id'] as String));
                    }
                  },
          ),
          const SizedBox(height: 8),
          Text(
            tr('Annulation gratuite avant la prise en charge par le prestataire'),
            style: TextStyle(
              fontSize: 11,
              color: isDark ? const Color(0xFF71717A) : ReaColors.textSubtle,
            ),
          ),
        ],
      ),
    );
  }
}
