import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

/// Profil du compte, affiché dans l'onglet « Profil » ou ouvert comme page
/// (depuis l'accueil Pro ou une notification).
///
/// Ouverte seule, la page fournit son propre [Scaffold] : sans lui, Flutter
/// n'a pas d'ancêtre `Material` (textes soulignés en jaune) et le contenu passe
/// sous la barre d'état.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final hostedInShell = Scaffold.maybeOf(context) != null;
    final body = _ProfileBody(showHeading: hostedInShell);
    return hostedInShell ? body : Screen('Profil', child: body);
  }
}

class _ProfileBody extends StatelessWidget {
  final bool showHeading;

  const _ProfileBody({required this.showHeading});

  @override
  Widget build(BuildContext context) {
    final controller = app(context);
    final pro = controller.product == Product.pro;
    final palette = _Palette.of(context);

    return BlocSelector<
      AppController,
      AppState,
      ({
        Json? profile,
        bool profileLoaded,
        Json? professional,
        int unread,
        bool notificationsLoaded,
      })
    >(
      selector: (state) => (
        profile: state.profile,
        profileLoaded: state.profileLoaded,
        professional: state.professional,
        unread: state.notifications.where(notificationUnread).length,
        notificationsLoaded: state.notificationsLoaded,
      ),
      builder: (context, state) {
        final profile = state.profile;
        final professional = state.professional;
        final verification =
            '${professional?['verification_status'] ?? 'draft'}';
        final unreadBadge = !state.notificationsLoaded || state.unread == 0
            ? null
            : (state.unread > 99 ? '99+' : '${state.unread}');
        final avatarUrl = profile?['avatar_path'] == null
            ? null
            : controller.repository.avatar('${profile!['avatar_path']}');
        void editProfile() => open(context, const EditProfilePage());

        var step = 0;
        Widget reveal(Widget child) => _Reveal(index: step++, child: child);

        return RefreshIndicator(
          color: ReaColors.black,
          backgroundColor: ReaColors.yellow,
          onRefresh: () => controller.refresh(forceWait: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, showHeading ? 12 : 8, 16, 32),
            children: [
              if (showHeading)
                Padding(
                  padding: const EdgeInsets.only(left: 2, bottom: 14),
                  child: Semantics(
                    header: true,
                    child: Text(
                      tr('Profil'),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: palette.ink,
                      ),
                    ),
                  ),
                ),

              reveal(
                profile == null && !state.profileLoaded
                    ? const _IdentitySkeleton()
                    : _IdentityCard(
                        profile: profile,
                        pro: pro,
                        verification: verification,
                        avatarUrl: avatarUrl,
                        onEdit: editProfile,
                        onKyc: () => open(context, const KycPage()),
                      ),
              ),

              if (pro) ...[
                const SizedBox(height: 14),
                reveal(
                  _QuickGrid(
                    palette: palette,
                    items: [
                      _Quick(
                        'Services',
                        Icons.content_cut_rounded,
                        () => open(context, const ServicesPage()),
                      ),
                      _Quick(
                        'Salon',
                        Icons.storefront_rounded,
                        () => open(context, const SalonPage()),
                      ),
                      _Quick(
                        'Avis',
                        Icons.star_rounded,
                        () => open(context, const ReviewsPage()),
                      ),
                      _Quick(
                        'Documents',
                        Icons.badge_rounded,
                        () => open(context, const KycPage()),
                        alert: verification != 'approved',
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),
              reveal(
                _MenuSection(
                  title: 'Mon compte',
                  palette: palette,
                  items: [
                    _MenuEntry(
                      title: 'Modifier mon profil',
                      subtitle: 'Nom, photo et numéro WhatsApp',
                      icon: Icons.person_outline_rounded,
                      onTap: editProfile,
                    ),
                    _MenuEntry(
                      title: 'Notifications',
                      subtitle: unreadBadge == null
                          ? 'Alertes de commande'
                          : '${state.unread} non lue${state.unread > 1 ? 's' : ''}',
                      icon: Icons.notifications_none_rounded,
                      badge: unreadBadge,
                      onTap: () => open(context, const NotificationsPage()),
                    ),
                    _MenuEntry(
                      title: 'Paramètres',
                      subtitle: 'Langue, mot de passe et localisation',
                      icon: Icons.tune_rounded,
                      onTap: () => open(context, const SettingsPage()),
                    ),
                  ],
                ),
              ),

              if (pro) ...[
                const SizedBox(height: 22),
                reveal(
                  _MenuSection(
                    title: 'Espace prestataire',
                    palette: palette,
                    items: [
                      _MenuEntry(
                        title: 'Mes services',
                        subtitle: 'Prestations proposées',
                        icon: Icons.content_cut_rounded,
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
                        subtitle: tr(statusName(verification)),
                        icon: Icons.badge_outlined,
                        trailingStatus: verification,
                        onTap: () => open(context, const KycPage()),
                      ),
                      _MenuEntry(
                        title: 'Mes avis clients',
                        subtitle: 'Retours sur vos prestations',
                        icon: Icons.star_outline_rounded,
                        onTap: () => open(context, const ReviewsPage()),
                      ),
                      _MenuEntry(
                        title: proBillingTitle,
                        subtitle: proBillingSubtitle,
                        icon: Icons.receipt_long_outlined,
                        external: true,
                        onTap: () => openProBillingPortal(context),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 22),
              reveal(
                _MenuSection(
                  title: 'Aide et informations',
                  palette: palette,
                  items: [
                    _MenuEntry(
                      title: 'Aide et support WhatsApp',
                      subtitle: 'Une question ? Écrivez-nous.',
                      icon: Icons.chat_bubble_outline_rounded,
                      onTap: () => open(context, const HelpPage()),
                    ),
                    _MenuEntry(
                      title: 'Conditions et confidentialité',
                      subtitle: 'Vos droits et vos données',
                      icon: Icons.policy_outlined,
                      onTap: () => open(context, const LegalPage()),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),
              reveal(
                _MenuSection(
                  title: 'Session',
                  palette: palette,
                  items: [
                    _MenuEntry(
                      title: 'Se déconnecter',
                      icon: Icons.logout_rounded,
                      showChevron: false,
                      onTap: () => _signOut(context, controller),
                    ),
                    _MenuEntry(
                      title: 'Supprimer mon compte',
                      subtitle: 'Action définitive et irréversible',
                      icon: Icons.delete_outline_rounded,
                      destructive: true,
                      onTap: () => open(context, const DeleteAccountPage()),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),
              Center(
                child: Text(
                  tr(pro ? 'eREA Pro · Kinshasa' : 'eREA Client · Kinshasa'),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: palette.subtle,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _signOut(BuildContext context, AppController controller) async {
    final ok = await confirm(
      context,
      'Déconnexion',
      'Voulez-vous vraiment vous déconnecter de votre compte eREA ?',
      action: 'Se déconnecter',
    );
    if (!ok || !context.mounted) return;
    HapticFeedback.mediumImpact();
    await controller.perform(() async {
      if (controller.product == Product.pro) {
        try {
          await controller.repository.rpc('set_live', {'p_live': false});
        } catch (_) {
          // La déconnexion reste possible même si le LIVE est déjà
          // indisponible.
        }
      }
      await controller.signOut();
    });
  }
}

/// Couleurs de surface selon le thème (Pro sombre, Client clair).
class _Palette {
  final bool dark;
  final Color ink, muted, subtle, card, border, divider, iconBg, iconInk;

  const _Palette._({
    required this.dark,
    required this.ink,
    required this.muted,
    required this.subtle,
    required this.card,
    required this.border,
    required this.divider,
    required this.iconBg,
    required this.iconInk,
  });

  factory _Palette.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark
        ? const _Palette._(
            dark: true,
            ink: ReaColors.white,
            muted: ReaColors.darkTextMuted,
            subtle: Color(0xFF8B8B94),
            card: ReaColors.darkCard,
            border: ReaColors.darkBorder,
            divider: Color(0xFF26262C),
            iconBg: ReaColors.darkRaised,
            iconInk: ReaColors.yellow,
          )
        : const _Palette._(
            dark: false,
            ink: ReaColors.black,
            muted: ReaColors.textMuted,
            subtle: Color(0xFF85858C),
            card: ReaColors.white,
            border: Color(0xFFECEAE4),
            divider: Color(0xFFF0EEE9),
            iconBg: ReaColors.goldLight,
            iconInk: ReaColors.black,
          );
  }
}

// ---------------------------------------------------------------------------
// Carte d'identité
// ---------------------------------------------------------------------------

class _IdentityCard extends StatelessWidget {
  final Json? profile;
  final bool pro;
  final String verification;
  final String? avatarUrl;
  final VoidCallback onEdit;
  final VoidCallback onKyc;

  const _IdentityCard({
    required this.profile,
    required this.pro,
    required this.verification,
    required this.avatarUrl,
    required this.onEdit,
    required this.onKyc,
  });

  @override
  Widget build(BuildContext context) {
    final name = '${profile?['full_name'] ?? ''}'.trim();
    final displayName = name.isEmpty ? tr('Mon profil') : name;
    final phone = '${profile?['phone_number'] ?? ''}'.trim();
    final initial = displayName.characters.first.toUpperCase();
    final approved = verification == 'approved';

    return Container(
      decoration: BoxDecoration(
        color: ReaColors.darkHero,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF232328)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 30,
            offset: const Offset(0, 16),
            spreadRadius: -18,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Halo jaune de la marque, comme sur la carte de solde.
          Positioned(
            right: -70,
            top: -90,
            child: IgnorePointer(
              child: Container(
                width: 230,
                height: 230,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      ReaColors.yellow.withValues(alpha: 0.32),
                      ReaColors.yellow.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 12, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _Avatar(url: avatarUrl, initial: initial, onTap: onEdit),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 20,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: ReaColors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                phone.isEmpty
                                    ? Icons.add_circle_outline_rounded
                                    : Icons.phone_iphone_rounded,
                                size: 14,
                                color: phone.isEmpty
                                    ? ReaColors.yellow
                                    : ReaColors.darkTextMuted,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  phone.isEmpty
                                      ? tr('Ajoutez votre numéro WhatsApp')
                                      : phone,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    fontWeight: phone.isEmpty
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: phone.isEmpty
                                        ? ReaColors.yellow
                                        : ReaColors.darkTextSoft,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: onEdit,
                      tooltip: tr('Modifier mon profil'),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.08),
                        minimumSize: const Size(44, 44),
                      ),
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 19,
                        color: ReaColors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (pro)
                      _Chip(
                        label: statusName(verification),
                        color: approved
                            ? ReaColors.success
                            : verification == 'rejected'
                            ? ReaColors.error
                            : ReaColors.yellow,
                        icon: approved
                            ? Icons.verified_rounded
                            : Icons.hourglass_top_rounded,
                      )
                    else
                      const _Chip(
                        label: 'Client eREA',
                        color: ReaColors.yellow,
                        icon: Icons.favorite_rounded,
                      ),
                    const _Chip(
                      label: 'Kinshasa',
                      icon: Icons.location_on_outlined,
                    ),
                  ],
                ),
                if (pro && !approved) ...[
                  const SizedBox(height: 14),
                  Material(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: onKyc,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                tr(
                                  verification == 'rejected'
                                      ? 'Votre dossier doit être corrigé pour recevoir des commandes.'
                                      : 'Complétez votre dossier pour recevoir des commandes.',
                                ),
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13,
                                  height: 1.4,
                                  color: Color(0xFFECECEF),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: ReaColors.yellow,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String? url;
  final String initial;
  final VoidCallback onTap;

  const _Avatar({
    required this.url,
    required this.initial,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: ReaColors.yellow,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          fontFamily: 'Montserrat',
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: ReaColors.black,
        ),
      ),
    );

    return Semantics(
      button: true,
      label: tr('Modifier la photo de profil'),
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 76,
          height: 76,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: ReaColors.yellow,
                ),
                child: ClipOval(
                  child: url == null
                      ? fallback
                      : Image(
                          image: ResizeImage(
                            NetworkImage(url!),
                            width: 228,
                            height: 228,
                          ),
                          fit: BoxFit.cover,
                          width: 71,
                          height: 71,
                          gaplessPlayback: true,
                          frameBuilder: (context, child, frame, sync) =>
                              AnimatedOpacity(
                                opacity: sync || frame != null ? 1 : 0,
                                duration: const Duration(milliseconds: 250),
                                child: child,
                              ),
                          errorBuilder: (_, _, _) => fallback,
                        ),
                ),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: ReaColors.yellow,
                    shape: BoxShape.circle,
                    border: Border.all(color: ReaColors.darkHero, width: 2.5),
                  ),
                  child: const Icon(
                    Icons.photo_camera_rounded,
                    size: 13,
                    color: ReaColors.black,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color? color;
  final IconData? icon;

  const _Chip({required this.label, this.color, this.icon});

  @override
  Widget build(BuildContext context) {
    final fg = color ?? ReaColors.darkTextSoft;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color == null
            ? Colors.white.withValues(alpha: 0.08)
            : color!.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          // Grand texte : le libellé passe à la ligne au lieu de déborder.
          Flexible(
            child: Text(
              tr(label),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IdentitySkeleton extends StatelessWidget {
  const _IdentitySkeleton();

  @override
  Widget build(BuildContext context) {
    return const ReaSkeletonPanel(
      height: 150,
      radius: 28,
      child: Row(
        children: [
          ReaSkeleton(width: 76, height: 76, circle: true),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ReaSkeletonLine(width: 160, height: 18),
                SizedBox(height: 10),
                ReaSkeletonLine(width: 120, height: 12),
                SizedBox(height: 14),
                ReaSkeletonLine(width: 150, height: 22),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Raccourcis Pro
// ---------------------------------------------------------------------------

class _Quick {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool alert;

  const _Quick(this.label, this.icon, this.onTap, {this.alert = false});
}

class _QuickGrid extends StatelessWidget {
  final List<_Quick> items;
  final _Palette palette;

  const _QuickGrid({required this.items, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _QuickTile(item: items[i], palette: palette),
          ),
        ],
      ],
    );
  }
}

class _QuickTile extends StatelessWidget {
  final _Quick item;
  final _Palette palette;

  const _QuickTile({required this.item, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.selectionClick();
          item.onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 82),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.border),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: palette.iconBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.icon, size: 20, color: palette.iconInk),
                  ),
                  if (item.alert)
                    Positioned(
                      right: -3,
                      top: -3,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: ReaColors.yellow,
                          shape: BoxShape.circle,
                          border: Border.all(color: palette.card, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                tr(item.label),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: palette.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Menus
// ---------------------------------------------------------------------------

class _MenuEntry {
  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final bool destructive;
  final bool showChevron;
  final String? badge;
  final String? trailingStatus;

  /// Ouvre une page web dans le navigateur : flèche sortante au lieu du chevron.
  final bool external;

  const _MenuEntry({
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
    this.showChevron = true,
    this.badge,
    this.trailingStatus,
    this.external = false,
  });
}

class _MenuSection extends StatelessWidget {
  final String title;
  final List<_MenuEntry> items;
  final _Palette palette;

  const _MenuSection({
    required this.title,
    required this.items,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Semantics(
            header: true,
            child: Text(
              tr(title),
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: palette.ink,
              ),
            ),
          ),
        ),
        Material(
          color: palette.card,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 66,
                      color: palette.divider,
                    ),
                  _MenuRow(item: items[i], palette: palette),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  final _MenuEntry item;
  final _Palette palette;

  const _MenuRow({required this.item, required this.palette});

  @override
  Widget build(BuildContext context) {
    final titleColor = item.destructive ? ReaColors.error : palette.ink;

    return InkWell(
      onTap: item.onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: item.destructive
                      ? ReaColors.error.withValues(
                          alpha: palette.dark ? 0.16 : 0.1,
                        )
                      : palette.iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  item.icon,
                  size: 20,
                  color: item.destructive ? ReaColors.error : palette.iconInk,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tr(item.title),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: titleColor,
                      ),
                    ),
                    if (item.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        tr(item.subtitle!),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          height: 1.3,
                          color: palette.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (item.badge != null) ...[
                const SizedBox(width: 8),
                Container(
                  constraints: const BoxConstraints(minWidth: 22),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: ReaColors.yellow,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    item.badge!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: ReaColors.black,
                    ),
                  ),
                ),
              ],
              if (item.trailingStatus != null) ...[
                const SizedBox(width: 8),
                Icon(
                  item.trailingStatus == 'approved'
                      ? Icons.verified_rounded
                      : Icons.error_outline_rounded,
                  size: 18,
                  color: item.trailingStatus == 'approved'
                      ? ReaColors.success
                      : ReaColors.yellow,
                ),
              ],
              if (item.showChevron) ...[
                const SizedBox(width: 4),
                Icon(
                  item.external
                      ? Icons.open_in_new_rounded
                      : Icons.chevron_right_rounded,
                  size: item.external ? 18 : 22,
                  color: palette.subtle,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Apparition douce et décalée des blocs (désactivée si le système demande
/// moins d'animations).
class _Reveal extends StatelessWidget {
  final int index;
  final Widget child;

  const _Reveal({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + index * 60),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 14),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
