import 'package:flutter/material.dart';

import '../../../domain.dart';
import '../../../ui.dart';
import 'estimate_map_page.dart';

/// Choix du mode de prestation. La position et la recherche se font ensuite
/// sur la carte, sans aucune saisie d'adresse.
class RequestPage extends StatefulWidget {
  final String service;
  const RequestPage({super.key, required this.service});

  @override
  State<RequestPage> createState() => _RequestPageState();
}

class _RequestPageState extends State<RequestPage> {
  static const _warmSurface = Color(0xFFF7F4EC);
  static const _accentInk = Color(0xFF7A5200);

  String travel = 'pro_moves', currency = 'CDF';

  void _openMap() {
    FocusScope.of(context).unfocus();
    open(
      context,
      EstimateMapPage(
        service: widget.service,
        travel: travel,
        currency: currency,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Screen(
      serviceName(widget.service),
      child: ColoredBox(
        color: Colors.white,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'MODE DE PRESTATION',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: ReaColors.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Comment souhaitez-vous être servi ?',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  letterSpacing: -0.4,
                  color: ReaColors.black,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Choisissez le lieu, puis ajustez votre position sur la carte.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  height: 1.4,
                  color: ReaColors.textMuted,
                ),
              ),
              const SizedBox(height: 20),
              _ModeCard(
                icon: Icons.home_outlined,
                title: 'Le professionnel vient chez moi',
                subtitle: 'À domicile ou au bureau · déplacement calculé à la distance',
                selected: travel == 'pro_moves',
                onTap: () {
                  if (travel == 'pro_moves') return;
                  setState(() => travel = 'pro_moves');
                },
              ),
              const SizedBox(height: 10),
              _ModeCard(
                icon: Icons.storefront_outlined,
                title: 'Je me rends au salon',
                subtitle: 'Salon partenaire · sans frais de déplacement',
                selected: travel == 'client_moves',
                onTap: () {
                  if (travel == 'client_moves') return;
                  setState(() => travel = 'client_moves');
                },
              ),
              const SizedBox(height: 26),
              const Text(
                'DEVISE DE RÈGLEMENT',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: ReaColors.textMuted,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'Le montant sera réglé en espèces à la fin.',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: ReaColors.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              _CurrencyCard(
                code: 'CDF',
                label: 'Franc congolais',
                selected: currency == 'CDF',
                onTap: () => setState(() => currency = 'CDF'),
              ),
              const SizedBox(height: 8),
              _CurrencyCard(
                code: 'USD',
                label: 'Dollar américain',
                selected: currency == 'USD',
                onTap: () => setState(() => currency = 'USD'),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _warmSurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 19,
                      color: _accentInk,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Aucune adresse à saisir. Votre position GPS sera détectée automatiquement et vous pourrez la déplacer sur la carte.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          height: 1.45,
                          color: ReaColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottom: ActionButton(
        'Voir l’estimation',
        icon: Icons.map_outlined,
        onPressed: _openMap,
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFFFF8E1) : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? ReaColors.yellow : const Color(0xFFE5E7EB),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: selected ? ReaColors.yellow : const Color(0xFFF3F4F6),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 22, color: ReaColors.black),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(title),
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: ReaColors.black,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tr(subtitle),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        height: 1.35,
                        color: ReaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 20,
                color: selected ? ReaColors.black : ReaColors.textSubtle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurrencyCard extends StatelessWidget {
  final String code;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CurrencyCard({
    required this.code,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFF7F4EC) : Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? ReaColors.yellow : const Color(0xFFE5E7EB),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Text(
                code,
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: ReaColors.textMuted,
                  ),
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 19,
                color: selected ? ReaColors.black : ReaColors.textSubtle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
