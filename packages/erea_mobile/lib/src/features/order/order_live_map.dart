part of 'order_page_view.dart';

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
    final tone = _Tone.of(context);
    final pro = widget.professional;
    // Libellés des deux repères, du point de vue de la personne qui regarde.
    final destinationLabel = clientMoves
        ? (destination?.isNotEmpty == true ? destination! : tr('Salon'))
        : tr(pro ? 'Client' : 'Vous');
    final trackerLabel = tr(pro ? 'Vous' : 'Professionnel');
    const legendSpace = 56.0;

    return LayoutBuilder(
      builder: (context, box) => Stack(
        fit: StackFit.expand,
        children: [
          EreaMap(
            lat: lat,
            lng: lng,
            otherLat: proLat,
            otherLng: proLng,
            height: box.maxHeight,
            borderRadius: 0,
            showOpenMaps: false,
            showRecenter: true,
            fitBottomPadding: legendSpace,
            label: destinationLabel,
            otherLabel: trackerLabel,
          ),
          if (lat != null && lng != null)
            Positioned(
              top: 12,
              right: 12,
              child: Material(
                color: ReaColors.yellow,
                shape: const StadiumBorder(),
                elevation: 3,
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => _openItinerary(lat, lng),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.navigation_rounded,
                          size: 16,
                          color: ReaColors.black,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          tr('Itinéraire'),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: ReaColors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          // Légende : on sait tout de suite quel repère est qui.
          Positioned(
            left: 12,
            bottom: 12,
            right: 72,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: tone.surface.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (proLat != null && proLng != null)
                      _LegendDot(
                        color: const Color(0xFF3B9BFF),
                        label: trackerLabel,
                        tone: tone,
                      ),
                    if (lat != null && lng != null)
                      _LegendDot(
                        color: const Color(0xFFEA4335),
                        label: destinationLabel,
                        tone: tone,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openItinerary(double lat, double lng) {
    HapticFeedback.selectionClick();
    launchUrl(
      Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'
        '&travelmode=driving',
      ),
      mode: LaunchMode.externalApplication,
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final _Tone tone;

  const _LegendDot({
    required this.color,
    required this.label,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: tone.text,
            ),
          ),
        ),
      ],
    );
  }
}
