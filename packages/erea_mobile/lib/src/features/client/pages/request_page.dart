import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain.dart';
import '../../../ui.dart';
import 'quote_page.dart';
import 'salons_page.dart';

class RequestPage extends StatefulWidget {
  final String service;
  const RequestPage({super.key, required this.service});

  @override
  State<RequestPage> createState() => _RequestPageState();
}

class _RequestPageState extends State<RequestPage> {
  String travel = 'pro_moves', currency = 'CDF';
  final address = TextEditingController(),
      landmark = TextEditingController(),
      lat = TextEditingController(),
      lng = TextEditingController();
  final key = GlobalKey<FormState>();
  Json? salon;
  bool isLocating = false;

  static const List<String> kKinshasaCommunes = [
    'Gombe',
    'Ngaliema',
    'Limete',
    'Bandalungwa',
    'Kasa-Vubu',
    'Kintambo',
    'Lingwala',
    'Barumbu',
    'Lemba',
    'Matete',
  ];

  static const List<String> kLandmarkSuggestions = [
    'Station essence',
    'Rond-point',
    'Pharmacie',
    'Croisement',
    'Arrêt de bus',
    'Boutique / Épicerie',
  ];

  @override
  void dispose() {
    address.dispose();
    landmark.dispose();
    lat.dispose();
    lng.dispose();
    super.dispose();
  }

