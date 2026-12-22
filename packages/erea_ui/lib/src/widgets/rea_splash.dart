import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/rea_colors.dart';
import 'rea_logo.dart';

/// Écran de démarrage animé (S-01 Splash) haut de gamme.
/// Révèle le logo officiel avec une transition fluide, une pulsation lumineuse
/// et un routage sans à-coup vers l'onboarding ou l'accueil.
///
/// Sert aussi de vue de chargement après la connexion : avec [message], une
/// ligne d'état apparaît en fondu sous le logo, sans rejouer l'animation
/// d'entrée (l'état du widget est conservé entre le démarrage et le
/// chargement du profil). Avec [onSignOut], un lien discret « Se déconnecter »
/// apparaît après [signOutDelay] si le chargement s'éternise.
class ReaAnimatedSplash extends StatefulWidget {
  final Future<void> Function()? onInitialize;
  final VoidCallback? onReady;
  final String title;
  final String? message;
  final VoidCallback? onSignOut;
  final String signOutLabel;
  final Duration signOutDelay;

  const ReaAnimatedSplash({
    super.key,
    this.onInitialize,
    this.onReady,
    this.title = 'eREA',
    this.message,
    this.onSignOut,
    this.signOutLabel = 'Se déconnecter',
    this.signOutDelay = const Duration(seconds: 8),
  });

  @override
  State<ReaAnimatedSplash> createState() => _ReaAnimatedSplashState();
}

class _ReaAnimatedSplashState extends State<ReaAnimatedSplash>
    with TickerProviderStateMixin {
  late AnimationController _animController;
  late AnimationController _loaderController;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _textOpacity;
  late Animation<double> _pulseGlow;
  Timer? _signOutTimer;
  bool _showSignOut = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _loaderController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat();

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
    _scheduleSignOut();

    if (widget.onInitialize != null) {
      widget.onInitialize!().then((_) {
        if (mounted && widget.onReady != null) {
          widget.onReady!();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant ReaAnimatedSplash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onSignOut == null) {
      _signOutTimer?.cancel();
      _signOutTimer = null;
      _showSignOut = false;
    } else {
      _scheduleSignOut();
    }
  }

  void _scheduleSignOut() {
    if (widget.onSignOut == null || _signOutTimer != null || _showSignOut) {
      return;
    }
    _signOutTimer = Timer(widget.signOutDelay, () {
      if (mounted) setState(() => _showSignOut = true);
    });
  }

  @override
  void dispose() {
    _signOutTimer?.cancel();
    _loaderController.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message?.trim() ?? '';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Fond noir quel que soit le thème : icônes de la barre d'état en clair.
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: ReaColors.black,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: ReaColors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Lueur dorée radiale d'arrière-plan, qui respire pendant
            // l'attente.
            AnimatedBuilder(
              animation: Listenable.merge([_pulseGlow, _loaderController]),
              builder: (context, child) {
                final breath =
                    0.85 + 0.15 * (1 - (2 * _loaderController.value - 1).abs());
                return Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 0.85,
                      colors: [
                        ReaColors.yellow.withValues(
                          alpha: 0.16 * _pulseGlow.value * breath,
                        ),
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
                      // Pas d'ombre rectangulaire : la lueur radiale suffit.
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        child: ReaLogo(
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

            // Bas d'écran : état du chargement, barre animée, sortie de
            // secours.
            Positioned(
              bottom: 32,
              left: 24,
              right: 24,
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 420),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.35),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: message.isEmpty
                          ? const SizedBox(key: ValueKey('empty'), height: 18)
                          : Text(
                              message,
                              key: ValueKey(message),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.2,
                                color: ReaColors.darkTextSoft,
                              ),
                            ),
                    ),
                    const SizedBox(height: 16),
                    _ReaLoaderBar(animation: _loaderController),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 40,
                      child: widget.onSignOut == null
                          ? null
                          : AnimatedOpacity(
                              opacity: _showSignOut ? 1 : 0,
                              duration: const Duration(milliseconds: 400),
                              child: IgnorePointer(
                                ignoring: !_showSignOut,
                                child: TextButton(
                                  onPressed: widget.onSignOut,
                                  style: TextButton.styleFrom(
                                    foregroundColor: ReaColors.darkTextMuted,
                                    textStyle: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  child: Text(widget.signOutLabel),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Barre de chargement fine : un trait jaune glisse sur un rail sombre.
class _ReaLoaderBar extends StatelessWidget {
  final Animation<double> animation;
  const _ReaLoaderBar({required this.animation});

  static const _width = 120.0;
  static const _segment = 44.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _width,
    height: 3,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: ColoredBox(
        color: ReaColors.darkBorder,
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final t = Curves.easeInOutCubic.transform(animation.value);
            final left = -_segment + (_width + _segment) * t;
            return Stack(
              children: [
                Positioned(
                  left: left,
                  top: 0,
                  bottom: 0,
                  width: _segment,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0x00FFCC00),
                          ReaColors.yellow,
                          Color(0x00FFCC00),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
