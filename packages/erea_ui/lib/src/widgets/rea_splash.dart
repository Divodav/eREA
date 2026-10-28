import 'package:flutter/material.dart';
import '../theme/rea_colors.dart';
import 'rea_logo.dart';

/// Écran de démarrage animé (S-01 Splash) haut de gamme.
/// Révèle le logo officiel avec une transition fluide, une pulsation lumineuse
/// et un routage sans à-coup vers l'onboarding ou l'accueil.
class ReaAnimatedSplash extends StatefulWidget {
  final Future<void> Function()? onInitialize;
  final VoidCallback? onReady;
  final String title;

  const ReaAnimatedSplash({
    super.key,
    this.onInitialize,
    this.onReady,
    this.title = 'eREA',
  });

  @override
  State<ReaAnimatedSplash> createState() => _ReaAnimatedSplashState();
}

class _ReaAnimatedSplashState extends State<ReaAnimatedSplash>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _textOpacity;
  late Animation<double> _pulseGlow;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _logoScale = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutBack),
      ),
    );

    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.45, curve: Curves.easeIn),
      ),
    );

    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.4, 0.85, curve: Curves.easeOut),
      ),
    );

    _pulseGlow = Tween<double>(begin: 0.3, end: 0.8).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeInOut),
      ),
    );

    _animController.forward();

    if (widget.onInitialize != null) {
      widget.onInitialize!().then((_) {
        if (mounted && widget.onReady != null) {
          widget.onReady!();
        }
      });
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReaColors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Lueur dorée radiale d'arrière-plan
          AnimatedBuilder(
            animation: _pulseGlow,
            builder: (context, child) {
              return Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 0.85,
                    colors: [
                      ReaColors.yellow.withValues(alpha: 0.12 * _pulseGlow.value),
                      ReaColors.black.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              );
            },
          ),

          // Contenu central : Logo officiel + Textes
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _animController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _logoOpacity.value,
                        child: Transform.scale(
                          scale: _logoScale.value,
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: ReaColors.yellow.withValues(alpha: 0.2),
                            blurRadius: 32,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: const ReaLogo(
                        height: 90,
                        isDark: true,
                        heroTag: 'app_logo',
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  AnimatedBuilder(
                    animation: _textOpacity,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _textOpacity.value,
                        child: child,
                      );
                    },
                    child: Column(
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.0,
                            color: ReaColors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'KINSHASA · BEAUTÉ & SOINS SUR MESURE',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 1.8,
                            color: ReaColors.yellow.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Indicateur de chargement discret en bas
          Positioned(
            bottom: 48,
            left: 0,
            right: 0,
            child: Center(
              child: SizedBox(
                width: 32,
                height: 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: const LinearProgressIndicator(
                    backgroundColor: Color(0xFF222222),
                    valueColor: AlwaysStoppedAnimation<Color>(ReaColors.yellow),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