  Future<void> gps() async {
    setState(() => isLocating = true);
    final position = await app(context).perform(() => app(context).position());
    if (mounted) {
      setState(() {
        isLocating = false;
        if (position != null) {
          lat.text = '${position.latitude}';
          lng.text = '${position.longitude}';
        }
      });
      if (position != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF15803D),
            content: Text(
              tr('Position GPS actualisée avec succès !'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> quote() async {
    if (travel == 'pro_moves' && !key.currentState!.validate()) return;
    if (travel == 'client_moves' && salon == null) return;
    final controller = app(context);
    final result = await controller.perform(
      () => controller.repository.edge('quote-order', {
        'service_type': widget.service,
        'travel_option': travel,
        'currency': currency,
        'lat': travel == 'client_moves'
            ? salon!['lat']
            : double.tryParse(lat.text.replaceAll(',', '.')),
        'lng': travel == 'client_moves'
            ? salon!['lng']
            : double.tryParse(lng.text.replaceAll(',', '.')),
        'address': travel == 'client_moves' ? salon!['address'] : address.text,
        'landmark': landmark.text,
        'salon_id': salon?['id'],
      }),
    );
    if (result != null && mounted) {
      open(context, QuotePage(Json.from(result as Map)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Screen(
      serviceName(widget.service),
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        children: [
          // En-tête Prestation
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E22) : const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: ReaColors.yellow.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    widget.service == 'coiffure_homme'
                        ? Icons.content_cut
                        : widget.service == 'nails'
                            ? Icons.back_hand_outlined
                            : Icons.brush_outlined,
                    color: ReaColors.yellow,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(serviceName(widget.service)),
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr('Intervention express à Kinshasa'),
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? const Color(0xFF9CA3AF)
                              : ReaColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text(
            tr('Où souhaitez-vous la prestation ?'),
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? ReaColors.white : ReaColors.black,
            ),
          ),
          const SizedBox(height: 12),

          _modalityCard(
            value: 'pro_moves',
            title: 'Le pro vient chez moi',
            subtitle: 'À domicile ou bureau · Prix de base + déplacement km',
            badge: 'Populaire',
            icon: Icons.home_outlined,
          ),
          const SizedBox(height: 10),
          _modalityCard(
            value: 'client_moves',
            title: 'Je me rends au salon',
            subtitle: 'Dans un salon partenaire certifié · Sans frais kilométriques',
            badge: 'Économique',
            icon: Icons.storefront_outlined,
          ),
          const SizedBox(height: 22),

          // Sélecteur de Devise Ergonomique
          Text(
            tr('Devise de règlement en espèces :'),
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark ? ReaColors.darkCard : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      currency = 'CDF';
                      salon = null;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: currency == 'CDF'
                            ? ReaColors.yellow
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'CDF — Franc Congolais (FC)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          fontWeight: currency == 'CDF'
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: currency == 'CDF'
                              ? ReaColors.black
                              : (isDark
                                  ? const Color(0xFFD4D4D8)
                                  : ReaColors.textMuted),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      currency = 'USD';
                      salon = null;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: currency == 'USD'
                            ? ReaColors.yellow
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'USD — Dollar (\$)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          fontWeight: currency == 'USD'
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: currency == 'USD'
                              ? ReaColors.black
                              : (isDark
                                  ? const Color(0xFFD4D4D8)
                                  : ReaColors.textMuted),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          if (travel == 'pro_moves')
            Form(
              key: key,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('Adresse d’intervention'),
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: isLocating ? null : gps,
                        icon: isLocating
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: ReaColors.yellow,
                                ),
                              )
                            : const Icon(
                                Icons.my_location,
                                size: 16,
                                color: ReaColors.yellow,
                              ),
                        label: Text(
                          tr(isLocating ? 'Localisation…' : 'Ma position GPS'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: ReaColors.yellow,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Carte interactive
                  EreaMap(
                    lat: double.tryParse(lat.text.replaceAll(',', '.')),
                    lng: double.tryParse(lng.text.replaceAll(',', '.')),
                  ),
                  const SizedBox(height: 14),

                  // Puces Communes de Kinshasa pour pré-remplir l'adresse
                  Text(
                    tr('Commune de Kinshasa :'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: kKinshasaCommunes.map((c) {
                      return ActionChip(
                        label: Text(c, style: const TextStyle(fontSize: 11.5)),
                        visualDensity: VisualDensity.compact,
                        backgroundColor: isDark
                            ? const Color(0xFF222226)
                            : const Color(0xFFF3F4F6),
                        onPressed: () {
                          final current = address.text.trim();
                          if (current.isEmpty) {
                            address.text = c;
                          } else if (!current.contains(c)) {
                            address.text = '$current, $c';
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  Field(
                    'Adresse (Avenue, Numéro, Quartier)',
                    address,
                    icon: Icons.location_on_outlined,
                  ),
                  const SizedBox(height: 12),

                  Field(
                    'Repère visuel kinois obligatoire (croisement, boutique, etc.)',
                    landmark,
                    icon: Icons.flag_outlined,
                    requiredField: true,
                  ),
                  const SizedBox(height: 6),

                  // Suggestions de repères
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: kLandmarkSuggestions.map((s) {
                      return ActionChip(
                        label: Text('+ $s', style: const TextStyle(fontSize: 11)),
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          final cur = landmark.text.trim();
                          landmark.text = cur.isEmpty ? s : '$cur, $s';
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  // Bandeau de Protection Vie Privée
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1A1A1E)
                          : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? ReaColors.darkBorder
                            : const Color(0xFFBFDBFE),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.security,
                          color: ReaColors.info,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            tr(
                              'Protection de votre vie privée : votre position GPS exacte reste floutée jusqu’à l’acceptation par votre artisan.',
                            ),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: isDark
                                  ? const Color(0xFFD4D4D8)
                                  : const Color(0xFF1E3A8A),
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          if (travel == 'client_moves') ...[
            if (salon == null) ...[
              ReaCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(
                      Icons.storefront_outlined,
                      size: 40,
                      color: ReaColors.yellow,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr('Sélectionnez un salon partenaire'),
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr(
                        'Consultez les photos, avis et horaires d’ouverture des salons certifiés eREA à Kinshasa.',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : ReaColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ReaButton(
                      label: tr('Choisir un salon'),
                      icon: Icons.search,
                      onPressed: () async {
                        final picked = await Navigator.of(context).push<Json>(
                          MaterialPageRoute(
                            builder: (_) => BlocProvider.value(
                              value: app(context),
                              child: SalonsPage(
                                service: widget.service,
                                currency: currency,
                              ),
                            ),
                          ),
                        );
                        if (picked != null && mounted) {
                          setState(() => salon = picked);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ] else ...[
              ReaCard(
                padding: const EdgeInsets.all(16),
                borderColor: ReaColors.yellow,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            salon!['name']?.toString() ?? '',
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final picked =
                                await Navigator.of(context).push<Json>(
                              MaterialPageRoute(
                                builder: (_) => BlocProvider.value(
                                  value: app(context),
                                  child: SalonsPage(
                                    service: widget.service,
                                    currency: currency,
                                  ),
                                ),
                              ),
                            );
                            if (picked != null && mounted) {
                              setState(() => salon = picked);
                            }
                          },
                          icon: const Icon(Icons.edit, size: 14),
                          label: Text(tr('Changer')),
                          style: TextButton.styleFrom(
                            foregroundColor: ReaColors.yellow,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      salon!['address']?.toString() ?? '',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : ReaColors.textMuted,
                      ),
                    ),
                    const Divider(height: 20),
                    Detail(
                      'Tarif de base salon',
                      money(salon!['base_price'], currency),
                    ),
                  ],
                ),
              ),
            ],
          ],
          const SizedBox(height: 24),
        ],
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ActionButton(
            'Voir l’estimation et confirmer',
            onPressed: travel == 'client_moves' && salon == null ? null : quote,
          ),
          const SizedBox(height: 6),
          Text(
            tr('Paiement en espèces à la fin · Devis garanti sans surprise'),
            style: TextStyle(
              fontSize: 11,
              color: isDark ? const Color(0xFF71717A) : ReaColors.textSubtle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _modalityCard({
    required String value,
    required String title,
    required String subtitle,
    required String badge,
    required IconData icon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = travel == value;

    return ReaCard(
      padding: const EdgeInsets.all(16),
      borderColor: selected ? ReaColors.yellow : null,
      hasGlow: selected,
      onTap: () => setState(() {
        travel = value;
        salon = null;
      }),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: selected
                  ? ReaColors.yellow
                  : (isDark ? const Color(0xFF2A2A30) : const Color(0xFFF3F4F6)),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: selected
                  ? ReaColors.black
                  : (isDark ? ReaColors.white : ReaColors.black),
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      tr(title),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? ReaColors.yellow.withValues(alpha: 0.2)
                            : (isDark
                                ? const Color(0xFF2E2E34)
                                : const Color(0xFFE5E7EB)),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? ReaColors.yellow
                              : (isDark
                                  ? const Color(0xFFD4D4D8)
                                  : ReaColors.textMuted),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  tr(subtitle),
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected
                    ? ReaColors.yellow
                    : (isDark
                        ? const Color(0xFF6B7280)
                        : const Color(0xFF9CA3AF)),
                width: 2,
              ),
            ),
            child: selected
                ? Center(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: ReaColors.yellow,
                      ),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
