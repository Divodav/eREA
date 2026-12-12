import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../client_pages.dart';
import '../../common_pages.dart';
import '../../core/audio_service.dart';
import '../../domain.dart';
import '../../ui.dart';
import 'cancel_page.dart';
import 'order_controller.dart';
import 'review_page.dart';

part 'order_status_widgets.dart';
part 'order_live_map.dart';
part 'order_details_widgets.dart';

const _hideProWalletForPlay = bool.fromEnvironment('EREA_PRO_PLAY_NO_WALLET');

typedef _OrderSelection = ({
  Json? order,
  Json? contact,
  Json? salon,
  List<Json> events,
  String? error,
  bool hasLocation,
  String? locationAddress,
});

class OrderPage extends StatefulWidget {
  final String id;
  const OrderPage(this.id, {super.key});

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  static const _warmSurface = ReaColors.warmSurface;
  static const _hairline = ReaColors.hairline;
  static const _accentInk = ReaColors.accentInk;

  late final OrderController controller;
  Timer? _ticker;
  String? _lastStatus; // pour détecter les changements et jouer les sons

  @override
  void initState() {
    super.initState();
    controller = OrderController(app(context).repository, widget.id);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (controller.state.order?['status'] == 'pending') setState(() {});
    });
    final current = app(context).state.currentOrder;
    if (app(context).product == Product.pro && current?['id'] == widget.id) {
      unawaited(app(context).perform(() => app(context).watchPosition()));
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    controller.close();
    super.dispose();
  }

  Future<void> progress(String action) async {
    await app(context).perform(
      () => app(context).repository
          .rpc('progress_order', {'p_order': widget.id, 'p_action': action}),
    );
    await controller.load();
  }

  Future<void> _complete(Json order) async {
    final currency = '${order['currency']}';
    final proPlayBuild =
        _hideProWalletForPlay && app(context).product == Product.pro;
    final ok = await confirm(
      context,
      'Terminer la prestation ?',
      '${tr('Montant en espèces')} : ${money(order['estimated_price'], currency)}\n'
          '${tr(proPlayBuild ? 'Commission eREA' : 'Commission prélevée sur votre wallet')} : ${money(order['commission_amount'], currency)}',
      action: 'Confirmer et encaisser',
    );
    if (ok) await progress('complete');
  }

  @override
  Widget build(BuildContext context) {
    final professional = app(context).product == Product.pro;
    final title = professional ? 'Ma prestation' : 'Suivi de commande';

    return BlocSelector<OrderController, OrderState, _OrderSelection>(
      bloc: controller,
      selector: (state) => (
        order: state.order,
        contact: state.contact,
        salon: state.salon,
        events: state.events,
        error: state.error,
        hasLocation: state.location != null,
        locationAddress: state.location?['address']?.toString(),
      ),
      builder: (context, state) {
        final order = state.order;
        if (order == null) {
          return Screen(
            title,
            child: state.error == null
                ? const _OrderLoading()
                : Info(
                    'Commande indisponible',
                    state.error!,
                    action: ActionButton(
                      'Réessayer',
                      onPressed: controller.load,
                    ),
                  ),
          );
        }

        final status = '${order['status']}';

        // ── Détection changement de statut → sons + haptic ─────────────────
        if (_lastStatus != null && _lastStatus != status) {
          if (_lastStatus == 'pending' && status == 'accepted') {
            unawaited(EreaAudioService.play(EreaSound.offerAccepted));
            HapticFeedback.heavyImpact();
          } else if (status == 'completed') {
            unawaited(EreaAudioService.play(EreaSound.completed));
            HapticFeedback.mediumImpact();
          }
        }
        // ignore: prefer_conditional_assignment
        _lastStatus = status;
        final expiresAt = DateTime.tryParse('${order['search_expires_at']}')
            ?.toUtc();
        final searchExpired =
            status == 'pending' &&
            expiresAt != null &&
            !expiresAt.isAfter(DateTime.now().toUtc());
        final stage = _stageFor(
          order,
          professional: professional,
          searchExpired: searchExpired,
        );
        final showMap =
            state.hasLocation &&
            ['accepted', 'in_progress', 'completed'].contains(status);

        // Pendant le trajet et la prestation, la carte occupe le haut de
        // l'écran et les informations glissent par-dessus.
        final fullMap = showMap && status != 'completed';
        final content = <Widget>[
          if (state.error != null) ...[
            _InlineError(message: state.error!, onRetry: controller.load),
            const SizedBox(height: 12),
          ],
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SizeTransition(
                sizeFactor: animation,
                alignment: Alignment.topCenter,
                child: child,
              ),
            ),
            child: _StatusHero(
              key: ValueKey(stage.title),
              stage: stage,
              remaining: status == 'pending' && !searchExpired
                  ? _remainingText(expiresAt)
                  : null,
              radar: status == 'pending' && !searchExpired,
            ),
          ),
          if (status != 'cancelled') ...[
            const SizedBox(height: 4),
            _ProgressSteps(
              status: status,
              arrived: order['arrived_at'] != null,
            ),
          ],
          if (state.contact != null) ...[
            const SizedBox(height: 14),
            _ContactCard(person: state.contact!, professional: professional),
          ],
          if (showMap && !fullMap) ...[
            const SizedBox(height: 18),
            _LiveMapSlot(
              controller: controller,
              order: order,
              salon: state.salon,
              professional: professional,
              status: status,
            ),
          ],
          if (status != 'cancelled') ...[
            const SizedBox(height: 18),
            _OrderSummary(
              order: order,
              location: state.locationAddress == null
                  ? null
                  : {'address': state.locationAddress},
              salon: state.salon,
              professional: professional,
            ),
          ],
          if (status == 'cancelled') ...[
            const SizedBox(height: 14),
            _CancelledCard(order: order),
          ],
          if (status == 'completed' && !professional) ...[
            const SizedBox(height: 14),
            _CompletedActions(order: order),
          ],
          const SizedBox(height: 18),
          _SecondaryActions(
            order: order,
            professional: professional,
            status: status,
          ),
          if (state.events.isNotEmpty) ...[
            const SizedBox(height: 24),
            _Timeline(events: state.events),
          ],
        ];

        return Screen(
          title,
          child: !fullMap
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  children: content,
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final mapHeight = constraints.maxHeight * 0.5;
                    return Stack(
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          top: 0,
                          height: mapHeight + 28,
                          child: _LiveMapSlot(
                            controller: controller,
                            order: order,
                            salon: state.salon,
                            professional: professional,
                            status: status,
                            fullBleed: true,
                          ),
                        ),
                        DraggableScrollableSheet(
                          initialChildSize: 0.52,
                          minChildSize: 0.52,
                          maxChildSize: 1,
                          snap: true,
                          builder: (context, scroll) => _OrderSheet(
                            controller: scroll,
                            children: content,
                          ),
                        ),
                      ],
                    );
                  },
                ),
          bottom: _bottomAction(
            order: order,
            professional: professional,
            status: status,
            searchExpired: searchExpired,
          ),
        );
      },
    );
  }

  Widget? _bottomAction({
    required Json order,
    required bool professional,
    required String status,
    required bool searchExpired,
  }) {
    if (professional) {
      if (status == 'accepted') {
        return order['arrived_at'] == null
            ? ActionButton(
                'Je suis arrivé',
                icon: Icons.location_on_outlined,
                onPressed: () => progress('arrive'),
              )
            : ActionButton(
                'Démarrer la prestation',
                icon: Icons.play_arrow_rounded,
                onPressed: () => progress('start'),
              );
      }
      if (status == 'in_progress') {
        return ActionButton(
          'Terminer et encaisser',
          icon: Icons.check_circle_outline,
          onPressed: () => _complete(order),
        );
      }
      return null;
    }

    if (status == 'completed') {
      return ActionButton(
        'Noter la prestation',
        icon: Icons.star_outline_rounded,
        onPressed: () => open(context, ReviewPage(widget.id)),
      );
    }
    if (status == 'cancelled' || searchExpired) {
      return ActionButton(
        'Nouvelle demande',
        icon: Icons.refresh_rounded,
        onPressed: () =>
            open(context, RequestPage(service: '${order['service_type']}')),
      );
    }
    return null;
  }

  _Stage _stageFor(
    Json order, {
    required bool professional,
    required bool searchExpired,
  }) {
    final status = '${order['status']}';
    final arrived = order['arrived_at'] != null;

    if (status == 'pending' && searchExpired) {
      return _Stage(
        eyebrow: 'RECHERCHE',
        title: 'Recherche terminée',
        subtitle: 'Aucun professionnel n’a répondu dans le délai. Vous pouvez relancer une demande.',
        icon: Icons.timer_off_outlined,
        color: const Color(0xFFB45309),
        surface: const Color(0xFFFFF7ED),
      );
    }
    if (status == 'pending') {
      return _Stage(
        eyebrow: 'RECHERCHE',
        title: professional
            ? 'Recherche d’un client'
            : 'Nous cherchons votre professionnel',
        subtitle: professional
            ? 'Votre demande est proposée aux clients à proximité.'
            : 'Les professionnels disponibles à proximité reçoivent votre demande.',
        icon: Icons.radar_rounded,
        color: _accentInk,
        surface: const Color(0xFFFFF8DD),
      );
    }
    if (status == 'accepted' && arrived) {
      return _Stage(
        eyebrow: 'SUR PLACE',
        title: professional
            ? 'Vous êtes arrivé'
            : 'Votre professionnel est arrivé',
        subtitle: professional
            ? 'Prévenez le client, puis démarrez la prestation.'
            : 'Il vous attend sur place. Vous pouvez le contacter.',
        icon: Icons.location_on_rounded,
        color: const Color(0xFF047857),
        surface: const Color(0xFFECFDF5),
      );
    }
    if (status == 'accepted') {
      return _Stage(
        eyebrow: 'EN ROUTE',
        title: professional
            ? 'Vous êtes en route'
            : 'Votre professionnel est en route',
        subtitle: professional
            ? 'Rejoignez le lieu de la prestation.'
            : 'Il a accepté votre demande et se prépare à venir.',
        icon: Icons.directions_car_filled_rounded,
        color: ReaColors.info,
        surface: const Color(0xFFEFF6FF),
      );
    }
    if (status == 'in_progress') {
      return _Stage(
        eyebrow: 'EN COURS',
        title: professional
            ? 'Prestation en cours'
            : 'Votre prestation est en cours',
        subtitle: professional
            ? 'Terminez la prestation lorsque tout est fait.'
            : 'Profitez de votre moment. Le paiement se fait en espèces à la fin.',
        icon: Icons.auto_awesome_rounded,
        color: ReaColors.black,
        surface: _warmSurface,
      );
    }
    if (status == 'completed') {
      final amount = money(order['estimated_price'], '${order['currency']}');
      return _Stage(
        eyebrow: 'TERMINÉ',
        title: 'Prestation terminée',
        subtitle: professional
            ? 'Encaissez $amount en espèces auprès du client.'
            : 'Réglez $amount en espèces, puis laissez votre avis.',
        icon: Icons.check_rounded,
        color: const Color(0xFF15803D),
        surface: const Color(0xFFECFDF5),
      );
    }
    if (status == 'cancelled') {
      return _Stage(
        eyebrow: 'ANNULÉE',
        title: 'Commande annulée',
        subtitle: 'Cette commande n’a pas abouti.',
        icon: Icons.cancel_outlined,
        color: ReaColors.error,
        surface: ReaColors.errorLight,
      );
    }
    return _Stage(
      eyebrow: 'SUIVI',
      title: statusName(status),
      subtitle: 'La situation de votre commande est à jour.',
      icon: Icons.info_outline_rounded,
      color: ReaColors.textMuted,
      surface: _warmSurface,
    );
  }

  String? _remainingText(DateTime? expiresAt) {
    if (expiresAt == null) return null;
    final seconds = expiresAt.difference(DateTime.now().toUtc()).inSeconds;
    if (seconds <= 0) return '0:00';
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }
}
