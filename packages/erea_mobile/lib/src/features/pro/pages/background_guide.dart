import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../ui.dart';

/// Guide « Rester en ligne hors de l'application » (Android).
///
/// Beaucoup de téléphones (Tecno, Infinix, itel, Xiaomi, Samsung…) arrêtent
/// les applications en arrière-plan pour économiser la batterie. eREA Pro
/// tourne alors sans pouvoir prévenir le serveur, et le pro passe hors ligne.
/// Ce guide explique comment retirer eREA Pro de l'économie d'énergie ; il
/// s'affiche une fois au premier passage en ligne et reste accessible depuis
/// les Paramètres.
const _shownKey = 'erea_background_guide_shown';

Future<void> showBackgroundGuideOnce(BuildContext context) async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(_shownKey) == true || !context.mounted) return;
  await prefs.setBool(_shownKey, true);
  if (!context.mounted) return;
  await showBackgroundGuide(context);
}

Future<void> showBackgroundGuide(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              tr('Restez en ligne hors de l’application'),
              style: const TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              tr(
                'Vous restez en ligne quand vous quittez eREA Pro ou verrouillez l’écran. Certains téléphones arrêtent pourtant les applications pour économiser la batterie : vous passeriez alors hors ligne sans le vouloir.',
              ),
              style: const TextStyle(fontSize: 14, height: 1.45),
            ),
            const SizedBox(height: 16),
            for (final step in _steps)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: ReaColors.yellow,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tr(step),
                        style: const TextStyle(fontSize: 13.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            ReaButton(
              label: tr('Ouvrir les réglages d’eREA Pro'),
              icon: Icons.settings_outlined,
              height: 50,
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                await Geolocator.openAppSettings();
              },
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: Text(tr('Plus tard')),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

const _steps = [
  'Batterie : choisissez « Sans restriction » (ou « Ne pas optimiser »).',
  'Tecno, Infinix, itel : Gestionnaire du téléphone › Démarrage automatique : activez eREA Pro.',
  'Xiaomi, Redmi : activez « Démarrage automatique » et « Aucune restriction ».',
  'Samsung : Batterie › Applications jamais en veille : ajoutez eREA Pro.',
  'Ne fermez pas eREA Pro depuis les applications récentes : le téléphone l’arrêterait.',
];
