import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../ui.dart';

class ReviewPage extends StatefulWidget {
  final String orderId;
  const ReviewPage(this.orderId, {super.key});

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  int rating = 5;
  final comment = TextEditingController();
  final tags = <String>{};
  bool isSubmitting = false;

  static const Map<int, String> kRatingLabels = {
    1: 'Décevant',
    2: 'Passable',
    3: 'Prestation correcte',
    4: 'Très bien !',
    5: 'Exceptionnel ! 🌟',
  };

  static const List<Map<String, String>> kTagOptions = [
    {'key': 'Ponctuel', 'label': '⏱️ Ponctuel'},
    {'key': 'Soigné', 'label': '✂️ Travail soigné'},
    {'key': 'Propre', 'label': '🧼 Hygiène impeccable'},
    {'key': 'Aimable', 'label': '😊 Très aimable'},
    {'key': 'Recommandé', 'label': '⭐ Je recommande'},
  ];

  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Screen(
      'Votre avis sur la prestation',
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E22) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  tr('Comment s’est passée votre prestation ?'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tr('Votre note aide la communauté eREA à Kinshasa.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? ReaColors.textSubtle : ReaColors.textMuted,
                  ),
                ),
                const SizedBox(height: 18),

                // Étoiles de notation : rétrécissent sur très petit écran.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(5, (i) {
                      final isFilled = i < rating;
                      return GestureDetector(
                        onTap: () => setState(() => rating = i + 1),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 150),
                            scale: isFilled ? 1.08 : 0.95,
                            child: Icon(
                              isFilled
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: ReaColors.yellow,
                              size: 42,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 10),

                // Mention dynamique
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    tr(kRatingLabels[rating] ?? ''),
                    key: ValueKey<int>(rating),
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: ReaColors.yellow,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text(
            tr('Points forts de l’artisan :'),
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: kTagOptions.map((opt) {
              final key = opt['key']!;
              final label = opt['label']!;
              final selected = tags.contains(key);
              return FilterChip(
                label: Text(tr(label)),
                selected: selected,
                selectedColor: ReaColors.yellow.withValues(alpha: 0.2),
                checkmarkColor: ReaColors.yellow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: selected
                        ? ReaColors.yellow
                        : (isDark
                              ? ReaColors.darkBorder
                              : ReaColors.greyBorder),
                  ),
                ),
                onSelected: (val) {
                  setState(() {
                    if (val) {
                      tags.add(key);
                    } else {
                      tags.remove(key);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 22),

          Field(
            'Laissez un commentaire (facultatif)',
            comment,
            lines: 4,
            requiredField: false,
          ),
        ],
      ),
      bottom: ReaButton(
        label: tr(isSubmitting ? 'Envoi en cours…' : 'Envoyer mon avis'),
        icon: isSubmitting ? null : Icons.send_rounded,
        isLoading: isSubmitting,
        onPressed: isSubmitting
            ? null
            : () async {
                setState(() => isSubmitting = true);
                final ok = await app(context).perform(() async {
                  await app(context).repository.rpc('submit_review', {
                    'p_order': widget.orderId,
                    'p_rating': rating,
                    'p_comment': comment.text.trim(),
                    'p_tags': tags.toList(),
                  });
                  return true;
                });
                if (mounted) setState(() => isSubmitting = false);
                if (ok == true && context.mounted) {
                  HapticFeedback.mediumImpact();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: const Color(0xFF15803D),
                      content: Text(
                        tr('Merci pour votre avis !'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                  // Avis envoyé : retour direct à l'accueil.
                  AppShell.goHome(context);
                }
              },
      ),
    );
  }
}
