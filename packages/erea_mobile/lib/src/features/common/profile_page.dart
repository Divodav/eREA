import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../../push_notifications.dart';
import '../../ui.dart';
import '../../pro_pages.dart';
import 'edit_profile_page.dart';
import 'notifications_page.dart';
import 'settings_page.dart';
import 'help_page.dart';
import 'legal_page.dart';
import 'delete_account_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = app(context);
    final pro = controller.product == Product.pro;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocBuilder<AppController, AppState>(
      builder: (context, state) {
        final orderCount = state.orders.length;

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          children: [
            // Carte En-tête Profil
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E22) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 42,
                    backgroundColor: isDark
                        ? const Color(0xFF2A2A30)
                        : const Color(0xFFE5E7EB),
                    backgroundImage: state.profile?['avatar_path'] == null
                        ? null
                        : NetworkImage(
                            controller.repository.avatar(
                              state.profile!['avatar_path'],
                            ),
                          ),
                    child: state.profile?['avatar_path'] == null
                        ? Icon(
                            Icons.person,
                            size: 44,
                            color: isDark
                                ? const Color(0xFF71717A)
                                : const Color(0xFF9CA3AF),
                          )
                        : null,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${state.profile?['full_name'] ?? tr('Utilisateur')}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: isDark ? ReaColors.white : ReaColors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${state.profile?['phone_number'] ?? ''}',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      color: isDark
                          ? const Color(0xFF9CA3AF)
                          : ReaColors.textMuted,
                    ),
                  ),
                  if (pro) ...[
                    const SizedBox(height: 12),
                    StatusBadge(
                      state.professional?['verification_status'] ?? 'draft',
                    ),
                  ] else ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: ReaColors.yellow.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: ReaColors.yellow.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.verified,
                            size: 14,
                            color: ReaColors.yellow,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            tr('Client eREA vérifié · Kinshasa'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: ReaColors.yellow,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF26262B) : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          pro ? Icons.content_cut_outlined : Icons.receipt_long_outlined,
                          size: 15,
                          color: ReaColors.yellow,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          pro
                              ? '$orderCount ${orderCount > 1 ? "missions réalisées" : "mission réalisée"}'
                              : '$orderCount ${orderCount > 1 ? "commandes passées" : "commande passée"}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isDark ? const Color(0xFFD4D4D8) : const Color(0xFF374151),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Section 1: Mon Compte
            _sectionTitle(tr('MON COMPTE'), isDark),
            const SizedBox(height: 8),
            _linkTile(
              context,
              'Modifier mon profil',
              Icons.person_outline,
              const EditProfilePage(),
            ),
            _linkTile(
              context,
              'Notifications',
              Icons.notifications_none_outlined,
              const NotificationsPage(),
            ),
            _linkTile(
              context,
              'Paramètres',
              Icons.settings_outlined,
              const SettingsPage(),
            ),
            const SizedBox(height: 16),

            // Section Pro (si applicable)
            if (pro) ...[
              _sectionTitle(tr('ESPACE PRESTATAIRE'), isDark),
              const SizedBox(height: 8),
              _linkTile(
                context,
                'Mes services et tarifs',
                Icons.content_cut,
                const ServicesPage(),
              ),
              _linkTile(
                context,
                'Mon salon et horaires',
                Icons.storefront_outlined,
                const SalonPage(),
              ),
              _linkTile(
                context,
                'Mes documents d’identité (KYC)',
                Icons.badge_outlined,
                const KycPage(),
              ),
              _linkTile(
                context,
                'Mes avis clients',
                Icons.star_outline,
                const ReviewsPage(),
              ),
              const SizedBox(height: 16),
            ],

            // Section 2: Support & Légal
            _sectionTitle(tr('SUPPORT & INFORMATIONS'), isDark),
            const SizedBox(height: 8),
            _linkTile(
              context,
              'Aide et support WhatsApp',
              Icons.help_outline,
              const HelpPage(),
            ),
            _linkTile(
              context,
              'Conditions générales & Vie privée',
              Icons.policy_outlined,
              const LegalPage(),
            ),
            const SizedBox(height: 16),

            // Section 3: Sécurité & Déconnexion
            _sectionTitle(tr('SÉCURITÉ & SESSION'), isDark),
            const SizedBox(height: 8),
            _linkTile(
              context,
              'Supprimer mon compte',
              Icons.delete_outline,
              const DeleteAccountPage(),
            ),
            const SizedBox(height: 6),

            // Bouton Déconnexion
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E22) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: ReaColors.error.withValues(alpha: 0.25),
                ),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: ReaColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.logout,
                    size: 20,
                    color: ReaColors.error,
                  ),
                ),
                title: Text(
                  tr('Se déconnecter'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: ReaColors.error,
                  ),
                ),
                onTap: () async {
                  final confirmed = await confirm(
                    context,
                    'Déconnexion',
                    'Voulez-vous vraiment vous déconnecter de votre compte eREA ?',
                    action: 'Se déconnecter',
                  );
                  if (confirmed == true && context.mounted) {
                    await signOutErea();
                  }
                },
              ),
              ),
            ),
            const SizedBox(height: 14),

            // Mention de version
            Center(
              child: Text(
                'eREA Client v1.0.0 · Kinshasa',
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? const Color(0xFF71717A) : ReaColors.textSubtle,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        );
      },
    );
  }

  Widget _sectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 4),
      child: Text(
        title,
        style: TextStyle(
          fontFamily: 'Montserrat',
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
        ),
      ),
    );
  }

  Widget _linkTile(
    BuildContext context,
    String title,
    IconData icon,
    Widget page,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E22) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: ListTile(
          onTap: () => open(context, page),
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: ReaColors.yellow.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: ReaColors.yellow),
          ),
          title: Text(
            tr(title),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isDark ? ReaColors.white : ReaColors.black,
            ),
          ),
          trailing: const Icon(Icons.chevron_right, size: 20),
        ),
      ),
    );
  }
}
