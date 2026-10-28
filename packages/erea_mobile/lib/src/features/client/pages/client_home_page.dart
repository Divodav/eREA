import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../controller.dart';
import '../../../domain.dart';
import '../../../ui.dart';
import '../../../order_page.dart';
import 'request_page.dart';
import 'salons_page.dart';

class ClientHome extends StatefulWidget {
  const ClientHome({super.key});

  @override
  State<ClientHome> createState() => _ClientHomeState();
}

class _ClientHomeState extends State<ClientHome> {
  String selectedCommune = 'Kinshasa';

  static const List<String> kKinshasaCommunes = [
    'Toutes',
    'Gombe',
    'Ngaliema',
    'Limete',
    'Bandalungwa',
    'Kasa-Vubu',
    'Kintambo',
    'Lingwala',
    'Barumbu',
    'Lemba',
    'Matete',
    'Mont-Ngafula',
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<AppController, AppState>(
      builder: (context, state) {
        final firstName =
            state.profile?['full_name']?.toString().split(' ').first ?? '';

        return RefreshIndicator(
          onRefresh: () => app(context).refresh(forceWait: true),
          color: ReaColors.yellow,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            children: [
            // Commande active en cours (Bannière interactive prioritaire)
            if (state.currentOrder != null) ...[
              GestureDetector(
                onTap: () => open(context, OrderPage(state.currentOrder!['id'])),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: ReaColors.yellow.withValues(alpha: isDark ? 0.16 : 0.12),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: ReaColors.yellow.withValues(alpha: 0.6),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: ReaColors.yellow.withValues(alpha: 0.18),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: const BoxDecoration(
                          color: ReaColors.yellow,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.radar_rounded,
                          color: ReaColors.black,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: ReaColors.success,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  tr('COMMANDE EN COURS'),
                                  style: const TextStyle(
                                    fontFamily: 'Montserrat',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                    color: ReaColors.yellow,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              tr(statusName(state.currentOrder!['status'])),
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isDark ? ReaColors.white : ReaColors.black,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tr('Touchez pour suivre en direct sur la carte'),
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? const Color(0xFFD4D4D8)
                                    : ReaColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: ReaColors.yellow,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.arrow_forward,
                          size: 16,
                          color: ReaColors.black,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
            ],

            // En-tête Salutation & Ville
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tr('Bonjour')}${firstName.isNotEmpty ? ', $firstName' : ''} 👋',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: isDark ? ReaColors.white : ReaColors.black,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 14,
                            color: ReaColors.yellow,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Kinshasa · 24 Communes desservies',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              color: isDark
                                  ? const Color(0xFF9CA3AF)
                                  : ReaColors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => open(
                    context,
                    const SalonsPage(service: 'coiffure_homme', currency: 'CDF'),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? ReaColors.darkCard : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? ReaColors.darkBorder
                            : ReaColors.greyBorder,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.storefront_outlined,
                          size: 16,
                          color: ReaColors.yellow,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tr('Salons'),
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isDark ? ReaColors.white : ReaColors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Filtre rapide Communes de Kinshasa
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: kKinshasaCommunes.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final commune = kKinshasaCommunes[index];
                  final isSelected = selectedCommune == commune;
                  return GestureDetector(
                    onTap: () => setState(() => selectedCommune = commune),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? ReaColors.yellow
                            : (isDark
                                ? const Color(0xFF222226)
                                : const Color(0xFFF3F4F6)),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isSelected
                              ? ReaColors.yellow
                              : (isDark
                                  ? ReaColors.darkBorder
                                  : ReaColors.greyBorder),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        commune,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? ReaColors.black
                              : (isDark
                                  ? const Color(0xFFD4D4D8)
                                  : ReaColors.textMuted),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 22),

            // Titre section Services
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr('Réserver une prestation'),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                Text(
                  tr('Prix garanti'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ReaColors.yellow,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 3 Cartes de Service Premium
            Row(
              children: [
                Expanded(
                  child: ReaServiceCard(
                    title: tr('Coiffure\nhomme'),
                    subtitle: 'Dès 10 000 FC',
                    icon: Icons.content_cut,
                    isSelected: false,
                    onTap: state.currentOrder != null
                        ? () {}
                        : () => open(
                              context,
                              const RequestPage(service: 'coiffure_homme'),
                            ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ReaServiceCard(
                    title: tr('Nails\nmanucure'),
                    subtitle: 'Dès 15 000 FC',
                    icon: Icons.back_hand_outlined,
                    isSelected: false,
                    onTap: state.currentOrder != null
                        ? () {}
                        : () => open(
                              context,
                              const RequestPage(service: 'nails'),
                            ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ReaServiceCard(
                    title: tr('Make-up\nbeauté'),
                    subtitle: 'Dès 30 000 FC',
                    icon: Icons.brush_outlined,
                    isSelected: false,
                    onTap: state.currentOrder != null
                        ? () {}
                        : () => open(
                              context,
                              const RequestPage(service: 'makeup'),
                            ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Bannière Express Domicile Kinshasa avec style haut de gamme
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF141416), Color(0xFF27272A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? const Color(0xFF333339) : Colors.transparent,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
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
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: ReaColors.yellow.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'EXPRESS KINSHASA · 24 COMMUNES',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: ReaColors.yellow,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const Row(
                        children: [
                          Icon(Icons.shield_outlined, size: 14, color: ReaColors.yellow),
                          SizedBox(width: 4),
                          Text(
                            '100% Vérifié',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFD4D4D8),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('Un artisan certifié chez vous ou au salon'),
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      'Tarif kilométrique transparent, sans frais cachés. Réglez en espèces directement à la fin.',
                    ),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: Color(0xFFA1A1AA),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ReaButton(
                          label: tr('Commander à domicile'),
                          icon: Icons.home_outlined,
                          height: 44,
                          onPressed: state.currentOrder != null
                              ? null
                              : () => open(
                                    context,
                                    const RequestPage(service: 'coiffure_homme'),
                                  ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () => open(
                          context,
                          const SalonsPage(
                            service: 'coiffure_homme',
                            currency: 'CDF',
                          ),
                        ),
                        icon: const Icon(Icons.storefront_outlined, size: 16),
                        label: Text(tr('Salons')),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF4B5563)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Carte Interactive des Professionnels autour de vous
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr('Artisans actifs autour de vous'),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: ReaColors.success.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: ReaColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Text(
                        'En direct',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: ReaColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const EreaMap(label: 'La beauté près de vous à Kinshasa'),
            const SizedBox(height: 22),

            // 3 Étapes "Comment ça marche"
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E22) : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Comment fonctionne eREA ?'),
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? ReaColors.white : ReaColors.black,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _stepRow(
                    step: '1',
                    title: 'Choisissez votre service et votre lieu',
                    subtitle: 'À domicile ou dans un salon partenaire à Kinshasa.',
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),
                  _stepRow(
                    step: '2',
                    title: 'Devis instantané garanti',
                    subtitle: 'Prix fixe calculé à la distance. Pas de surprise.',
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),
                  _stepRow(
                    step: '3',
                    title: 'Paiement en espèces après la prestation',
                    subtitle: 'Réglez directement votre artisan une fois satisfait.',
                    isDark: isDark,
                    isLast: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Bandeau de Réassurance Finale
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: ReaColors.yellow.withValues(alpha: isDark ? 0.08 : 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: ReaColors.yellow.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    color: ReaColors.yellow,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tr('Prestations vérifiées · Artisans formés aux règles d’hygiène kinoises.'),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFFD4D4D8)
                            : ReaColors.textMuted,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
        );
      },
    );
  }

  Widget _stepRow({
    required String step,
    required String title,
    required String subtitle,
    required bool isDark,
    bool isLast = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: ReaColors.yellow.withValues(alpha: 0.18),
            shape: BoxShape.circle,
            border: Border.all(color: ReaColors.yellow, width: 1.2),
          ),
          alignment: Alignment.center,
          child: Text(
            step,
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: ReaColors.yellow,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(title),
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isDark ? ReaColors.white : ReaColors.black,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                tr(subtitle),
                style: TextStyle(
                  fontSize: 11.5,
                  color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
