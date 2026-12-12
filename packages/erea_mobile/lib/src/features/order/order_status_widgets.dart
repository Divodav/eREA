part of 'order_page_view.dart';

class _Stage {
  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color surface;

  const _Stage({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.surface,
  });
}

class _StatusHero extends StatelessWidget {
  final _Stage stage;
  final String? remaining;
  final bool radar;

  const _StatusHero({
    super.key,
    required this.stage,
    required this.remaining,
    required this.radar,
  });

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: stage.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: stage.color.withValues(alpha: 0.18)),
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
                  color: stage.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(stage.icon, color: stage.color, size: 23),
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
                        color: stage.color,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tr(stage.title),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: largeText ? 20 : 22,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                        letterSpacing: -0.5,
                        color: ReaColors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            tr(stage.subtitle),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.45,
              color: ReaColors.textMuted,
            ),
          ),
          if (radar) ...[
            const SizedBox(height: 6),
            Center(
              child: ReaRadarWave(
                size: 122,
                waveColor: stage.color,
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
                color: Colors.white.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: stage.color.withValues(alpha: 0.12)),
              ),
              child: Row(
                children: [
                  Icon(Icons.timer_outlined, size: 17, color: stage.color),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      tr('Temps restant'),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: ReaColors.textMuted,
                      ),
                    ),
                  ),
                  Text(
                    remaining!,
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: ReaColors.black,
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

class _ProgressSteps extends StatelessWidget {
  final String status;
  final bool arrived;

  const _ProgressSteps({required this.status, required this.arrived});

  @override
  Widget build(BuildContext context) {
    const steps = ['pending', 'accepted', 'in_progress', 'completed'];
    const labels = ['Recherche', 'Accepté', 'En cours', 'Terminé'];
    final current = steps.indexOf(status);

    return Padding(
      padding: const EdgeInsets.only(top: 12, left: 4, right: 4),
      child: Row(
        children: List.generate(steps.length * 2 - 1, (i) {
          if (i.isOdd) {
            final previous = i ~/ 2;
            final done = current > previous;
            return Expanded(
              child: Container(
                height: 3,
                margin: const EdgeInsets.only(bottom: 22),
                decoration: BoxDecoration(
                  color: _OrderPageState._hairline,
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
          final isPast = current > index;
          final isCurrent = current == index;
          final active = isPast || isCurrent;

          return SizedBox(
            width: 62,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutBack,
                  width: isCurrent && status != 'completed' ? 28 : 22,
                  height: isCurrent && status != 'completed' ? 28 : 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: isCurrent && status != 'completed'
                        ? [
                            BoxShadow(
                              color: ReaColors.yellow.withValues(alpha: 0.45),
                              blurRadius: 10,
                              spreadRadius: 3,
                            ),
                          ]
                        : null,
                    color: active ? ReaColors.yellow : Colors.white,
                    border: Border.all(
                      color: active
                          ? ReaColors.yellow
                          : _OrderPageState._hairline,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: isPast || (status == 'completed' && isCurrent)
                        ? const Icon(
                            Icons.check,
                            size: 13,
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
                                  : ReaColors.textSubtle,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    tr(index == 1 && arrived ? 'Sur place' : labels[index]),
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                      color: isCurrent ? ReaColors.black : ReaColors.textSubtle,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final Json person;
  final bool professional;

  const _ContactCard({required this.person, required this.professional});

  @override
  Widget build(BuildContext context) {
    final name = '${person['full_name'] ?? ''}'.trim();
    final phone = '${person['phone_number'] ?? ''}'.trim();
    final displayName = name.isEmpty
        ? tr(professional ? 'Client eREA' : 'Professionnel eREA')
        : name;
    final initial = displayName.characters.first.toUpperCase();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _OrderPageState._hairline),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: ReaColors.yellow.withValues(alpha: 0.2),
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
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: ReaColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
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
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ReaButton(
                    label: tr('Appeler'),
                    icon: Icons.call_rounded,
                    height: 48,
                    isSecondary: true,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      launchUrl(Uri(scheme: 'tel', path: phone));
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ReaButton(
                    label: tr('WhatsApp'),
                    icon: Icons.chat_bubble_outline_rounded,
                    height: 48,
                    customBackground: ReaColors.whatsapp,
                    customForeground: Colors.white,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      contact(context, phone);
                    },
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
