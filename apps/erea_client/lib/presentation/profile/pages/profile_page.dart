import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/rea_colors.dart';
import '../../../core/theme/rea_text_styles.dart';
import '../../../core/widgets/rea_button.dart';
import '../../../core/widgets/rea_text_field.dart';
import '../../../core/router/app_router.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // Mock user data — TODO: charger depuis Supabase auth + profiles table
  final _firstNameCtrl = TextEditingController(text: 'Jean');
  final _lastNameCtrl = TextEditingController(text: 'Dupont');
  final _emailCtrl = TextEditingController(text: 'jean@example.com');
  final _phoneCtrl = TextEditingController(text: '+243 000 000 000');
  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    // TODO: upload vers Supabase Storage
    await ImagePicker().pickImage(source: ImageSource.gallery);
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    // TODO: UPDATE profiles table via Supabase
    await Future.delayed(const Duration(seconds: 1));
    setState(() { _isSaving = false; _isEditing = false; });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Profil mis à jour'),
          backgroundColor: ReaColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Déconnecter',
                style: TextStyle(color: ReaColors.error)),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      // TODO: Supabase.instance.client.auth.signOut()
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReaColors.grey,
      appBar: AppBar(
        title: const Text('Mon profil'),
        actions: [
          TextButton(
            onPressed: () {
              if (_isEditing) {
                _save();
              } else {
                setState(() => _isEditing = true);
              }
            },
            child: Text(
              _isEditing ? 'Enregistrer' : 'Modifier',
              style: ReaTextStyles.labelLarge
                  .copyWith(color: ReaColors.black),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Avatar
            Center(
              child: Stack(
                children: [
                  GestureDetector(
                    onTap: _isEditing ? _pickPhoto : null,
                    child: CircleAvatar(
                      radius: 48,
                      backgroundColor: ReaColors.dark,
                      child: Text(
                        '${_firstNameCtrl.text.isNotEmpty ? _firstNameCtrl.text[0] : "J"}${_lastNameCtrl.text.isNotEmpty ? _lastNameCtrl.text[0] : "D"}'
                            .toUpperCase(),
                        style: ReaTextStyles.h2
                            .copyWith(color: ReaColors.white),
                      ),
                    ),
                  ),
                  if (_isEditing)
                    Positioned(
                      bottom: 0, right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: ReaColors.yellow,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt_rounded,
                            size: 16, color: ReaColors.black),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${_firstNameCtrl.text} ${_lastNameCtrl.text}',
              style: ReaTextStyles.h3,
            ),
            Text(_emailCtrl.text,
                style: ReaTextStyles.bodySmall
                    .copyWith(color: const Color(0xFF9CA3AF))),
            const SizedBox(height: 24),

            // Informations personnelles
            _Section(
              title: 'Informations personnelles',
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ReaTextField(
                          label: 'Prénom',
                          controller: _firstNameCtrl,
                          enabled: _isEditing,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ReaTextField(
                          label: 'Nom',
                          controller: _lastNameCtrl,
                          enabled: _isEditing,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ReaTextField(
                    label: 'Téléphone',
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    enabled: _isEditing,
                  ),
                  const SizedBox(height: 12),
                  ReaTextField(
                    label: 'Adresse e-mail',
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    enabled: _isEditing,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Liens rapides
            _Section(
              title: 'Mon activité',
              child: Column(
                children: [
                  _ProfileLink(
                    icon: Icons.calendar_month_rounded,
                    label: 'Mes réservations',
                    onTap: () => context.go(AppRoutes.bookings),
                  ),
                  _ProfileLink(
                    icon: Icons.favorite_rounded,
                    label: 'Mes favoris',
                    onTap: () => context.go(AppRoutes.favorites),
                  ),
                  _ProfileLink(
                    icon: Icons.star_rounded,
                    label: 'Mes avis',
                    onTap: () {},
                    isLast: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Paramètres
            _Section(
              title: 'Paramètres',
              child: Column(
                children: [
                  _ProfileLink(
                    icon: Icons.notifications_outlined,
                    label: 'Notifications',
                    onTap: () {},
                  ),
                  _ProfileLink(
                    icon: Icons.lock_outline_rounded,
                    label: 'Changer le mot de passe',
                    onTap: () {},
                  ),
                  _ProfileLink(
                    icon: Icons.help_outline_rounded,
                    label: 'Aide & Support',
                    onTap: () {},
                    isLast: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Déconnexion
            ReaButton(
              text: 'Se déconnecter',
              style: ReaButtonStyle.tertiary,
              onPressed: _signOut,
            ),
            const SizedBox(height: 12),
            Text(
              'REA v1.0.0',
              style: ReaTextStyles.caption,
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title, style: ReaTextStyles.labelLarge),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: ReaColors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: child,
        ),
      ],
    );
  }
}

class _ProfileLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isLast;
  const _ProfileLink({
    required this.icon, required this.label,
    required this.onTap, this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: ReaColors.grey,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: ReaColors.black),
          ),
          title: Text(label, style: ReaTextStyles.bodyMedium),
          trailing: const Icon(Icons.chevron_right_rounded,
              color: Color(0xFF9CA3AF)),
          onTap: onTap,
        ),
        if (!isLast) const Divider(height: 1),
      ],
    );
  }
}
