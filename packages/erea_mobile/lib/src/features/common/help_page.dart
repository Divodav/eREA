import 'package:flutter/material.dart';

import '../../domain.dart';
import '../../ui.dart';
import 'dispute_page.dart';

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPro = app(context).product == Product.pro;
    final supportPhone =
        app(context).state.settings?['support_phone']?.toString() ??
            '+243890000000';

    return Screen(
      'Aide et support',
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        children: [
          // Carte WhatsApp Support Officiel
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF075E54), Color(0xFF128C7E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF128C7E).withValues(alpha: 0.3),
                  blurRadius: 12,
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.circle, size: 8, color: Color(0xFF25D366)),
                          SizedBox(width: 5),
                          Text(
                            'SUPPORT DIRECT KINSHASA',
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chat, color: Colors.white, size: 22),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  tr('Besoin d’aide immédiate ?'),
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tr(
                    'Notre équipe support à Kinshasa vous répond directement sur WhatsApp 7j/7.',
                  ),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    color: Color(0xFFE0F2FE),
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 16),
                ReaButton(
                  label: tr('Discuter sur WhatsApp'),
                  icon: Icons.chat_bubble_outline,
                  customBackground: const Color(0xFF25D366),
                  customForeground: Colors.white,
                  onPressed: () => contact(context, supportPhone),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          Text(
            tr('Foire aux questions'),
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? ReaColors.white : ReaColors.black,
            ),
          ),
          const SizedBox(height: 12),

          if (!isPro) ...[
            _faqTile(
              'Comment se passe le paiement ?',
              'Vous ne payez rien sur l’application ! Vous réglez directement le montant exact affiché en espèces (Francs Congolais ou Dollars) à l’artisan à la fin de votre coiffure ou soin.',
              isDark,
            ),
            _faqTile(
              'Le prix peut-il augmenter pendant la prestation ?',
              'Non, absolument pas. Le prix annoncé sur le devis eREA est fixe et garanti. Il comprend la prestation de base, les frais kilométriques réels et l’éventuelle majoration de nuit (22h–06h).',
              isDark,
            ),
            _faqTile(
              'Que faire si mon artisan a du retard ?',
              'Vous pouvez contacter directement votre artisan par WhatsApp dès que votre commande est acceptée. Si le retard est trop important, vous pouvez annuler votre commande gratuitement en un tap.',
              isDark,
            ),
            _faqTile(
              'Dans quelles communes de Kinshasa le service est-il disponible ?',
              'eREA couvre les 24 communes de Kinshasa (Gombe, Ngaliema, Limete, Bandalungwa, Kasa-Vubu, Kintambo, Lemba, Matete, etc.). Les artisans les plus proches de vous sont proposés en priorité.',
              isDark,
            ),
          ] else ...[
            _faqTile(
              'Pourquoi ne puis-je pas passer en Live ?',
              'Pour passer en statut Live, vos documents d’identité (KYC) doivent être validés par nos administrateurs, votre localisation GPS activée et le solde de votre wallet au-dessus du minimum requis.',
              isDark,
            ),
            _faqTile(
              'Comment fonctionne la commission eREA ?',
              'Vous encaissez 100% du montant de la course en espèces auprès du client. La commission eREA (20%) est automatiquement déduite de votre solde Wallet rechargé au préalable par Mobile Money.',
              isDark,
            ),
            _faqTile(
              'Mon paiement de recharge Wallet est en attente',
              'Les recharges Mobile Money (M-Pesa, Orange Money, Airtel, Afrimoney) prennent généralement de quelques secondes à 2 minutes. Ne relancez pas de deuxième paiement pendant la vérification.',
              isDark,
            ),
          ],
          const SizedBox(height: 16),

          // Ouvrir un litige
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E22) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: ReaColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.flag_outlined,
                  color: ReaColors.error,
                  size: 20,
                ),
              ),
              title: Text(
                tr('Signaler un litige'),
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                tr('Un incident lors d’une prestation ? Ouvrez un dossier.'),
                style: TextStyle(
                  fontSize: 12,
                  color: isDark
                      ? const Color(0xFF9CA3AF)
                      : ReaColors.textMuted,
                ),
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14),
              onTap: () => open(context, const DisputePage()),
            ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _faqTile(String question, String answer, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E22) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
        ),
      ),
      child: ExpansionTile(
        shape: Border.all(color: Colors.transparent),
        collapsedShape: Border.all(color: Colors.transparent),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        title: Text(
          tr(question),
          style: const TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              tr(answer),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                height: 1.45,
                color: isDark ? const Color(0xFFD4D4D8) : ReaColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
