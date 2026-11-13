import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../ui.dart';
import 'request_page.dart';

/// Fiche de service avec la même photo que la carte de l'accueil.
class ServiceDetailPage extends StatelessWidget {
  final String service;
  const ServiceDetailPage({super.key, required this.service});

  static const _services = {
    'coiffure_homme': _ServiceInfo(
      title: 'Coiffure homme',
      tagline: 'Intervention express à Kinshasa',
      subtitle: 'Dès 10 000 FC',
      imagePath:
          'packages/erea_mobile/assets/images/services/coiffure_homme.png',
      rating: 4.7,
      reviewCount: 320,
    ),
    'nails': _ServiceInfo(
      title: 'Manucure',
      tagline: 'Soin des ongles à domicile ou en salon',
      subtitle: 'Dès 15 000 FC',
      imagePath: 'packages/erea_mobile/assets/images/services/nails.png',
      rating: 4.6,
      reviewCount: 184,
    ),
    'makeup': _ServiceInfo(
      title: 'Maquillage',
      tagline: 'Maquillage professionnel à Kinshasa',
      subtitle: 'Dès 30 000 FC',
      imagePath: 'packages/erea_mobile/assets/images/services/makeup.png',
      rating: 4.8,
      reviewCount: 97,
    ),
  };

  static const _features = [
    (Icons.home_outlined, 'Service à domicile ou en salon'),
    (Icons.verified_outlined, 'Professionnels certifiés'),
    (Icons.price_check_outlined, 'Prix transparents, sans surprise'),
    (Icons.location_city_outlined, 'Disponible dans 24 communes'),
  ];

  @override
  Widget build(BuildContext context) {
    final info = _services[service] ?? _services['coiffure_homme']!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final safeTop = MediaQuery.paddingOf(context).top;
    final heroHeight = (screenHeight * 0.42).clamp(300.0, 380.0).toDouble();
    final surfaceColor = isDark ? const Color(0xFF141416) : Colors.white;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: surfaceColor,
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom + 96,
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  SizedBox(
                    height: heroHeight,
                    width: double.infinity,
                    child: Image.asset(
                      info.imagePath,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: const Color(0xFF27272A),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.image_outlined,
                          color: Colors.white38,
                          size: 48,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: safeTop + 10,
                    left: 20,
                    right: 20,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _RoundPhotoAction(
                          icon: Icons.arrow_back_rounded,
                          label: tr('Retour'),
                          onPressed: () => Navigator.pop(context),
                        ),
                        _RoundPhotoAction(
                          icon: Icons.favorite_border_rounded,
                          label: tr('Ajouter aux favoris'),
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: heroHeight - 32),
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(26),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 18,
                            offset: const Offset(0, -5),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            info.title,
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: isDark ? ReaColors.white : ReaColors.black,
                              height: 1.12,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            info.tagline,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              color: isDark
                                  ? const Color(0xFF9CA3AF)
                                  : ReaColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: ReaColors.yellow,
                                size: 20,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                info.rating.toStringAsFixed(1),
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? ReaColors.white
                                      : ReaColors.black,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '(${info.reviewCount} avis)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? const Color(0xFF9CA3AF)
                                        : ReaColors.textMuted,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: ReaColors.yellow.withValues(
                                    alpha: 0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: ReaColors.yellow.withValues(
                                      alpha: 0.38,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  info.subtitle,
                                  style: const TextStyle(
                                    fontFamily: 'Montserrat',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: ReaColors.yellow,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Divider(
                            color: isDark
                                ? ReaColors.darkBorder
                                : ReaColors.greyBorder,
                            height: 1,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            tr('Votre service en bref'),
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: isDark ? ReaColors.white : ReaColors.black,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _ServiceHighlight(
                                  icon: Icons.home_outlined,
                                  label: tr('À domicile'),
                                  isDark: isDark,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _ServiceHighlight(
                                  icon: Icons.storefront_outlined,
                                  label: tr('En salon'),
                                  isDark: isDark,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _ServiceHighlight(
                                  icon: Icons.location_on_outlined,
                                  label: tr('24 communes'),
                                  isDark: isDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          ..._features
                              .skip(1)
                              .take(2)
                              .map(
                                (feature) => _ServiceFeatureRow(
                                  icon: feature.$1,
                                  label: tr(feature.$2),
                                  isDark: isDark,
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: surfaceColor,
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                  child: SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RequestPage(service: service),
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ReaColors.yellow,
                        foregroundColor: ReaColors.black,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        tr('Réserver ce service'),
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundPhotoAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _RoundPhotoAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    button: true,
    child: Material(
      color: Colors.black54,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, color: Colors.white, size: 21),
        ),
      ),
    ),
  );
}

class _ServiceHighlight extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;

  const _ServiceHighlight({
    required this.icon,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 76),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
    decoration: BoxDecoration(
      color: isDark ? const Color(0xFF222226) : const Color(0xFFF7F7F8),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
      ),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: ReaColors.yellow, size: 19),
        const SizedBox(height: 5),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: isDark ? ReaColors.white : ReaColors.black,
          ),
        ),
      ],
    ),
  );
}

class _ServiceFeatureRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;

  const _ServiceFeatureRow({
    required this.icon,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF27272A) : const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: ReaColors.yellow),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isDark ? const Color(0xFFD4D4D8) : ReaColors.black,
            ),
          ),
        ),
      ],
    ),
  );
}

class _ServiceInfo {
  final String title;
  final String tagline;
  final String subtitle;
  final String imagePath;
  final double rating;
  final int reviewCount;

  const _ServiceInfo({
    required this.title,
    required this.tagline,
    required this.subtitle,
    required this.imagePath,
    required this.rating,
    required this.reviewCount,
  });
}
