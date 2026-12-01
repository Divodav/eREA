import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../../ui.dart';
import '../../pro_pages.dart';
import 'delete_account_page.dart';
import 'edit_profile_page.dart';
import 'help_page.dart';
import 'legal_page.dart';
import 'notifications_page.dart';
import 'settings_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  static const _hairline = Color(0xFFE8E4DA);
  static const _warmSurface = Color(0xFFF7F4EC);
  static const _accentInk = Color(0xFF7A5200);

  @override
  Widget build(BuildContext context) {
    final controller = app(context);
    final pro = controller.product == Product.pro;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocSelector<
      AppController,
      AppState,
      ({
        Json? profile,
        Json? professional,
        int unread,
        bool notificationsLoaded,
      })
    >(
      selector: (state) => (
        profile: state.profile,
        professional: state.professional,
        unread: state.notifications.where(notificationUnread).length,
        notificationsLoaded: state.notificationsLoaded,
      ),
      builder: (context, state) {
        final profile = state.profile;
        final professional = state.professional;
        final unread = state.unread;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Text(
              tr('Profil'),
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              tr(
                pro
                    ? 'Votre espace professionnel eREA.'
                    : 'Gérez votre compte et vos préférences.',
              ),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
            ),
            const SizedBox(height: 14),
            _ProfileHeader(
              profile: profile,
              professional: professional,
              pro: pro,
              isDark: isDark,
              onEdit: () => open(context, const EditProfilePage()),
              avatarUrl: profile?['avatar_path'] == null
                  ? null
                  : controller.repository.avatar('${profile!['avatar_path']}'),
            ),
            const SizedBox(height: 22),
            _SectionTitle('MON COMPTE', isDark: isDark),
            _MenuGroup(
              isDark: isDark,
              items: [
                _MenuEntry(
                  title: 'Modifier mon profil',
                  subtitle: 'Nom, photo et numéro WhatsApp',
                  icon: Icons.edit_outlined,
                  onTap: () => open(context, const EditProfilePage()),
                ),
                _MenuEntry(
                  title: 'Notifications',
                  subtitle: 'Alertes de commande',
                  icon: Icons.notifications_none_outlined,
                  badge: !state.notificationsLoaded || unread == 0
                      ? null
                      : '$unread',
                  onTap: () => open(context, const NotificationsPage()),
                ),
                _MenuEntry(
                  title: 'Paramètres',
                  subtitle: 'Langue, mot de passe et localisation',
                  icon: Icons.settings_outlined,
                  onTap: () => open(context, const SettingsPage()),
                ),
              ],
            ),
            if (pro) ...[
              const SizedBox(height: 22),
              _SectionTitle('ESPACE PRESTATAIRE', isDark: isDark),
              _MenuGroup(
                isDark: isDark,
                items: [
                  _MenuEntry(
                    title: 'Mes services et tarifs',
                    subtitle: 'Prestations proposées',
                    icon: Icons.content_cut_outlined,
                    onTap: () => open(context, const ServicesPage()),
                  ),
                  _MenuEntry(
                    title: 'Mon salon et horaires',
                    subtitle: 'Adresse et ouverture',
                    icon: Icons.storefront_outlined,
                    onTap: () => open(context, const SalonPage()),
                  ),
                  _MenuEntry(
                    title: 'Documents d’identité (KYC)',
                    subtitle: professional?['verification_status'] == null
                        ? 'Vérification du compte'
                        : tr(
                            statusName(
                              '${professional!['verification_status']}',
                            ),
                          ),
                    icon: Icons.badge_outlined,
                    onTap: () => open(context, const KycPage()),
                  ),
                  _MenuEntry(
                    title: 'Mes avis clients',
                    subtitle: 'Retours sur vos prestations',
                    icon: Icons.star_outline_rounded,
                    onTap: () => open(context, const ReviewsPage()),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 22),
            _SectionTitle('SUPPORT & INFORMATIONS', isDark: isDark),
            _MenuGroup(
              isDark: isDark,
              items: [
                _MenuEntry(
                  title: 'Aide et support WhatsApp',
                  subtitle: 'Une question ? Écrivez-nous.',
                  icon: Icons.help_outline_rounded,
                  onTap: () => open(context, const HelpPage()),
                ),
                _MenuEntry(
                  title: 'Conditions générales & confidentialité',
                  subtitle: 'Vos droits et vos données',
                  icon: Icons.policy_outlined,
                  onTap: () => open(context, const LegalPage()),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _SectionTitle('SÉCURITÉ & SESSION', isDark: isDark),
            _MenuGroup(
              isDark: isDark,
              items: [
                _MenuEntry(
                  title: 'Supprimer mon compte',
                  subtitle: 'Action définitive et irréversible',
                  icon: Icons.delete_outline_rounded,
                  destructive: true,
                  onTap: () => open(context, const DeleteAccountPage()),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ReaButton(
              label: tr('Déconnexion'),
              icon: Icons.logout_rounded,
              height: 50,
              isDestructive: true,
              isSecondary: true,
              onPressed: () async {
                final ok = await confirm(
                  context,
                  'Déconnexion',
                  'Voulez-vous vraiment vous déconnecter de votre compte eREA ?',
                  action: 'Se déconnecter',
                );
                if (!ok || !context.mounted) return;
                await controller.perform(() async {
                  if (controller.product == Product.pro) {
                    try {
                      await controller.repository.rpc('set_live', {
                        'p_live': false,
                      });
                    } catch (_) {
                      // La déconnexion reste possible même si le LIVE est déj�
                      // indisponible.
                    }
                  }
                  await controller.signOut();
                });
              },
            ),
            const SizedBox(height: 18),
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
          ],
        );
      },
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final Json? profile;
  final Json? professional;
  final bool pro;
  final bool isDark;
  final VoidCallback onEdit;
  final String? avatarUrl;

  const _ProfileHeader({
    required this.profile,
    required this.professional,
    required this.pro,
    required this.isDark,
    required this.onEdit,
    required this.avatarUrl,
  });

  @override
  Widget build(BuildContext context) {
    final name = '${profile?['full_name'] ?? ''}'.trim();
    final displayName = name.isEmpty ? tr('Mon profil') : name;
    final phone = '${profile?['phone_number'] ?? ''}'.trim();
    final initial = displayName.characters.first.toUpperCase();
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : ProfilePage._hairline,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onEdit,
            child: CircleAvatar(
              radius: 32,
              backgroundColor: ReaColors.yellow.withValues(alpha: 0.2),
              backgroundImage: avatarUrl == null
                  ? null
                  : ResizeImage(
                      NetworkImage(avatarUrl!),
                      width: 192,
                      height: 192,
                    ),
              child: avatarUrl == null
                  ? Text(
                      initial,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: isDark ? ReaColors.white : ReaColors.black,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  phone.isEmpty ? tr('Ajoutez votre numéro WhatsApp') : phone,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: isDark
                        ? const Color(0xFF9CA3AF)
                        : ReaColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                if (largeText)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(
                          pro
                              ? statusName(
                                  '${professional?['verification_status'] ?? 'draft'}',
                                )
                              : 'Client eREA',
                        ),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? ReaColors.yellow
                              : ProfilePage._accentInk,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        tr('Kinshasa'),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: isDark
                              ? const Color(0xFF9CA3AF)
                              : ReaColors.textMuted,
                        ),
                      ),
                    ],
                  )
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (pro)
                        StatusBadge(
                          professional?['verification_status'] ?? 'draft',
                        )
                      else
                        _MetaChip(
                          label: 'Client eREA',
                          isDark: isDark,
                          accent: true,
                        ),
                      _MetaChip(
                        label: 'Kinshasa',
                        isDark: isDark,
                        icon: Icons.location_on_outlined,
                      ),
                    ],
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            tooltip: tr('Modifier mon profil'),
            icon: Icon(
              Icons.edit_outlined,
              size: 20,
              color: isDark ? ReaColors.yellow : ReaColors.black,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final String label;
  final bool isDark;
  final bool accent;
  final IconData? icon;

  const _MetaChip({
    required this.label,
    required this.isDark,
    this.accent = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: accent
            ? ReaColors.yellow.withValues(alpha: 0.14)
            : (isDark ? const Color(0xFF26262B) : ProfilePage._warmSurface),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 12,
              color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
            ),
            const SizedBox(width: 3),
          ],
          Text(
            tr(label),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: accent
                  ? (isDark ? ReaColors.yellow : const Color(0xFF7A5200))
                  : (isDark ? const Color(0xFFD4D4D8) : ReaColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final bool isDark;

  const _SectionTitle(this.title, {required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 7),
      child: Text(
        tr(title),
        style: TextStyle(
          fontFamily: 'Montserrat',
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
          color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
        ),
      ),
    );
  }
}

class _MenuEntry {
  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final bool destructive;
  final String? badge;

  const _MenuEntry({
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
    this.badge,
  });
}

class _MenuGroup extends StatelessWidget {
  final List<_MenuEntry> items;
  final bool isDark;

  const _MenuGroup({required this.items, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : ProfilePage._hairline,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  indent: 60,
                  color: isDark ? ReaColors.darkBorder : ProfilePage._hairline,
                ),
              _MenuRow(item: items[i], isDark: isDark),
            ],
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final _MenuEntry item;
  final bool isDark;

  const _MenuRow({required this.item, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final color = item.destructive
        ? ReaColors.error
        : (isDark ? ReaColors.white : ReaColors.black);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: item.destructive
                      ? ReaColors.error.withValues(alpha: 0.1)
                      : ReaColors.yellow.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  item.icon,
                  size: 18,
                  color: item.destructive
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
                      tr(item.title),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                    if (item.subtitle != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        tr(item.subtitle!),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          height: 1.3,
                          color: isDark
                              ? const Color(0xFF9CA3AF)
                              : ReaColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (item.badge != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: ReaColors.yellow,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    item.badge!,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: ReaColors.black,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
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
}
