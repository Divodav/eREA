import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../controller.dart';
import '../../../ui.dart';
import '../../../common_pages.dart';
import 'services_page.dart';

const _kycHairline = ReaColors.hairline;
const _kycAccent = ReaColors.accentInk;

class KycPage extends StatefulWidget {
  const KycPage({super.key});

  @override
  State<KycPage> createState() => _KycPageState();
}

class _KycPageState extends State<KycPage> {
  static const _kycHairline = ReaColors.hairline;
  static const _kycAccent = ReaColors.accentInk;
  static const _kinds = [
    ('front', 'Recto', Icons.credit_card_rounded),
    ('back', 'Verso', Icons.credit_card_outlined),
    ('selfie', 'Selfie', Icons.face_retouching_natural_outlined),
  ];
  static const _types = [
    ('voter_card', 'Carte d’électeur'),
    ('passport', 'Passeport'),
    ('national_id', 'Carte nationale'),
  ];

  final _documents = <String, String>{};
  String type = 'voter_card';
  String status = 'draft';
  String? reason;
  bool loading = true;
  bool hasLoaded = false;
  bool submitting = false;
  bool hasService = false;
  String? loadError;
  String? uploadingKind;

  @override
  void initState() {
    super.initState();
    type =
        app(context).state.professional?['document_type']?.toString() ??
        'voter_card';
    status =
        app(context).state.professional?['verification_status']?.toString() ??
        'draft';
    reason = app(context).state.professional?['verification_reason']
        ?.toString();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      loadError = null;
    });
    try {
      final results = await Future.wait([
        app(context).repository.rows(
          'pro_documents',
          field: 'pro_id',
          value: app(context).repository.uid,
        ),
        app(context).repository.rows(
          'pro_services',
          field: 'pro_id',
          value: app(context).repository.uid,
        ),
      ]);
      final documents = results[0];
      final services = results[1];
      if (!mounted) return;

      final professional = app(context).state.professional;
      type = professional?['document_type']?.toString() ?? 'voter_card';
      status = professional?['verification_status']?.toString() ?? 'draft';
      reason = professional?['verification_reason']?.toString();

      _documents.clear();
      for (final row in documents) {
        final kind = '${row['kind']}';
        final path = '${row['object_path'] ?? ''}';
        if (_kinds.any((item) => item.$1 == kind) && path.isNotEmpty) {
          _documents[kind] = path;
        }
      }
      hasService = services.any((row) => row['is_active'] == true);

      setState(() {
        loading = false;
        hasLoaded = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        loading = false;
        loadError = friendlyError(error);
      });
    }
  }

  bool get _photoReady =>
      '${app(context).state.profile?['avatar_path'] ?? ''}'.trim().isNotEmpty;

  bool get _identityReady {
    final profile = app(context).state.profile;
    final name = '${profile?['full_name'] ?? ''}'.trim();
    final phone = '${profile?['phone_number'] ?? ''}'.trim();
    return name.length > 1 && phone.isNotEmpty;
  }

  bool get _profileReady => _photoReady && _identityReady;

  bool get _hasMission => app(context).state.currentOrder != null;
  bool get _canEdit => status == 'draft' || status == 'rejected';
  bool get _canSubmit =>
      _canEdit &&
      !_hasMission &&
      !submitting &&
      _documents.length == 3 &&
      _profileReady &&
      hasService;

  String _typeLabel(String code) => _types
      .firstWhere(
        (item) => item.$1 == code,
        orElse: () => ('voter_card', 'Carte d’électeur'),
      )
      .$2;

  Future<void> _upload(String kind) async {
    if (!_canEdit || _hasMission || uploadingKind != null) return;
    final selfie = kind == 'selfie';
    final source = selfie ? ImageSource.camera : await _pickSource(kind);
    if (source == null || !mounted) return;

    setState(() => uploadingKind = kind);
    try {
      final path = await app(context).repository
          .upload('kyc-documents', source: source);
      if (path == null || !mounted) return;
      await app(context).repository.rpc('save_kyc_document', {
        'p_document_type': type,
        'p_kind': kind,
        'p_path': path,
      });
      if (!mounted) return;
      setState(() {
        _documents[kind] = path;
        status = 'draft';
        reason = null;
      });
    } catch (error) {
      if (!mounted) return;
      _message(friendlyError(error));
    } finally {
      if (mounted) setState(() => uploadingKind = null);
    }
  }

  Future<ImageSource?> _pickSource(String kind) {
    final isSelfie = kind == 'selfie';
    return showModalBottomSheet<ImageSource>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SingleChildScrollView(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr(isSelfie ? 'Prendre un selfie' : 'Ajouter le document'),
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                if (!isSelfie)
                  ListTile(
                    leading: const Icon(Icons.photo_library_outlined),
                    title: Text(tr('Choisir dans la galerie')),
                    onTap: () => Navigator.of(sheet).pop(ImageSource.gallery),
                  ),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: Text(tr('Prendre une photo')),
                  onTap: () => Navigator.of(sheet).pop(ImageSource.camera),
                ),
                TextButton(
                  onPressed: () => Navigator.of(sheet).pop(),
                  child: Text(tr('Annuler')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    final documents = [
      for (final kind in _kinds)
        if (_documents[kind.$1] != null)
          {'kind': kind.$1, 'object_path': _documents[kind.$1]},
    ];
    setState(() => submitting = true);
    final ok = await app(context).perform(() async {
      await app(context).repository.rpc('submit_kyc', {
        'p_document_type': type,
        'p_documents': documents,
      });
      return true;
    });
    if (!mounted) return;
    setState(() => submitting = false);
    if (ok == true) {
      setState(() {
        status = 'pending';
        reason = null;
      });
      _message(tr('Votre dossier a été soumis pour vérification.'));
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
    );
  }

  void _support() {
    final configured = app(context).state.settings?['support_phone']
        ?.toString();
    final phone = (configured == null || configured.isEmpty)
        ? '+243817947605'
        : configured;
    contact(context, phone);
  }

  Future<void> _openAndReload(Widget page) async {
    final controller = app(context);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(value: controller, child: page),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Screen(
      'Vérification d’identité',
      child: loading && !hasLoaded
          ? const ReaSkeletonForm(fieldCount: 5)
          : loadError != null && !hasLoaded
          ? ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Info(
                  'Vérification indisponible',
                  loadError!,
                  action: ActionButton('Réessayer', onPressed: _load),
                ),
              ],
            )
          : RefreshIndicator(
              color: ReaColors.black,
              backgroundColor: ReaColors.yellow,
              // Actualisation réservée au suivi du dossier envoyé : un brouillon
              // en cours de saisie n'est jamais écrasé.
              notificationPredicate: (n) => n.depth == 0 && !_canEdit,
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                children: [
                  if (loading) ...[
                    const LinearProgressIndicator(minHeight: 2),
                    const SizedBox(height: 10),
                  ],
                  if (loadError != null) ...[
                    Info(
                      'Actualisation impossible',
                      loadError!,
                      action: ActionButton('Réessayer', onPressed: _load),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _StatusHero(status: status, reason: reason, isDark: isDark),
                  if (_hasMission) ...[
                    const SizedBox(height: 10),
                    _MissionWarning(isDark: isDark),
                  ],
                  if (_canEdit) ...[
                    const SizedBox(height: 14),
                    _KycProgress(
                      steps: [
                        ('Photo de profil', _photoReady),
                        ('Nom et WhatsApp', _identityReady),
                        ('Au moins un service', hasService),
                        for (final kind in _kinds)
                          (kind.$2, _documents.containsKey(kind.$1)),
                      ],
                      isDark: isDark,
                    ),
                    const SizedBox(height: 18),
                    _sectionTitle('TYPE DE PIÈCE', isDark),
                    const SizedBox(height: 9),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in _types)
                          _TypePill(
                            label: entry.$2,
                            selected: type == entry.$1,
                            isDark: isDark,
                            onTap: () => setState(() => type = entry.$1),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _sectionTitle('DOCUMENTS', isDark),
                    const SizedBox(height: 9),
                    for (final kind in _kinds) ...[
                      _DocumentCard(
                        title: kind.$2,
                        icon: kind.$3,
                        saved: _documents.containsKey(kind.$1),
                        uploading: uploadingKind == kind.$1,
                        isDark: isDark,
                        disabled: _hasMission,
                        onTap: () => _upload(kind.$1),
                      ),
                      const SizedBox(height: 7),
                    ],
                    const SizedBox(height: 10),
                    _Prerequisites(
                      photoReady: _photoReady,
                      identityReady: _identityReady,
                      hasService: hasService,
                      isDark: isDark,
                      onProfile: () => _openAndReload(const EditProfilePage()),
                      onServices: () => _openAndReload(const ServicesPage()),
                    ),
                    const SizedBox(height: 14),
                    _PrivacyNote(isDark: isDark),
                    if (status == 'rejected' || status == 'pending')
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _support,
                          icon: const Icon(
                            Icons.support_agent_rounded,
                            size: 17,
                          ),
                          label: Text(tr('Contacter le support')),
                        ),
                      ),
                  ] else ...[
                    const SizedBox(height: 18),
                    _sectionTitle('PIÈCE TRANSMISE', isDark),
                    const SizedBox(height: 9),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? ReaColors.darkCard : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark ? ReaColors.darkBorder : _kycHairline,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.badge_outlined,
                            color: isDark ? ReaColors.yellow : _kycAccent,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              tr(_typeLabel(type)),
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? ReaColors.white
                                    : ReaColors.black,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.lock_outline_rounded,
                            color: ReaColors.success,
                            size: 17,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final kind in _kinds)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Icon(
                              _documents.containsKey(kind.$1)
                                  ? Icons.check_circle_rounded
                                  : Icons.schedule_rounded,
                              color: _documents.containsKey(kind.$1)
                                  ? ReaColors.success
                                  : ReaColors.warning,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                tr(kind.$2),
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  color: isDark
                                      ? ReaColors.white
                                      : ReaColors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (status == 'pending') ...[
                      const SizedBox(height: 8),
                      _PrivacyNote(isDark: isDark),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _support,
                          icon: const Icon(
                            Icons.support_agent_rounded,
                            size: 17,
                          ),
                          label: Text(tr('Contacter le support')),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
      bottom: !hasLoaded && (loading || loadError != null)
          ? null
          : _canEdit
          ? ReaButton(
              label: _hasMission
                  ? tr('Mission en cours')
                  : tr('Soumettre mon dossier'),
              icon: Icons.verified_outlined,
              isLoading: submitting,
              onPressed: _canSubmit ? _submit : null,
            )
          : null,
    );
  }

  Widget _sectionTitle(String title, bool isDark) => Text(
    tr(title),
    style: TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 12,
      fontWeight: FontWeight.w800,
      letterSpacing: 1,
      color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
    ),
  );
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
        'Identité validée',
        'Votre identité a été vérifiée. Vous pouvez recevoir des demandes.',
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
        'Brouillon',
        'Ajoutez votre pièce d’identité et un selfie pour être vérifié.',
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
                        ? ReaColors.darkTextSoft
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

class _TypePill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _TypePill({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? ReaColors.yellow
              : (isDark ? ReaColors.darkCard : Colors.white),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? ReaColors.yellow
                : (isDark ? ReaColors.darkBorder : _kycHairline),
          ),
        ),
        child: Text(
          tr(label),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? ReaColors.black
                : (isDark ? ReaColors.darkTextSoft : ReaColors.textMuted),
          ),
        ),
      ),
    );
  }
}

