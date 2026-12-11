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
  static const _warmSurface = Color(0xFFF7F4EC);
  static const _hairline = Color(0xFFE8E4DA);
  static const _accentInk = Color(0xFF7A5200);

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

        return Screen(
          title,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              if (state.error != null) ...[
                _InlineError(message: state.error!, onRetry: controller.load),
                const SizedBox(height: 12),
              ],
              _StatusHero(
                stage: stage,
                remaining: status == 'pending' && !searchExpired
                    ? _remainingText(expiresAt)
                    : null,
                radar: status == 'pending' && !searchExpired,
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
                _ContactCard(
                  person: state.contact!,
                  professional: professional,
                ),
              ],
              if (showMap) ...[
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
            ],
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

class _Stage {
  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color surface;

  const _Stage({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.surface,
  });
}

class _StatusHero extends StatelessWidget {
  final _Stage stage;
  final String? remaining;
  final bool radar;

  const _StatusHero({
    required this.stage,
    required this.remaining,
    required this.radar,
  });

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: stage.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: stage.color.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: stage.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(stage.icon, color: stage.color, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(stage.eyebrow),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: stage.color,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tr(stage.title),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: largeText ? 20 : 22,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                        letterSpacing: -0.5,
                        color: ReaColors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            tr(stage.subtitle),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.45,
              color: ReaColors.textMuted,
            ),
          ),
          if (radar) ...[
            const SizedBox(height: 6),
            Center(
              child: ReaRadarWave(
                size: 122,
                waveColor: stage.color,
                centerChild: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: ReaColors.yellow,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: ReaColors.yellow.withValues(alpha: 0.35),
                        blurRadius: 14,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.content_cut,
                    color: ReaColors.black,
                    size: 22,
                  ),
                ),
              ),
            ),
          ],
          if (remaining != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: stage.color.withValues(alpha: 0.12)),
              ),
              child: Row(
                children: [
                  Icon(Icons.timer_outlined, size: 17, color: stage.color),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      tr('Temps restant'),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: ReaColors.textMuted,
                      ),
                    ),
                  ),
                  Text(
                    remaining!,
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: ReaColors.black,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProgressSteps extends StatelessWidget {
  final String status;
  final bool arrived;

  const _ProgressSteps({required this.status, required this.arrived});

  @override
  Widget build(BuildContext context) {
    const steps = ['pending', 'accepted', 'in_progress', 'completed'];
    const labels = ['Recherche', 'Accepté', 'En cours', 'Terminé'];
    final current = steps.indexOf(status);

    return Padding(
      padding: const EdgeInsets.only(top: 12, left: 4, right: 4),
      child: Row(
        children: List.generate(steps.length * 2 - 1, (i) {
          if (i.isOdd) {
            final previous = i ~/ 2;
            final done = current > previous;
            return Expanded(
              child: Container(
                height: 1.5,
                margin: const EdgeInsets.only(bottom: 22),
                color: done ? ReaColors.yellow : _OrderPageState._hairline,
              ),
            );
          }
          final index = i ~/ 2;
          final isPast = current > index;
          final isCurrent = current == index;
          final active = isPast || isCurrent;

          return SizedBox(
            width: 62,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active ? ReaColors.yellow : Colors.white,
                    border: Border.all(
                      color: active
                          ? ReaColors.yellow
                          : _OrderPageState._hairline,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: isPast || (status == 'completed' && isCurrent)
                        ? const Icon(
                            Icons.check,
                            size: 13,
                            color: ReaColors.black,
                          )
                        : Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: active
                                  ? ReaColors.black
                                  : ReaColors.textSubtle,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    tr(index == 1 && arrived ? 'Sur place' : labels[index]),
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                      color: isCurrent ? ReaColors.black : ReaColors.textSubtle,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final Json person;
  final bool professional;

  const _ContactCard({required this.person, required this.professional});

  @override
  Widget build(BuildContext context) {
    final name = '${person['full_name'] ?? ''}'.trim();
    final phone = '${person['phone_number'] ?? ''}'.trim();
    final displayName = name.isEmpty
        ? tr(professional ? 'Client eREA' : 'Professionnel eREA')
        : name;
    final initial = displayName.characters.first.toUpperCase();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _OrderPageState._hairline),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: ReaColors.yellow.withValues(alpha: 0.2),
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: ReaColors.black,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(professional ? 'Votre client' : 'Votre professionnel'),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: ReaColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      displayName,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (phone.isNotEmpty)
                      Text(
                        phone,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: ReaColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 12),
            ReaButton(
              label: tr('Contacter sur WhatsApp'),
              icon: Icons.chat_bubble_outline_rounded,
              height: 46,
              customBackground: const Color(0xFF25D366),
              customForeground: Colors.white,
              onPressed: () => contact(context, phone),
            ),
          ],
        ],
      ),
    );
  }
}

class _LiveMap extends StatefulWidget {
  final Json order;
  final Json? location;
  final Json? salon;
  final bool professional;
  final String status;

  const _LiveMap({
    required this.order,
    required this.location,
    required this.salon,
    required this.professional,
    required this.status,
  });

  @override
  State<_LiveMap> createState() => _LiveMapState();
}

class _LiveMapSlot extends StatelessWidget {
  final OrderController controller;
  final Json order;
  final Json? salon;
  final bool professional;
  final String status;

  const _LiveMapSlot({
    required this.controller,
    required this.order,
    required this.salon,
    required this.professional,
    required this.status,
  });

  @override
  Widget build(BuildContext context) =>
      BlocSelector<OrderController, OrderState, Json?>(
        bloc: controller,
        selector: (state) => state.location,
        builder: (context, location) => _LiveMap(
          order: order,
          location: location,
          salon: salon,
          professional: professional,
          status: status,
        ),
      );
}

class _LiveMapState extends State<_LiveMap>
    with SingleTickerProviderStateMixin {
  static const _moveDuration = Duration(milliseconds: 900);

  late final AnimationController _moveController;

  double? _fromLat;
  double? _fromLng;
  double? _toLat;
  double? _toLng;
  double? _renderedLat;
  double? _renderedLng;

  @override
  void initState() {
    super.initState();
    _moveController = AnimationController(vsync: this, duration: _moveDuration)
      ..addListener(_trackRenderedPosition);
  }

  @override
  void didUpdateWidget(covariant _LiveMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldLat = (oldWidget.location?['pro_lat'] as num?)?.toDouble();
    final oldLng = (oldWidget.location?['pro_lng'] as num?)?.toDouble();
    final newLat = (widget.location?['pro_lat'] as num?)?.toDouble();
    final newLng = (widget.location?['pro_lng'] as num?)?.toDouble();

    if (newLat == null || newLng == null) {
      // Position indisponible (fin de course, données purgées) : arrêt net.
      _moveController.stop();
      _fromLat = null;
      _fromLng = null;
      _toLat = null;
      _toLng = null;
      _renderedLat = null;
      _renderedLng = null;
      return;
    }

    // Ne relancer l'animation que si la cible a réellement changé.
    if (newLat == _toLat && newLng == _toLng) return;

    // Point de départ = position actuellement affichée (si une animation est
    // en cours, on repart de l'image intermédiaire pour éviter un saut).
    _fromLat = _renderedLat ?? oldLat ?? newLat;
    _fromLng = _renderedLng ?? oldLng ?? newLng;
    _toLat = newLat;
    _toLng = newLng;
    // `forward(from: 0)` relance l'animation à CHAQUE déplacement, contrairement
    // à un TweenAnimationBuilder qui ne réagit qu'au premier changement.
    _moveController.forward(from: 0);
  }

  void _trackRenderedPosition() {
    final fromLat = _fromLat;
    final fromLng = _fromLng;
    final toLat = _toLat;
    final toLng = _toLng;
    if (fromLat == null || fromLng == null || toLat == null || toLng == null) {
      return;
    }
    final t = Curves.easeInOut.transform(_moveController.value);
    _renderedLat = fromLat + (toLat - fromLat) * t;
    _renderedLng = fromLng + (toLng - fromLng) * t;
  }

  @override
  void dispose() {
    _moveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clientMoves = widget.order['travel_option'] == 'client_moves';
    final completed = widget.status == 'completed';
    final lat = clientMoves
        ? (widget.salon?['lat'] as num?)?.toDouble()
        : (widget.location?['origin_lat'] as num?)?.toDouble();
    final lng = clientMoves
        ? (widget.salon?['lng'] as num?)?.toDouble()
        : (widget.location?['origin_lng'] as num?)?.toDouble();
    final proLat = completed
        ? null
        : (widget.location?['pro_lat'] as num?)?.toDouble();
    final proLng = completed
        ? null
        : (widget.location?['pro_lng'] as num?)?.toDouble();
    final destination = widget.salon?['name']?.toString();

    return AnimatedBuilder(
      animation: _moveController,
      builder: (context, _) {
        var animLat = proLat;
        var animLng = proLng;
        final fromLat = _fromLat;
        final fromLng = _fromLng;
        final toLat = _toLat;
        final toLng = _toLng;
        if (_moveController.isAnimating &&
            fromLat != null &&
            fromLng != null &&
            toLat != null &&
            toLng != null &&
            proLat != null &&
            proLng != null) {
          final t = Curves.easeInOut.transform(_moveController.value);
          animLat = fromLat + (toLat - fromLat) * t;
          animLng = fromLng + (toLng - fromLng) * t;
        }
        return _buildMap(
          lat: lat,
          lng: lng,
          proLat: animLat,
          proLng: animLng,
          destination: destination,
          completed: completed,
          clientMoves: clientMoves,
        );
      },
    );
  }

  Widget _buildMap({
    required double? lat,
    required double? lng,
    required double? proLat,
    required double? proLng,
    required String? destination,
    required bool completed,
    required bool clientMoves,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                tr(
                  completed
                      ? 'Lieu de la prestation'
                      : widget.professional
                      ? 'Lieu de la prestation'
                      : 'Suivi en direct',
                ),
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                  color: ReaColors.textMuted,
                ),
              ),
            ),
            if (destination != null && destination.isNotEmpty)
              Flexible(
                child: Text(
                  destination,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: ReaColors.textSubtle,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        EreaMap(
          lat: lat,
          lng: lng,
          otherLat: proLat,
          otherLng: proLng,
          height: 210,
          showOpenMaps: false,
          label: completed
              ? tr('Lieu de la prestation')
              : clientMoves
              ? tr('Salon - destination')
              : tr(
                  widget.professional
                      ? 'Position du client'
                      : 'Lieu de la prestation',
                ),
        ),
        if (lat != null && lng != null) ...[
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _openItinerary(lat, lng),
              icon: const Icon(Icons.navigation_outlined, size: 16),
              label: const Text('Ouvrir l\u2019itin\u00e9raire'),
            ),
          ),
        ],
      ],
    );
  }

  void _openItinerary(double lat, double lng) {
    launchUrl(
      Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'),
      mode: LaunchMode.externalApplication,
    );
  }
}

