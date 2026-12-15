import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../ui.dart';

/// Espace de facturation du professionnel, géré sur le web.
///
/// Règle stores (comptes développeur individuels Apple et Google) : l'app ne
/// présente aucun portefeuille, solde, montant, recharge ni moyen de paiement.
/// Elle propose seulement d'ouvrir l'espace Pro web dans le navigateur externe,
/// où le professionnel règle les commissions de ses prestations physiques.
/// Ne pas réintroduire ici les mots « wallet », « recharge », « solde » ou
/// « Mobile Money » : ils feraient classer l'app comme service financier.
const proBillingTitle = 'Facturation et règlement';
const proBillingSubtitle = 'Gérer sur erea-app.com';
const proBillingRequiredMessage =
    'Votre compte de facturation doit être à jour pour recevoir des demandes.';

/// Ouvre l'espace Pro web déjà connecté, via un lien à usage unique émis par
/// `create-pro-portal-handoff`. Seule l'adresse https://erea-app.com/espace-pro
/// est acceptée.
Future<void> openProBillingPortal(BuildContext context) async {
  try {
    final response = await app(context).repository.db.functions
        .invoke('create-pro-portal-handoff')
        .timeout(const Duration(seconds: 15));
    final data = response.data;
    final url = data is Map ? Uri.tryParse('${data['url'] ?? ''}') : null;
    if (url == null ||
        url.scheme != 'https' ||
        url.host != 'erea-app.com' ||
        url.path != '/espace-pro' ||
        !await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw StateError('Espace de facturation indisponible.');
    }
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          tr(
            'Impossible d’ouvrir votre espace de facturation. Vérifiez votre connexion puis réessayez.',
          ),
        ),
      ),
    );
  }
}

/// Message affiché quand le serveur refuse le passage en ligne parce que le
/// compte de facturation n'est pas à jour.
void showProBillingRequired(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(tr(proBillingRequiredMessage)),
      duration: const Duration(seconds: 6),
      action: SnackBarAction(
        label: tr('Gérer'),
        onPressed: () => openProBillingPortal(context),
      ),
    ),
  );
}
