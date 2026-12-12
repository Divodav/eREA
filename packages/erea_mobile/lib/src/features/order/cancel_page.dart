import 'package:flutter/material.dart';

import '../../domain.dart';
import '../../ui.dart';

const _hideProWalletForPlay = bool.fromEnvironment('EREA_PRO_PLAY_NO_WALLET');

class CancelPage extends StatefulWidget {
  final String orderId;
  final bool professional;
  final Json order;

  const CancelPage(
    this.orderId, {
    super.key,
    required this.professional,
    required this.order,
  });

  @override
  State<CancelPage> createState() => _CancelPageState();
}

class _CancelPageState extends State<CancelPage> {
  final reason = TextEditingController();
  bool isCancelling = false;

  static const List<String> kClientReasons = [
    'Temps d’attente trop long',
    'Erreur d’adresse ou de repère',
    'Changement de programme',
    'Problème de monnaie',
    'Autre motif',
  ];

  static const List<String> kProReasons = [
    'Client injoignable par WhatsApp',
    'Embouteillage / distance trop grande',
    'Matériel / panne technique',
    'Autre motif impérieux',
  ];

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reasons = widget.professional ? kProReasons : kClientReasons;
    final rawSettings = widget.order['settings_snapshot'];
    final settings = rawSettings is Map
        ? Map<String, dynamic>.from(rawSettings)
        : <String, dynamic>{};
    final currency = '${widget.order['currency'] ?? 'CDF'}';
    final graceSeconds = int.tryParse('${settings['grace_seconds']}') ?? 180;
    const penaltyKey = 'penalty_cdf';
    final penalty = double.tryParse('${settings[penaltyKey]}') ?? 4000.0;
    final graceCondition = graceSeconds == 0
        ? 'dès l’acceptation'
        : 'après le délai de grâce de $graceSeconds secondes suivant l’acceptation';
    final cancellationNotice = widget.professional
        ? penalty > 0
              ? _hideProWalletForPlay
                    ? 'Si vous annulez $graceCondition, une pénalité de ${money(penalty, currency)} sera appliquée et 5 points seront retirés de votre score de fiabilité.'
                    : 'Si vous annulez $graceCondition, une pénalité de ${money(penalty, currency)} sera prélevée sur votre wallet et 5 points seront retirés de votre score de fiabilité.'
              : 'Si vous annulez $graceCondition, 5 points seront retirés de votre score de fiabilité.'
        : 'Vous pouvez annuler gratuitement tant que la prestation n’a pas commencé. Une fois commencée, contactez le support.';

    return Screen(
      widget.professional ? 'Annuler la prestation' : 'Annuler la commande',
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: widget.professional
                  ? ReaColors.error.withValues(alpha: isDark ? 0.16 : 0.1)
                  : ReaColors.info.withValues(alpha: isDark ? 0.16 : 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: widget.professional
                    ? ReaColors.error.withValues(alpha: 0.3)
                    : ReaColors.info.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  widget.professional
                      ? Icons.warning_amber_rounded
                      : Icons.info_outline_rounded,
                  color: widget.professional ? ReaColors.error : ReaColors.info,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tr(cancellationNotice),
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: widget.professional
                          ? (isDark
                                ? const Color(0xFFFCA5A5)
                                : const Color(0xFF991B1B))
                          : (isDark
                                ? const Color(0xFFBFDBFE)
                                : const Color(0xFF1E3A8A)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text(
            tr('Motif de l’annulation :'),
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: reasons.map((r) {
              final selected = reason.text == r;
              return ChoiceChip(
                label: Text(tr(r), style: const TextStyle(fontSize: 12)),
                selected: selected,
                selectedColor: ReaColors.yellow.withValues(alpha: 0.2),
                onSelected: (val) {
                  if (val) setState(() => reason.text = r);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          Field(
            widget.professional
                ? 'Précisez le motif (obligatoire)'
                : 'Commentaire ou précision (facultatif)',
            reason,
            lines: 3,
            requiredField: widget.professional,
          ),
          const SizedBox(height: 24),

          // Action sécurisée principale
          ReaButton(
            label: tr('Garder ma commande'),
            icon: Icons.check,
            onPressed: () => back(context),
          ),
          const SizedBox(height: 12),

          OutlinedButton(
            onPressed: isCancelling
                ? null
                : () async {
                    if (widget.professional && reason.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(tr('Veuillez indiquer un motif.')),
                        ),
                      );
                      return;
                    }
                    setState(() => isCancelling = true);
                    final result = await app(context).perform(
                      () => app(context).repository.rpc('cancel_order', {
                        'p_order': widget.orderId,
                        'p_reason': reason.text.trim(),
                      }),
                    );
                    if (mounted) setState(() => isCancelling = false);
                    if (result != null && context.mounted) back(context);
                  },
            style: OutlinedButton.styleFrom(
              foregroundColor: ReaColors.error,
              side: const BorderSide(color: ReaColors.error),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              tr(isCancelling ? 'Annulation…' : 'Confirmer l’annulation'),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
