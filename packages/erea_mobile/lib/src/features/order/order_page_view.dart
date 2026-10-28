import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain.dart';
import '../../ui.dart';
import '../../common_pages.dart';
import '../../client_pages.dart';
import 'order_controller.dart';
import 'countdown_widget.dart';
import 'cancel_page.dart';
import 'review_page.dart';

class OrderPage extends StatefulWidget {
  final String id;
  const OrderPage(this.id, {super.key});

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  late OrderController controller;

  @override
  void initState() {
    super.initState();
    controller = OrderController(app(context).repository, widget.id);
    final current = app(context).state.currentOrder;
    if (app(context).product == Product.pro && current?['id'] == widget.id) {
      unawaited(app(context).perform(() => app(context).watchPosition()));
    }
  }

  @override
  void dispose() {
    controller.close();
    super.dispose();
  }

  Future<void> progress(String action) async {
    await app(context).perform(
      () => app(context).repository.rpc(
        'progress_order',
        {'p_order': widget.id, 'p_action': action},
      ),
    );
    await controller.load();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<OrderController, OrderState>(
    bloc: controller,
    builder: (context, state) {
      final o = state.order;
      final professional = app(context).product == Product.pro;
      final isDark = Theme.of(context).brightness == Brightness.dark;
      if (o == null) {
        return Screen(
          'Commande',
          child: state.error == null
              ? const Center(child: CircularProgressIndicator())
              : Info(
                  'Commande indisponible',
                  state.error!,
                  action: ActionButton('Réessayer', onPressed: controller.load),
                ),
        );
      }
      final currency = o['currency'] as String;
      final status = o['status'] as String;
      final searching = status == 'pending';
      final inService = status == 'in_progress';
      final completed = status == 'completed';

      return Screen(
        professional ? 'Ma prestation' : 'Ma commande',
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (state.error != null) Panel(child: Text(state.error!)),

            // Stepper de Suivi en Direct (4 étapes)
            _orderStepper(status, isDark),
            const SizedBox(height: 18),

            if (searching) ...[
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: ReaRadarWave(
                    size: 210,
                    waveColor: ReaColors.yellow,
                    centerChild: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: ReaColors.yellow,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: ReaColors.yellow.withValues(alpha: 0.4),
                            blurRadius: 14,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Icon(
                        o['service_type'] == 'coiffure_homme'
                            ? Icons.content_cut
                            : o['service_type'] == 'nails'
                                ? Icons.back_hand_outlined
                                : Icons.brush_outlined,
                        color: ReaColors.black,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                tr('Recherche d’un artisan disponible…'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                tr(
                  'Proposition envoyée en direct aux professionnels certifiés dans votre secteur à Kinshasa.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: ReaColors.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Center(child: Countdown('${o['search_expires_at']}')),
              const SizedBox(height: 20),
            ],
            if (status == 'cancelled')
              Info(
                'Commande annulée',
                '${o['cancel_reason'] ?? 'La commande a été annulée.'}',
                icon: Icons.cancel_outlined,
              ),
            if (completed)
              Container(
                padding: const EdgeInsets.all(18),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: ReaColors.yellow.withValues(alpha: isDark ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: ReaColors.yellow.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: ReaColors.yellow,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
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
                            tr('Prestation terminée avec succès !'),
                            style: const TextStyle(
                              fontFamily: 'Montserrat',
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            professional
                                ? '${tr('Montant à encaisser en espèces')} : ${money(o['estimated_price'], currency)}'
                                : '${tr('Réglez en espèces à votre artisan')} : ${money(o['estimated_price'], currency)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: ReaColors.yellow,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (state.location != null && !searching)
              EreaMap(
                lat:
                    ((o['travel_option'] == 'client_moves'
                                ? (state.salon ?? {})['lat']
                                : (state.location ?? {})['origin_lat'])
                            as num?)
                        ?.toDouble(),
                lng:
                    ((o['travel_option'] == 'client_moves'
                                ? (state.salon ?? {})['lng']
                                : (state.location ?? {})['origin_lng'])
                            as num?)
                        ?.toDouble(),
                otherLat: (state.location?['pro_lat'] as num?)?.toDouble(),
                otherLng: (state.location?['pro_lng'] as num?)?.toDouble(),
              ),
            if (status == 'accepted' && o['travel_option'] == 'pro_moves')
              Text(
                tr('Position du prestataire actualisée') +
                    ' · ' +
                    displayDate(state.location?['pro_updated_at']),
              ),
            if (state.contact != null) ...[
              const SizedBox(height: 16),
              ReaCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: ReaColors.yellow.withValues(alpha: 0.18),
                          child: Icon(
                            professional ? Icons.person : Icons.content_cut,
                            color: ReaColors.yellow,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                professional ? tr('Client') : tr('Prestataire sélectionné'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: ReaColors.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${state.contact!['full_name']}',
                                style: const TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (state.contact!['phone_number'] != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  '${state.contact!['phone_number']}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: ReaColors.textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!professional)
                          const ReaBadge(
                            label: '★ 4.8',
                            color: ReaColors.yellow,
                          ),
                      ],
                    ),
                    if (state.contact!['phone_number'] != null) ...[
                      const SizedBox(height: 16),
                      ReaButton(
                        label: tr('Contacter via WhatsApp'),
                        icon: Icons.chat,
                        customBackground: const Color(0xFF25D366),
                        customForeground: Colors.white,
                        onPressed: () => contact(
                          context,
                          state.contact!['phone_number'] as String,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Panel(
              child: Column(
                children: [
                  Detail('Service', tr(serviceName(o['service_type']))),
                  Detail(
                    'Modalité',
                    tr(
                      o['travel_option'] == 'client_moves'
                          ? 'Au salon'
                          : 'À domicile',
                    ),
                  ),
                  if (state.location != null) ...[
                    Detail(
                      'Adresse',
                      '${state.salon?['address'] ?? state.location!['address']}',
                    ),
                    if ((state.location!['landmark'] ?? '')
                        .toString()
                        .isNotEmpty)
                      Detail('Repère', '${state.location!['landmark']}'),
                  ],
                  Detail('Prestation', money(o['base_price'], currency)),
                  Detail('Déplacement', money(o['travel_price'], currency)),
                  if (num.parse('${o['night_surcharge']}') > 0)
                    Detail(
                      'Majoration de nuit',
                      money(o['night_surcharge'], currency),
                    ),
                  const Divider(),
                  Detail(
                    'Total en espèces',
                    money(o['estimated_price'], currency),
                  ),
                  if (professional) ...[
                    Detail(
                      'Commission (${(num.parse('${o['commission_rate']}') * 100).toStringAsFixed(0)} %)',
                      money(o['commission_amount'], currency),
                    ),
                    Detail(
                      'Gain net',
                      money(
                        num.parse('${o['estimated_price']}') -
                            num.parse('${o['commission_amount']}'),
                        currency,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (state.salon != null) ...[
              const SizedBox(height: 16),
              Text(
                '${state.salon!['name']}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (state.salon!['share_opening'] == true)
                Text('${state.salon!['hours']}'),
            ],
            if (status == 'accepted') ...[
              const SizedBox(height: 16),
              ActionButton(
                'Ouvrir l’itinéraire',
                secondary: true,
                icon: Icons.navigation_outlined,
                onPressed: () {
                  final lat =
                      state.salon?['lat'] ?? state.location?['origin_lat'];
                  final lng =
                      state.salon?['lng'] ?? state.location?['origin_lng'];
                  if (lat != null) {
                    launchUrl(
                      Uri.parse(
                        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
                      ),
                      mode: LaunchMode.externalApplication,
                    );
                  }
                },
              ),
              if (!professional && o['travel_option'] == 'client_moves')
                ActionButton(
                  'Partager mon approche',
                  secondary: true,
                  onPressed: () => app(context).perform(
                    () => app(context).watchPosition(shareClient: true),
                  ),
                ),
            ],
            if (professional && status == 'accepted') ...[
              const SizedBox(height: 12),
              ActionButton(
                'Je suis arrivé',
                secondary: true,
                onPressed: () => progress('arrive'),
              ),
              const SizedBox(height: 12),
              ActionButton(
                'Démarrer la prestation',
                onPressed: () => progress('start'),
              ),
            ],
            if (professional && inService) ...[
              const SizedBox(height: 16),
              ActionButton(
                'Terminer et encaisser',
                onPressed: () async {
                  if (await confirm(
                    context,
                    'Terminer la prestation ?',
                    '${tr('Montant en espèces')} : ${money(o['estimated_price'], currency)}\n${tr('Commission prélevée sur votre wallet')} : ${money(o['commission_amount'], currency)}',
                    action: 'Confirmer et encaisser',
                  )) {
                    await progress('complete');
                  }
                },
              ),
            ],
            if (!professional && completed) ...[
              const SizedBox(height: 16),
              ActionButton(
                'J’ai réglé — Noter la prestation',
                onPressed: () => open(context, ReviewPage(widget.id)),
              ),
              const SizedBox(height: 12),
              ActionButton(
                'Commander à nouveau',
                secondary: true,
                onPressed: () =>
                    open(context, RequestPage(service: o['service_type'])),
              ),
            ],
            if (['pending', 'accepted'].contains(status))
              TextButton(
                onPressed: () => open(
                  context,
                  CancelPage(widget.id, professional: professional, order: o),
                ),
                child: Text(
                  tr(
                    professional ? 'Annuler la course' : 'Annuler la commande',
                  ),
                ),
              ),
            TextButton(
              onPressed: () => open(context, DisputePage(orderId: widget.id)),
              child: Text(tr('Signaler un problème')),
            ),
            const Divider(),
            Text(
              tr('Chronologie'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            ...state.events.map(
              (e) => Detail(
                tr(statusName(e['status'])),
                displayDate(e['created_at']),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _orderStepper(String status, bool isDark) {
    if (status == 'cancelled') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: ReaColors.error.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: ReaColors.error.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cancel_outlined, color: ReaColors.error, size: 16),
            const SizedBox(width: 8),
            Text(
              tr('Commande annulée'),
              style: const TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: ReaColors.error,
              ),
            ),
          ],
        ),
      );
    }

    final steps = ['pending', 'accepted', 'in_progress', 'completed'];
    final labels = ['Recherche', 'Accepté', 'En cours', 'Terminé'];
    final currentIdx = steps.indexOf(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E22) : const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
        ),
      ),
      child: Row(
        children: List.generate(steps.length * 2 - 1, (i) {
          if (i.isOdd) {
            final prevIdx = i ~/ 2;
            final isDone = currentIdx > prevIdx;
            return Expanded(
              child: Container(
                height: 2,
                color: isDone
                    ? ReaColors.yellow
                    : (isDark
                        ? const Color(0xFF333339)
                        : const Color(0xFFE5E7EB)),
              ),
            );
          }
          final stepIdx = i ~/ 2;
          final isPast = currentIdx > stepIdx;
          final isCurrent = currentIdx == stepIdx;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isPast || isCurrent
                      ? ReaColors.yellow
                      : (isDark
                          ? const Color(0xFF2E2E34)
                          : const Color(0xFFE5E7EB)),
                  boxShadow: isCurrent
                      ? [
                          BoxShadow(
                            color: ReaColors.yellow.withValues(alpha: 0.4),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: isPast
                      ? const Icon(Icons.check, size: 15, color: ReaColors.black)
                      : Text(
                          '${stepIdx + 1}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isCurrent
                                ? ReaColors.black
                                : (isDark
                                    ? const Color(0xFF9CA3AF)
                                    : ReaColors.textMuted),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                tr(labels[stepIdx]),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                  color: isCurrent
                      ? (isDark ? ReaColors.white : ReaColors.black)
                      : (isDark ? const Color(0xFF71717A) : ReaColors.textSubtle),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
