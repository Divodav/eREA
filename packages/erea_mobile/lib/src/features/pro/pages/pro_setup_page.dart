import 'package:flutter/material.dart';

import '../../../ui.dart';
import '../../../common_pages.dart';
import 'kyc_page.dart';
import 'services_page.dart';
import 'salon_page.dart';

class ProSetupPage extends StatelessWidget {
  const ProSetupPage({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    'Devenir prestataire',
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          tr('Quatre étapes pour démarrer'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        ...[
          (
            Icons.person_outline,
            '1 · Informations et photo',
            const EditProfilePage(),
          ),
          (
            Icons.badge_outlined,
            '2 · Pièce d’identité et selfie',
            const KycPage(),
          ),
          (Icons.content_cut, '3 · Services et tarifs', const ServicesPage()),
          (
            Icons.storefront_outlined,
            '4 · Salon (facultatif)',
            const SalonPage(),
          ),
        ].map(
          (step) => Panel(
            child: ListTile(
              leading: Icon(step.$1, color: gold),
              title: Text(tr(step.$2)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(context, step.$3),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          tr(
            'La validation de votre identité est nécessaire avant de recevoir des demandes.',
          ),
        ),
      ],
    ),
    bottom: ActionButton(
      'Soumettre mon dossier',
      onPressed: () async {
        final ok = await app(context).perform(() async {
          final docs = await app(context).repository.rows(
            'pro_documents',
            field: 'pro_id',
            value: app(context).repository.uid,
          );
          await app(context).repository.rpc('submit_kyc', {
            'p_document_type':
                app(context).state.professional?['document_type'] ??
                'voter_card',
            'p_documents': docs
                .map(
                  (d) => {'kind': d['kind'], 'object_path': d['object_path']},
                )
                .toList(),
          });
          return true;
        });
        if (ok == true && context.mounted) back(context);
      },
    ),
  );
}
