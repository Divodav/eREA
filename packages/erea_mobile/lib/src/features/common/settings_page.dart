import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/external_navigation.dart';
import '../../domain.dart';
import '../../ui.dart';
import '../pro/pages/background_guide.dart';
import 'delete_account_page.dart';
import 'legal_page.dart';
import 'password_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  static const _hairline = ReaColors.hairline;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pro = app(context).product == Product.pro;

    return Screen(
      'Paramètres',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          Text(
            tr('Votre expérience eREA, à votre façon.'),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: isDark ? ReaColors.textSubtle : ReaColors.textMuted,
            ),
          ),
          const SizedBox(height: 20),
          _sectionTitle('PRÉFÉRENCES', isDark),
          _group(
            isDark: isDark,
            children: [
              _row(
                context,
                title: 'Activer les notifications',
                subtitle:
                    'Alertes du téléphone pour les commandes et vos dossiers',
                icon: Icons.notifications_active_outlined,
                onTap: () => _enablePushNotifications(context),
              ),
              if (app(context).product == Product.pro &&
                  defaultTargetPlatform == TargetPlatform.android)
                _row(
                  context,
                  title: 'Rester en ligne hors de l’app',
                  subtitle: 'Batterie et démarrage automatique',
                  icon: Icons.battery_charging_full_rounded,
                  onTap: () => showBackgroundGuide(context),
                ),
              _row(
                context,
                title: 'Autorisations du téléphone',
                subtitle: 'Localisation, appareil photo et permissions',
                icon: Icons.tune_rounded,
                onTap: () => _openSystemSettings(context),
              ),
              _row(
                context,
                title: 'Langue',
                subtitle: 'Langue de l’application',
                icon: Icons.language_rounded,
                trailingText: 'Français',
              ),
            ],
          ),
          const SizedBox(height: 22),
          _sectionTitle('SÉCURITÉ & CONFIDENTIALITÉ', isDark),
          _group(
            isDark: isDark,
            children: [
              _row(
                context,
                title: 'Changer le mot de passe',
                subtitle: 'Sécurisez l’accès à votre compte',
                icon: Icons.lock_outline_rounded,
                onTap: () => open(context, const PasswordPage(update: true)),
              ),
              _row(
                context,
                title: 'Conditions et confidentialité',
                subtitle: 'Vos droits et la protection de vos données',
                icon: Icons.policy_outlined,
                onTap: () => open(context, const LegalPage()),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _sectionTitle('SESSION', isDark),
          _group(
            isDark: isDark,
            children: [
              _row(
                context,
                title: 'Se déconnecter',
                subtitle: 'Fermer votre session eREA',
                icon: Icons.logout_rounded,
                onTap: () => _logout(context),
              ),
              _row(
                context,
                title: 'Supprimer mon compte',
                subtitle: 'Action définitive et irréversible',
                icon: Icons.delete_outline_rounded,
                destructive: true,
                onTap: () => open(context, const DeleteAccountPage()),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              tr(pro ? 'eREA Pro · Kinshasa' : 'eREA Client · Kinshasa'),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
              ),
            ),
          ),
          const SizedBox(height: 4),
          // Repère visible des envois OTA : l'augmenter à chaque mise à jour
          // envoyée sans nouveau build (docs/Mises-a-jour-OTA.md).
          Center(
            child: Text(
              tr('Mise à jour 1'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: ReaColors.textSubtle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 7),
      child: Text(
        tr(title),
        style: TextStyle(
          fontFamily: 'Montserrat',
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
          color: isDark ? ReaColors.textSubtle : ReaColors.textMuted,
        ),
      ),
    );
  }

  Widget _group({required bool isDark, required List<Widget> children}) {
    return Material(
      color: isDark ? ReaColors.darkCard : Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: isDark ? ReaColors.darkBorder : _hairline),
        ),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  indent: 60,
                  color: isDark ? ReaColors.darkBorder : _hairline,
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    VoidCallback? onTap,
    String? trailingText,
    bool destructive = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = destructive
        ? ReaColors.error
        : (isDark ? ReaColors.white : ReaColors.black);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: destructive
                      ? ReaColors.error.withValues(alpha: 0.1)
                      : ReaColors.yellow.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: destructive
                      ? ReaColors.error
                      : (isDark ? ReaColors.yellow : ReaColors.black),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(title),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      tr(subtitle),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        height: 1.3,
                        color: isDark
                            ? ReaColors.textSubtle
                            : ReaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailingText != null) ...[
                const SizedBox(width: 8),
                Text(
                  tr(trailingText),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? ReaColors.darkTextSoft
                        : ReaColors.textMuted,
                  ),
                ),
              ] else if (onTap != null)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 19,
                  color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openSystemSettings(BuildContext context) async {
    try {
      await Geolocator.openAppSettings();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(tr('Impossible d’ouvrir les réglages du téléphone.')),
        ),
      );
    }
  }

  Future<void> _enablePushNotifications(BuildContext context) async {
    if (!EreaPushNotifications.isInitialized) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Le service de notifications est indisponible pour cette version.',
            ),
          ),
        ),
      );
      return;
    }
    try {
      final enabled = await app(context).enablePushNotifications();
      if (!context.mounted) return;
      if (enabled) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('Notifications activées.'))));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Autorisez les notifications dans les réglages du téléphone.'),
            ),
          ),
        );
        await _openSystemSettings(context);
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Impossible d’activer les notifications. Vérifiez votre connexion puis réessayez.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await confirm(
      context,
      'Se déconnecter ?',
      'Vous devrez vous reconnecter pour accéder à votre compte.',
      action: 'Se déconnecter',
    );
    if (!confirmed || !context.mounted) return;

    final controller = app(context);
    await controller.perform(() async {
      if (controller.product == Product.pro) {
        try {
          await controller.repository.rpc('set_live', {'p_live': false});
        } catch (_) {
          // La déconnexion reste possible même si le LIVE est indisponible.
        }
      }
      await controller.signOut();
    });
  }
}
