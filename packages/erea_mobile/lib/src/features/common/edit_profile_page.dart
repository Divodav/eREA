import 'package:flutter/material.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../../ui.dart';

class EditProfilePage extends StatefulWidget {
  final bool requiredProfile;
  const EditProfilePage({super.key, this.requiredProfile = false});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final name = TextEditingController(), telephone = TextEditingController();
  final key = GlobalKey<FormState>();
  String? avatar;

  @override
  void initState() {
    super.initState();
    final p = app(context).state.profile;
    name.text = p?['full_name'] ?? '';
    telephone.text = p?['phone_number'] ?? '';
    avatar = p?['avatar_path'];
  }

  @override
  void dispose() {
    name.dispose();
    telephone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Screen(
      widget.requiredProfile ? 'Finaliser mon inscription' : 'Mon profil',
      action: widget.requiredProfile
          ? TextButton.icon(
              onPressed: () => app(context).repository.db.auth.signOut(),
              icon: const Icon(Icons.logout, size: 16),
              label: Text(tr('Déconnexion')),
            )
          : null,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (widget.requiredProfile) ...[
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: ReaColors.yellow.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: ReaColors.yellow.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    color: ReaColors.yellow,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tr(
                        app(context).product == Product.pro
                            ? 'Bienvenue sur eREA Pro ! Confirmez votre nom et votre numéro WhatsApp (+243) pour accéder à votre espace professionnel.'
                            : 'Bienvenue sur eREA ! Indiquez votre numéro WhatsApp (+243) pour finaliser votre compte et commander vos services.',
                      ),
                      style: const TextStyle(fontSize: 12.5, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: isDark
                      ? const Color(0xFF2A2A30)
                      : const Color(0xFFE5E7EB),
                  backgroundImage: avatar == null
                      ? null
                      : NetworkImage(app(context).repository.avatar(avatar!)),
                  child: avatar == null
                      ? Icon(
                          Icons.person,
                          size: 48,
                          color: isDark
                              ? const Color(0xFF71717A)
                              : const Color(0xFF9CA3AF),
                        )
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: () async {
                      final result = await app(context).perform(
                        () => app(context).repository.upload('avatars'),
                      );
                      if (result != null && mounted) {
                        setState(() => avatar = result);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: ReaColors.yellow,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        size: 18,
                        color: ReaColors.black,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              tr('Appuyez sur la caméra pour modifier la photo'),
              style: TextStyle(
                fontSize: 12,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
            ),
          ),
          if (app(context).product == Product.pro) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ReaColors.yellow.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: ReaColors.yellow.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                tr(
                  'Un changement de nom nécessite une nouvelle validation de votre identité.',
                ),
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Form(
            key: key,
            child: Column(
              children: [
                Field(
                  'Nom complet',
                  name,
                  icon: Icons.person_outline,
                ),
                Field(
                  'Téléphone WhatsApp (+243)',
                  telephone,
                  icon: Icons.phone_android_outlined,
                  keyboard: TextInputType.phone,
                  validator: (v) {
                    try {
                      phone(v ?? '');
                      return null;
                    } catch (e) {
                      return friendlyError(e);
                    }
                  },
                ),
                Detail(
                  'Email',
                  app(context).repository.db.auth.currentUser?.email ?? '',
                ),
              ],
            ),
          ),
        ],
      ),
      bottom: ActionButton(
        widget.requiredProfile ? 'Accéder à l’application' : 'Enregistrer',
        onPressed: () async {
          if (!key.currentState!.validate()) return;
          final controller = app(context);
          final ok = await controller.perform(() async {
            final normalizedPhone = phone(telephone.text);
            final phoneAvailable = await controller.repository.rpc(
              'check_phone_available',
              {'p_phone': normalizedPhone},
            );
            if (phoneAvailable == false) {
              throw StateError(
                'Ce numéro de téléphone ($normalizedPhone) est déjà associé à un autre compte eREA.',
              );
            }
            await controller.repository.rpc('save_profile', {
              'p_name': name.text.trim(),
              'p_phone': normalizedPhone,
              'p_avatar': avatar,
              'p_role': controller.product.name,
            });
            await controller.refresh(forceWait: true);
            return true;
          });
          if (ok == true && mounted && Navigator.of(context).canPop()) {
            back(context);
          }
        },
      ),
    );
  }
}
