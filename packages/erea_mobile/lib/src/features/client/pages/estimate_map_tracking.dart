part of 'estimate_map_page.dart';

class _DispatchView extends StatelessWidget {
  final Json? order;
  final DateTime? confirmedAt;
  final VoidCallback onCancel;
  final VoidCallback onNewRequest;

  const _DispatchView({
    required this.order,
    required this.confirmedAt,
    required this.onCancel,
    required this.onNewRequest,
  });

  @override
  Widget build(BuildContext context) {
    // Le compte à rebours s'affiche dès la confirmation (délai standard de
    // 90 s), puis se cale sur l'heure du serveur dès qu'elle arrive : le
    // panneau ne change pas de taille entre-temps.
    final expiresAt =
        DateTime.tryParse('${order?['search_expires_at'] ?? ''}')?.toUtc() ??
        confirmedAt?.add(const Duration(seconds: 90));
    final remaining = expiresAt != null
        ? expiresAt.difference(DateTime.now().toUtc()).inSeconds.clamp(0, 600)
        : 0;
    final cancelled = order?['status']?.toString() == 'cancelled';
    final expired = cancelled || (remaining <= 0 && expiresAt != null);
    // Fenêtre totale du dispatch : dérivée de search_expires_at (source de
    // vérité serveur), avec repli 90 s si l'instant de confirmation est
    // inconnu (ex. reprise après redémarrage).
    final confirmed = confirmedAt;
    final totalSeconds = confirmed != null && expiresAt != null
        ? expiresAt.difference(confirmed).inSeconds.clamp(1, 600).toInt()
        : 90;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'RECHERCHE EN COURS',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
            color: ReaColors.accentInk,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          expired ? 'Aucun professionnel n\'a répondu dans le délai.' : 'Nous contactons les professionnels proches. Le premier qui accepte vient chez vous.',
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            height: 1.4,
            color: ReaColors.textMuted,
          ),
        ),
        const SizedBox(height: 20),
        // Compte à rebours circulaire centré
        if (expiresAt != null)
          Center(
            child: _CountdownRing(
              expiresAt: expiresAt,
              totalSeconds: totalSeconds,
            ),
          ),
        const SizedBox(height: 16),
        if (!expired) ...[
          // Avatars en attente (pulsation)
          _PulsingDots(),
          const SizedBox(height: 20),
        ],
        if (!expired)
          ReaButton(
            label: tr('Annuler la recherche'),
            isSecondary: true,
            onPressed: onCancel,
            height: 48,
          )
        else ...[
          ReaButton(
            label: tr('Relancer la recherche'),
            icon: Icons.refresh_rounded,
            onPressed: onNewRequest,
            height: 48,
          ),
          const SizedBox(height: 8),
          ReaButton(
            label: tr('Fermer'),
            isSecondary: true,
            onPressed: onCancel,
            height: 44,
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _TrackingView — le pro est en route
// ─────────────────────────────────────────────────────────────────────────────

class _TrackingView extends StatelessWidget {
  final Json? order;
  final Json? proLocation;
  final Json? contact;
  final String? proAvatarUrl;
  final String proInitial;
  final VoidCallback? onWhatsApp;
  final VoidCallback? onItinerary;
  final VoidCallback? onReview;
  final VoidCallback? onHome;

  const _TrackingView({
    required this.order,
    required this.proLocation,
    required this.contact,
    required this.proAvatarUrl,
    required this.proInitial,
    required this.onWhatsApp,
    required this.onItinerary,
    required this.onReview,
    required this.onHome,
  });

  @override
  Widget build(BuildContext context) {
    final status = order?['status']?.toString() ?? 'accepted';
    final arrived = order?['arrived_at'] != null;
    final completed = status == 'completed';

    String title;
    String subtitle;
    IconData icon;
    Color color;

    if (completed) {
      final amount = money(
        order?['estimated_price'],
        '${order?['currency'] ?? 'CDF'}',
      );
      title = 'Prestation terminée';
      subtitle = 'Réglez $amount en espèces, puis laissez votre avis.';
      icon = Icons.check_rounded;
      color = ReaColors.success;
    } else if (arrived) {
      title = 'Votre professionnel est arrivé !';
      subtitle = 'Il vous attend sur place. Vous pouvez le contacter.';
      icon = Icons.location_on_rounded;
      color = ReaColors.success;
    } else if (status == 'in_progress') {
      title = 'Prestation en cours';
      subtitle = 'Profitez de votre moment. Paiement en espèces à la fin.';
      icon = Icons.auto_awesome_rounded;
      color = ReaColors.black;
    } else if (order?['travel_option'] == 'client_moves') {
      title = 'Rendez-vous au salon';
      subtitle = 'Votre position est partagée avec le professionnel pendant le trajet.';
      icon = Icons.storefront_rounded;
      color = ReaColors.info;
    } else {
      title = 'Votre professionnel est en route !';
      subtitle = 'Suivez-le en direct sur la carte.';
      icon = Icons.directions_car_filled_rounded;
      color = ReaColors.info;
    }

    final name = '${contact?['full_name'] ?? ''}'.trim();
    final phone = '${contact?['phone_number'] ?? ''}'.trim();
    final initial = proInitial.isNotEmpty
        ? proInitial
        : (name.isNotEmpty ? name[0].toUpperCase() : '');
    final hasContact = name.isNotEmpty || phone.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Bandeau de statut ──────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(title),
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: ReaColors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr(subtitle),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        height: 1.35,
                        color: ReaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── Contact du professionnel ───────────────────────────────────
        if (hasContact) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              ProAvatar(
                avatarUrl: proAvatarUrl,
                initial: initial,
                size: 40,
                showOnlineBadge: true,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Votre professionnel',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: ReaColors.textMuted,
                      ),
                    ),
                    Text(
                      name.isNotEmpty ? name : 'Professionnel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: ReaColors.black,
                      ),
                    ),
                    if (phone.isNotEmpty)
                      Text(
                        phone,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: ReaColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],

        // ── Actions ────────────────────────────────────────────────────
        if (phone.isNotEmpty || (onItinerary != null && !completed)) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              if (phone.isNotEmpty)
                Expanded(
                  child: ReaButton(
                    // Ouvre WhatsApp sur le pro : l'appel se lance d'un appui.
                    label: tr('Appel WhatsApp'),
                    icon: Icons.call_rounded,
                    height: 44,
                    customBackground: ReaColors.whatsapp,
                    customForeground: Colors.white,
                    onPressed: onWhatsApp,
                  ),
                ),
              if (phone.isNotEmpty && onItinerary != null && !completed)
                const SizedBox(width: 8),
              if (onItinerary != null && !completed)
                Expanded(
                  child: ReaButton(
                    label: tr('Itinéraire'),
                    icon: Icons.navigation_outlined,
                    isSecondary: true,
                    height: 44,
                    onPressed: onItinerary,
                  ),
                ),
            ],
          ),
        ],
        if (completed && onReview != null) ...[
          const SizedBox(height: 8),
          ReaButton(
            label: tr('Noter la prestation'),
            icon: Icons.star_outline_rounded,
            height: 44,
            onPressed: onReview,
          ),
        ],
        if (completed && onHome != null) ...[
          const SizedBox(height: 8),
          ReaButton(
            label: tr('Retour à l’accueil'),
            icon: Icons.home_outlined,
            height: 44,
            isSecondary: true,
            onPressed: onHome,
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _CountdownRing — compte à rebours circulaire animé
// ─────────────────────────────────────────────────────────────────────────────

class _CountdownRing extends StatefulWidget {
  final DateTime expiresAt;
  final int totalSeconds;

  const _CountdownRing({required this.expiresAt, required this.totalSeconds});

  @override
  State<_CountdownRing> createState() => _CountdownRingState();
}

class _CountdownRingState extends State<_CountdownRing>
    with WidgetsBindingObserver {
  Timer? _timer;
  int _remaining = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _remaining = _calc();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _remaining <= 0) return;
      // Décompte local fluide : la resynchronisation serveur se fait via
      // `didUpdateWidget` (polling de la commande) et au retour au premier plan.
      setState(() => _remaining -= 1);
      // Son tick pour les 10 dernières secondes
      if (_remaining <= 10 && _remaining > 0 && _remaining % 2 == 0) {
        unawaited(EreaAudioService.play(EreaSound.countdown));
      }
    });
  }

  @override
  void didUpdateWidget(covariant _CountdownRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    // `search_expires_at` est la source de vérité : à chaque rafraîchissement
    // de la commande, on recale l'affichage sur l'échéance serveur.
    if (oldWidget.expiresAt != widget.expiresAt ||
        oldWidget.totalSeconds != widget.totalSeconds) {
      setState(() => _remaining = _calc());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() => _remaining = _calc());
    }
  }

  int _calc() {
    final diff = widget.expiresAt.difference(DateTime.now().toUtc()).inSeconds;
    return diff.clamp(0, widget.totalSeconds);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.totalSeconds > 0
        ? _remaining / widget.totalSeconds
        : 0.0;
    final isUrgent = _remaining <= 10;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: progress + 0.001, end: progress),
      duration: const Duration(milliseconds: 900),
      builder: (context, value, _) {
        return SizedBox(
          width: 100,
          height: 100,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: value.clamp(0.0, 1.0),
                  strokeWidth: 6,
                  backgroundColor: const Color(0xFFE5E7EB),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isUrgent ? ReaColors.error : ReaColors.yellow,
                  ),
                  strokeCap: StrokeCap.round,
                ),
              ),
              // Le décompte reste dans le cercle, même en très grand texte.
              Padding(
                padding: const EdgeInsets.all(14),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${_remaining ~/ 60}:${(_remaining % 60).toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: isUrgent ? ReaColors.error : ReaColors.black,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _PulsingDots — trois points animés (attente)
// ─────────────────────────────────────────────────────────────────────────────

class _PulsingDots extends StatefulWidget {
  @override
  State<_PulsingDots> createState() => _PulsingDotsState();
}

class _PulsingDotsState extends State<_PulsingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        return AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            final phase = (_ctrl.value - i * 0.15).clamp(0.0, 1.0);
            final scale = 0.6 + 0.4 * math.sin(phase * math.pi);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: ReaColors.yellow,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Widgets privés existants (conservés intacts)
// ─────────────────────────────────────────────────────────────────────────────