class _DocumentCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool saved;
  final bool uploading;
  final bool isDark;
  final bool disabled;
  final VoidCallback onTap;

  const _DocumentCard({
    required this.title,
    required this.icon,
    required this.saved,
    required this.uploading,
    required this.isDark,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = saved ? ReaColors.success : ReaColors.info;
    return Material(
      color: isDark ? ReaColors.darkCard : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: disabled || uploading ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? ReaColors.darkBorder : _kycHairline,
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
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(title),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark ? ReaColors.white : ReaColors.black,
                      ),
                    ),
                    Text(
                      saved ? tr('Document ajouté') : tr('Photo requise'),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: saved
                            ? ReaColors.success
                            : (isDark
                                  ? ReaColors.textSubtle
                                  : ReaColors.textSubtle),
                      ),
                    ),
                  ],
                ),
              ),
              if (uploading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Text(
                  saved ? tr('Remplacer') : tr('Ajouter'),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? ReaColors.yellow : _kycAccent,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Prerequisites extends StatelessWidget {
  final bool photoReady;
  final bool identityReady;
  final bool hasService;
  final bool isDark;
  final VoidCallback onProfile;
  final VoidCallback onServices;

  const _Prerequisites({
    required this.photoReady,
    required this.identityReady,
    required this.hasService,
    required this.isDark,
    required this.onProfile,
    required this.onServices,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? ReaColors.darkBorder : _kycHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('PRÉREQUIS'),
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
            ),
          ),
          const SizedBox(height: 7),
          _PrerequisiteRow(
            ready: photoReady,
            label: 'Photo de profil',
            isDark: isDark,
            action: photoReady ? null : onProfile,
            actionLabel: 'Ajouter',
          ),
          _PrerequisiteRow(
            ready: identityReady,
            label: 'Nom et téléphone',
            isDark: isDark,
            action: identityReady ? null : onProfile,
            actionLabel: 'Compléter',
          ),
          _PrerequisiteRow(
            ready: hasService,
            label: 'Au moins un service actif',
            isDark: isDark,
            action: hasService ? null : onServices,
            actionLabel: 'Ajouter',
          ),
        ],
      ),
    );
  }
}

