import 'package:flutter/material.dart';

import '../../domain.dart';
import '../../ui.dart';

const _hideProWalletForPlay = bool.fromEnvironment('EREA_PRO_PLAY_NO_WALLET');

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
                  _hideProWalletForPlay && app(context).product == Product.pro
                      ? 'eREA met en relation les clients et les professionnels de beauté à Kinshasa. Le prix convenu est payé en espèces au professionnel. Une commission de plateforme s’applique aux prestations terminées, selon les conditions professionnelles.'
                      : 'eREA met en relation clients et professionnels de beauté à Kinshasa. Le prix confirmé est payé en espèces au professionnel. Les professionnels rechargent leur wallet pour régler les commissions de la plateforme.',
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
                  _hideProWalletForPlay && app(context).product == Product.pro
                      ? 'Votre nom et votre téléphone sont partagés avec l’autre partie après l’acceptation de la commande. La position précise sert au déplacement et au suivi de la prestation. Les pièces d’identité des professionnels restent privées et sont examinées par des administrateurs autorisés. La désactivation du compte anonymise certains champs du profil; l’e-mail de connexion et les dossiers de commande, de transaction, de vérification et de litige restent conservés selon leur nature et les obligations applicables.'
                      : 'Votre nom et votre téléphone sont partagés avec l’autre partie après l’acceptation de la commande. La position précise sert au déplacement et au suivi de la prestation. Les pièces d’identité des professionnels restent privées et sont examinées par des administrateurs autorisés. La désactivation du compte anonymise certains champs du profil; l’e-mail de connexion et les dossiers de commande, wallet, KYC et litige restent conservés selon leur nature et les obligations applicables.',
                ),
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
