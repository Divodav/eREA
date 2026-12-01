import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../controller.dart';
import '../../domain.dart';
import '../../ui.dart';

class DisputePage extends StatefulWidget {
  final String? orderId;
  const DisputePage({super.key, this.orderId});

  @override
  State<DisputePage> createState() => _DisputePageState();
}

class _DisputePageState extends State<DisputePage> {
  String? orderId;
  String reason = 'Montant incorrect';
  final description = TextEditingController();
  final attachments = <String>[];
  String? caseId;

  @override
  void initState() {
    super.initState();
    orderId = widget.orderId;
  }

  @override
  void dispose() {
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocSelector<AppController, AppState, ({List<Json> orders, bool ordersLoaded})>(
    selector: (state) =>
        (orders: state.orders, ordersLoaded: state.ordersLoaded),
    builder: (context, data) => Screen(
      'Signaler un problème',
      child: !data.ordersLoaded
          ? const ReaSkeletonForm(fieldCount: 3)
          : caseId != null
          ? Info(
              'Signalement envoyé',
              'Dossier ${caseId!.substring(0, 8)}. Le support examinera votre demande dans les plus brefs délais.',
              icon: Icons.check_circle_outline,
            )
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                DropdownButtonFormField<String>(
                  initialValue:
                      data.orders.any((order) => '${order['id']}' == orderId)
                      ? orderId
                      : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr('Commande concernée'),
                    prefixIcon: const Icon(Icons.receipt_long_outlined),
                  ),
                  items: data.orders
                      .map(
                        (o) => DropdownMenuItem(
                          value: '${o['id']}',
                          child: Text(
                            '${serviceName(o['service_type'])} · ${displayDate(o['created_at'])}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => orderId = v),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: reason,
                  decoration: InputDecoration(
                    labelText: tr('Motif'),
                    prefixIcon: const Icon(Icons.help_outline),
                  ),
                  items:
                      [
                            'Prestataire absent ou en retard',
                            'Montant incorrect',
                            'Comportement inapproprié',
                            'Autre',
                          ]
                          .map(
                            (v) =>
                                DropdownMenuItem(value: v, child: Text(tr(v))),
                          )
                          .toList(),
                  onChanged: (v) => setState(() => reason = v!),
                ),
                const SizedBox(height: 16),
                Field(
                  'Description détaillée',
                  description,
                  icon: Icons.description_outlined,
                  lines: 4,
                ),
                const SizedBox(height: 8),
                Text(
                  tr('${attachments.length} pièce(s) jointe(s)'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: ReaColors.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                ReaButton(
                  label: tr('Ajouter une photo justificative'),
                  icon: Icons.add_photo_alternate_outlined,
                  isSecondary: true,
                  height: 48,
                  onPressed: attachments.length >= 5
                      ? null
                      : () async {
                          final path = await app(context).perform(
                            () => app(context).repository.upload(
                              'dispute-attachments',
                              source: ImageSource.gallery,
                            ),
                          );
                          if (path != null && mounted) {
                            setState(() => attachments.add(path));
                          }
                        },
                ),
              ],
            ),
      bottom: !data.ordersLoaded || caseId != null
          ? null
          : ActionButton(
              'Envoyer le signalement',
              onPressed: orderId == null
                  ? null
                  : () async {
                      final result = await app(context).perform(
                        () => app(context).repository.rpc('create_dispute', {
                          'p_order': orderId,
                          'p_reason': reason,
                          'p_description': description.text,
                          'p_attachments': attachments,
                        }),
                      );
                      if (result != null && mounted) {
                        setState(() => caseId = result as String);
                      }
                    },
            ),
    ),
  );
}
