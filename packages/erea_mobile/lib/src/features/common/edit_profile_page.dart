import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../../ui.dart';
import 'avatar_crop_page.dart';
import 'whatsapp_auth_page.dart';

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
  bool _avatarSaving = false;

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

  Future<void> _chooseAvatar() async {
    if (_avatarSaving) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SingleChildScrollView(
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: Text(tr('Prendre une photo')),
                onTap: () => Navigator.of(context).pop(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(tr('Choisir dans la galerie')),
                onTap: () => Navigator.of(context).pop(ImageSource.gallery),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 20 * 1024 * 1024) {
        _showMessage('Cette photo est trop lourde. Choisissez-en une autre.');
        return;
      }

      final cropped = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(builder: (_) => AvatarCropPage(imageBytes: bytes)),
      );
      if (cropped == null || !mounted) return;

      await _saveAvatar(cropped);
    } catch (error) {
      if (mounted) _showMessage(friendlyError(error));
    }
  }

  Future<void> _saveAvatar(Uint8List bytes) async {
    final controller = app(context);
    setState(() => _avatarSaving = true);
    final path = await controller.perform(() async {
      final savedPath = await controller.repository.uploadAvatarBytes(bytes);
      await controller.repository.rpc('save_avatar', {'p_avatar': savedPath});
      return savedPath;
    });
    if (!mounted) return;
    setState(() => _avatarSaving = false);
    if (path is String && path.isNotEmpty) {
      setState(() => avatar = path);
      _showMessage('Photo de profil mise à jour.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(behavior: SnackBarBehavior.floating, content: Text(tr(message))),
    );
  }

  /// Numéro WhatsApp obligatoire pour tous : client et pro s'appellent sur
  /// WhatsApp dès que la commande est acceptée.
  bool get _phoneRequired => true;

  bool _verifyingPhone = false;

  /// État de vérification du numéro enregistré (code reçu sur WhatsApp).
  Widget _phoneVerification(bool isDark) {
    final profile = app(context).state.profile;
    final saved = '${profile?['phone_number'] ?? ''}';
    if (saved.isEmpty) return const SizedBox.shrink();
    final verified = profile?['phone_verified_at'] != null;
    if (verified) {
      return Padding(
        key: const Key('phone-verified'),
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            const Icon(
              Icons.verified_rounded,
              size: 18,
              color: Color(0xFF15803D),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                tr('Numéro WhatsApp vérifié'),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ReaColors.yellow.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ReaColors.yellow.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(
                'Votre numéro WhatsApp n’est pas encore vérifié. Recevez un code sur WhatsApp pour le confirmer et pouvoir vous connecter avec.',
              ),
              style: const TextStyle(fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 8),
            ReaButton(
              key: const Key('verify-phone'),
              label: tr('Vérifier mon numéro sur WhatsApp'),
              isSecondary: true,
              height: 44,
              isLoading: _verifyingPhone,
              onPressed: _verifyingPhone ? null : () => _verifyPhone(saved),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _verifyPhone(String saved) async {
    String typed;
    try {
      typed = phone(telephone.text);
    } catch (e) {
      _showMessage(friendlyError(e));
      return;
    }
    if (typed != saved) {
      _showMessage(
        'Enregistrez d’abord votre nouveau numéro, puis vérifiez-le.',
      );
      return;
    }
    setState(() => _verifyingPhone = true);
    try {
      final done = await verifyProfileNumber(context, saved);
      if (done && mounted) _showMessage('Numéro WhatsApp vérifié.');
    } catch (e) {
      if (mounted) _showMessage(whatsappOtpError(e));
    } finally {
      if (mounted) setState(() => _verifyingPhone = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final phoneRequired = _phoneRequired;

    return Screen(
      widget.requiredProfile ? 'Finaliser mon inscription' : 'Mon profil',
      action: widget.requiredProfile
          ? TextButton.icon(
              onPressed: () => app(context).signOut(),
              icon: const Icon(Icons.logout, size: 16),
              label: Text(tr('Déconnexion')),
            )
          : null,
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                        app(context).product == Product.pro &&
                                app(context).state.profile?['role'] == 'client'
                            ? 'Votre compte eREA Client reste actif : vos commandes et votre historique ne changent pas. Confirmez votre nom et votre numéro WhatsApp (+243) pour créer votre espace professionnel.'
                            : app(context).product == Product.pro
                            ? 'Bienvenue sur eREA Pro ! Confirmez votre nom et votre numéro WhatsApp (+243) pour accéder à votre espace professionnel.'
                            : 'Bienvenue sur eREA ! Indiquez votre nom et votre numéro WhatsApp (+243) : votre professionnel vous appellera dessus dès qu’il aura accepté votre commande.',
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
                GestureDetector(
                  onTap: _avatarSaving ? null : _chooseAvatar,
                  child: Container(
                    width: 100,
                    height: 100,
                    padding: const EdgeInsets.all(2.5),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: ReaColors.yellow,
                    ),
                    child: ClipOval(
                      child: Builder(
                        builder: (context) {
                          final placeholder = ColoredBox(
                            color: isDark
                                ? const Color(0xFF2A2A30)
                                : const Color(0xFFE5E7EB),
                            child: Icon(
                              Icons.person,
                              size: 48,
                              color: isDark
                                  ? ReaColors.textSubtle
                                  : ReaColors.textSubtle,
                            ),
                          );
                          if (avatar == null) return placeholder;
                          return Image(
                            image: ResizeImage(
                              NetworkImage(
                                app(context).repository.avatar(avatar!),
                              ),
                              width: 288,
                              height: 288,
                            ),
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                            frameBuilder: (context, child, frame, sync) =>
                                AnimatedOpacity(
                                  opacity: sync || frame != null ? 1 : 0,
                                  duration: const Duration(milliseconds: 250),
                                  child: child,
                                ),
                            errorBuilder: (_, _, _) => placeholder,
                          );
                        },
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Semantics(
                    button: true,
                    enabled: !_avatarSaving,
                    label: tr('Modifier la photo de profil'),
                    child: GestureDetector(
                      onTap: _avatarSaving ? null : _chooseAvatar,
                      behavior: HitTestBehavior.opaque,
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
                        child: _avatarSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: ReaColors.black,
                                ),
                              )
                            : const Icon(
                                Icons.camera_alt,
                                size: 18,
                                color: ReaColors.black,
                              ),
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
              tr(
                _avatarSaving
                    ? 'Enregistrement de la photo…'
                    : 'Appuyez sur la caméra pour modifier la photo',
              ),
              style: TextStyle(
                fontSize: 12,
                color: isDark ? ReaColors.textSubtle : ReaColors.textMuted,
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
                Field('Nom complet', name, icon: Icons.person_outline),
                Field(
                  phoneRequired
                      ? 'Téléphone WhatsApp (+243)'
                      : 'Téléphone WhatsApp (+243) – facultatif',
                  telephone,
                  icon: Icons.phone_android_outlined,
                  keyboard: TextInputType.phone,
                  inputAction: TextInputAction.done,
                  hint: '0812345678',
                  helper: 'Exemple : 0812345678 ou +243 812 345 678',
                  validator: (v) {
                    if (!phoneRequired && (v ?? '').trim().isEmpty) {
                      return null;
                    }
                    try {
                      phone(v ?? '');
                      return null;
                    } catch (e) {
                      return friendlyError(e);
                    }
                  },
                ),
                if (!widget.requiredProfile) _phoneVerification(isDark),
                if ((app(context).repository.db.auth.currentUser?.email ?? '')
                    .isNotEmpty)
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
          FocusManager.instance.primaryFocus?.unfocus();
          if (!key.currentState!.validate()) return;
          final controller = app(context);
          final ok = await controller.perform(() async {
            // Numéro vide autorisé côté client : on enregistre alors null.
            final String? normalizedPhone =
                !phoneRequired && telephone.text.trim().isEmpty
                ? null
                : phone(telephone.text);
            if (normalizedPhone != null) {
              final phoneAvailable = await controller.repository.rpc(
                'check_phone_available',
                {'p_phone': normalizedPhone},
              );
              if (phoneAvailable == false) {
                throw StateError(
                  'Ce numéro de téléphone ($normalizedPhone) est déjà associé à un autre compte eREA.',
                );
              }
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
