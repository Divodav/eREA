import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../controller.dart';
import '../../../domain.dart';
import '../../../ui.dart';
import 'recharge_page.dart';
import 'transactions_page.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  static const _hairline = Color(0xFFE8E4DA);
  static const _accentInk = Color(0xFF7A5200);

  List<Json> _recent = const [];
  bool _loadingRecent = true;
  String? _recentError;

  @override
  void initState() {
    super.initState();
    unawaited(_loadRecent());
  }

  Future<void> _loadRecent() async {
    try {
      final rows = await app(context).repository.transactions(size: 3);
      if (!mounted) return;
      setState(() {
        _recent = rows;
        _loadingRecent = false;
        _recentError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingRecent = false;
        _recentError = friendlyError(error);
      });
    }
  }

  Future<void> _refresh() async {
    await app(context).refresh(forceWait: true);
    await _loadRecent();
  }

  static double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  @override
  Widget build(BuildContext context) =>
      BlocSelector<
        AppController,
        AppState,
        ({
          Json? professional,
          Json? wallet,
          Json? settings,
          bool dataLoaded,
          bool offline,
        })
      >(
        selector: (state) => (
          professional: state.professional,
          wallet: state.wallets
              .where((w) => w['currency'] == 'CDF')
              .firstOrNull,
          settings: state.settings,
          dataLoaded: state.walletDataLoaded,
          offline: state.offline,
        ),
        builder: (context, state) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          if (!state.dataLoaded) {
            return RefreshIndicator(
              onRefresh: _refresh,
              color: ReaColors.yellow,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                children: [_WalletPageLoading(offline: state.offline)],
              ),
            );
          }
          final professional = state.professional;
          const active = 'CDF';
          final live = professional?['is_live'] == true;
          final wallet = state.wallet;
          final balance = _number(wallet?['balance']);
          final minimum = _number(state.settings?['minimum_cdf']);
          final enough = balance >= minimum;
          final progress = minimum <= 0 ? 1.0 : (balance / minimum).clamp(0, 1);

          return RefreshIndicator(
            onRefresh: _refresh,
            color: ReaColors.yellow,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr('Wallet'),
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 26,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                          color: isDark ? ReaColors.white : ReaColors.black,
                        ),
                      ),
                    ),
                    if (live)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: ReaColors.success.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          tr('LIVE'),
                          style: const TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: ReaColors.success,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  tr('Votre solde professionnel et vos mouvements.'),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: isDark
                        ? const Color(0xFFA1A1AA)
                        : ReaColors.textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                _ActiveWalletCard(
                  currency: active,
                  balance: balance,
                  minimum: minimum,
                  enough: enough,
                  progress: progress.toDouble(),
                  isDark: isDark,
                  onRecharge: () => open(context, const RechargePage()),
                  onTransactions: () => open(context, const TransactionsPage()),
                ),
                const SizedBox(height: 22),
                _sectionTitle('DEVISE', isDark),
                const SizedBox(height: 9),
                _CurrencyTile(
                  currency: 'CDF',
                  balance: _number(wallet?['balance']),
                  active: true,
                  isDark: isDark,
                  disabled: false,
                  onTap: () {},
                ),
                const SizedBox(height: 22),
                _sectionTitle('DERNIERS MOUVEMENTS', isDark),
                const SizedBox(height: 9),
                _RecentCard(
                  rows: _recent,
                  loading: _loadingRecent,
                  error: _recentError,
                  isDark: isDark,
                  onRetry: _loadRecent,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => open(context, const RechargeHistoryPage()),
                    style: TextButton.styleFrom(
                      foregroundColor: isDark ? ReaColors.yellow : _accentInk,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.history_rounded, size: 16),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            tr('Recharges'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    tr('eREA Pro · Kinshasa'),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      color: isDark
                          ? ReaColors.textSubtle
                          : ReaColors.textSubtle,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );

  Widget _sectionTitle(String title, bool isDark) {
    return Row(
      children: [
        Expanded(
          child: Text(
            tr(title),
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
            ),
          ),
        ),
      ],
    );
  }
}

class _WalletPageLoading extends StatelessWidget {
  final bool offline;

