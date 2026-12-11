import 'package:flutter/material.dart';

import '../../domain.dart';
import '../../ui.dart';
import 'dispute_page.dart';

const _hideProWalletForPlay = bool.fromEnvironment('EREA_PRO_PLAY_NO_WALLET');

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPro = app(context).product == Product.pro;
    final configuredPhone = app(context).state.settings?['support_phone']
        ?.toString();
    final supportPhone = (configuredPhone == null || configuredPhone.isEmpty)
        ? '+243817947605'
        : configuredPhone;

    return Screen(
      'Aide et support',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF075E54), Color(0xFF128C7E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF128C7E).withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 7,
                                  color: Color(0xFF25D366),
                                ),
                                SizedBox(width: 5),
                                Text(
                                  'SUPPORT WHATSAPP',
                                  style: TextStyle(
                                    fontFamily: 'Montserrat',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  tr('Un problème ? Parlons-en.'),
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 20,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  tr(
                    'L’équipe eREA vous accompagne directement sur WhatsApp, à Kinshasa.',
                  ),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    height: 1.4,
                    color: Color(0xFFD1FAE5),
                  ),
                ),
                const SizedBox(height: 16),
                ReaButton(
                  label: tr('Discuter sur WhatsApp'),
                  icon: Icons.chat_bubble_outline_rounded,
                  height: 48,
                  customBackground: const Color(0xFF25D366),
                  customForeground: Colors.white,
                  onPressed: () => contact(context, supportPhone),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _ReportCard(
            isDark: isDark,
            onTap: () => open(context, const DisputePage()),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  tr('Questions fréquentes'),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
              ),
              Text(
                isPro ? tr('Espace Pro') : tr('Espace Client'),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? const Color(0xFFA1A1AA)
                      : ReaColors.textSubtle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _FaqGroup(
            isDark: isDark,
            faqs: isPro
                ? _hideProWalletForPlay
                      ? const [
                          (
                            'Pourquoi ne puis-je pas passer en Live ?',
                            'Pour activer votre disponibilité, votre identité doit être validée et votre position doit être activée. Si le bouton reste indisponible, réessayez ou contactez l’assistance eREA.',
                          ),
                          (
                            'Comment fonctionne la commission eREA ?',
                            'La commission de plateforme est calculée pour chaque prestation terminée. Son montant et ses modalités sont précisés dans les conditions professionnelles.',
                          ),
                        ]
                      : const [
                          (
                            'Pourquoi ne puis-je pas passer en Live ?',
                            'Le statut Live nécessite une identité validée (KYC), la localisation activée et un solde wallet suffisant. Vérifiez ces trois points depuis votre espace.',
                          ),
                          (
                            'Comment fonctionne la commission eREA ?',
                            'Le client règle la prestation en espèces. La commission eREA est prélevée sur votre wallet lorsque la prestation est terminée.',
                          ),
                          (
                            'Ma recharge Mobile Money est en attente',
                            'Une recharge peut prendre quelques instants. Ne relancez pas un deuxième paiement pendant la vérification.',
                          ),
                        ]
                : const [
                    (
                      'Comment se passe le paiement ?',
                      'Vous réglez directement le professionnel en espèces et en CDF, à la fin de la prestation. Aucun paiement n’est débité dans l’application.',
                    ),
                    (
                      'Le prix peut-il changer ?',
                      'Le montant du devis est celui affiché avant la commande. Toute modification doit être convenue avant la prestation.',
                    ),
                    (
                      'Que faire si le professionnel a du retard ?',
                      'Contactez-le sur WhatsApp dès que la commande est acceptée. Vous pouvez annuler gratuitement tant que la prestation n’a pas commencé.',
                    ),
                    (
                      'Où eREA est-il disponible ?',
                      'À Kinshasa, selon les professionnels disponibles autour de votre position.',
                    ),
                  ],
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              tr('eREA · Kinshasa'),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final bool isDark;
  final VoidCallback onTap;

  const _ReportCard({required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark ? ReaColors.darkCard : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? ReaColors.darkBorder : _HelpPage._hairline,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: ReaColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.flag_outlined,
                  color: ReaColors.error,
                  size: 19,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Signaler un problème'),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isDark ? ReaColors.white : ReaColors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr(
                        'Un incident pendant ou après une prestation ? Ouvrez un dossier.',
                      ),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        height: 1.35,
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : ReaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 19,
                color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaqGroup extends StatelessWidget {
  final bool isDark;
  final List<(String, String)> faqs;

  const _FaqGroup({required this.isDark, required this.faqs});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark ? ReaColors.darkCard : Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark ? ReaColors.darkBorder : _HelpPage._hairline,
          ),
        ),
        child: Column(
          children: [
            for (var i = 0; i < faqs.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: isDark ? ReaColors.darkBorder : _HelpPage._hairline,
                ),
              ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                tilePadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 1,
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 15),
                iconColor: isDark ? ReaColors.yellow : ReaColors.black,
                collapsedIconColor: isDark
                    ? const Color(0xFF9CA3AF)
                    : ReaColors.textMuted,
                title: Text(
                  tr(faqs[i].$1),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      tr(faqs[i].$2),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        height: 1.5,
                        color: isDark
                            ? const Color(0xFFD4D4D8)
                            : ReaColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HelpPage {
  static const _hairline = Color(0xFFE8E4DA);
}
