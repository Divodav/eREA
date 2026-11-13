import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain.dart';
import '../../ui.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentSlide = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    HapticFeedback.selectionClick();
    setState(() => _currentSlide = index);
  }

  void _next() {
    if (_currentSlide < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      );
    } else {
      HapticFeedback.mediumImpact();
      app(context).seenOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pro = app(context).product == Product.pro;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final slides = pro
        ? [
            _SlideData(
              title: 'Recevez des clients près de vous',
              subtitle:
                  'Coiffure homme, Nails & Make-up. Développez votre clientèle partout à Kinshasa en toute sérénité.',
              icon: Icons.content_cut_rounded,
              badge: 'Kinshasa · 24 Communes',
              tags: ['Demandes directes', 'Réseau certifié', 'Visibilité pro'],
            ),
            _SlideData(
              title: 'Passez en Live quand vous êtes prêt',
              subtitle:
                  'Activez votre disponibilité en 1 clic. Vous décidez de vos horaires, vos prestations et vos déplacements.',
              icon: Icons.bolt_rounded,
              badge: 'Liberté totale',
              tags: ['Statut Live 1-clic', 'À domicile ou salon', 'GPS intégré'],
            ),
            _SlideData(
              title: 'Gardez le contrôle de votre wallet',
              subtitle:
                  'Rechargez facilement via M-Pesa, Orange Money, Airtel Money ou Afrimoney. Suivez vos commissions en toute clarté.',
              icon: Icons.account_balance_wallet_rounded,
              badge: 'Paiements locaux',
              tags: ['Mobile Money RDC', 'Commissions transparentes', 'Historique détaillé'],
            ),
          ]
        : [
            _SlideData(
              title: 'Coiffure, Nails & Make-up à la demande',
              subtitle:
                  'Commandez votre prestation beauté en quelques secondes. Un artisan certifié intervient chez vous ou vous accueille en salon.',
              icon: Icons.auto_awesome_rounded,
              badge: 'Kinshasa Beauté Pro',
              tags: ['À domicile ou en salon', 'Artisans vérifiés', 'Kinshasa 24 communes'],
            ),
            _SlideData(
              title: 'Suivez votre artisan en temps réel',
              subtitle:
                  'Visualisez l’arrivée de votre coiffeur ou esthéticienne en direct. Discutez simplement par WhatsApp dès validation.',
              icon: Icons.location_on_rounded,
              badge: 'Suivi transparent',
              tags: ['Coordonnées protégées', 'WhatsApp direct', 'Ponctualité garantie'],
            ),
            _SlideData(
              title: 'Prix fixe garanti & Paiement en espèces',
              subtitle:
                  'Le montant calculé au devis est ferme : aucune surprise. Réglez simplement en Francs Congolais (CDF) directement à votre artisan.',
              icon: Icons.payments_rounded,
              badge: 'Zéro surprise',
              tags: ['Paiement cash à la fin', 'CDF — Franc Congolais', 'Support 7j/7'],
            ),
          ];

    return Scaffold(
      backgroundColor: isDark ? ReaColors.black : ReaColors.grey,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ReaLogo(height: 30, isDark: isDark, heroTag: 'app_logo'),
          ),
        ),
        leadingWidth: 140,
        actions: [
          TextButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              app(context).seenOnboarding();
            },
            style: TextButton.styleFrom(
              foregroundColor: isDark ? ReaColors.yellow : ReaColors.black,
            ),
            child: Text(
              tr('Passer'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: _onPageChanged,
                itemCount: slides.length,
                itemBuilder: (context, index) {
                  final item = slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Glow icon illustration
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                ReaColors.yellow.withValues(alpha: 0.28),
                                ReaColors.yellow.withValues(alpha: 0.04),
                              ],
                            ),
                            border: Border.all(
                              color: ReaColors.yellow.withValues(alpha: 0.45),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: ReaColors.yellow.withValues(alpha: 0.2),
                                blurRadius: 32,
                                spreadRadius: 6,
                              ),
                            ],
                          ),
                          child: Icon(
                            item.icon,
                            size: 64,
                            color: ReaColors.yellow,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Subtitle badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: ReaColors.yellow.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: ReaColors.yellow.withValues(alpha: 0.35),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            tr(item.badge),
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: isDark ? ReaColors.yellow : const Color(0xFF854D0E),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Main Title
                        Text(
                          tr(item.title),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: isDark ? ReaColors.white : ReaColors.black,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Subtitle
                        Text(
                          tr(item.subtitle),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14.5,
                            height: 1.5,
                            color: isDark
                                ? const Color(0xFFD4D4D8)
                                : ReaColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Tag Pills
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: item.tags.map((tag) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF222226)
                                    : const Color(0xFFE5E7EB),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                tr(tag),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? const Color(0xFFE4E4E7)
                                      : const Color(0xFF4B5563),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Pagination Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(slides.length, (index) {
                final active = index == _currentSlide;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 28 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active
                        ? ReaColors.yellow
                        : (isDark
                            ? const Color(0xFF333333)
                            : const Color(0xFFD1D5DB)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            const SizedBox(height: 28),

            // Next / Start Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: ReaButton(
                label: tr(_currentSlide == 2 ? 'Commencer' : 'Suivant'),
                icon: _currentSlide == 2
                    ? Icons.check_circle_outline
                    : Icons.arrow_forward_rounded,
                onPressed: _next,
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _SlideData {
  final String title;
  final String subtitle;
  final IconData icon;
  final String badge;
  final List<String> tags;

  const _SlideData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.badge,
    required this.tags,
  });
}
