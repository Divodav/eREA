import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app.dart';
import '../../client_pages.dart';
import '../../common_pages.dart';
import '../../controller.dart';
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
  double? distanceKm,
});

class OrderPage extends StatefulWidget {
  final String id;
  const OrderPage(this.id, {super.key});

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  static const _warmSurface = ReaColors.warmSurface;
  static const _accentInk = ReaColors.accentInk;

  late final OrderController controller;
  Timer? _ticker;
  String? _lastStatus; // pour détecter les changements et jouer les sons
  bool? _lastArrived;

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
      // Prestation en cours : relevés fins pour un suivi fluide côté client.
      unawaited(
        app(context).perform(() => app(context).watchPosition(live: true)),
      );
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
        // Arrondi à 100 m : la page ne se reconstruit pas à chaque position.
        distanceKm: _distanceKm(state.order, state.location, state.salon),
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
          if (professional &&
              (status == 'completed' || status == 'cancelled')) {
            unawaited(app(context).relaxPosition());
          }
        }
        // Arrivée du pro : sonnette pour le client.
        final arrivedNow = order['arrived_at'] != null;
        if (!professional && _lastArrived == false && arrivedNow) {
          unawaited(EreaAudioService.play(EreaSound.proArrived));
          HapticFeedback.mediumImpact();
        }
        _lastArrived = arrivedNow;
        if (_lastStatus != null &&
            _lastStatus != status &&
            status == 'cancelled') {
          unawaited(EreaAudioService.play(EreaSound.cancelled));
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
            state.hasLocation && ['accepted', 'in_progress'].contains(status);
        final arrived = order['arrived_at'] != null;
        final distanceChip = professional && status == 'accepted' && !arrived
            ? _distanceText(state.distanceKm)
            : null;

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
              chip: distanceChip,
            ),
          ),
          if (status != 'cancelled' &&
              !(professional && status == 'pending')) ...[
            const SizedBox(height: 16),
            _ProgressSteps(
              status: status,
              arrived: arrived,
              professional: professional,
            ),
          ],
          if (state.contact != null) ...[
            const SizedBox(height: 16),
            _ContactCard(
              person: state.contact!,
              professional: professional,
              compact: status == 'completed' || status == 'cancelled',
            ),
          ],
          if (status != 'cancelled') ...[
            const SizedBox(height: 14),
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
            const SizedBox(height: 8),
            _CompletedActions(order: order),
          ],
          const SizedBox(height: 8),
          _SecondaryActions(
            order: order,
            professional: professional,
            status: status,
          ),
          if (state.events.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Timeline(events: state.events),
          ],
        ];

        final list = ListView(
          padding: EdgeInsets.fromLTRB(16, showMap ? 16 : 12, 16, 28),
          children: content,
        );

        return Screen(
          title,
          // Pendant le trajet et la prestation : la carte en haut, toujours
          // entièrement visible (boutons compris), les informations dessous.
          child: !showMap
              ? list
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final height = constraints.maxHeight;
                    final mapHeight = height < 560
                        ? height * 0.3
                        : (height * 0.4).clamp(220.0, 380.0);
                    return Column(
                      children: [
                        SizedBox(
                          height: mapHeight,
                          child: _LiveMapSlot(
                            controller: controller,
                            order: order,
                            salon: state.salon,
                            professional: professional,
                            status: status,
                          ),
                        ),
                        Expanded(child: list),
                      ],
                    );
                  },
                ),
          bottom: _bottomAction(
            order: order,
            professional: professional,
            status: status,
            searchExpired: searchExpired,
            distanceKm: state.distanceKm,
          ),
        );
      },
    );
  }

  /// Distance à vol d'oiseau entre le pro et le lieu de la prestation,
  /// arrondie à 100 m. Null si l'une des deux positions manque.
  static double? _distanceKm(Json? order, Json? location, Json? salon) {
    if (order == null || location == null) return null;
    final clientMoves = order['travel_option'] == 'client_moves';
    final Object? rawLat = clientMoves
        ? (salon == null ? null : salon['lat'])
        : location['origin_lat'];
    final Object? rawLng = clientMoves
        ? (salon == null ? null : salon['lng'])
        : location['origin_lng'];
    final lat = (rawLat as num?)?.toDouble();
    final lng = (rawLng as num?)?.toDouble();
    final proLat = (location['pro_lat'] as num?)?.toDouble();
    final proLng = (location['pro_lng'] as num?)?.toDouble();
    if (lat == null || lng == null || proLat == null || proLng == null) {
      return null;
    }
    const earthKm = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(proLat - lat);
    final dLng = rad(proLng - lng);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat)) *
            math.cos(rad(proLat)) *
            math.pow(math.sin(dLng / 2), 2);
    final km = earthKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return (km * 10).round() / 10;
  }

  static String? _distanceText(double? km) {
    if (km == null) return null;
    if (km < 0.2) return tr('Vous êtes à proximité du client');
    final value = km < 10
        ? km.toStringAsFixed(1).replaceAll('.', ',')
        : km.round().toString();
    return '${tr('Environ')} $value km ${tr('à vol d’oiseau')}';
  }

  /// « Je suis arrivé » : si la position indique que le pro est encore loin,
  /// on lui demande de confirmer (évite une arrivée déclarée par erreur).
  Future<void> _arrive(double? distanceKm) async {
    if (distanceKm != null && distanceKm >= 0.5) {
      final value = distanceKm.toStringAsFixed(1).replaceAll('.', ',');
      final ok = await confirm(
        context,
        'Confirmer votre arrivée ?',
        '${tr('Votre position indique que vous êtes encore à environ')} '
            '$value km ${tr('du lieu de la prestation.')}\n'
            '${tr('Le client sera prévenu de votre arrivée.')}',
        action: 'Je suis arrivé',
      );
      if (!ok) return;
    }
    HapticFeedback.mediumImpact();
    await progress('arrive');
  }

  Widget? _bottomAction({
    required Json order,
    required bool professional,
    required String status,
    required bool searchExpired,
    required double? distanceKm,
  }) {
    if (professional) {
      if (status == 'accepted') {
        return order['arrived_at'] == null
            ? ActionButton(
                'Je suis arrivé',
                icon: Icons.location_on_outlined,
                onPressed: () => _arrive(distanceKm),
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
      if (status == 'completed' || status == 'cancelled') {
        return ActionButton(
          'Retour à l’accueil',
          icon: Icons.home_outlined,
          secondary: status == 'cancelled',
          onPressed: () => AppShell.goHome(context),
        );
      }
      return null;
    }

    if (status == 'completed') {
      // Deux choix : noter le professionnel, ou revenir à l'accueil.
      // Après l'envoi de la note, ReviewPage ramène elle-même à l'accueil.
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ActionButton(
            'Noter la prestation',
            icon: Icons.star_outline_rounded,
            onPressed: () => open(context, ReviewPage(widget.id)),
          ),
          const SizedBox(height: 8),
          ActionButton(
            'Retour à l’accueil',
            icon: Icons.home_outlined,
            secondary: true,
            onPressed: () => AppShell.goHome(context),
          ),
        ],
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
        darkColor: const Color(0xFFFBBF24),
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
        darkColor: ReaColors.yellow,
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
            ? 'Le client a été prévenu. Démarrez la prestation dès que vous commencez.'
            : 'Il vous attend sur place. Vous pouvez le contacter.',
        icon: Icons.location_on_rounded,
        color: const Color(0xFF047857),
        darkColor: const Color(0xFF34D399),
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
            ? 'Rejoignez le client. Touchez « Itinéraire » pour vous guider.'
            : 'Il a accepté votre demande et se prépare à venir.',
        icon: Icons.directions_car_filled_rounded,
        color: const Color(0xFF1D4ED8),
        darkColor: const Color(0xFF60A5FA),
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
            ? 'Quand tout est fait, touchez « Terminer et encaisser ».'
            : 'Profitez de votre moment. Le paiement se fait en espèces à la fin.',
        icon: Icons.auto_awesome_rounded,
        color: _accentInk,
        darkColor: ReaColors.yellow,
        surface: _warmSurface,
      );
    }
    if (status == 'completed') {
      final amount = money(order['estimated_price'], '${order['currency']}');
      return _Stage(
        eyebrow: 'TERMINÉ',
        title: 'Prestation terminée',
        subtitle: professional
            ? 'Vous avez encaissé $amount en espèces. Merci pour votre travail !'
            : 'Réglez $amount en espèces, puis laissez votre avis.',
        icon: Icons.check_rounded,
        color: const Color(0xFF15803D),
        darkColor: ReaColors.success,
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
        darkColor: const Color(0xFFF87171),
        surface: ReaColors.errorLight,
      );
    }
    return _Stage(
      eyebrow: 'SUIVI',
      title: statusName(status),
      subtitle: 'La situation de votre commande est à jour.',
      icon: Icons.info_outline_rounded,
      color: ReaColors.textMuted,
      darkColor: ReaColors.darkTextMuted,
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