class _PrerequisiteRow extends StatelessWidget {
  final bool ready;
  final String label;
  final bool isDark;
  final VoidCallback? action;
  final String actionLabel;

  const _PrerequisiteRow({
    required this.ready,
    required this.label,
    required this.isDark,
    required this.action,
    required this.actionLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(
            ready ? Icons.check_circle_rounded : Icons.cancel_outlined,
            color: ready ? ReaColors.success : ReaColors.warning,
            size: 17,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              tr(label),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: action,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              child: Text(
                tr(actionLabel),
                style: const TextStyle(fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  final bool isDark;

  const _PrivacyNote({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ReaColors.success.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ReaColors.success.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            color: ReaColors.success,
            size: 17,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr(
                'Vos documents restent privés et ne sont jamais partagés avec les clients.',
              ),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.4,
                color: isDark ? ReaColors.textSubtle : ReaColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MissionWarning extends StatelessWidget {
  final bool isDark;

  const _MissionWarning({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ReaColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ReaColors.warning.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: ReaColors.warning,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr(
                'La vérification ne peut pas être modifiée pendant une mission.',
              ),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.35,
                color: isDark
                    ? const Color(0xFFFCD34D)
                    : const Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Avancement du dossier : « 4 sur 6 », barre animée et prochaine étape.
class _KycProgress extends StatelessWidget {
  final List<(String, bool)> steps;
  final bool isDark;

  const _KycProgress({required this.steps, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final done = steps.where((step) => step.$2).length;
    final total = steps.length;
    final next = steps.where((step) => !step.$2).firstOrNull;
    final complete = next == null;
    final ink = isDark ? ReaColors.white : ReaColors.black;
    final muted = isDark ? ReaColors.darkTextMuted : ReaColors.textMuted;

    return Semantics(
      label:
          '${tr('Dossier')} : $done ${tr('sur')} $total. ${complete ? tr('Prêt à envoyer') : '${tr('Prochaine étape')} : ${tr(next.$1)}'}',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: isDark ? ReaColors.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: complete
                  ? ReaColors.success.withValues(alpha: 0.5)
                  : (isDark
                        ? ReaColors.darkBorder
                        : _KycPageState._kycHairline),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      complete
                          ? tr('Dossier complet')
                          : '${tr('Dossier')} : $done ${tr('sur')} $total',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: ink,
                      ),
                    ),
                  ),
                  Icon(
                    complete
                        ? Icons.verified_rounded
                        : Icons.pending_actions_rounded,
                    size: 20,
                    color: complete
                        ? ReaColors.success
                        : (isDark
                              ? ReaColors.yellow
                              : _KycPageState._kycAccent),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: total == 0 ? 0 : done / total),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 8,
                    backgroundColor: isDark
                        ? const Color(0xFF2A2A30)
                        : const Color(0xFFF1EEE6),
                    valueColor: AlwaysStoppedAnimation(
                      complete ? ReaColors.success : ReaColors.yellow,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                complete
                    ? tr(
                        'Tout est prêt : envoyez votre dossier pour validation.',
                      )
                    : '${tr('Prochaine étape')} : ${tr(next.$1)}',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
