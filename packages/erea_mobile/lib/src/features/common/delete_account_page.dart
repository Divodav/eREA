import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../ui.dart';

const _hideProWalletForPlay = bool.fromEnvironment('EREA_PRO_PLAY_NO_WALLET');

class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final password = TextEditingController();

  bool _requiresEmailPassword(User? user) {
    if (user == null) return true;

    final providers =
        user.identities?.map((identity) => identity.provider).toSet() ??
        <String>{};
    final primaryProvider = user.appMetadata['provider'] as String?;
    final hasEmailProvider =
        providers.contains('email') ||
        (providers.isEmpty && primaryProvider == 'email');
    final hasSocialProvider =
        providers.contains('google') ||
        providers.contains('apple') ||
        primaryProvider == 'google' ||
        primaryProvider == 'apple';

    // Keep password reauthentication for password accounts. Social-only users
    // confirm the action explicitly and use their current authenticated session.
    return hasEmailProvider || !hasSocialProvider;
  }

  Future<bool> _confirmDeactivation(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(tr('Confirmer la désactivation')),
          content: Text(
            tr(
              _hideProWalletForPlay
                  ? 'Cette action désactive l’accès à votre compte. L’e-mail de connexion et les dossiers liés aux commandes, aux transactions, à la vérification du compte et aux litiges restent conservés pour la traçabilité et les obligations applicables. Vous ne pourrez plus vous connecter à ce compte.'
                  : 'Cette action désactive l’accès à votre compte. L’e-mail de connexion et les dossiers liés aux commandes, au wallet, au KYC et aux litiges restent conservés pour la traçabilité et les obligations applicables. Vous ne pourrez plus vous connecter à ce compte.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(tr('Annuler')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: ReaColors.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(tr('Désactiver le compte')),
            ),
          ],
        ),
      ) ??
      false;

  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = app(context);
    final user = controller.repository.db.auth.currentUser;
    final requiresPassword = _requiresEmailPassword(user);

    return Screen(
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
                      _hideProWalletForPlay
                          ? 'La demande désactive votre accès et anonymise le nom, le téléphone et la photo de votre profil. L’e-mail de connexion et les données liées aux commandes, aux transactions, à la vérification du compte et aux litiges restent conservés pour la traçabilité et les obligations applicables. Toute commande en cours doit être terminée ou annulée avant la demande.'
                          : 'La demande désactive votre accès et anonymise le nom, le téléphone et la photo de votre profil. L’e-mail de connexion et les données liées aux commandes, au wallet, au KYC et aux litiges restent conservés pour la traçabilité et les obligations applicables. Une commande en cours ou un solde non nul doit être régularisé avant la demande.',
                    ),
                    style: const TextStyle(fontSize: 13, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (requiresPassword)
            Field(
              'Confirmez votre mot de passe',
              password,
              icon: Icons.lock_outline,
              secret: true,
            )
          else
            Text(
              tr(
                'Votre session Google ou Apple actuellement ouverte confirme votre identité. Aucun mot de passe eREA ne vous sera demandé.',
              ),
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
        ],
      ),
      bottom: ActionButton(
        'Confirmer la suppression',
        secondary: true,
        onPressed: () async {
          if (!await _confirmDeactivation(context) || !mounted) return;

          await app(context).perform(() async {
            final controller = app(context);
            final currentUser = controller.repository.db.auth.currentUser;
            if (currentUser == null) {
              throw const AuthException('Reconnectez-vous avant de continuer.');
            }

            if (requiresPassword) {
              final email = currentUser.email;
              if (email == null || email.isEmpty) {
                throw const AuthException(
                  'Aucune adresse e-mail ne permet de confirmer le mot de passe.',
                );
              }
              await controller.repository.db.auth.signInWithPassword(
                email: email,
                password: password.text,
              );
            }

            await controller.repository.edge('delete-account', {});
            await controller.signOut();
            if (mounted) {
              Navigator.of(context).popUntil((route) => route.isFirst);
            }
          });
        },
      ),
    );
  }
}
