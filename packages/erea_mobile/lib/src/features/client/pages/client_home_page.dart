import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../controller.dart';
import '../../../domain.dart';
import '../../../ui.dart';
import '../../../order_page.dart';
import 'request_page.dart';
import 'salons_page.dart';
import 'service_detail_page.dart';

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
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            children: [
            // Commande active en cours (bannière interactive prioritaire)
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

            // En-tête salutation et ville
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
                          Expanded(
                            child: Text(
                              'Kinshasa · 24 communes desservies',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                color: isDark
                                    ? const Color(0xFF9CA3AF)
                                    : ReaColors.textMuted,
                                fontWeight: FontWeight.w500,
                              ),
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
            const SizedBox(height: 12),

            // Filtre rapide Communes de Kinshasa
            SizedBox(
              height: 28,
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
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? ReaColors.yellow
                            : (isDark
                                ? const Color(0xFF222226)
                                : const Color(0xFFF3F4F6)),
                        borderRadius: BorderRadius.circular(14),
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
            const SizedBox(height: 14),

            // Titre section Services
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  tr('Nos services'),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                Text(
                  tr('Voir tout'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: ReaColors.yellow,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Nos services — 3 cartes carrées côte à côte (pas de scroll)
            Row(
              children: [
                Expanded(
                  child: _ServicePhotoCard(
                    title: 'Coiffure homme',
                    subtitle: 'Dès 10 000 FC',
                    imagePath: 'packages/erea_mobile/assets/images/services/coiffure_homme.png',
                    blocked: state.currentOrder != null,
                    onTap: () => open(context, const ServiceDetailPage(service: 'coiffure_homme')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ServicePhotoCard(
                    title: 'Manucure',
                    subtitle: 'Dès 15 000 FC',
                    imagePath: 'packages/erea_mobile/assets/images/services/nails.png',
                    blocked: state.currentOrder != null,
                    onTap: () => open(context, const ServiceDetailPage(service: 'nails')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ServicePhotoCard(
                    title: 'Maquillage',
                    subtitle: 'Dès 30 000 FC',
                    imagePath: 'packages/erea_mobile/assets/images/services/makeup.png',
                    blocked: state.currentOrder != null,
                    onTap: () => open(context, const ServiceDetailPage(service: 'makeup')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Bannière Express Domicile Kinshasa compacte & percutante
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF141416), Color(0xFF27272A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF333339) : Colors.transparent,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: ReaColors.yellow.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.electric_bolt_rounded,
                      color: ReaColors.yellow,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 3,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: ReaColors.yellow.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'EXPRESS 24 COMMUNES',
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  color: ReaColors.yellow,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            const Text(
                              '· 100% vérifié',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFFD4D4D8),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr('Artisan certifié à votre porte'),
                          style: const TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: state.currentOrder != null
                        ? null
                        : () => open(
                              context,
                              const RequestPage(service: 'coiffure_homme'),
                            ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ReaColors.yellow,
                      foregroundColor: ReaColors.black,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.home_outlined,
                          size: 14,
                          color: ReaColors.black,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          tr('Commander'),
                          style: const TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: ReaColors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // Carte Interactive des Professionnels autour de vous
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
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
            const SizedBox(height: 8),
            // Artisans actifs — liste horizontale scrollable
            _ActiveProsRow(),
            const SizedBox(height: 22),

            // 3 étapes « Comment ça marche »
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
                  _HowItWorksStep(
                    step: '1',
                    title: 'Choisissez votre service et votre lieu',
                    subtitle: 'A domicile ou dans un salon partenaire a Kinshasa.',
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),
                  _HowItWorksStep(
                    step: '2',
                    title: 'Devis instantane garanti',
                    subtitle: 'Prix fixe calcule a la distance. Pas de surprise.',
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),
                  _HowItWorksStep(
                    step: '3',
                    title: 'Paiement en especes apres la prestation',
                    subtitle: 'Reglez directement votre artisan une fois satisfait.',
                    isDark: isDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Bandeau de réassurance finale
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
                      tr('Prestations verifiees - Artisans formes aux regles hygiene kinoises.'),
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
}


// ─────────────────────────────────────────────────────────────
// Carte service avec photo en arrière-plan
// ─────────────────────────────────────────────────────────────
class _ServicePhotoCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String imagePath;
  final bool blocked;
  final VoidCallback onTap;

  const _ServicePhotoCard({
    required this.title,
    required this.subtitle,
    required this.imagePath,
    required this.blocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: blocked ? null : onTap,
      child: AspectRatio(
        aspectRatio: 1.0, // Carré 1:1
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                imagePath,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: const Color(0xFF27272A),
                  child: const Icon(Icons.image_outlined,
                      color: Colors.white54, size: 32),
                ),
              ),
              // Gradient overlay bas
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xDD000000)],
                    stops: [0.45, 1.0],
                  ),
                ),
              ),
              if (blocked)
                Container(color: Colors.black.withValues(alpha: 0.4)),
              // Texte bas
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: ReaColors.yellow,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Artisans actifs — liste horizontale
// ─────────────────────────────────────────────────────────────
class _ActiveProsRow extends StatefulWidget {
  const _ActiveProsRow();

  @override
  State<_ActiveProsRow> createState() => _ActiveProsRowState();
}

class _ActiveProsRowState extends State<_ActiveProsRow> {
  List<Map<String, dynamic>> _pros = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchActivePros();
  }

  Future<void> _fetchActivePros() async {
    try {
      final result = await app(context).repository.rpc('get_active_pros', {});
      if (mounted && result != null) {
        setState(() {
          _pros = (result as List).cast<Map<String, dynamic>>();
          _loading = false;
        });
      } else if (mounted) {
        setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_loading) {
      return SizedBox(
        height: 90,
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: ReaColors.yellow,
            ),
          ),
        ),
      );
    }

    if (_pros.isEmpty) {
      return Container(
        height: 72,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E22) : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          tr('Aucun artisan actif pour le moment'),
          style: TextStyle(
            fontSize: 13,
            color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
          ),
        ),
      );
    }

    return SizedBox(
      height: 90,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: _pros.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, idx) {
          final pro = _pros[idx];
          final name = pro['display_name']?.toString() ?? 'Artisan';
          final commune = pro['commune']?.toString() ?? 'Kinshasa';
          final rating = (pro['avg_rating'] ?? 0.0).toStringAsFixed(1);
          final avatarUrl = pro['avatar_url']?.toString();

          return Container(
            width: 130,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E22) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: ReaColors.yellow.withValues(alpha: 0.15),
                      backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty
                          ? NetworkImage(avatarUrl)
                          : null,
                      child: avatarUrl == null || avatarUrl.isEmpty
                          ? Text(
                              name.isNotEmpty ? name[0].toUpperCase() : 'A',
                              style: const TextStyle(
                                fontFamily: 'Montserrat',
                                fontWeight: FontWeight.w800,
                                color: ReaColors.yellow,
                                fontSize: 14,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: ReaColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  commune,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        size: 12, color: ReaColors.yellow),
                    const SizedBox(width: 3),
                    Text(
                      rating,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isDark ? ReaColors.white : ReaColors.black,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      tr('En ligne'),
                      style: const TextStyle(
                        fontSize: 10,
                        color: ReaColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Étape « Comment ça marche »
// ─────────────────────────────────────────────────────────────
class _HowItWorksStep extends StatelessWidget {
  final String step;
  final String title;
  final String subtitle;
  final bool isDark;

  const _HowItWorksStep({
    required this.step,
    required this.title,
    required this.subtitle,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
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