class _OrderSummary extends StatelessWidget {
  final Json order;
  final Json? location;
  final Json? salon;
  final bool professional;

  const _OrderSummary({
    required this.order,
    required this.location,
    required this.salon,
    required this.professional,
  });

  @override
  Widget build(BuildContext context) {
    final currency = '${order['currency']}';
    final night = num.tryParse('${order['night_surcharge']}') ?? 0;
    final total = num.tryParse('${order['estimated_price']}') ?? 0;
    final commission = num.tryParse('${order['commission_amount']}') ?? 0;
    final address = salon?['address']?.toString().trim().isNotEmpty == true
        ? '${salon!['address']}'
        : '${location?['address'] ?? ''}'.trim();
    final hours = _salonHours(salon);
    final clientMoves = order['travel_option'] == 'client_moves';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _OrderPageState._hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DÉTAILS',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: ReaColors.textMuted,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  tr(serviceName(order['service_type'])),
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                tr(clientMoves ? 'Au salon' : 'À domicile'),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _OrderPageState._accentInk,
                ),
              ),
            ],
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: ReaColors.textMuted,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    address,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      height: 1.35,
                      color: ReaColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (hours != null) ...[
            const SizedBox(height: 4),
            Text(
              hours,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: ReaColors.textMuted,
              ),
            ),
          ],
          const Divider(height: 24, color: _OrderPageState._hairline),
          _Line('Prestation', money(order['base_price'], currency)),
          _Line('Déplacement', money(order['travel_price'], currency)),
          if (night > 0) _Line('Majoration de nuit', money(night, currency)),
          if (professional) ...[
            _Line('Commission eREA', money(commission, currency)),
            _Line(
              'Gain net',
              money(total - commission, currency),
              strong: true,
            ),
          ],
          const Divider(height: 22, color: _OrderPageState._hairline),
          if (MediaQuery.textScalerOf(context).scale(1) > 1.3)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(professional ? 'Montant client' : 'Total en espèces'),
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: ReaColors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  money(total, currency),
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: ReaColors.black,
                  ),
                ),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    tr(professional ? 'Montant client' : 'Total en espèces'),
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: ReaColors.textMuted,
                    ),
                  ),
                ),
                Text(
                  money(total, currency),
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: ReaColors.black,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String? _salonHours(Json? salon) {
    if (salon == null || salon['share_opening'] != true) return null;
    final hours = salon['hours'];
    if (hours is! Map || hours.isEmpty) return null;
    final now = DateTime.now().toUtc().add(const Duration(hours: 1));
    const days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    final day = hours[days[now.weekday - 1]];
    if (day is! Map) return null;
    if (day['open'] != true) return tr('Fermé aujourd’hui');
    final start = day['start'];
    final end = day['end'];
    if (start == null || end == null) return null;
    return '${tr('Ouvert')} · $start–$end';
  }
}

