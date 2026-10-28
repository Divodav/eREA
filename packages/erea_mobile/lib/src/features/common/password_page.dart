import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../ui.dart';

class PasswordPage extends StatefulWidget {
  final bool update;
  final String? initialEmail;
  const PasswordPage({super.key, this.update = false, this.initialEmail});

  @override
  State<PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends State<PasswordPage> {
  final field = TextEditingController();
  final key = GlobalKey<FormState>();
  bool sent = false;

  @override
  void initState() {
    super.initState();
    if (!widget.update && widget.initialEmail != null) {
      field.text = widget.initialEmail!;
    }
  }

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Screen(
    widget.update ? 'Nouveau mot de passe' : 'Mot de passe oublié',
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: key,
        child: Column(
          children: [
            Text(
              tr(
                sent
                    ? 'Vérifiez votre boîte mail. Un lien a été envoyé si cette adresse possède un compte.'
                    : widget.update
                    ? 'Choisissez un mot de passe de 8 caractères minimum.'
                    : 'Recevez un lien pour réinitialiser votre mot de passe.',
              ),
              style: const TextStyle(fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 24),
            Field(
              widget.update ? 'Mot de passe' : 'Email',
              field,
              icon: widget.update ? Icons.lock_outline : Icons.mail_outline,
              secret: widget.update,
              validator: (v) => widget.update
                  ? ((v?.length ?? 0) < 8 ? tr('8 caractères minimum.') : null)
                  : (v?.contains('@') == true
                        ? null
                        : tr('Indiquez un email valide.')),
            ),
            const SizedBox(height: 12),
            ActionButton(
              widget.update ? 'Enregistrer' : 'Envoyer le lien',
              onPressed: sent
                  ? null
                  : () async {
                      if (!key.currentState!.validate()) return;
                      final controller = app(context);
                      final ok = await controller.perform(() async {
                        if (widget.update) {
                          await controller.repository.db.auth.updateUser(
                            UserAttributes(password: field.text),
                          );
                          controller.recovered();
                        } else {
                          await controller.repository.db.auth
                              .resetPasswordForEmail(
                                field.text.trim(),
                                redirectTo:
                                    'erea-${controller.product.name}://auth-callback',
                              );
                        }
                        return true;
                      });
                      if (ok == true && mounted) {
                        if (widget.update && Navigator.of(context).canPop()) {
                          back(context);
                        } else {
                          setState(() => sent = true);
                        }
                      }
                    },
            ),
          ],
        ),
      ),
    ),
  );
}
