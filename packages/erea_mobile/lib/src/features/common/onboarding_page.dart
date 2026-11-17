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
  final _controller = PageController();
  int _slide = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_slide < 2) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    HapticFeedback.mediumImpact();
    app(context).seenOnboarding();
  }

  void _skip() {
    HapticFeedback.lightImpact();
    app(context).seenOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final pro = app(context).product == Product.pro;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final slides = _slides(pro);

    return Scaffold(
      backgroundColor: isDark ? ReaColors.black : Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 12, 0),
              child: Row(
                children: [
                  ReaLogo(height: 30, isDark: isDark, heroTag: 'app_logo'),
                  const Spacer(),
                  TextButton(
                    onPressed: _skip,
                    child: Text(
                      tr('Passer'),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? const Color(0xFFA1A1AA)
                            : ReaColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: slides.length,
                onPageChanged: (index) {
                  HapticFeedback.selectionClick();
                  setState(() => _slide = index);
                },
                itemBuilder: (context, index) => _SlideView(
                  slide: slides[index],
                  imageAsset: pro
                      ? null
                      : const [
                          'assets/images/coiffure-homme.jpg',
                          'assets/images/manucure.jpg',
                          'assets/images/maquillage.jpg',
                        ][index],
                  isDark: isDark,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(slides.length, (index) {
                  final active = index == _slide;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: active ? 24 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: active
                          ? ReaColors.yellow
                          : (isDark
                                ? const Color(0xFF333338)
                                : const Color(0xFFE5E3DC)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
              child: ReaButton(
                label: tr(_slide == 2 ? 'Commencer' : 'Suivant'),
                icon: _slide == 2
                    ? Icons.check_rounded
                    : Icons.arrow_forward_rounded,
                onPressed: _next,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_Slide> _slides(bool pro) => pro
      ? const [
          _Slide(
            eyebrow: 'ESPACE PROFESSIONNEL',
            title: 'Plus de clients, moins de recherche',
            body: 'Recevez les demandes beauté proches de vous, à Kinshasa. Vous choisissez vos prestations et vos horaires.',
            feature: 'Demandes ciblées · Kinshasa',
            icon: Icons.content_cut_rounded,
          ),
          _Slide(
            eyebrow: 'DISPONIBILITÉ',
            title: 'Vous décidez quand travailler',
            body: 'Activez votre statut Live en un geste. Votre profil reste visible uniquement quand vous êtes disponible.',
            feature: 'Live en 1 clic',
            icon: Icons.bolt_rounded,
          ),
          _Slide(
            eyebrow: 'VOTRE ACTIVITÉ',
            title: 'Un suivi clair, un wallet maîtrisé',
            body: 'Suivez vos courses, vos commissions et rechargez votre wallet via Mobile Money.',
            feature: 'Mobile Money · CDF / USD',
            icon: Icons.account_balance_wallet_rounded,
          ),
        ]
      : const [
          _Slide(
            eyebrow: 'KINSHASA · BEAUTÉ',
            title: 'La beauté vient à vous',
            body: 'Coiffure, manucure et maquillage. Un professionnel vérifié, chez vous ou en salon.',
            feature: 'À domicile ou en salon',
            icon: Icons.auto_awesome_rounded,
          ),
          _Slide(
            eyebrow: 'SUIVI EN DIRECT',
            title: 'Suivez chaque étape',
            body: 'Position, contact WhatsApp et arrivée : tout est clair jusqu’à la fin de la prestation.',
            feature: 'Position · WhatsApp',
            icon: Icons.location_on_rounded,
          ),
          _Slide(
            eyebrow: 'PRIX TRANSPARENT',
            title: 'Un prix clair, sans surprise',
            body: 'Votre devis est calculé avant la commande. Vous réglez en espèces, en CDF ou en USD.',
            feature: 'Paiement à la fin',
            icon: Icons.payments_rounded,
          ),
        ];
}

class _Slide {
  final String eyebrow;
  final String title;
  final String body;
  final String feature;
  final IconData icon;

  const _Slide({
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.feature,
    required this.icon,
  });
}

class _SlideView extends StatelessWidget {
  final _Slide slide;
  final String? imageAsset;
  final bool isDark;

  const _SlideView({
    required this.slide,
    required this.imageAsset,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.08,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (imageAsset != null)
                    Image.asset(
                      imageAsset!,
                      fit: BoxFit.cover,
                      frameBuilder: (context, child, frame, sync) {
                        if (sync || frame != null) return child;
                        return _FallbackVisual(
                          icon: slide.icon,
                          isDark: isDark,
                        );
                      },
                      errorBuilder: (_, _, _) =>
                          _FallbackVisual(icon: slide.icon, isDark: isDark),
                    )
                  else
                    _FallbackVisual(icon: slide.icon, isDark: isDark),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0x99000000)],
                        stops: [0.45, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 14,
                    child: Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: ReaColors.yellow,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              tr(slide.eyebrow),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                                color: ReaColors.black,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            tr(slide.title),
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 27,
              height: 1.08,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: isDark ? ReaColors.white : ReaColors.black,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            tr(slide.body),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.5,
              height: 1.5,
              color: isDark ? const Color(0xFFA1A1AA) : ReaColors.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 16,
                color: ReaColors.yellow,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  tr(slide.feature),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? const Color(0xFFD4D4D8)
                        : ReaColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FallbackVisual extends StatelessWidget {
  final IconData icon;
  final bool isDark;

  const _FallbackVisual({required this.icon, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF2A2412), Color(0xFF18181B)]
              : const [Color(0xFFFFF4C2), Color(0xFFF7F4EC)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -28,
            top: -24,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ReaColors.yellow.withValues(alpha: 0.18),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: ReaColors.yellow,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: ReaColors.yellow.withValues(alpha: 0.3),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(icon, size: 42, color: ReaColors.black),
            ),
          ),
        ],
      ),
    );
  }
}
