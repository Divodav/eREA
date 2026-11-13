import 'package:flutter/material.dart';

import '../../push_notifications.dart';
import '../../ui.dart';

class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final confirmation = TextEditingController();

  @override
  void dispose() {
    confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Screen(
    'Supprimer mon compte',
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: ReaColors.error.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ReaColors.error.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: ReaColors.error,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr(
                    'Votre accès sera supprimé. Les documents comptables nécessaires à la traçabilité sont conservés. Une commande en cours ou un solde non nul doit être régularisé avant la suppression.',
                  ),
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Si vous avez utilisé Connexion avec Apple, retirez aussi l’autorisation eREA dans les réglages de votre compte Apple après la suppression.',
        ),
        const SizedBox(height: 24),
        Field(
          'Tapez SUPPRIMER pour confirmer',
          confirmation,
          icon: Icons.warning_amber_outlined,
        ),
      ],
    ),
    bottom: ActionButton(
      'Confirmer la suppression',
      secondary: true,
      onPressed: () => app(context).perform(() async {
        if (confirmation.text.trim().toUpperCase() != 'SUPPRIMER') {
          throw StateError('Tapez SUPPRIMER pour confirmer votre choix.');
        }
        final controller = app(context);
        final result = await controller.repository.edge('delete-account', {});
        final messenger = ScaffoldMessenger.of(context);
        final navigator = Navigator.of(context);
        await signOutErea();
        if (mounted) {
          navigator.popUntil((route) => route.isFirst);
          if (result is Map && result['pending'] == true) {
            messenger.showSnackBar(const SnackBar(
              content: Text('Votre demande est enregistrée. Le support terminera la suppression de votre compte.'),
            ));
          }
        }
      }),
    ),
  );
}
