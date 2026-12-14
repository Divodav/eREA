part of 'order_page_view.dart';

class _LiveMap extends StatefulWidget {
  final Json order;
  final Json? location;
  final Json? salon;
  final bool professional;
  final String status;
  final bool fullBleed;

  const _LiveMap({
    required this.order,
    required this.location,
    required this.salon,
    required this.professional,
    required this.status,
    this.fullBleed = false,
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
  final bool fullBleed;

  const _LiveMapSlot({
    required this.controller,
    required this.order,
    required this.salon,
    required this.professional,
    required this.status,
    this.fullBleed = false,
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
          fullBleed: fullBleed,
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
    final label = completed
        ? tr('Lieu de la prestation')
        : clientMoves
        ? tr('Salon - destination')
        : tr(
            widget.professional
                ? 'Position du client'
                : 'Lieu de la prestation',
          );
    if (widget.fullBleed) {
      return Stack(
        fit: StackFit.expand,
        children: [
          // La carte Google a une hauteur fixe : on lui donne toute la zone.
          LayoutBuilder(
            builder: (context, box) => EreaMap(
              lat: lat,
              lng: lng,
              otherLat: proLat,
              otherLng: proLng,
              height: box.maxHeight,
              showOpenMaps: false,
              label: label,
            ),
          ),
          if (lat != null && lng != null)
            Positioned(
              top: 12,
              right: 12,
              child: Material(
                color: ReaColors.black,
                shape: const StadiumBorder(),
                elevation: 3,
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => _openItinerary(lat, lng),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 9, 14, 9),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.navigation_rounded,
                          size: 16,
                          color: ReaColors.yellow,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tr('Itinéraire'),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ReaColors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    }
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
