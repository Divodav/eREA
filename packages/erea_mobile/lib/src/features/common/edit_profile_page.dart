import 'package:flutter/material.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../../push_notifications.dart';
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
  bool isUploading = false;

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

  Future<void> _pickAvatar() async {
    if (isUploading) return;
    setState(() => isUploading = true);
    try {
      final result = await app(context).perform(
        () => app(context).repository.upload('avatars'),
      );
      if (result != null && mounted) {
        setState(() => avatar = result);
      }
    } finally {
      if (mounted) {
        setState(() => isUploading = false);
      }
    }
  }

  Widget _buildSectionHeader({
    required String title,
    required IconData icon,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            icon,
            size: 15,
            color: ReaColors.yellow,
          ),
          const SizedBox(width: 8),
          Text(
            tr(title),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmailField(BuildContext context, String email, bool isDark) {
    final displayEmail =
        email.trim().isEmpty ? tr('Non renseigné') : email.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E24) : const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? const Color(0xFF2E2E36) : ReaColors.greyBorder,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.alternate_email_rounded,
                size: 20,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tr('Adresse email'),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : ReaColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      displayEmail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: isDark ? ReaColors.white : ReaColors.black,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF2A2A32)
                      : const Color(0xFFE5E7EB).withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 12,
                      color: isDark
                          ? const Color(0xFF9CA3AF)
                          : ReaColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      tr('Lié'),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : ReaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text(
            tr('Rattachée à votre compte sécurisé eREA (non modifiable ici).'),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              color: isDark ? const Color(0xFF71717A) : ReaColors.textSubtle,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final email = app(context).repository.db.auth.currentUser?.email ?? '';

    return Screen(
      widget.requiredProfile ? 'Finaliser mon inscription' : 'Mon profil',
      action: widget.requiredProfile
          ? TextButton.icon(
              onPressed: signOutErea,
              icon: const Icon(Icons.logout, size: 16),
              label: Text(tr('Déconnexion')),
            )
          : null,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
            child: Column(
              children: [
                GestureDetector(
                  onTap: _pickAvatar,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark
                              ? const Color(0xFF27272A)
                              : ReaColors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: isDark ? 0.35 : 0.08,
                              ),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                          border: Border.all(
                            color: ReaColors.yellow.withValues(alpha: 0.8),
                            width: 2.5,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: isDark
                              ? const Color(0xFF2A2A30)
                              : const Color(0xFFE5E7EB),
                          backgroundImage: avatar == null
                              ? null
                              : NetworkImage(
                                  app(context).repository.avatar(avatar!),
                                ),
                          child: avatar == null
                              ? Icon(
                                  Icons.person_rounded,
                                  size: 52,
                                  color: isDark
                                      ? const Color(0xFF71717A)
                                      : const Color(0xFF9CA3AF),
                                )
                              : null,
                        ),
                      ),
                      Positioned(
                        bottom: 2,
                        right: 2,
                        child: Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: ReaColors.yellow,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF18181B)
                                  : ReaColors.white,
                              width: 2.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 17,
                            color: ReaColors.black,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pickAvatar,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF26262B)
                          : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF3F3F46)
                            : const Color(0xFFE5E7EB),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.photo_camera_outlined,
                          size: 14,
                          color: isDark ? ReaColors.white : ReaColors.black,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tr('Modifier la photo'),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: isDark ? ReaColors.white : ReaColors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Form(
            key: key,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionHeader(
                  title: 'COORDONNÉES PERSONNELLES',
                  icon: Icons.person_outline_rounded,
                  isDark: isDark,
                ),
                Field(
                  'Nom complet',
                  name,
                  icon: Icons.person_outline_rounded,
                  hint: 'Ex: Davin Kangombe',
                  textCapitalization: TextCapitalization.words,
                  helperText: 'Nom affiché sur vos demandes et factures',
                ),
                Field(
                  'Téléphone WhatsApp (+243)',
                  telephone,
                  icon: Icons.phone_android_rounded,
                  keyboard: TextInputType.phone,
                  hint: 'Ex: 0817947605 ou +243817947605',
                  helperText:
                      'Nécessaire pour la coordination et la livraison de vos services.',
                  validator: (v) {
                    try {
                      phone(v ?? '');
                      return null;
                    } catch (e) {
                      return friendlyError(e);
                    }
                  },
                ),
                const SizedBox(height: 12),
                _buildSectionHeader(
                  title: 'COMPTE & SÉCURITÉ',
                  icon: Icons.shield_outlined,
                  isDark: isDark,
                ),
                _buildEmailField(context, email, isDark),
              ],
            ),
          ),
          if (app(context).product == Product.pro) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ReaColors.yellow.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: ReaColors.yellow.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: ReaColors.yellow,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tr(
                        'Un changement de nom nécessite une nouvelle validation de votre identité professionnelle.',
                      ),
                      style: const TextStyle(fontSize: 12, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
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
