import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../controller.dart';
import '../../../domain.dart';
import '../../../ui.dart';
import 'recharge_page.dart';
import 'transactions_page.dart';

class WalletPage extends StatelessWidget {
  const WalletPage({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<AppController, AppState>(
    builder: (context, state) {
      final activeCurrency =
          state.professional?['active_currency']?.toString() ?? 'CDF';

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            tr('Mon wallet'),
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: ReaColors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr(
              'Vous encaissez 100 % du prix en espèces auprès du client. La commission eREA (20 %) est déduite de votre portefeuille prépayé.',
            ),
            style: const TextStyle(
              fontSize: 12.5,
              color: ReaColors.textSubtle,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          ...state.wallets.map((w) {
            final currency = '${w['currency']}';
            final isActive = currency == activeCurrency;
            final minRequired =
                state.settings?[currency == 'USD'
                    ? 'minimum_usd'
                    : 'minimum_cdf'] ??
                (currency == 'USD' ? 5 : 10000);
            final balanceNum = (w['balance'] is num)
                ? (w['balance'] as num).toDouble()
                : (double.tryParse('${w['balance']}') ?? 0.0);
            final minNum = (minRequired is num)
                ? minRequired.toDouble()
                : (double.tryParse('$minRequired') ?? 0.0);
            final eligibleForLive = balanceNum >= minNum;

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: ReaCard(
                padding: const EdgeInsets.all(20),
                borderColor: isActive ? ReaColors.yellow : ReaColors.darkBorder,
                hasGlow: isActive,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            currency == 'CDF'
                                ? 'FRANC CONGOLAIS · CDF'
                                : 'DOLLAR AMÉRICAIN · USD',
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: ReaColors.textSubtle,
                            ),
                          ),
                        ),
                        if (isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: ReaColors.yellow.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: ReaColors.yellow.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Text(
                              tr('DEVISE ACTIVE'),
                              style: const TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: ReaColors.yellow,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      money(w['balance'], currency),
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: ReaColors.white,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (eligibleForLive
                                    ? ReaColors.success
                                    : ReaColors.warning)
                                .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            eligibleForLive
                                ? Icons.check_circle_outline_rounded
                                : Icons.info_outline_rounded,
                            size: 16,
                            color: eligibleForLive
                                ? ReaColors.success
                                : ReaColors.warning,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${tr('Minimum Live')} : ${money(minRequired, currency)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: eligibleForLive
                                    ? ReaColors.success
                                    : ReaColors.warning,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ReaButton(
                      label: tr('Recharger'),
                      icon: Icons.add_card_rounded,
                      onPressed: () =>
                          open(context, RechargePage(currency: currency)),
                    ),
                    if (!isActive) ...[
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: () => app(context).perform(
                            () => app(context).repository.rpc('set_live', {
                              'p_live': false,
                              'p_currency': currency,
                            }),
                          ),
                          child: Text(
                            tr('Choisir cette devise pour mon activité'),
                            style: const TextStyle(
                              color: ReaColors.yellow,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 4),
          ActionButton(
            'Voir les transactions',
            secondary: true,
            icon: Icons.receipt_long_outlined,
            onPressed: () => open(context, const TransactionsPage()),
          ),
          const SizedBox(height: 12),
          ActionButton(
            'Recharges en cours',
            secondary: true,
            icon: Icons.history_rounded,
            onPressed: () => open(context, const RechargeHistoryPage()),
          ),
        ],
      );
    },
  );
}
