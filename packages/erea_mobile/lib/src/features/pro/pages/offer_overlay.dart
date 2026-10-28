import 'package:flutter/material.dart';

import '../../../domain.dart';
import '../../../ui.dart';
import '../../../order_page.dart';

class OfferOverlay extends StatelessWidget {
  final Json offer;
  const OfferOverlay(this.offer, {super.key});

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.black.withValues(alpha: 0.88),
    child: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ReaCard(
              padding: const EdgeInsets.all(24),
              borderColor: ReaColors.yellow,
              hasGlow: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: ReaColors.yellow.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_active,
                      color: ReaColors.yellow,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    tr('Nouvelle demande reçue !'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Countdown('${offer['expires_at']}'),
                  const SizedBox(height: 20),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF141418),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: ReaColors.darkBorder),
                    ),
                    child: Column(
                      children: [
                        Detail('Service', tr(serviceName(offer['service_type']))),
                        Detail(
                          'Modalité',
                          tr(
                            offer['travel_option'] == 'pro_moves'
                                ? 'À domicile'
                                : 'Au salon',
                          ),
                        ),
                        Detail('Distance estimée', '${offer['distance_km']} km'),
                        const Divider(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr('Montant à encaisser :'),
                              style: const TextStyle(
                                fontSize: 13,
                                color: ReaColors.textMuted,
                              ),
                            ),
                            Text(
                              money(offer['amount'], offer['currency']),
                              style: const TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: ReaColors.yellow,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),
                  Text(
                    tr('L’adresse exacte vous sera affichée dès l’acceptation.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: ReaColors.textMuted),
                  ),
                  const SizedBox(height: 24),

                  ReaButton(
                    label: tr('Accepter la course'),
                    icon: Icons.check,
                    onPressed: () async {
                      final result = await app(context).perform(
                        () => app(context).repository.rpc('respond_offer', {
                          'p_offer': offer['id'],
                          'p_accept': true,
                        }),
                      );
                      if (result != null && context.mounted) {
                        open(context, OrderPage(result as String));
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  ReaButton(
                    label: tr('Refuser'),
                    isSecondary: true,
                    onPressed: () => app(context).perform(
                      () => app(context).repository.rpc('respond_offer', {
                        'p_offer': offer['id'],
                        'p_accept': false,
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
