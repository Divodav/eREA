import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../domain.dart';
import '../../../ui.dart';

class KycPage extends StatefulWidget {
  const KycPage({super.key});
  @override
  State<KycPage> createState() => _KycPageState();
}

class _KycPageState extends State<KycPage> {
  String type = 'voter_card';
  final documents = <String, String>{};
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    type = app(context).state.professional?['document_type'] ?? 'voter_card';
    final rows = await app(context).perform(
      () => app(context).repository.rows(
        'pro_documents',
        field: 'pro_id',
        value: app(context).repository.uid,
      ),
    );
    if (mounted)
      setState(() {
        for (final r in rows ?? <Json>[])
          documents[r['kind']] = '${r['object_path']}';
      });
  }

  @override
  Widget build(BuildContext context) => Screen(
    'Vérification d’identité',
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          tr(
            'Vos documents restent confidentiels et servent uniquement à vérifier votre identité.',
          ),
        ),
        const SizedBox(height: 20),
        SelectField<String>(
          label: 'Type de pièce',
          value: type,
          icon: Icons.badge_outlined,
          sheetTitle: 'Type de pièce d’identité',
          sheetSubtitle:
              'Sélectionnez le document officiel que vous souhaitez soumettre',
          options: const [
            SelectOption(
              value: 'voter_card',
              label: 'Carte d’électeur',
              subtitle: 'Carte d’électeur officielle de la RDC',
              icon: Icons.how_to_vote_outlined,
            ),
            SelectOption(
              value: 'passport',
              label: 'Passeport',
              subtitle: 'Passeport biométrique en cours de validité',
              icon: Icons.menu_book_outlined,
            ),
            SelectOption(
              value: 'national_id',
              label: 'Carte nationale',
              subtitle: 'Carte d’identité nationale officielle',
              icon: Icons.credit_card_outlined,
            ),
          ],
          onChanged: (v) => setState(() => type = v),
        ),
        const SizedBox(height: 20),
        ...[('front', 'Recto'), ('back', 'Verso'), ('selfie', 'Selfie')].map(
          (d) => Panel(
            child: ListTile(
              leading: Icon(
                documents.containsKey(d.$1)
                    ? Icons.check_circle
                    : Icons.camera_alt_outlined,
                color: gold,
              ),
              title: Text(tr(d.$2)),
              subtitle: Text(
                tr(
                  documents.containsKey(d.$1)
                      ? 'Document enregistré'
                      : 'Photo requise',
                ),
              ),
              trailing: const Icon(Icons.add_a_photo_outlined),
              onTap: () async {
                final p = await app(context).perform(() async {
                  final path = await app(context).repository
                      .upload('kyc-documents', source: ImageSource.camera);
                  if (path != null)
                    await app(context).repository.rpc('save_kyc_document', {
                      'p_document_type': type,
                      'p_kind': d.$1,
                      'p_path': path,
                    });
                  return path;
                });
                if (p != null && mounted) setState(() => documents[d.$1] = p);
              },
            ),
          ),
        ),
        const SizedBox(height: 20),
        StatusBadge(
          app(context).state.professional?['verification_status'] ?? 'draft',
        ),
        if (app(context).state.professional?['verification_reason'] != null)
          Text('${app(context).state.professional!['verification_reason']}'),
      ],
    ),
    bottom: ActionButton(
      'Enregistrer mes documents',
      onPressed: documents.length != 3 ? null : () => back(context),
    ),
  );
}
