import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../controller.dart';
import '../../../domain.dart';
import '../../../ui.dart';
import '../../../order_page.dart';
import 'pro_setup_page.dart';
import 'recharge_page.dart';

class ProHome extends StatelessWidget {
  const ProHome({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<AppController, AppState>(
    builder: (context, state) {
      final p = state.professional;
      final currency = p?['active_currency'] ?? 'USD';
      final wallet = state.wallets
          .where((w) => w['currency'] == currency)
          .firstOrNull;
      final live = p?['is_live'] == true;
      final approved = p?['verification_status'] == 'approved';
      final minRequired = state.settings?[currency == 'USD' ? 'minimum_usd' : 'minimum_cdf'] ?? 0;
      final balance = wallet?['balance'] ?? 0;
      final completedToday = state.orders.where((o) =>
          o['status'] == 'completed' &&
          displayDate(o['completed_at']).split(' · ').first ==
              displayDate(DateTime.now().toIso8601String()).split(' · ').first).length;

      return RefreshIndicator(
        onRefresh: () => app(context).refresh(forceWait: true),
        color: ReaColors.yellow,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
          // Prestation active en cours
          if (state.currentOrder != null) ...[
            ReaCard(
              padding: const EdgeInsets.all(16),
              backgroundColor: ReaColors.yellow.withValues(alpha: 0.14),
              borderColor: ReaColors.yellow.withValues(alpha: 0.4),
              hasGlow: true,
              onTap: () => open(context, OrderPage(state.currentOrder!['id'])),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: ReaColors.yellow,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.timelapse,
                      color: ReaColors.black,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Prestation en cours'),
                          style: const TextStyle(
                            fontFamily: 'Montserrat',
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr('Appuyez pour voir le suivi en direct'),
                          style: const TextStyle(
                            fontSize: 12,
                            color: ReaColors.yellow,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 16, color: ReaColors.yellow),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Cockpit Principal du Pro
          ReaCard(
            padding: const EdgeInsets.all(20),
            borderColor: live ? ReaColors.yellow : null,
            hasGlow: live,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${tr('Bonjour')} ${state.profile?['full_name']?.toString().split(' ').first ?? ''} ✂️',
                          style: const TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          live ? tr('Actif dans votre commune') : tr('Mode veille'),
                          style: const TextStyle(
                            fontSize: 12,
                            color: ReaColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    ReaBadge(
                      label: live ? 'EN DIRECT' : 'HORS LIGNE',
                      color: live ? ReaColors.success : ReaColors.statusPending,
                      isPulsing: live,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Radar scanning animé ou icône d'état
                if (live)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: ReaRadarWave(
                        size: 160,
                        waveColor: ReaColors.yellow,
                        centerChild: Container(
                          width: 52,
                          height: 52,
                          decoration: const BoxDecoration(
                            color: ReaColors.yellow,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.sensors,
                            color: ReaColors.black,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: const Color(0xFF222226),
                      shape: BoxShape.circle,
                      border: Border.all(color: ReaColors.darkBorder),
                    ),
                    child: const Icon(
                      Icons.sensors_off,
                      size: 32,
                      color: Color(0xFF71717A),
                    ),
                  ),

                const SizedBox(height: 16),

                // Switch Live tactile
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF141417),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ReaColors.darkBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('Recevoir des demandes'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            tr('Disponible pour les clients à proximité'),
                            style: const TextStyle(
                              fontSize: 11,
                              color: ReaColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      Switch(
                        value: live,
                        activeThumbColor: ReaColors.yellow,
                        activeTrackColor: ReaColors.yellow.withValues(alpha: 0.3),
                        onChanged: !approved || state.busy || state.currentOrder != null
                            ? null
                            : (value) async {
                                if (!value) {
                                  await app(context).perform(() async {
                                    await app(context).repository
                                        .rpc('set_live', {'p_live': false});
                                    await app(context).stopPosition();
                                  });
                                  return;
                                }
                                final result = await app(context).perform(() async {
                                  final pos = await app(context).position();
                                  final res = await app(context).repository
                                      .rpc('set_live', {
                                        'p_live': true,
                                        'p_currency': currency,
                                        'p_lat': pos.latitude,
                                        'p_lng': pos.longitude,
                                      });
                                  if (res['is_live'] == true) {
                                    await app(context).watchPosition();
                                  }
                                  return res;
                                });
                                if (result != null &&
                                    result['reason'] == 'insufficient_balance' &&
                                    context.mounted) {
                                  open(
                                    context,
                                    RechargePage(
                                      currency: currency,
                                      minimum: num.parse('${result['missing']}').toDouble(),
                                    ),
                                  );
                                }
                              },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Informations de solde et seuil
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('Solde du Wallet :'),
                            style: const TextStyle(fontSize: 11, color: ReaColors.textMuted),
                          ),
                          Text(
                            money(balance, currency),
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: ReaColors.yellow,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('Minimum requis :'),
                            style: const TextStyle(fontSize: 11, color: ReaColors.textMuted),
                          ),
                          Text(
                            money(minRequired, currency),
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => open(context, RechargePage(currency: currency)),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        foregroundColor: ReaColors.yellow,
                      ),
                      child: Text(tr('+ Recharger')),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Alerte si compte non approuvé
          if (!approved) ...[
            const SizedBox(height: 16),
            ReaCard(
              padding: const EdgeInsets.all(18),
              borderColor: ReaColors.yellow.withValues(alpha: 0.3),
              child: Column(
                children: [
                  Row(
                    children: [
                      StatusBadge(p?['verification_status'] ?? 'draft'),
                      const Spacer(),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${p?['verification_reason'] ?? tr('Complétez vos informations, vos services et votre pièce d’identité pour être validé par un administrateur.')}',
                    style: const TextStyle(fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  ReaButton(
                    label: tr('Compléter mon dossier KYC'),
                    icon: Icons.badge_outlined,
                    onPressed: () => open(context, const ProSetupPage()),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Grille de Performance du Jour
          Row(
            children: [
              Expanded(
                child: ReaCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            tr('Aujourd’hui'),
                            style: const TextStyle(fontSize: 12, color: ReaColors.textMuted),
                          ),
                          const Icon(Icons.check_circle_outline, color: ReaColors.success, size: 18),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$completedToday',
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr('Prestations finies'),
                        style: const TextStyle(fontSize: 11, color: ReaColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ReaCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            tr('Wallet'),
                            style: const TextStyle(fontSize: 12, color: ReaColors.textMuted),
                          ),
                          const Icon(Icons.account_balance_wallet_outlined, color: ReaColors.yellow, size: 18),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        money(balance, currency),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: ReaColors.yellow,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr('Solde disponible'),
                        style: const TextStyle(fontSize: 11, color: ReaColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Carte de géolocalisation
          EreaMap(
            lat: (p?['current_lat'] as num?)?.toDouble(),
            lng: (p?['current_lng'] as num?)?.toDouble(),
            label: 'Votre position de travail actuelle',
          ),
        ],
      ),
      );
    },
  );
}
