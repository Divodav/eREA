import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../controller.dart';
import '../../../domain.dart';
import '../../../ui.dart';
import '../../../order_page.dart';

class RechargePage extends StatefulWidget {
  final String currency;
  final double? minimum;
  const RechargePage({super.key, this.currency = 'USD', this.minimum});
  @override
  State<RechargePage> createState() => _RechargePageState();
}

class _RechargePageState extends State<RechargePage> {
  final amount = TextEditingController(), telephone = TextEditingController();
  String operator = 'mpesa';
  late String requestId;
  @override
  void initState() {
    super.initState();
    amount.text = '${widget.minimum ?? (widget.currency == 'USD' ? 5 : 15000)}';
    telephone.text = app(context).state.profile?['phone_number'] ?? '';
    requestId = const Uuid().v4();
  }

  @override
  void dispose() {
    amount.dispose();
    telephone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final presets = widget.currency == 'USD'
        ? ['5', '10', '20', '50']
        : ['15000', '25000', '50000', '100000'];

    final operators = [
      ('mpesa', 'M-Pesa', 'Vodacom RDC', const Color(0xFFE60000)),
      ('orange', 'Orange Money', 'Orange RDC', const Color(0xFFFF7900)),
      ('airtel', 'Airtel Money', 'Airtel RDC', const Color(0xFFE40000)),
      ('afrimoney', 'Afrimoney', 'Africell RDC', const Color(0xFF7B2CBF)),
    ];

    return Screen(
      'Recharger mon wallet',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ReaCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      tr('Montant de la recharge'),
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: ReaColors.white,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: ReaColors.yellow.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        widget.currency,
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: ReaColors.yellow,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Field(
                  'Montant',
                  amount,
                  keyboard: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: presets.map((preset) {
                    final selected = amount.text.trim() == preset;
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => amount.text = preset),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? ReaColors.yellow
                              : Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected
                                ? ReaColors.yellow
                                : ReaColors.darkBorder,
                          ),
                        ),
                        child: Text(
                          widget.currency == 'USD'
                              ? '\$$preset'
                              : '$preset FC',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected ? ReaColors.black : ReaColors.white,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            tr('Opérateur Mobile Money'),
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: ReaColors.white,
            ),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.3,
            children: operators.map((op) {
              final selected = operator == op.$1;
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => operator = op.$1),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? ReaColors.yellow.withValues(alpha: 0.14)
                        : ReaColors.darkCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected ? ReaColors.yellow : ReaColors.darkBorder,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: op.$4,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              op.$2,
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? ReaColors.yellow
                                    : ReaColors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              op.$3,
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: ReaColors.textSubtle,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Field(
            'Numéro à débiter',
            telephone,
            keyboard: TextInputType.phone,
            hint: '+243 81 000 0000',
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ReaColors.yellow.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: ReaColors.yellow.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  color: ReaColors.yellow,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tr(
                      'Vous recevrez une demande de confirmation sur votre téléphone. Votre PIN Mobile Money ne doit jamais être saisi dans eREA.',
                    ),
                    style: const TextStyle(
                      fontSize: 12,
                      color: ReaColors.textSubtle,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottom: ActionButton(
        'Payer par Mobile Money',
        onPressed: () async {
          final result = await app(context).perform(
            () => app(context).repository.edge('process-recharge', {
              'amount': num.parse(amount.text.replaceAll(',', '.')),
              'currency': widget.currency,
              'phone': phone(telephone.text),
              'operator': operator,
              'idempotency_key': requestId,
            }),
          );
          if (result != null && context.mounted) {
            back(context);
            open(context, RechargeResultPage(result['id'] as String));
          }
        },
      ),
    );
  }
}

class RechargeResultPage extends StatefulWidget {
  final String id;
  const RechargeResultPage(this.id, {super.key});
  @override
  State<RechargeResultPage> createState() => _RechargeResultPageState();
}

class _RechargeResultPageState extends State<RechargeResultPage> {
  late Future<List<Json>> future;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    load();
    timer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) setState(load);
    });
  }

  void load() {
    future = app(context).repository
        .rows('recharge_requests', field: 'id', value: widget.id, limit: 1);
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Screen(
    'Ma recharge',
    child: FutureBuilder<List<Json>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return Info(
            'Vérification indisponible',
            friendlyError(snapshot.error!),
            action: ActionButton('Réessayer', onPressed: () => setState(load)),
          );
        final r = snapshot.data?.firstOrNull;
        if (r == null) return const Center(child: CircularProgressIndicator());
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Info(
              statusName(r['status']),
              '${r['message'] ?? tr('Confirmez le paiement sur votre téléphone. Puis patientez pendant la vérification.')}',
              icon: r['status'] == 'success'
                  ? Icons.check_circle_outline
                  : Icons.phone_android,
            ),
            Detail('Montant', money(r['amount'], r['currency'])),
            Detail('Référence', '${r['reference']}'),
            if (r['status'] == 'pending')
              Countdown(
                DateTime.parse(r['created_at'])
                    .add(const Duration(minutes: 2))
                    .toIso8601String(),
              ),
            const SizedBox(height: 24),
            ActionButton(
              'Vérifier le statut',
              secondary: true,
              onPressed: r['status'] == 'success'
                  ? null
                  : () async {
                      await app(context).perform(
                        () =>
                            app(context).repository
                                .edge('reconcile-recharge', {'id': widget.id}),
                      );
                      if (mounted) setState(load);
                    },
            ),
            if (r['status'] == 'unknown')
              Text(
                tr(
                  'Ne payez pas une seconde fois pendant cette vérification. Le support peut retrouver votre transaction.',
                ),
              ),
          ],
        );
      },
    ),
  );
}
