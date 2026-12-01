import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../controller.dart';
import '../../../ui.dart';
import '../../../common_pages.dart';
import 'kyc_page.dart';
import 'services_page.dart';
import 'salon_page.dart';

class ProSetupPage extends StatefulWidget {
  const ProSetupPage({super.key});

  @override
  State<ProSetupPage> createState() => _ProSetupPageState();
}

class _ProSetupPageState extends State<ProSetupPage> {
  static const _hairline = Color(0xFFE8E4DA);
  static const _accent = Color(0xFF7A5200);

  bool loading = true;
  bool hasLoaded = false;
  String? error;
  String status = 'draft';
  String? reason;
  int documentCount = 0;
  int activeServices = 0;
  bool salonActive = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final controller = app(context);
      final results = await Future.wait([
        controller.repository.rows(
          'pro_documents',
          field: 'pro_id',
          value: controller.repository.uid,
        ),
        controller.repository.rows(
          'pro_services',
          field: 'pro_id',
          value: controller.repository.uid,
        ),
        controller.repository.rows(
          'salons',
          field: 'pro_id',
          value: controller.repository.uid,
        ),
      ]);
      final documents = results[0];
      final services = results[1];
      final salons = results[2];
      if (!mounted) return;

      final professional = controller.state.professional;
      status = professional?['verification_status']?.toString() ?? 'draft';
      reason = professional?['verification_reason']?.toString();
      documentCount = documents.length;
      activeServices = services.where((row) => row['is_active'] == true).length;
      salonActive = salons.any((row) => row['is_active'] == true);

      setState(() {
        loading = false;
        hasLoaded = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        loading = false;
        this.error = friendlyError(error);
      });
    }
  }

  bool get _profileComplete {
    final profile = app(context).state.profile;
    final name = '${profile?['full_name'] ?? ''}'.trim();
    final phone = '${profile?['phone_number'] ?? ''}'.trim();
    final avatar = '${profile?['avatar_path'] ?? ''}'.trim();
    return name.length > 1 && phone.isNotEmpty && avatar.isNotEmpty;
  }

  bool get _kycComplete => documentCount >= 3;

  bool get _servicesComplete => activeServices > 0;

  int get _completedRequired =>
      (_profileComplete ? 1 : 0) +
      (_kycComplete ? 1 : 0) +
      (_servicesComplete ? 1 : 0);

  bool get _hasMission => app(context).state.currentOrder != null;

  Future<void> _openAndReload(Widget page) async {
    final controller = app(context);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(value: controller, child: page),
      ),
    );
    if (mounted) _load();
  }

  Widget? _nextPage() {
    if (!_profileComplete) return const EditProfilePage();
    if (documentCount < 3 || status == 'rejected') return const KycPage();
    if (!_servicesComplete) return const ServicesPage();
    return const KycPage();
  }

  String get _ctaLabel {
    if (_hasMission) return 'Mission en cours';
    if (!_profileComplete) return 'Compléter mon profil';
    if (documentCount < 3) return 'Continuer ma vérification';
    if (status == 'rejected') return 'Corriger mon dossier';
    if (!_servicesComplete) return 'Ajouter un service';
    return 'Vérifier et soumettre';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pending = status == 'pending';
    final approved = status == 'approved';
    final canContinue = !_hasMission && !pending && !approved;
    final nextPage = _nextPage();

    return Screen(
      'Devenir prestataire',
      child: loading && !hasLoaded
          ? const ReaSkeletonForm(fieldCount: 4)
          : error != null && !hasLoaded
          ? ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Info(
                  'Dossier indisponible',
                  error!,
                  action: ActionButton('Réessayer', onPressed: _load),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                if (loading) ...[
                  const LinearProgressIndicator(minHeight: 2),
                  const SizedBox(height: 10),
                ],
                if (error != null) ...[
                  Info(
                    'Actualisation impossible',
                    error!,
                    action: ActionButton('Réessayer', onPressed: _load),
                  ),
                  const SizedBox(height: 12),
                ],
                _StatusHero(status: status, reason: reason, isDark: isDark),
                const SizedBox(height: 14),
                _ProgressCard(
                  completed: _completedRequired,
                  total: 3,
                  isDark: isDark,
                ),
                const SizedBox(height: 18),
                Text(
                  tr('VOTRE PARCOURS'),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
                  ),
                ),
                const SizedBox(height: 9),
                _SetupStep(
                  number: 1,
                  title: 'Informations et photo',
                  subtitle: _profileComplete
                      ? 'Profil complet'
                      : 'Nom, téléphone et photo requis',
                  icon: Icons.person_outline_rounded,
                  complete: _profileComplete,
                  isDark: isDark,
                  onTap: () => _openAndReload(const EditProfilePage()),
                ),
                _SetupStep(
                  number: 2,
                  title: 'Pièce d’identité et selfie',
                  subtitle: switch (status) {
                    'approved' => 'Identité validée',
                    'pending' => 'Dossier en cours d’examen',
                    'rejected' => 'Documents à corriger',
                    _ when documentCount == 3 => 'Documents prêts à soumettre',
                    _ => '$documentCount/3 documents ajoutés',
                  },
                  icon: Icons.badge_outlined,
                  complete: _kycComplete,
                  isDark: isDark,
                  onTap: () => _openAndReload(const KycPage()),
                ),
                _SetupStep(
                  number: 3,
                  title: 'Services et tarifs',
                  subtitle: _servicesComplete
                      ? '$activeServices service${activeServices > 1 ? 's' : ''} actif${activeServices > 1 ? 's' : ''}'
                      : 'Au moins un service requis',
                  icon: Icons.content_cut_rounded,
                  complete: _servicesComplete,
                  isDark: isDark,
                  onTap: () => _openAndReload(const ServicesPage()),
                ),
                _SetupStep(
                  number: 4,
                  title: 'Salon',
                  subtitle: salonActive ? 'Salon actif' : 'Facultatif',
                  icon: Icons.storefront_outlined,
                  complete: salonActive,
                  optional: true,
                  isDark: isDark,
                  onTap: () => _openAndReload(const SalonPage()),
                ),
                const SizedBox(height: 12),
                Text(
                  tr(
                    'La validation de votre identité est nécessaire avant de recevoir des demandes.',
                  ),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    height: 1.4,
                    color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
                  ),
                ),
              ],
            ),
      bottom: !hasLoaded && (loading || error != null)
          ? null
          : ReaButton(
              label: approved
                  ? tr('Compte validé')
                  : pending
                  ? tr('Dossier en cours d’examen')
                  : tr(_ctaLabel),
              icon: approved
                  ? Icons.verified_rounded
                  : pending
                  ? Icons.hourglass_top_rounded
                  : Icons.arrow_forward_rounded,
              onPressed: canContinue && nextPage != null
                  ? () => _openAndReload(nextPage)
                  : null,
            ),
    );
  }
}

