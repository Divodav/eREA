import 'package:flutter/material.dart';

import '../../../domain.dart';
import '../../../ui.dart';
import 'recharge_page.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});
  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  String type = 'all', status = 'all';
  void selectType(String next) => setState(() {
    type = next;
  });

  void selectStatus(String next) => setState(() {
    status = next;
  });

  void showTransaction(BuildContext context, Json row) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheet) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tr('Détail de la transaction'),
                  style: Theme.of(sheet).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                Detail('Type', tr('${row['transaction_type']}')),
                Detail('Montant', money(row['amount'], row['currency'])),
                Detail('Statut', tr('${row['status']}')),
                Detail('Date', displayDate(row['created_at'])),
                Detail('Référence', '${row['reference']}'),
                if (row['flexpaie_reference'] != null)
                  Detail('Référence Flexpaie', '${row['flexpaie_reference']}'),
                if (row['operator'] != null)
                  Detail('Opérateur', '${row['operator']}'),
                if (row['order_id'] != null)
                  Detail('Commande liée', '${row['order_id']}'),
                if (row['balance_after'] != null)
                  Detail(
                    'Nouveau solde',
                    money(row['balance_after'], row['currency']),
                  ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Screen(
    'Transactions',
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children:
                      [
                            ('all', 'Tout'),
                            ('recharge', 'Recharges'),
                            ('commission_deduction', 'Commissions'),
                            ('penalty', 'Pénalités'),
                            ('admin_adjustment', 'Ajustements'),
                          ]
                          .map(
                            (entry) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(tr(entry.$2)),
                                selected: type == entry.$1,
                                onSelected: (_) => selectType(entry.$1),
                              ),
                            ),
                          )
                          .toList(),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children:
                      [
                            ('all', 'Tous statuts'),
                            ('pending', 'En attente'),
                            ('success', 'Réussie'),
                            ('failed', 'Échouée'),
                            ('unknown', 'À vérifier'),
                          ]
                          .map(
                            (entry) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(tr(entry.$2)),
                                selected: status == entry.$1,
                                onSelected: (_) => selectStatus(entry.$1),
                              ),
                            ),
                          )
                          .toList(),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RemoteList(
            key: ValueKey('$type:$status'),
            load: () => app(context).repository.transactions(
              type: type == 'all' ? null : type,
              status: status == 'all' ? null : status,
            ),
            item: (context, r) => Panel(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tr('${r['transaction_type']}')),
                subtitle: Text(
                  '${displayDate(r['created_at'])} · ${tr('${r['status']}')}\n${r['reference']}',
                ),
                isThreeLine: true,
                trailing: Text(money(r['amount'], r['currency'])),
                onTap: () => showTransaction(context, r),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class RechargeHistoryPage extends StatelessWidget {
  const RechargeHistoryPage({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    'Mes recharges',
    child: RemoteList(
      load: () => app(context).repository.rows(
        'recharge_requests',
        field: 'pro_id',
        value: app(context).repository.uid,
      ),
      item: (context, r) => Panel(
        child: ListTile(
          title: Text(money(r['amount'], r['currency'])),
          subtitle: StatusBadge(r['status']),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => open(context, RechargeResultPage(r['id'])),
        ),
      ),
    ),
  );
}
