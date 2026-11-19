import 'package:flutter/material.dart';

import '../../../controller.dart';
import '../../../domain.dart';
import '../../../ui.dart';
import '../../../order_page.dart';
import 'recharge_page.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  static const _pageSize = 50;
  static const _hairline = Color(0xFFE8E4DA);

  String type = 'all';
  String status = 'all';
  final _rows = <Json>[];
  bool _initialLoading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    final generation = ++_generation;
    if (reset) {
      setState(() {
        _initialLoading = true;
        _loadingMore = false;
        _error = null;
        _hasMore = false;
        _rows.clear();
      });
    } else {
      setState(() => _loadingMore = true);
    }

    try {
      final rows = await app(context).repository.transactions(
        offset: reset ? 0 : _rows.length,
        size: _pageSize,
        type: type == 'all' ? null : type,
        status: status == 'all' ? null : status,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        if (reset) _rows.clear();
        _rows.addAll(rows);
        _hasMore = rows.length == _pageSize;
        _initialLoading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _initialLoading = false;
        _loadingMore = false;
        if (reset) _error = friendlyError(error);
      });
      if (!reset) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(tr('Impossible de charger la suite.')),
          ),
        );
      }
    }
  }

  Future<void> _refresh() async {
    await app(context).refresh(forceWait: true);
    await _load(reset: true);
  }

  void _selectType(String next) {
    if (type == next) return;
    setState(() => type = next);
    _load(reset: true);
  }

  void _selectStatus(String next) {
    if (status == next) return;
    setState(() => status = next);
    _load(reset: true);
  }

  List<Object> get _items {
    final items = <Object>[];
    String? previousDay;
    for (final row in _rows) {
      final day = displayDate(row['created_at']).split(' · ').first;
      if (day != previousDay) {
        items.add(_DayLabel(day));
        previousDay = day;
      }
      items.add(row);
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = _items;

    return Screen(
      'Transactions',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                tr('Recharges, commissions et ajustements.'),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11.5,
                  color: isDark ? const Color(0xFFA1A1AA) : ReaColors.textMuted,
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                for (final entry in const [
                  ('all', 'Tout'),
                  ('recharge', 'Recharges'),
                  ('commission_deduction', 'Commissions'),
                  ('penalty', 'Pénalités'),
                  ('admin_adjustment', 'Ajustements'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterPill(
                      label: entry.$2,
                      selected: type == entry.$1,
                      isDark: isDark,
                      onTap: () => _selectType(entry.$1),
                    ),
                  ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 9),
            child: Row(
              children: [
                for (final entry in const [
                  ('all', 'Tous statuts'),
                  ('pending', 'En attente'),
                  ('success', 'Réussies'),
                  ('failed', 'Échouées'),
                  ('unknown', 'À vérifier'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterPill(
                      label: entry.$2,
                      selected: status == entry.$1,
                      isDark: isDark,
                      subtle: true,
                      onTap: () => _selectStatus(entry.$1),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _initialLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? _errorState()
                : items.isEmpty
                ? _emptyState(isDark)
                : RefreshIndicator(
                    onRefresh: _refresh,
                    color: ReaColors.yellow,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                      itemCount: items.length + 1,
                      itemBuilder: (context, index) {
                        if (index == items.length) {
                          return _footer(isDark);
                        }
                        final item = items[index];
                        if (item is _DayLabel) {
                          return _DayHeader(day: item.day, isDark: isDark);
                        }
                        final row = item as Json;
                        return _TransactionCard(
                          row: row,
                          isDark: isDark,
                          onTap: () => _showTransaction(context, row),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _errorState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        Info(
          'Historique indisponible',
          _error!,
          action: ActionButton(
            'Réessayer',
            onPressed: () => _load(reset: true),
          ),
        ),
      ],
    );
  }

  Widget _emptyState(bool isDark) {
    return RefreshIndicator(
      onRefresh: _refresh,
      color: ReaColors.yellow,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 70, 24, 24),
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 36,
            color: isDark ? const Color(0xFF52525B) : ReaColors.textSubtle,
          ),
          const SizedBox(height: 12),
          Text(
            tr('Aucune transaction'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? ReaColors.white : ReaColors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tr('Les recharges et mouvements de votre wallet apparaîtront ici.'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              height: 1.4,
              color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _footer(bool isDark) {
    if (_loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(18),
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (_hasMore) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Center(
          child: TextButton(
            onPressed: () => _load(reset: false),
            child: Text(tr('Charger plus')),
          ),
        ),
      );
    }
    if (_rows.length < _pageSize) return const SizedBox(height: 8);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Center(
        child: Text(
          tr('Fin de l’historique'),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            color: isDark ? const Color(0xFF71717A) : ReaColors.textSubtle,
          ),
        ),
      ),
    );
  }

  void _showTransaction(BuildContext context, Json row) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => _TransactionDetail(
        row: row,
        isDark: isDark,
        onOrder: row['order_id'] == null
            ? null
            : () {
                Navigator.of(sheet).pop();
                open(context, OrderPage('${row['order_id']}'));
              },
        onRecharge: row['transaction_type'] != 'recharge'
            ? null
            : () {
                Navigator.of(sheet).pop();
                open(context, RechargeResultPage('${row['id']}'));
              },
      ),
    );
  }
}

class _DayLabel {
  final String day;
  const _DayLabel(this.day);
}

class _DayHeader extends StatelessWidget {
  final String day;
  final bool isDark;

  const _DayHeader({required this.day, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final today = displayDate(DateTime.now().toIso8601String())
        .split(' · ')
        .first;
    final yesterday = displayDate(
      DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
    ).split(' · ').first;
    final label = day == today
        ? 'Aujourd’hui'
        : day == yesterday
        ? 'Hier'
        : day;

    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 7),
      child: Text(
        tr(label).toUpperCase(),
        style: TextStyle(
          fontFamily: 'Montserrat',
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
          color: isDark ? const Color(0xFF71717A) : ReaColors.textSubtle,
        ),
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final Json row;
  final bool isDark;
  final VoidCallback onTap;

  const _TransactionCard({
    required this.row,
    required this.isDark,
    required this.onTap,
  });

  static double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final type = '${row['transaction_type']}';
    final amount = _number(row['amount']);
    final positive = amount >= 0;
    final isRecharge = type == 'recharge';
    final status = '${row['status']}';
    final showStatus = isRecharge || status != 'success';
    final color = isRecharge
        ? _rechargeStatusColor(status)
        : positive
        ? ReaColors.success
        : ReaColors.error;
    final time = displayDate(row['created_at']).split(' · ').last;
    final subtitle = isRecharge
        ? '${operatorName('${row['operator']}')} · $time'
        : time;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 11, 10, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: isDark
                    ? ReaColors.darkBorder
                    : _TransactionsPageState._hairline,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(_typeIcon(type), size: 17, color: color),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr(_typeLabel(type)),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: isDark ? ReaColors.white : ReaColors.black,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              height: 1.3,
                              color: isDark
                                  ? const Color(0xFF9CA3AF)
                                  : ReaColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        row['currency'] == 'CDF'
                            ? positive
                                  ? '+${money(amount)}'
                                  : money(amount)
                            : 'À rapprocher',
                        textAlign: TextAlign.right,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                if (showStatus) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(left: 44),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: ReaBadge(
                          label: tr(
                            isRecharge
                                ? rechargeStatusName(status)
                                : _walletStatusName(status),
                          ),
                          color: color,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final bool subtle;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
    this.subtle = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? (subtle
                    ? ReaColors.yellow.withValues(alpha: 0.14)
                    : ReaColors.yellow)
              : (isDark ? ReaColors.darkCard : Colors.white),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? ReaColors.yellow
                : (isDark
                      ? ReaColors.darkBorder
                      : _TransactionsPageState._hairline),
          ),
        ),
        child: Text(
          tr(label),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected && !subtle
                ? ReaColors.black
                : (selected
                      ? ReaColors.yellow
                      : (isDark
                            ? const Color(0xFFD4D4D8)
                            : ReaColors.textMuted)),
          ),
        ),
      ),
    );
  }
}

class _TransactionDetail extends StatelessWidget {
  final Json row;
  final bool isDark;
  final VoidCallback? onOrder;
  final VoidCallback? onRecharge;

  const _TransactionDetail({
    required this.row,
    required this.isDark,
    this.onOrder,
    this.onRecharge,
  });

  @override
  Widget build(BuildContext context) {
    final type = '${row['transaction_type']}';
    final isRecharge = type == 'recharge';
    final status = '${row['status']}';
    final amount = _TransactionCard._number(row['amount']);
    final positive = amount >= 0;
    final color = isRecharge
        ? _rechargeStatusColor(status)
        : positive
        ? ReaColors.success
        : ReaColors.error;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(_typeIcon(type), color: color, size: 19),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    tr(_typeLabel(type)),
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: isDark ? ReaColors.white : ReaColors.black,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              row['currency'] == 'CDF'
                  ? positive
                        ? '+${money(amount)}'
                        : money(amount)
                  : 'À rapprocher',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 7),
            SizedBox(
              width: double.infinity,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: ReaBadge(
                  label: tr(
                    isRecharge
                        ? rechargeStatusName(status)
                        : _walletStatusName(status),
                  ),
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: isDark ? ReaColors.darkCard : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? ReaColors.darkBorder
                      : _TransactionsPageState._hairline,
                ),
              ),
              child: Column(
                children: [
                  _DetailRow(
                    label: 'Date',
                    value: displayDate(row['created_at']),
                    isDark: isDark,
                  ),
                  _DetailRow(
                    label: 'Référence',
                    value: '${row['reference'] ?? '—'}',
                    isDark: isDark,
                  ),
                  if (isRecharge) ...[
                    _DetailRow(
                      label: 'Opérateur',
                      value: operatorName('${row['operator']}'),
                      isDark: isDark,
                    ),
                    if (row['flexpaie_reference'] != null)
                      _DetailRow(
                        label: 'Référence Flexpaie',
                        value: '${row['flexpaie_reference']}',
                        isDark: isDark,
                      ),
                  ],
                  if (row['order_id'] != null)
                    _DetailRow(
                      label: 'Commande liée',
                      value: '${row['order_id']}',
                      isDark: isDark,
                    ),
                  if (row['balance_after'] != null)
                    _DetailRow(
                      label: 'Nouveau solde',
                      value: money(row['balance_after'], row['currency']),
                      isDark: isDark,
                    ),
                ],
              ),
            ),
            if (onOrder != null) ...[
              const SizedBox(height: 14),
              ReaButton(
                label: tr('Voir la commande'),
                icon: Icons.receipt_long_outlined,
                onPressed: onOrder,
              ),
            ],
            if (onRecharge != null) ...[
              const SizedBox(height: 14),
              ReaButton(
                label: tr('Voir la recharge'),
                icon: Icons.add_card_rounded,
                onPressed: onRecharge,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              tr(label),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _typeLabel(String type) => switch (type) {
  'recharge' => 'Recharge',
  'commission_deduction' => 'Commission eREA',
  'penalty' => 'Pénalité',
  'admin_adjustment' => 'Ajustement',
  _ => type,
};

IconData _typeIcon(String type) => switch (type) {
  'recharge' => Icons.add_card_rounded,
  'commission_deduction' => Icons.percent_rounded,
  'penalty' => Icons.warning_amber_rounded,
  _ => Icons.tune_rounded,
};

String _walletStatusName(String status) => switch (status) {
  'success' => 'Réussie',
  'pending' => 'En attente',
  'failed' => 'Échouée',
  'unknown' => 'À vérifier',
  _ => status,
};

Color _rechargeStatusColor(String status) => switch (status) {
  'success' => ReaColors.success,
  'failed' => ReaColors.error,
  'unknown' => ReaColors.warning,
  _ => ReaColors.info,
};

class RechargeHistoryPage extends StatefulWidget {
  const RechargeHistoryPage({super.key});

  @override
  State<RechargeHistoryPage> createState() => _RechargeHistoryPageState();
}

class _RechargeHistoryPageState extends State<RechargeHistoryPage> {
  String filter = 'all';

  static const _filters = [
    ('all', 'Toutes'),
    ('pending', 'En attente'),
    ('success', 'Réussies'),
    ('failed', 'Échouées'),
    ('unknown', 'À vérifier'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Screen(
      'Mes recharges',
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              children: _filters.map((entry) {
                final active = filter == entry.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    onTap: () => setState(() => filter = entry.$1),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? ReaColors.yellow
                            : (isDark ? ReaColors.darkCard : Colors.white),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: active
                              ? ReaColors.yellow
                              : (isDark
                                    ? ReaColors.darkBorder
                                    : const Color(0xFFE8E4DA)),
                        ),
                      ),
                      child: Text(
                        tr(entry.$2),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5,
                          fontWeight: active
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: active
                              ? ReaColors.black
                              : (isDark
                                    ? const Color(0xFFD4D4D8)
                                    : ReaColors.textMuted),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: RemoteList(
              key: ValueKey(filter),
              load: () => app(context).repository.rows(
                'recharge_requests',
                field: 'pro_id',
                value: app(context).repository.uid,
              ),
              transform: (rows) => filter == 'all'
                  ? rows
                  : rows.where((r) => r['status'] == filter).toList(),
              empty: 'Aucune recharge dans cette catégorie.',
              item: (context, r) => _RechargeHistoryCard(
                request: r,
                isDark: isDark,
                onTap: () => open(context, RechargeResultPage('${r['id']}')),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RechargeHistoryCard extends StatelessWidget {
  final Json request;
  final bool isDark;
  final VoidCallback onTap;

  const _RechargeHistoryCard({
    required this.request,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = '${request['status']}';
    final color = _rechargeStatusColor(status);
    final operator = operatorName('${request['operator']}');

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? ReaColors.darkBorder : const Color(0xFFE8E4DA),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        status == 'success'
                            ? Icons.check_rounded
                            : status == 'failed'
                            ? Icons.error_outline_rounded
                            : status == 'unknown'
                            ? Icons.help_outline_rounded
                            : Icons.phone_android_rounded,
                        size: 18,
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            request['currency'] == 'CDF'
                                ? money(request['amount'])
                                : 'Opération antérieure · à rapprocher',
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: isDark ? ReaColors.white : ReaColors.black,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$operator · ${displayDate(request['created_at'])}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10.5,
                              height: 1.3,
                              color: isDark
                                  ? const Color(0xFF9CA3AF)
                                  : ReaColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: isDark
                          ? const Color(0xFF71717A)
                          : ReaColors.textSubtle,
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                ReaBadge(label: tr(rechargeStatusName(status)), color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
