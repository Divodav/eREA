import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../ui.dart';

/// Textes complets, publiés sur le site. Apple (règle 5.1.1(i)) exige que la
/// politique de confidentialité soit accessible depuis l'app.
final legalTermsUrl = Uri.parse('https://erea-app.com/cgu');
final legalPrivacyUrl = Uri.parse('https://erea-app.com/confidentialite');

Future<void> _openLegalText(BuildContext context, Uri url) async {
  var opened = false;
  try {
    opened = await launchUrl(url, mode: LaunchMode.inAppBrowserView);
  } catch (_) {
    opened = false;
  }
  if (opened || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        tr('Impossible d’ouvrir la page. Vérifiez votre connexion puis réessayez.'),
      ),
    ),
  );
}

class LegalPage extends StatelessWidget {
  const LegalPage({super.key});

  @override
  Widget build(BuildContext context) => Screen(
    'Conditions et confidentialité',
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ReaCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Fonctionnement eREA'),
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr(
                  'eREA met en relation les clients et les professionnels de beauté à Kinshasa. Le prix convenu est payé en espèces au professionnel. Une commission de plateforme s’applique aux prestations terminées, selon les conditions professionnelles.',
                ),
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ReaCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Vos données'),
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr(
                  'Votre nom et votre téléphone sont partagés avec l’autre partie après l’acceptation de la commande. La position précise sert au déplacement et au suivi de la prestation. Les pièces d’identité des professionnels restent privées et sont examinées par des administrateurs autorisés. Vous pouvez supprimer votre compte à tout moment depuis les Paramètres : vos données personnelles sont alors effacées. Seuls restent les montants des commandes et des commissions, les règlements de facturation et les litiges.',
                ),
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ReaCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              _LegalLink(
                title: 'Politique de confidentialité',
                onTap: () => _openLegalText(context, legalPrivacyUrl),
              ),
              const Divider(height: 1),
              _LegalLink(
                title: 'Conditions générales d’utilisation',
                onTap: () => _openLegalText(context, legalTermsUrl),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _LegalLink extends StatelessWidget {
  final String title;
  final VoidCallback onTap;

  const _LegalLink({required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(
      tr(title),
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    ),
    trailing: const Icon(Icons.open_in_new_rounded, size: 18),
    onTap: onTap,
  );
}
