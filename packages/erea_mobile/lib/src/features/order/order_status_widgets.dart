part of 'order_page_view.dart';

/// Couleurs de l'écran de suivi, accordées au thème clair ou sombre.
///
/// Toutes les cartes de l'écran passent par ici : un texte ne doit jamais
/// hériter d'une couleur du thème sombre (blanc) sur une surface claire, ni
/// l'inverse.
class _Tone {
  final bool dark;
  const _Tone(this.dark);

  static _Tone of(BuildContext context) =>
      _Tone(Theme.of(context).brightness == Brightness.dark);

  Color get surface => dark ? ReaColors.darkCard : ReaColors.white;
  Color get raised => dark ? ReaColors.darkRaised : ReaColors.warmSurface;
  Color get border => dark ? ReaColors.darkBorder : ReaColors.hairline;
  Color get text => dark ? ReaColors.white : ReaColors.black;
  Color get muted => dark ? ReaColors.darkTextMuted : ReaColors.textMuted;
  Color get subtle => dark ? const Color(0xFF71717A) : ReaColors.textSubtle;
  Color get accent => dark ? ReaColors.yellow : ReaColors.accentInk;

  /// Fond teinté d'une couleur d'état (bandeau d'en-tête).
  Color tint(Color color, Color light) =>
      dark ? Color.alphaBlend(color.withValues(alpha: 0.16), surface) : light;
}

class _Stage {
  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;

  /// Couleur d'accent sur fond clair.
  final Color color;

  /// Couleur d'accent lisible sur fond sombre.
  final Color darkColor;

  /// Fond du bandeau en thème clair.
  final Color surface;

  const _Stage({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.darkColor,
    required this.surface,
  });

  Color accent(_Tone tone) => tone.dark ? darkColor : color;
}

class _StatusHero extends StatelessWidget {
  final _Stage stage;
  final String? remaining;
  final bool radar;

  /// Information courte sous le texte (ex. « À 1,2 km du client »).
  final String? chip;

  const _StatusHero({
    super.key,
    required this.stage,
    required this.remaining,
    required this.radar,
    this.chip,
  });

