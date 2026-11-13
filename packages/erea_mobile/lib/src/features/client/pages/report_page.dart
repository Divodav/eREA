import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../ui.dart';

/// Motifs de signalement disponibles côté client.
const _kReasons = [
  'Prestataire absent ou en retard',
  'Prestation non conforme au devis',
  'Comportement inapproprié',
  'Paiement non encaissé / litige de paiement',
  'Service de mauvaise qualité',
  'Prestataire introuvable à l\'adresse',
  'Autre problème',
];

/// Page de signalement de problème / litige pour une commande.
///
/// Paramètres optionnels : si [orderId] est fourni, la commande est
/// présélectionnée et le dropdown est désactivé.
class ReportPage extends StatefulWidget {
  final String? orderId;
  final String? orderLabel; // ex : "Coiffure homme – 29 oct."

  const ReportPage({super.key, this.orderId, this.orderLabel});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  // â”€â”€ state â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  final _formKey = GlobalKey<FormState>();
  final _descCtrl = TextEditingController();
  final _db = Supabase.instance.client;

  List<Map<String, dynamic>> _orders = [];
  String? _selectedOrderId;
  String? _selectedReason;
  bool _loading = true;
  bool _sending = false;
  bool _sent = false;
  String? _error;

  // â”€â”€ lifecycle â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  @override
  void initState() {
    super.initState();
    _selectedOrderId = widget.orderId;
    _loadOrders();
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  // â”€â”€ data â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> _loadOrders() async {
    try {
      // On ne propose que les commandes terminées ou annulées (pas en cours)
      final uid = _db.auth.currentUser?.id;
      if (uid == null) return;
      final rows = await _db
          .from('orders')
          .select('id, service_name, created_at, status')
          .eq('client_id', uid)
          .inFilter('status', ['completed', 'cancelled', 'disputed'])
          .order('created_at', ascending: false)
          .limit(50);
      if (mounted) {
        setState(() {
          _orders = List<Map<String, dynamic>>.from(rows);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // â”€â”€ submit â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedOrderId == null) {
      setState(() => _error = 'Veuillez sélectionner une commande.');
      return;
    }
    if (_selectedReason == null) {
      setState(() => _error = 'Veuillez choisir un motif.');
      return;
    }

    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      await _db.rpc(
        'create_dispute',
        params: {
          'p_order': _selectedOrderId,
          'p_reason': _selectedReason,
          'p_description': _descCtrl.text.trim(),
          'p_attachments': <String>[],
        },
      );
      if (mounted) setState(() => _sent = true);
    } on PostgrestException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _sending = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Une erreur est survenue. Veuillez réessayer.';
          _sending = false;
        });
      }
    }
  }

  // â”€â”€ build â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? ReaColors.black : ReaColors.grey,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF18181B) : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          color: isDark ? Colors.white : ReaColors.black,
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Signaler un problème',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : ReaColors.black,
          ),
        ),
        centerTitle: true,
      ),
      body: _sent ? _buildSuccess(isDark) : _buildForm(isDark),
    );
  }

  // â”€â”€ success screen â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildSuccess(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: ReaColors.yellow.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                size: 44,
                color: ReaColors.yellow,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Signalement envoyé',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : ReaColors.black,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Notre équipe va examiner votre signalement et vous contactera dans les 24 heures.',
              style: TextStyle(
                fontSize: 14,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ReaColors.yellow,
                  foregroundColor: ReaColors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Retour',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // â”€â”€ form â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  Widget _buildForm(bool isDark) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: ReaColors.yellow),
      );
    }

    final cardColor = isDark ? const Color(0xFF1E1E22) : Colors.white;
    final borderColor = isDark ? ReaColors.darkBorder : ReaColors.greyBorder;
    final labelColor = isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        children: [
          // â”€â”€ Bandeau info â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          _InfoBanner(isDark: isDark),
          const SizedBox(height: 20),

          // Commande concernée
          _SectionLabel(label: 'Commande concernée', isDark: isDark),
          const SizedBox(height: 8),
          _DropdownCard(
            isDark: isDark,
            cardColor: cardColor,
            borderColor: borderColor,
            labelColor: labelColor,
            hint: 'Sélectionner une commande',
            // Si orderId prérempli : valeur fixe + champ désactivé
            value: _selectedOrderId,
            enabled: widget.orderId == null,
            items: widget.orderId != null
                ? [
                    DropdownMenuItem(
                      value: widget.orderId,
                      child: Text(
                        widget.orderLabel ?? 'Commande sélectionnée',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ]
                : _orders.map((o) {
                    final label =
                        '${o['service_name'] ?? 'Service'} — ${_shortDate(o['created_at'])}';
                    return DropdownMenuItem<String>(
                      value: o['id'] as String,
                      child: Text(label, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
            onChanged: widget.orderId != null
                ? null
                : (v) => setState(() {
                    _selectedOrderId = v;
                    _error = null;
                  }),
          ),
          const SizedBox(height: 20),

          // â”€â”€ Motif du signalement â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          _SectionLabel(label: 'Motif du signalement', isDark: isDark),
          const SizedBox(height: 8),
          _DropdownCard(
            isDark: isDark,
            cardColor: cardColor,
            borderColor: borderColor,
            labelColor: labelColor,
            hint: 'Choisir un motif',
            value: _selectedReason,
            enabled: true,
            items: _kReasons
                .map(
                  (r) => DropdownMenuItem<String>(
                    value: r,
                    child: Text(r, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() {
              _selectedReason = v;
              _error = null;
            }),
          ),
          const SizedBox(height: 20),

          // â”€â”€ Description â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          _SectionLabel(label: 'Description détaillée', isDark: isDark),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: TextFormField(
              controller: _descCtrl,
              maxLines: 6,
              minLines: 4,
              maxLength: 5000,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white : ReaColors.black,
              ),
              decoration: InputDecoration(
                hintText:
                    'Décrivez le problème en détail (minimum 10 caractères)…',
                hintStyle: TextStyle(fontSize: 13.5, color: labelColor),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(16),
                counterStyle: TextStyle(fontSize: 11, color: labelColor),
              ),
              validator: (v) {
                final text = v?.trim() ?? '';
                if (text.length < 10) {
                  return 'La description doit contenir au moins 10 caractères.';
                }
                return null;
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Soyez aussi précis que possible pour accélérer le traitement.',
            style: TextStyle(fontSize: 12, color: labelColor),
          ),
          const SizedBox(height: 24),

          // â”€â”€ Erreur â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, size: 18, color: Colors.red),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(fontSize: 13, color: Colors.red),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // â”€â”€ Bouton envoyer â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _sending ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: ReaColors.yellow,
                foregroundColor: ReaColors.black,
                disabledBackgroundColor: ReaColors.yellow.withValues(
                  alpha: 0.5,
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: _sending
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: ReaColors.black,
                      ),
                    )
                  : const Text(
                      'Envoyer le signalement',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              'Notre équipe traite les signalements sous 24 h.',
              style: TextStyle(fontSize: 12, color: labelColor),
            ),
          ),
        ],
      ),
    );
  }

  // â”€â”€ helpers â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  String _shortDate(dynamic raw) {
    if (raw == null) return '';
    try {
      final dt = raw is DateTime
          ? raw.toLocal()
          : DateTime.parse(raw.toString()).toLocal();
      const months = [
        'jan',
        'fév',
        'mar',
        'avr',
        'mai',
        'jun',
        'jul',
        'août',
        'sep',
        'oct',
        'nov',
        'déc',
      ];
      return '${dt.day} ${months[dt.month - 1]}.';
    } catch (_) {
      return '';
    }
  }
}