class _Line extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;

  const _Line(this.label, this.value, {this.strong = false});

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    if (largeText) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(label),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: ReaColors.textMuted,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
                color: ReaColors.black,
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              tr(label),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: ReaColors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
              color: ReaColors.black,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletedActions extends StatelessWidget {
  final Json order;

  const _CompletedActions({required this.order});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: () =>
            open(context, RequestPage(service: '${order['service_type']}')),
        child: Text(tr('Commander à nouveau')),
      ),
    );
  }
}

class _CancelledCard extends StatelessWidget {
  final Json order;

  const _CancelledCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final reason = '${order['cancel_reason'] ?? ''}'.trim();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ReaColors.errorLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ReaColors.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: ReaColors.error),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              reason.isEmpty
                  ? tr('Aucun montant ne vous a été débité.')
                  : '$reason\n${tr('Aucun montant ne vous a été débité.')}',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.45,
                color: Color(0xFF991B1B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SecondaryActions extends StatelessWidget {
  final Json order;
  final bool professional;
  final String status;

  const _SecondaryActions({
    required this.order,
    required this.professional,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final canCancel = ['pending', 'accepted'].contains(status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canCancel)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => open(
                context,
                CancelPage(
                  '${order['id']}',
                  professional: professional,
                  order: order,
                ),
              ),
              child: Text(
                tr(professional ? 'Annuler la course' : 'Annuler la commande'),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: ReaColors.textMuted,
                ),
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () =>
                open(context, DisputePage(orderId: '${order['id']}')),
            icon: const Icon(Icons.flag_outlined, size: 15),
            label: Text(
              tr('Signaler un problème'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: ReaColors.textMuted,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  final List<Json> events;

  const _Timeline({required this.events});

  @override
  Widget build(BuildContext context) {
    final sorted = [...events]
      ..sort((a, b) {
        final da = DateTime.tryParse('${a['created_at']}');
        final db = DateTime.tryParse('${b['created_at']}');
        if (da == null || db == null) return 0;
        return da.compareTo(db);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'CHRONOLOGIE',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
            color: ReaColors.textMuted,
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < sorted.length; i++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: const BoxDecoration(
                      color: ReaColors.yellow,
                      shape: BoxShape.circle,
                    ),
                  ),
                  if (i < sorted.length - 1)
                    Container(
                      width: 1,
                      height: 30,
                      color: _OrderPageState._hairline,
                    ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(statusName(sorted[i]['status'])),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        displayDate(sorted[i]['created_at']),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: ReaColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _InlineError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: ReaColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ReaColors.warning.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 16,
            color: ReaColors.warning,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              tr('Mise à jour impossible pour le moment.'),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: Color(0xFF92400E),
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF92400E),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 48),
            ),
            child: Text(tr('Réessayer')),
          ),
        ],
      ),
    );
  }
}

class _OrderLoading extends StatelessWidget {
  const _OrderLoading();

  @override
  Widget build(BuildContext context) => const ReaSkeletonForm(
    fieldCount: 4,
    padding: EdgeInsets.fromLTRB(16, 14, 16, 28),
  );
}
