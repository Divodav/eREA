import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../domain.dart';
import '../../push_notifications.dart';
import '../../ui.dart';
import 'delete_account_page.dart';
import 'legal_page.dart';
import 'password_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => Screen(
    'Paramètres',
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _settingTile(
          title: 'Localisation et notifications',
          icon: Icons.notifications_active_outlined,
          onTap: () => Geolocator.openAppSettings(),
        ),
        _settingTile(
          title: 'Langue',
          subtitle: 'Français',
          icon: Icons.language,
          onTap: () {},
        ),
        _settingTile(
          title: 'Changer le mot de passe',
          icon: Icons.lock_outline,
          onTap: () => open(context, const PasswordPage(update: true)),
        ),
        _settingTile(
          title: 'Conditions et confidentialité',
          icon: Icons.description_outlined,
          onTap: () => open(context, const LegalPage()),
        ),
        _settingTile(
          title: 'Version de l’application',
          subtitle: 'eREA 1.0.0 · Production',
          icon: Icons.info_outline,
          onTap: () {},
        ),
        const SizedBox(height: 16),
        ReaCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.logout, color: ReaColors.yellow),
                title: Text(
                  tr('Se déconnecter'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () async {
                  if (await confirm(
                        context,
                        'Se déconnecter ?',
                        'Vous devrez vous reconnecter pour accéder à votre compte.',
                      ) &&
                      context.mounted) {
                    final controller = app(context);
                    await controller.perform(() async {
                      if (controller.product == Product.pro) {
                        await controller.repository.rpc('set_live', {
                          'p_live': false,
                        });
                      }
                      await signOutErea();
                    });
                    if (context.mounted) {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    }
                  }
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: ReaColors.error,
                ),
                title: Text(
                  tr('Supprimer mon compte'),
                  style: const TextStyle(
                    color: ReaColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () => open(context, const DeleteAccountPage()),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _settingTile({
    required String title,
    String? subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ReaCard(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: ListTile(
          leading: Icon(icon, size: 22),
          title: Text(
            tr(title),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          subtitle: subtitle != null
              ? Text(
                  tr(subtitle),
                  style: const TextStyle(
                    fontSize: 12,
                    color: ReaColors.textMuted,
                  ),
                )
              : null,
          trailing: const Icon(Icons.chevron_right, size: 20),
        ),
      ),
    );
  }
}
