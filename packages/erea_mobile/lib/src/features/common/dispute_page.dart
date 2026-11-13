import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../domain.dart';
import '../../ui.dart';

class DisputePage extends StatefulWidget {
  final String? orderId;
  const DisputePage({super.key, this.orderId});

  @override
  State<DisputePage> createState() => _DisputePageState();
}

class _DisputePageState extends State<DisputePage> {
  String? orderId;
  String reason = 'Montant incorrect';
  final description = TextEditingController();
  final attachments = <String>[];
  String? caseId;

  @override
  void initState() {
    super.initState();
    orderId = widget.orderId;
  }

  @override
  void dispose() {
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Screen(
      'Signaler un problème',
      child: caseId != null
          ? Info(
              'Signalement envoyé',
              'Dossier ${caseId!.substring(0, 8)}. Le support examinera votre demande dans les plus brefs délais.',
              icon: Icons.check_circle_outline,
            )
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                // ── Sélection commande ────────────────────────────────────
                _SectionLabel(label: tr('Commande concernée'), isDark: isDark),
                const SizedBox(height: 8),
                SelectField<String?>(
                  label: '',
                  value: orderId,
                  icon: Icons.receipt_long_outlined,
                  hint: 'Sélectionner une commande',
                  sheetTitle: 'Commande concernée',
                  sheetSubtitle:
                      'Choisissez la prestation liée à votre signalement',
                  emptyMessage:
                      'Aucune commande enregistrée pour le moment.',
                  options: app(context)
                      .state
                      .orders
                      .map(
                        (o) => SelectOption<String?>(
                          value: '${o['id']}',
                          label: serviceName(o['service_type']),
                          subtitle:
                              '${displayDate(o['created_at'])} · ${money(o['estimated_price'], o['currency'])}',
                          icon: o['service_type'] == 'coiffure_homme'
                              ? Icons.content_cut
                              : o['service_type'] == 'nails'
                                  ? Icons.back_hand_outlined
                                  : Icons.brush_outlined,
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => orderId = v),
                ),
                const SizedBox(height: 20),

                // ── Motif du signalement ───────────────────────────────────
                _SectionLabel(
                    label: tr('Motif du signalement'), isDark: isDark),
                const SizedBox(height: 8),
                SelectField<String>(
                  label: '',
                  value: reason,
                  icon: Icons.help_outline_rounded,
                  sheetTitle: 'Motif du signalement',
                  sheetSubtitle:
                      'Sélectionnez la raison qui décrit le mieux le problème',
                  options: const [
                    SelectOption(
                      value: 'Prestataire absent ou en retard',
                      label: 'Prestataire absent ou en retard',
                      subtitle:
                          'Le professionnel ne s\'est pas présenté ou a accumulé un retard important.',
                      icon: Icons.schedule_rounded,
                    ),
                    SelectOption(
                      value: 'Montant incorrect',
                      label: 'Montant incorrect',
                      subtitle:
                          'Le prix exigé ou payé ne correspond pas au devis initial validé.',
                      icon: Icons.payments_outlined,
                    ),
                    SelectOption(
                      value: 'Comportement inapproprié',
                      label: 'Comportement inapproprié',
                      subtitle:
                          'Manquement au respect, attitude non professionnelle ou sécurité compromise.',
                      icon: Icons.report_problem_outlined,
                    ),
                    SelectOption(
                      value: 'Qualité de la prestation',
                      label: 'Qualité de la prestation',
                      subtitle:
                          'Le résultat ne correspond pas aux attentes ou aux standards convenus.',
                      icon: Icons.star_border_rounded,
                    ),
                    SelectOption(
                      value: 'Autre',
                      label: 'Autre motif',
                      subtitle:
                          'Tout autre motif spécifique à détailler ci-dessous.',
                      icon: Icons.more_horiz_rounded,
                    ),
                  ],
                  onChanged: (v) => setState(() => reason = v),
                ),
                const SizedBox(height: 20),

                // ── Description détaillée ─────────────────────────────────
                _SectionLabel(
                    label: tr('Description détaillée'), isDark: isDark),
                const SizedBox(height: 4),
                Text(
                  tr('Décrivez précisément ce qui s\'est passé : date, heure, lieu et tout détail utile au traitement de votre dossier.'),
                  style: TextStyle(
                    fontSize: 12,
                    color:
                        isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E1E22)
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color:
                          isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
                    ),
                  ),
                  child: TextField(
                    controller: description,
                    maxLines: 7,
                    minLines: 5,
                    maxLength: 800,
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? ReaColors.white : ReaColors.black,
                      height: 1.5,
                    ),
                    decoration: InputDecoration(
                      hintText: tr(
                        'Ex : Le prestataire est arrivé avec 45 minutes de retard sans prévenir. Le montant facturé était de 15 000 FC au lieu des 10 000 FC du devis confirmé…',
                      ),
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? const Color(0xFF6B7280)
                            : const Color(0xFFB0B8C4),
                        height: 1.5,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(14),
                      counterStyle: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? const Color(0xFF6B7280)
                            : ReaColors.textSubtle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // ── Pièces jointes ────────────────────────────────────────
                _SectionLabel(
                    label: tr('Pièces justificatives'), isDark: isDark),
                const SizedBox(height: 4),
                Text(
                  tr('Ajoutez des photos pour appuyer votre signalement (max. 5 photos).'),
                  style: TextStyle(
                    fontSize: 12,
                    color:
                        isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),

                // Miniatures des photos ajoutées
                if (attachments.isNotEmpty) ...[
                  SizedBox(
                    height: 72,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: attachments.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) => Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              app(context)
                                  .repository
                                  .db
                                  .storage
                                  .from('dispute-attachments')
                                  .getPublicUrl(attachments[idx]),
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF28282E)
                                      : const Color(0xFFE5E7EB),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.image_outlined,
                                    color: ReaColors.textMuted),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 2,
                            right: 2,
                            child: GestureDetector(
                              onTap: () => setState(
                                  () => attachments.removeAt(idx)),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close,
                                    size: 12, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                ReaButton(
                  label: tr(attachments.isEmpty
                      ? 'Ajouter une photo justificative'
                      : 'Ajouter une autre photo (${attachments.length}/5)'),
                  icon: Icons.add_photo_alternate_outlined,
                  isSecondary: true,
                  height: 48,
                  onPressed: attachments.length >= 5
                      ? null
                      : () async {
                          final path = await app(context).perform(
                            () => app(context).repository.upload(
                              'dispute-attachments',
                              source: ImageSource.gallery,
                            ),
                          );
                          if (path != null && mounted) {
                            setState(() => attachments.add(path));
                          }
                        },
                ),
                const SizedBox(height: 8),
              ],
            ),
      bottom: caseId != null
          ? null
          : ActionButton(
              'Envoyer le signalement',
              onPressed: orderId == null || description.text.trim().isEmpty
                  ? null
                  : () async {
                      final result = await app(context).perform(
                        () => app(context).repository.rpc('create_dispute', {
                          'p_order': orderId,
                          'p_reason': reason,
                          'p_description': description.text.trim(),
                          'p_attachments': attachments,
                        }),
                      );
                      if (result != null && mounted) {
                        setState(() => caseId = result as String);
                      }
                    },
            ),
    );
  }
}

/// Label de section avec style cohérent
class _SectionLabel extends StatelessWidget {
  final String label;
  final bool isDark;

  const _SectionLabel({required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: isDark ? const Color(0xFFD4D4D8) : ReaColors.black,
      ),
    );
  }
}
