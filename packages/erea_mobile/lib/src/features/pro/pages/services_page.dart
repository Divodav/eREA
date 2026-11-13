import 'package:flutter/material.dart';

import '../../../domain.dart';
import '../../../ui.dart';

class ServicesPage extends StatefulWidget {
  const ServicesPage({super.key});
  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  String currency = 'CDF';
  final selected = <String>{};
  final values = {
    for (final s in ['coiffure_homme', 'nails', 'makeup'])
      s: TextEditingController(),
  };
  bool loading = true;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final rows = await app(context).perform(
      () => app(context).repository.rows(
        'pro_services',
        field: 'pro_id',
        value: app(context).repository.uid,
      ),
    );
    if (mounted)
      setState(() {
        loading = false;
        for (final r in rows ?? <Json>[]) {
          if (r['currency'] == currency && r['is_active'] == true) {
            selected.add(r['service_type']);
            values[r['service_type']]!.text = '${r['base_price']}';
          }
        }
      });
  }

  @override
  void dispose() {
    for (final c in values.values) c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Screen(
    'Mes services et tarifs',
    child: loading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(24),
            children: [
              SelectField<String>(
                label: 'Devise de facturation',
                value: currency,
                icon: Icons.currency_exchange_rounded,
                sheetTitle: 'Devise',
                sheetSubtitle:
                    'La devise officielle de facturation des prestations eREA',
                options: const [
                  SelectOption(
                    value: 'CDF',
                    label: 'Franc congolais (CDF FC)',
                    subtitle: 'Tarification et encaissements en francs congolais',
                    icon: Icons.payments_outlined,
                  ),
                ],
                onChanged: (v) {
                  setState(() {
                    currency = v;
                    selected.clear();
                    for (final c in values.values) c.clear();
                    loading = true;
                  });
                  load();
                },
              ),
              const SizedBox(height: 24),
              ...values.entries.map(
                (e) => Column(
                  children: [
                    CheckboxListTile(
                      value: selected.contains(e.key),
                      title: Text(tr(serviceName(e.key))),
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          selected.add(e.key);
                        } else {
                          selected.remove(e.key);
                        }
                      }),
                    ),
                    if (selected.contains(e.key))
                      Field(
                        'Prix de base',
                        e.value,
                        keyboard: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                  ],
                ),
              ),
              Text(
                tr(
                  'Vos tarifs sont affichés en Franc Congolais (CDF). Le règlement se fait en espèces directement avec le client.',
                ),
              ),
            ],
          ),
    bottom: ActionButton(
      'Enregistrer les tarifs',
      onPressed: selected.isEmpty
          ? null
          : () async {
              final ok = await app(context).perform(() async {
                final existing = await app(context).repository.rows(
                  'pro_services',
                  field: 'pro_id',
                  value: app(context).repository.uid,
                );
                final rows = [
                  ...existing
                      .where(
                        (r) =>
                            r['currency'] != currency && r['is_active'] == true,
                      )
                      .map(
                        (r) => {
                          'service_type': r['service_type'],
                          'currency': r['currency'],
                          'base_price': r['base_price'],
                        },
                      ),
                  ...selected.map(
                    (s) => {
                      'service_type': s,
                      'currency': currency,
                      'base_price': num.parse(
                        values[s]!.text.replaceAll(',', '.'),
                      ),
                    },
                  ),
                ];
                await app(context).repository
                    .rpc('save_services', {'p_services': rows});
                return true;
              });
              if (ok == true && context.mounted) back(context);
            },
    ),
  );
}
