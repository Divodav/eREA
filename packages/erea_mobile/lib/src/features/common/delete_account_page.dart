import 'package:flutter/material.dart';

import '../../ui.dart';

class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final password = TextEditingController();

  @override
  void dispose() {
    password.dispose();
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
        Field(
          'Confirmez votre mot de passe',
          password,
          icon: Icons.lock_outline,
          secret: true,
        ),
      ],
    ),
    bottom: ActionButton(
      'Confirmer la suppression',
      secondary: true,
      onPressed: () => app(context).perform(() async {
        final controller = app(context);
        await controller.repository.db.auth.signInWithPassword(
          email: controller.repository.db.auth.currentUser!.email!,
          password: password.text,
        );
        await controller.repository.edge('delete-account', {});
        await controller.repository.db.auth.signOut();
        if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
      }),
    ),
  );
}