// â”€â”€ Sub-widgets â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _InfoBanner extends StatelessWidget {
  final bool isDark;
  const _InfoBanner({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ReaColors.yellow.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ReaColors.yellow.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: ReaColors.yellow,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Remplissez ce formulaire pour signaler un problème lié à une prestation. Notre équipe reviendra vers vous sous 24 h.',
              style: TextStyle(
                fontSize: 13,
                color: isDark
                    ? const Color(0xFFD4D4D8)
                    : const Color(0xFF374151),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  final bool isDark;
  const _SectionLabel({required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: isDark ? const Color(0xFFD4D4D8) : ReaColors.black,
      ),
    );
  }
}

class _DropdownCard extends StatelessWidget {
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color labelColor;
  final String hint;
  final String? value;
  final bool enabled;
  final List<DropdownMenuItem<String>> items;
  final ValueChanged<String?>? onChanged;

  const _DropdownCard({
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.labelColor,
    required this.hint,
    required this.value,
    required this.enabled,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: enabled ? cardColor : cardColor.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text(hint, style: TextStyle(fontSize: 14, color: labelColor)),
          dropdownColor: isDark ? const Color(0xFF27272A) : Colors.white,
          style: TextStyle(
            fontSize: 14,
            color: isDark ? Colors.white : ReaColors.black,
          ),
          icon: Icon(Icons.keyboard_arrow_down_rounded, color: labelColor),
          items: items,
          onChanged: enabled ? onChanged : null,
        ),
      ),
    );
  }
}