  @override
  Widget build(BuildContext context) {
    final tone = _Tone.of(context);
    final accent = stage.accent(tone);
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tone.tint(accent, stage.surface),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: tone.dark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(stage.icon, color: accent, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(stage.eyebrow),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tr(stage.title),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: largeText ? 18 : 20,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                        letterSpacing: -0.4,
                        color: tone.text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tr(stage.subtitle),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        height: 1.4,
                        color: tone.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (chip != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: tone.surface.withValues(alpha: tone.dark ? 0.6 : 0.85),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.near_me_rounded, size: 16, color: accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      chip!,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tone.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (radar) ...[
            const SizedBox(height: 6),
            Center(
              child: ReaRadarWave(
                size: 122,
                waveColor: accent,
                centerChild: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: ReaColors.yellow,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: ReaColors.yellow.withValues(alpha: 0.35),
                        blurRadius: 14,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.content_cut,
                    color: ReaColors.black,
                    size: 22,
                  ),
                ),
              ),
            ),
          ],
          if (remaining != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: tone.surface.withValues(alpha: tone.dark ? 0.6 : 0.85),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withValues(alpha: 0.14)),
              ),
              child: Row(
                children: [
                  Icon(Icons.timer_outlined, size: 17, color: accent),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      tr('Temps restant'),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: tone.muted,
                      ),
                    ),
                  ),
                  Text(
                    remaining!,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: tone.text,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Frise des étapes.
///
/// Côté client : Recherche → En route / Sur place → En cours → Terminé.
/// Côté Pro, la recherche n'existe pas (le pro a accepté une offre) :
/// En route → Sur place → En cours → Terminé.
class _ProgressSteps extends StatelessWidget {
  final String status;
  final bool arrived;
  final bool professional;

  const _ProgressSteps({
    required this.status,
    required this.arrived,
    required this.professional,
  });

  @override
  Widget build(BuildContext context) {
    final tone = _Tone.of(context);
    final labels = professional
        ? const ['En route', 'Sur place', 'En cours', 'Terminé']
        : [
            'Recherche',
            arrived ? 'Sur place' : 'En route',
            'En cours',
            'Terminé',
          ];
    final int current;
    if (professional) {
      current = switch (status) {
        'accepted' => arrived ? 1 : 0,
        'in_progress' => 2,
        'completed' => 3,
        _ => -1,
      };
    } else {
      current = const [
        'pending',
        'accepted',
        'in_progress',
        'completed',
      ].indexOf(status);
    }
    final finished = status == 'completed';

    return Semantics(
      label:
          '${tr('Étape')} ${current + 1}/4 : ${tr(labels[current.clamp(0, 3)])}',
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(labels.length * 2 - 1, (i) {
            if (i.isOdd) {
              final done = current > i ~/ 2;
              return Expanded(
                child: Container(
                  height: 3,
                  margin: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    color: tone.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  alignment: Alignment.centerLeft,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: done ? 1 : 0),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeInOutCubic,
                    builder: (context, value, _) => FractionallySizedBox(
                      widthFactor: value,
                      child: Container(
                        decoration: BoxDecoration(
                          color: ReaColors.yellow,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }
            final index = i ~/ 2;
            final isPast = current > index || (finished && current == index);
            final isCurrent = current == index && !finished;
            final active = isPast || isCurrent;

            return SizedBox(
              width: 64,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 28,
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeOutBack,
                        width: isCurrent ? 28 : 22,
                        height: isCurrent ? 28 : 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: active ? ReaColors.yellow : tone.surface,
                          border: Border.all(
                            color: active ? ReaColors.yellow : tone.border,
                            width: 1.5,
                          ),
                          boxShadow: isCurrent
                              ? [
                                  BoxShadow(
                                    color: ReaColors.yellow.withValues(
                                      alpha: 0.35,
                                    ),
                                    blurRadius: 8,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: isPast
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 14,
                                  color: ReaColors.black,
                                )
                              : Text(
                                  '${index + 1}',
                                  style: TextStyle(
                                    fontFamily: 'Montserrat',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: active
                                        ? ReaColors.black
                                        : tone.subtle,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      tr(labels[index]),
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: isCurrent
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isCurrent
                            ? tone.text
                            : isPast
                            ? tone.muted
                            : tone.subtle,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final Json person;
  final bool professional;

  /// Après la prestation, le contact reste accessible mais discret.
  final bool compact;

  const _ContactCard({
    required this.person,
    required this.professional,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final tone = _Tone.of(context);
    final name = '${person['full_name'] ?? ''}'.trim();
    final phone = '${person['phone_number'] ?? ''}'.trim();
    final displayName = name.isEmpty
        ? tr(professional ? 'Client eREA' : 'Professionnel eREA')
        : name;
    final initial = displayName.characters.first.toUpperCase();

    // Bouton principal : ouvre WhatsApp sur la conversation avec l'autre
    // partie ; l'appel se lance d'un appui sur l'icône d'appel de WhatsApp.
    final whatsappButton = _ContactAction(
      label: tr('Appeler sur WhatsApp'),
      icon: Icons.call_rounded,
      background: ReaColors.whatsapp,
      foreground: Colors.white,
      onPressed: () {
        HapticFeedback.selectionClick();
        contact(context, phone);
      },
    );
    // Secours sans internet : appel téléphonique classique.
    final callButton = TextButton.icon(
      onPressed: () {
        HapticFeedback.selectionClick();
        launchUrl(Uri(scheme: 'tel', path: phone));
      },
      icon: Icon(Icons.phone_outlined, size: 16, color: tone.muted),
      label: Text(
        tr('Appel normal'),
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: tone.muted,
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tone.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tone.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: ReaColors.yellow,
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: ReaColors.black,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(professional ? 'Votre client' : 'Votre professionnel'),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: tone.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: tone.text,
                      ),
                    ),
                    if (phone.isNotEmpty)
                      Text(
                        _formatPhone(phone),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: tone.muted,
                        ),
                      ),
                  ],
                ),
              ),
              if (compact && phone.isNotEmpty) ...[
                const SizedBox(width: 8),
                _RoundAction(
                  tooltip: tr('Appel normal'),
                  icon: Icons.phone_outlined,
                  background: tone.raised,
                  foreground: tone.text,
                  onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone)),
                ),
                const SizedBox(width: 8),
                _RoundAction(
                  tooltip: tr('Appeler sur WhatsApp'),
                  icon: Icons.call_rounded,
                  background: ReaColors.whatsapp,
                  foreground: Colors.white,
                  onPressed: () => contact(context, phone),
                ),
              ],
            ],
          ),
          if (!compact && phone.isNotEmpty) ...[
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                whatsappButton,
                const SizedBox(height: 2),
                Center(child: callButton),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// +243844297688 → +243 844 297 688 (lecture plus facile).
  static String _formatPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('243')) {
      return '+243 ${digits.substring(3, 6)} ${digits.substring(6, 9)} '
          '${digits.substring(9)}';
    }
    return raw;
  }
}

/// Bouton de contact plein, lisible quel que soit le thème.
class _ContactAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;

  const _ContactAction({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 19, color: foreground),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;

  const _RoundAction({
    required this.tooltip,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, size: 20, color: foreground),
        onPressed: () {
          HapticFeedback.selectionClick();
          onPressed();
        },
      ),
    );
  }
}