  const _WalletPageLoading({required this.offline});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ReaSkeletonLine(width: 112, height: 24),
      const SizedBox(height: 8),
      const ReaSkeletonLine(width: 228, height: 10),
      const SizedBox(height: 18),
      ReaSkeletonPanel(
        height: 164,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const ReaSkeletonLine(width: 48, height: 9),
                const ReaSkeletonLine(width: 52, height: 9),
              ],
            ),
            const SizedBox(height: 14),
            const ReaSkeletonLine(width: 152, height: 24),
            const SizedBox(height: 13),
            const ReaSkeleton(height: 6, radius: 5),
            const SizedBox(height: 9),
            const ReaSkeletonLine(width: 185, height: 9),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: ReaSkeleton(height: 40, radius: 11)),
                const SizedBox(width: 10),
                Expanded(child: ReaSkeleton(height: 40, radius: 11)),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 22),
      const ReaSkeletonLine(width: 72, height: 10),
      const SizedBox(height: 9),
      const ReaSkeletonPanel(
        height: 72,
        child: Row(
          children: [
            ReaSkeleton(width: 36, height: 36, radius: 10),
            SizedBox(width: 12),
            Expanded(child: ReaSkeletonLine(width: 132, height: 12)),
            ReaSkeletonLine(width: 74, height: 12),
          ],
        ),
      ),
      const SizedBox(height: 22),
      const ReaSkeletonLine(width: 146, height: 10),
      const SizedBox(height: 9),
      const ReaSkeletonPanel(
        height: 72,
        child: Row(
          children: [
            ReaSkeleton(width: 32, height: 32, circle: true),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ReaSkeletonLine(width: 136, height: 10),
                  SizedBox(height: 8),
                  ReaSkeletonLine(width: 92, height: 8),
                ],
              ),
            ),
            ReaSkeletonLine(width: 52, height: 10),
          ],
        ),
      ),
      const SizedBox(height: 18),
      if (offline)
        Text(
          tr('Connexion en attente. Tirez vers le bas pour réessayer.'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            color: ReaColors.textMuted,
          ),
        )
      else
        const Center(
          child: SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: ReaColors.yellow,
            ),
          ),
        ),
    ],
  );
}

class _ActiveWalletCard extends StatelessWidget {
  final String currency;
  final double balance;
  final double minimum;
  final bool enough;
  final double progress;
  final bool isDark;
  final VoidCallback onRecharge;
  final VoidCallback onTransactions;

