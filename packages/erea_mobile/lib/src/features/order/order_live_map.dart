part of 'order_page_view.dart';

typedef _LiveMapData = ({Json? location, Json? contact});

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
      BlocSelector<OrderController, OrderState, _LiveMapData>(
        bloc: controller,
        selector: (state) => (location: state.location, contact: state.contact),
        builder: (context, data) => _LiveMap(
          order: order,
          location: data.location,
          contact: data.contact,
          salon: salon,
          professional: professional,
          status: status,
        ),
      );
}

/// Carte de suivi en direct : « moi » (bleu) et l'autre partie (ambre)
/// glissent d'un relevé à l'autre, avec cap, trace, ligne jusqu'au
/// rendez-vous et pastille de fraîcheur.
class _LiveMap extends StatefulWidget {
  final Json order;
  final Json? location;
  final Json? contact;
  final Json? salon;
  final bool professional;
  final String status;

  const _LiveMap({
    required this.order,
    required this.location,
    required this.contact,
    required this.salon,
    required this.professional,
    required this.status,
  });

  @override
  State<_LiveMap> createState() => _LiveMapState();
}

class _LiveMapState extends State<_LiveMap>
    with SingleTickerProviderStateMixin {
  static const _mapsEnabled = bool.fromEnvironment('GOOGLE_MAPS_ENABLED');

  /// Après un geste sur la carte, la caméra ne suit plus pendant ce délai.
  static const _userHold = Duration(seconds: 12);

  late final LiveTrackingScene _scene;
  AppController? _app;
  GoogleMapController? _map;
  Timer? _follow;
  bool _framed = false;
  bool _programmatic = false;
  DateTime? _userMovedAt;
  LiveOrderPositions? _positions;

  @override
  void initState() {
    super.initState();
    _scene = LiveTrackingScene(vsync: this);
    _app = app(context);
    _app!.ownPosition.addListener(_sync);
    _sync();
    _follow = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(_keepInView()),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyStyles();
  }

  @override
  void didUpdateWidget(covariant _LiveMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
    if (oldWidget.contact != widget.contact ||
        oldWidget.salon != widget.salon ||
        oldWidget.order['travel_option'] != widget.order['travel_option']) {
      _applyStyles();
    }
  }

  @override
  void dispose() {
    _follow?.cancel();
    _app?.ownPosition.removeListener(_sync);
    _scene.dispose();
    _map?.dispose();
    super.dispose();
  }

  bool get _active => ['accepted', 'in_progress'].contains(widget.status);

  /// Positions → scène. « Moi » vient du GPS de l'appareil s'il est frais
  /// (affichage immédiat), sinon de la dernière position publiée.
  void _sync() {
    if (!mounted) return;
    final positions = LiveOrderPositions.of(
      order: widget.order,
      location: widget.location,
      salon: widget.salon,
    );
    _positions = positions;
    final pro = widget.professional;
    var me = pro ? positions.pro : positions.client;
    var meAt = pro ? positions.proAt : positions.clientAt;
    final other = pro ? positions.client : positions.pro;
    final otherAt = pro ? positions.clientAt : positions.proAt;

    final mayShareMe = pro
        ? _active
        : LiveOrderPositions.clientTravels(widget.order);
    final own = _app?.ownPosition.value;
    if (mayShareMe &&
        own != null &&
        DateTime.now().difference(own.timestamp).abs() <
            const Duration(seconds: 30)) {
      me = LatLng(own.latitude, own.longitude);
      meAt = own.timestamp.toUtc();
    }
    _scene.update(
      destination: positions.destination,
      me: mayShareMe ? me : null,
      meAt: meAt,
      other: other,
      otherAt: otherAt,
    );
    if (!_framed) unawaited(_frame(animate: false));
  }

  void _applyStyles() {
    if (!_mapsEnabled) return;
    final controller = _app;
    if (controller == null) return;
    String? avatarOf(Json? profile) {
      final path = '${profile?['avatar_path'] ?? ''}'.trim();
      return path.isEmpty ? null : controller.repository.avatar(path);
    }

    String firstName(Json? profile) =>
        '${profile?['full_name'] ?? ''}'.trim().split(RegExp(r'\s+')).first;

    final profile = controller.state.profile;
    final contact = widget.contact;
    final pro = widget.professional;
    final meStyle = LivePeerStyle(
      label: tr('Vous'),
      color: liveMeColor,
      avatarUrl: avatarOf(profile),
      initial: firstName(profile),
    );
    final otherName = firstName(contact);
    final otherStyle = LivePeerStyle(
      label: otherName.isNotEmpty
          ? otherName
          : tr(pro ? 'Client' : 'Professionnel'),
      color: liveOtherColor,
      avatarUrl: avatarOf(contact),
      initial: otherName,
    );
    final clientMoves = widget.order['travel_option'] == 'client_moves';
    final salonName = '${widget.salon?['name'] ?? ''}'.trim();
    _scene.setStyles(
      me: meStyle,
      other: otherStyle,
      // Au salon : épingle du salon. À domicile : le client y attend, son
      // avatar marque le rendez-vous.
      destination: clientMoves
          ? LivePeerStyle(
              label: salonName.isEmpty ? tr('Salon') : salonName,
              color: ReaColors.black,
              icon: Icons.storefront_rounded,
            )
          : pro
          ? otherStyle
          : meStyle,
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
  }

  Future<void> _moveCamera(CameraUpdate update, {bool animate = true}) async {
    final map = _map;
    if (map == null) return;
    _programmatic = true;
    try {
      if (animate) {
        await map.animateCamera(update);
      } else {
        await map.moveCamera(update);
      }
    } catch (_) {
      // Carte pas encore dimensionnée : le prochain passage recadre.
    } finally {
      Timer(const Duration(milliseconds: 300), () => _programmatic = false);
    }
  }

  Future<void> _frame({bool animate = true}) async {
    final update = liveFrameUpdate(_scene.framePoints(), padding: 72);
    if (update == null || _map == null) return;
    _framed = true;
    await _moveCamera(update, animate: animate);
  }

  /// La caméra suit tant que le client/pro ne manipule pas la carte : si un
  /// repère approche du bord, on recadre en douceur.
  Future<void> _keepInView() async {
    final map = _map;
    if (map == null || !mounted) return;
    final moved = _userMovedAt;
    if (moved != null && DateTime.now().difference(moved) < _userHold) return;
    final points = _scene.framePoints();
    if (points.isEmpty) return;
    try {
      final region = await map.getVisibleRegion();
      if (!mounted || liveAllVisible(region, points)) return;
      await _frame();
    } catch (_) {}
  }

  void _recenter() {
    HapticFeedback.selectionClick();
    _userMovedAt = null;
    unawaited(_frame());
  }

  @override
  Widget build(BuildContext context) {
    final clientMoves = widget.order['travel_option'] == 'client_moves';
    final positions = _positions;
    final destination = positions?.destination;
    final pro = widget.professional;
    // Pastille : la partie distante si elle bouge, sinon ma propre position.
    final remoteMoving = _scene.other.hasPoint;
    final who = remoteMoving
        ? tr(pro ? 'du client' : 'du professionnel')
        : tr('de votre téléphone');
    final destinationLabel = clientMoves
        ? (('${widget.salon?['name'] ?? ''}').trim().isNotEmpty
              ? '${widget.salon!['name']}'
              : tr('Salon'))
        : tr(pro ? 'Client' : 'Vous');

    return LayoutBuilder(
      builder: (context, box) => Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _scene,
            builder: (context, _) => _mapsEnabled
                ? _googleMap(context)
                : EreaMap(
                    lat: destination?.latitude,
                    lng: destination?.longitude,
                    otherLat: (_scene.other.position ?? _scene.me.position)
                        ?.latitude,
                    otherLng: (_scene.other.position ?? _scene.me.position)
                        ?.longitude,
                    height: box.maxHeight,
                    borderRadius: 0,
                    showOpenMaps: false,
                    label: destinationLabel,
                    otherLabel: remoteMoving
                        ? tr(pro ? 'Client' : 'Professionnel')
                        : tr('Vous'),
                  ),
          ),
          if (_active && (_scene.other.hasPoint || _scene.me.hasPoint))
            Positioned(
              top: 12,
              left: 12,
              right: destination == null ? 12 : 140,
              child: Align(
                alignment: Alignment.topLeft,
                child: AnimatedBuilder(
                  animation: _scene,
                  builder: (context, _) {
                    final mover = remoteMoving ? _scene.other : _scene.me;
                    final at = remoteMoving
                        ? _scene.otherUpdatedAt
                        : _scene.meUpdatedAt;
                    final target = mover.target;
                    return LiveStatusChip(
                      who: who,
                      updatedAt: at,
                      distanceMeters: target == null || destination == null
                          ? null
                          : liveMetersBetween(target, destination),
                    );
                  },
                ),
              ),
            ),
          if (destination != null)
            Positioned(
              top: 12,
              right: 12,
              child: Material(
                color: ReaColors.yellow,
                shape: const StadiumBorder(),
                elevation: 3,
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => _openItinerary(
                    destination.latitude,
                    destination.longitude,
                  ),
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
          if (_mapsEnabled)
            Positioned(
              right: 12,
              bottom: 12,
              child: Material(
                color: Theme.of(context).brightness == Brightness.dark
                    ? ReaColors.darkCard
                    : ReaColors.white,
                shape: const CircleBorder(),
                elevation: 3,
                child: IconButton(
                  tooltip: tr('Recentrer la carte'),
                  icon: const Icon(Icons.center_focus_strong_rounded),
                  onPressed: _recenter,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _googleMap(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final start =
        _scene.destination ??
        _scene.other.position ??
        _scene.me.position ??
        const LatLng(-4.325, 15.322);
    return GoogleMap(
      initialCameraPosition: CameraPosition(target: start, zoom: 15),
      onMapCreated: (controller) {
        _map = controller;
        unawaited(_frame(animate: false));
      },
      onCameraMoveStarted: () {
        if (!_programmatic) _userMovedAt = DateTime.now();
      },
      style: dark ? ereaDarkMapStyle : null,
      zoomControlsEnabled: false,
      myLocationEnabled: false,
      myLocationButtonEnabled: false,
      mapToolbarEnabled: false,
      compassEnabled: false,
      rotateGesturesEnabled: false,
      tiltGesturesEnabled: false,
      markers: _scene.markers(),
      polylines: _scene.polylines(),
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