class _StatusHero extends StatelessWidget {
  final String status;
  final String? reason;
  final bool isDark;

  const _StatusHero({
    required this.status,
    required this.reason,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final (title, body, icon, color) = switch (status) {
      'pending' => (
        'Dossier en cours d’examen',
        'Votre dossier a bien été transmis. Vous serez notifié après vérification.',
        Icons.hourglass_top_rounded,
        ReaColors.warning,
      ),
      'approved' => (
        'Compte validé',
        'Votre identité est vérifiée. Vous pouvez passer en Live.',
        Icons.verified_rounded,
        ReaColors.success,
      ),
      'rejected' => (
        'Dossier à corriger',
        reason?.trim().isNotEmpty == true
            ? reason!
            : 'Corrigez les documents demandés puis soumettez à nouveau.',
        Icons.error_outline_rounded,
        ReaColors.error,
      ),
      _ => (
        'Complétez votre dossier',
        'Trois étapes obligatoires, puis la validation de votre identité.',
        Icons.shield_outlined,
        ReaColors.info,
      ),
    };

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.1 : 0.07),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(title),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  tr(body),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    height: 1.4,
                    color: isDark
                        ? const Color(0xFFD4D4D8)
                        : ReaColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final int completed;
  final int total;
  final bool isDark;

  const _ProgressCard({
    required this.completed,
    required this.total,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final value = total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : _ProSetupPageState._hairline,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr('Progression du dossier'),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
              ),
              Text(
                '$completed/$total',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: completed == total
                      ? ReaColors.success
                      : (isDark
                            ? ReaColors.yellow
                            : _ProSetupPageState._accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: value.toDouble(),
              minHeight: 5,
              backgroundColor: isDark
                  ? const Color(0xFF2E2E34)
                  : const Color(0xFFE8E4DA),
              valueColor: AlwaysStoppedAnimation<Color>(
                completed == total ? ReaColors.success : ReaColors.yellow,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              tr('3 étapes obligatoires · salon facultatif'),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetupStep extends StatelessWidget {
  final int number;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool complete;
  final bool optional;
  final bool isDark;
  final VoidCallback onTap;

  const _SetupStep({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.complete,
    required this.isDark,
    required this.onTap,
    this.optional = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = complete
        ? ReaColors.success
        : optional
        ? (isDark ? ReaColors.textSubtle : ReaColors.textSubtle)
        : ReaColors.warning;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark
                    ? ReaColors.darkBorder
                    : _ProSetupPageState._hairline,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: complete
                      ? Icon(Icons.check_rounded, color: color, size: 18)
                      : Icon(icon, color: color, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(title),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark ? ReaColors.white : ReaColors.black,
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
                          color: complete
                              ? ReaColors.success
                              : (isDark
                                    ? const Color(0xFF9CA3AF)
                                    : ReaColors.textMuted),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