  const _ActiveWalletCard({
    required this.currency,
    required this.balance,
    required this.minimum,
    required this.enough,
    required this.progress,
    required this.isDark,
    required this.onRecharge,
    required this.onTransactions,
  });

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: ReaColors.yellow.withValues(alpha: isDark ? 0.4 : 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: ReaColors.yellow.withValues(alpha: isDark ? 0.07 : 0.04),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 7,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                tr('WALLET ACTIF'),
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: ReaColors.yellow.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  currency,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? ReaColors.yellow
                        : _WalletPageState._accentInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            money(balance, currency),
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: isDark ? ReaColors.white : ReaColors.black,
            ),
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: isDark
                  ? const Color(0xFF2E2E34)
                  : const Color(0xFFE8E4DA),
              valueColor: AlwaysStoppedAnimation<Color>(
                enough ? ReaColors.success : ReaColors.warning,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            enough
                ? '${tr('Minimum Live atteint')} · ${money(minimum, currency)}'
                : '${tr('Il manque')} ${money(minimum - balance, currency)} ${tr('pour atteindre le minimum Live')}',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              color: enough
                  ? (isDark ? const Color(0xFFA1A1AA) : ReaColors.textMuted)
                  : ReaColors.warning,
            ),
          ),
          const SizedBox(height: 13),
          if (largeText)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ReaButton(
                  label: tr('Recharger'),
                  icon: Icons.add_card_rounded,
                  height: 46,
                  onPressed: onRecharge,
                ),
                const SizedBox(height: 8),
                ReaButton(
                  label: tr('Historique'),
                  icon: Icons.receipt_long_outlined,
                  height: 46,
                  isSecondary: true,
                  onPressed: onTransactions,
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: ReaButton(
                    label: tr('Recharger'),
                    icon: Icons.add_card_rounded,
                    height: 46,
                    onPressed: onRecharge,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ReaButton(
                    label: tr('Historique'),
                    icon: Icons.receipt_long_outlined,
                    height: 46,
                    isSecondary: true,
                    onPressed: onTransactions,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 8),
          Text(
            tr(
              'La commission eREA est prélevée sur votre wallet après chaque prestation terminée.',
            ),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              height: 1.35,
              color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrencyTile extends StatelessWidget {
  final String currency;
  final double balance;
  final bool active;
  final bool isDark;
  final bool disabled;
  final VoidCallback onTap;

  const _CurrencyTile({
    required this.currency,
    required this.balance,
    required this.active,
    required this.isDark,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active
          ? ReaColors.yellow.withValues(alpha: isDark ? 0.12 : 0.16)
          : (isDark ? ReaColors.darkCard : Colors.white),
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: active || disabled ? null : onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: active
                  ? ReaColors.yellow
                  : (isDark
                        ? ReaColors.darkBorder
                        : _WalletPageState._hairline),
              width: active ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      currency,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: isDark ? ReaColors.white : ReaColors.black,
                      ),
                    ),
                  ),
                  if (active)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 15,
                      color: isDark
                          ? ReaColors.yellow
                          : _WalletPageState._accentInk,
                    )
                  else
                    Flexible(
                      child: Text(
                        tr('Utiliser'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: disabled
                              ? (isDark
                                    ? const Color(0xFF52525B)
                                    : ReaColors.textSubtle)
                              : (isDark
                                    ? ReaColors.yellow
                                    : _WalletPageState._accentInk),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  money(balance, currency),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  final List<Json> rows;
  final bool loading;
  final String? error;
  final bool isDark;
  final Future<void> Function() onRetry;

  const _RecentCard({
    required this.rows,
    required this.loading,
    required this.error,
    required this.isDark,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const ReaSkeletonPanel(
        height: 72,
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            ReaSkeleton(width: 30, height: 30, radius: 9),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ReaSkeletonLine(width: 128, height: 10),
                  SizedBox(height: 8),
                  ReaSkeletonLine(width: 84, height: 8),
                ],
              ),
            ),
            ReaSkeleton(width: 55, height: 10),
          ],
        ),
      );
    }
    if (error != null) {
      return Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isDark ? ReaColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? ReaColors.darkBorder : _WalletPageState._hairline,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                tr('Impossible de charger les mouvements.'),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                onRetry();
              },
              child: Text(tr('Réessayer')),
            ),
          ],
        ),
      );
    }
    if (rows.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? ReaColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? ReaColors.darkBorder : _WalletPageState._hairline,
          ),
        ),
        child: Text(
          tr('Aucun mouvement pour le moment.'),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : _WalletPageState._hairline,
        ),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 52,
                color: isDark
                    ? ReaColors.darkBorder
                    : _WalletPageState._hairline,
              ),
            _RecentRow(row: rows[i], isDark: isDark),
          ],
        ],
      ),
    );
  }
}

class _RecentRow extends StatelessWidget {
  final Json row;
  final bool isDark;

  const _RecentRow({required this.row, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final amount = _WalletPageState._number(row['amount']);
    final positive = amount >= 0;
    final type = '${row['transaction_type']}';
    final label = switch (type) {
      'recharge' => 'Recharge',
      'commission_deduction' => 'Commission eREA',
      'penalty' => 'Pénalité',
      'admin_adjustment' => 'Ajustement',
      _ => type,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: ReaColors.yellow.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              switch (type) {
                'recharge' => Icons.add_card_rounded,
                'commission_deduction' => Icons.percent_rounded,
                'penalty' => Icons.warning_amber_rounded,
                _ => Icons.swap_horiz_rounded,
              },
              size: 15,
              color: isDark ? ReaColors.yellow : _WalletPageState._accentInk,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(label),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                Text(
                  displayDate(row['created_at']),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            money(amount, row['currency']),
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: positive ? ReaColors.success : ReaColors.error,
            ),
          ),
        ],
      ),
    );
  }
}
