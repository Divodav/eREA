import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show PostgresChangeEvent, PostgresChangeFilter, PostgresChangeFilterType, RealtimeChannel;
import 'package:url_launcher/url_launcher.dart';

import '../../../app.dart';
import '../../../controller.dart';
import '../../../core/audio_service.dart';
import '../../../domain.dart';
import '../../../ui.dart';
import '../../order/review_page.dart';
import 'request_page.dart';

part 'estimate_map_search.dart';
part 'estimate_map_tracking.dart';
part 'estimate_map_widgets.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Phase de l'écran carte (machine d'états simplifiée)
// ─────────────────────────────────────────────────────────────────────────────
enum _Phase {
  /// Localisation GPS en cours ou recherche de prestataires.
  searching,

  /// Résultats disponibles — pro cards + fourchette de prix + bouton Confirmer.
  results,

  /// confirm_order en cours d'appel réseau.
  confirming,

  /// Commande en attente de dispatch (compte à rebours actif).
  dispatch,

  /// Pro accepté — suivi en temps réel sur la carte.
  tracking,
}

/// Recherche carte-first : position GPS, découverte anonymisée des
/// professionnels ou des salons, devis + confirmation, suivi en temps réel.
/// Tout se passe sur UN SEUL écran — pas de navigation intermédiaire.
class EstimateMapPage extends StatefulWidget {
  final String service;
  final String travel;
  final String currency;

  /// Reprise d'un suivi existant (bannière « commande en cours », notification).
  /// Le parcours reste sur la carte : aucune navigation vers un autre écran.
  final String? orderId;

  /// Utilisé par les tests de rendu pour éviter le plugin natif.
  final bool autoLocate;
  final LatLng? initialCenter;

  const EstimateMapPage({
    super.key,
    required this.service,
    required this.travel,
    required this.currency,
    this.orderId,
    this.autoLocate = true,
    this.initialCenter,
  });

  @override
  State<EstimateMapPage> createState() => _EstimateMapPageState();
}

class _EstimateMapPageState extends State<EstimateMapPage>
    with TickerProviderStateMixin {
  // ── Constantes visuelles ──────────────────────────────────────────────────
  static const _defaultCenter = LatLng(-4.325, 15.3222);
  // ── Google Maps ───────────────────────────────────────────────────────────
  final bool _mapsEnabled =
      const bool.fromEnvironment('GOOGLE_MAPS_ENABLED') &&
      (!Platform.isIOS ||
          const bool.fromEnvironment('GOOGLE_MAPS_IOS_ENABLED'));

  GoogleMapController? _mapController;

  /// La carte reste masquée (fondu) tant qu'elle n'est pas cadrée : aucun
  /// saut visible depuis le centre de Kinshasa vers la position du client.
  bool _mapReady = false;
  Timer? _revealTimer;

  /// Mouvement de caméra lancé par l'app (et non par le doigt du client).
  bool _programmaticMove = false;

  /// Le client fait glisser la carte pour ajuster le lieu (épingle levée).
  bool _userMoving = false;
  Timer? _adjustDebounce;

  /// Position GPS réelle (le lieu choisi, [_center], peut en différer).
  LatLng? _gpsPoint;

  /// Géocodage inverse en cours (adresse du lieu choisi).
  bool _addressResolving = false;

  // ── GPS & carte ───────────────────────────────────────────────────────────
  LatLng? _center;
  LatLng? _visibleMapCenter;
  int _searchSerial = 0;
  bool _locating = true;
  double? _lastGpsAccuracyMeters;
  String? _locationError;
  String? _address;

  // ── Résultats de recherche (mode pro_moves) ───────────────────────────────
  bool _searching = false;
  bool _refreshing = false;
  bool _cancellingDispatch = false;
  String? _searchError;
  int _providerCount = 0;
  List<Json> _providerMarkers = const [];
  double _minPrice = 0;
  double _maxPrice = 0;

  // ── Résultats de recherche (mode salon) ───────────────────────────────────
  List<Json> _salons = const [];
  Json? _selectedSalon;

  // ── Devis ─────────────────────────────────────────────────────────────────
  bool _quoteLoading = false;
  String? _quoteError;
  Json? _quote;

  // ── Dispatch (après confirmation) ─────────────────────────────────────────
  _Phase _phase = _Phase.searching;
  String? _confirmError;
  String? _orderId;
  Json? _dispatchOrder;
  Json? _proLocation;
  DateTime? _dispatchConfirmedAt;
  Timer? _dispatchPollTimer;
  Timer? _countdownTicker;

  // ── Marqueurs custom ──────────────────────────────────────────────────────
  final Map<String, BitmapDescriptor> _customMarkers = {};

  /// Pendant la recherche du pro, les avatars des pros proches clignotent
  /// doucement : ils reçoivent la demande.
  Timer? _pulseTimer;
  bool _pulseDim = false;

  /// Suivi en direct : le pro (et le client s'il se rend au salon)
  /// glissent d'un relevé à l'autre, avec cap, trace et ligne d'approche.
  late final LiveTrackingScene _live;
  bool _trackingFramed = false;
  RealtimeChannel? _locationChannel;
  AppController? _appController;

  /// Dernier geste du client sur la carte pendant le suivi : la caméra
  /// cesse de suivre un moment pour le laisser explorer.
  DateTime? _userMovedAt;

  // ── Animation d'entrée des cartes pro ─────────────────────────────────────
  late final AnimationController _proCardsAnim;

  // ── Pro entrant : contact, avatar et marqueur live ───────────────────────
  Json? _proContact;
  Json? _salon;
  String? _proAvatarUrl;
  String _proInitial = '';
  bool _proIdentityLoading = false;
  bool _proIdentityLoaded = false;

  bool get _home => widget.travel == 'pro_moves';
  bool get _locationBusy =>
      _locating ||
      _searching ||
      _refreshing ||
      _quoteLoading ||
      _phase == _Phase.confirming;

  // ─────────────────────────────────────────────────────────────────────────
  // Cycle de vie
  // ─────────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _proCardsAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _live = LiveTrackingScene(vsync: this);
    _appController = app(context);
    _appController!.ownPosition.addListener(_syncLive);

    // Reprise d'un suivi existant : on reste sur la carte.
    final resumeId = widget.orderId;
    if (resumeId != null && resumeId.isNotEmpty) {
      _orderId = resumeId;
      _phase = _Phase.dispatch;
      _locating = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _startPulse();
        _startDispatchPolling(resumeId);
      });
      return;
    }

    if (widget.initialCenter != null) {
      _center = widget.initialCenter;
      _gpsPoint = widget.initialCenter;
      _visibleMapCenter = widget.initialCenter;
      _locating = false;
    }
    if (widget.autoLocate) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
    } else if (widget.initialCenter != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_search()));
    }
  }

  @override
  void dispose() {
    _mapController?.dispose();
    _dispatchPollTimer?.cancel();
    _countdownTicker?.cancel();
    _revealTimer?.cancel();
    _adjustDebounce?.cancel();
    _pulseTimer?.cancel();
    _proCardsAnim.dispose();
    _appController?.ownPosition.removeListener(_syncLive);
    final channel = _locationChannel;
    _locationChannel = null;
    if (channel != null) {
      unawaited(_appController!.repository.db.removeChannel(channel));
    }
    _live.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Localisation GPS
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    try {
      final position = await app(context).position();
      if (!mounted) return;
      final point = LatLng(position.latitude, position.longitude);
      final accuracyMeters = position.accuracy.isFinite
          ? position.accuracy
          : 0.0;
      final previousAccuracy = _lastGpsAccuracyMeters ?? accuracyMeters;
      final movementThresholdKm =
          math.max(
            25.0,
            math.min(75.0, math.max(accuracyMeters, previousAccuracy)),
          ) /
          1000.0;
      final locationChanged =
          _center == null ||
          _distanceKm(
                _center!.latitude,
                _center!.longitude,
                point.latitude,
                point.longitude,
              ) >
              movementThresholdKm;
      final needsSearch = locationChanged || _phase != _Phase.results;
      final needsMapRecenter =
          _visibleMapCenter == null ||
          _distanceKm(
                _visibleMapCenter!.latitude,
                _visibleMapCenter!.longitude,
                point.latitude,
                point.longitude,
              ) >
              movementThresholdKm;
      final keepCurrentResults = _phase == _Phase.results;
      _gpsPoint = point;
      setState(() {
        _locating = false;
        _lastGpsAccuracyMeters = accuracyMeters;
        if (needsSearch) {
          _center = point;
          if (!keepCurrentResults) _address = null;
          if (!_home) {
            _selectedSalon = null;
            _quote = null;
            _quoteLoading = false;
          }
        }
      });
      if (needsMapRecenter) {
        if (_mapReady) {
          unawaited(_moveCamera(CameraUpdate.newLatLngZoom(point, 15)));
        } else {
          // Carte encore masquée : on la cadre sans animation, puis fondu.
          unawaited(
            _moveCamera(CameraUpdate.newLatLngZoom(point, 15), animate: false),
          );
          _reveal();
        }
        _visibleMapCenter = point;
      }
      if (needsSearch) {
        unawaited(_search(preserveResults: keepCurrentResults));
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _locationError = friendlyError(error);
      });
      _reveal();
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Mouvements de caméra
  // ─────────────────────────────────────────────────────────────────────────

  void _onCameraMove(CameraPosition position) {
    _visibleMapCenter = position.target;
  }

  /// Le client peut déplacer la carte pour choisir le lieu, avant la commande.
  bool get _canAdjust =>
      (_phase == _Phase.searching || _phase == _Phase.results) &&
      !_locating &&
      _center != null;

  void _onCameraMoveStarted() {
    if (!_programmaticMove && _phase == _Phase.tracking) {
      _userMovedAt = DateTime.now();
    }
    if (_programmaticMove || !_canAdjust) return;
    _adjustDebounce?.cancel();
    if (!_userMoving) {
      HapticFeedback.selectionClick();
      setState(() => _userMoving = true);
    }
  }

  void _onCameraIdle() {
    if (_programmaticMove) {
      _programmaticMove = false;
      return;
    }
    if (!_userMoving) return;
    setState(() => _userMoving = false);
    _adjustDebounce?.cancel();
    _adjustDebounce = Timer(const Duration(milliseconds: 350), _adoptMapCenter);
  }

  /// L'épingle a été posée ailleurs : nouvelle adresse, nouveaux pros, nouveau
  /// prix. Le panneau garde sa place (rafraîchissement, pas de squelette).
  void _adoptMapCenter() {
    final target = _visibleMapCenter;
    final current = _center;
    if (!mounted || target == null || current == null || !_canAdjust) return;
    final moved = _distanceKm(
      current.latitude,
      current.longitude,
      target.latitude,
      target.longitude,
    );
    if (moved < 0.03) return;
    setState(() {
      _center = target;
      _address = null;
      if (!_home) {
        _selectedSalon = null;
        _quote = null;
      }
    });
    unawaited(_search(preserveResults: true));
  }

  /// Déplace la caméra en douceur. Les mouvements lancés par l'app ne sont
  /// jamais pris pour un ajustement du client.
  Future<void> _moveCamera(CameraUpdate update, {bool animate = true}) async {
    final controller = _mapController;
    if (controller == null) return;
    _programmaticMove = true;
    try {
      if (animate) {
        await controller.animateCamera(
          update,
          duration: const Duration(milliseconds: 750),
        );
      } else {
        await controller.moveCamera(update);
      }
    } catch (error) {
      debugPrint('[EstimateMap] Camera update skipped: ${error.runtimeType}');
    } finally {
      // Laisse passer le dernier onCameraIdle de ce mouvement.
      Timer(const Duration(milliseconds: 250), () => _programmaticMove = false);
    }
  }

  /// Affiche la carte en fondu, une seule fois.
  void _reveal() {
    if (_mapReady || !mounted) return;
    _revealTimer?.cancel();
    _revealTimer = Timer(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => _mapReady = true);
    });
  }

  /// Recule la caméra pour montrer les pros proches, sans déplacer le centre
  /// (l'épingle reste exactement sur le lieu choisi).
  void _frameAroundCenter(List<LatLng> points) {
    final center = _center;
    if (center == null || points.isEmpty) return;
    final sorted = [...points]
      ..sort(
        (a, b) =>
            _distanceKm(
              center.latitude,
              center.longitude,
              a.latitude,
              a.longitude,
            ).compareTo(
              _distanceKm(
                center.latitude,
                center.longitude,
                b.latitude,
                b.longitude,
              ),
            ),
      );
    var dLat = 0.004;
    var dLng = 0.004;
    for (final p in sorted.take(6)) {
      dLat = math.max(dLat, (p.latitude - center.latitude).abs());
      dLng = math.max(dLng, (p.longitude - center.longitude).abs());
    }
    dLat = math.min(dLat * 1.15, 0.07);
    dLng = math.min(dLng * 1.15, 0.07);
    unawaited(
      _moveCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(center.latitude - dLat, center.longitude - dLng),
            northeast: LatLng(center.latitude + dLat, center.longitude + dLng),
          ),
          48,
        ),
      ),
    );
  }

  /// Cadre le rendez-vous et les deux parties (pro trouvé, Recentrer).
  void _frameTracking() {
    _userMovedAt = null;
    final update = liveFrameUpdate(_live.framePoints(), padding: 64);
    if (update != null) unawaited(_moveCamera(update));
  }

  /// Lieu de la prestation pendant le suivi (domicile ou salon).
  LatLng? get _clientPoint {
    final order = _dispatchOrder;
    if (order?['travel_option'] == 'client_moves') {
      final lat = (_salon?['lat'] as num?)?.toDouble();
      final lng = (_salon?['lng'] as num?)?.toDouble();
      if (lat != null && lng != null) return LatLng(lat, lng);
    }
    final lat = (_proLocation?['origin_lat'] as num?)?.toDouble();
    final lng = (_proLocation?['origin_lng'] as num?)?.toDouble();
    if (lat != null && lng != null) return LatLng(lat, lng);
    return _center;
  }

  /// Positions connues → scène animée. Le client qui se rend au salon se
  /// voit bouger grâce au GPS du téléphone, sans attendre le serveur.
  void _syncLive() {
    if (!mounted) return;
    final order = _dispatchOrder;
    if (order == null || _phase != _Phase.tracking) return;
    final positions = LiveOrderPositions.of(
      order: order,
      location: _proLocation,
      salon: _salon,
    );
    final travels = LiveOrderPositions.clientTravels(order);
    var me = positions.client;
    var meAt = positions.clientAt;
    final own = _appController?.ownPosition.value;
    if (travels &&
        own != null &&
        DateTime.now().difference(own.timestamp).abs() <
            const Duration(seconds: 30)) {
      me = LatLng(own.latitude, own.longitude);
      meAt = own.timestamp.toUtc();
    }
    _live.update(
      destination: positions.destination ?? _clientPoint,
      me: travels ? me : null,
      meAt: meAt,
      other: positions.pro,
      otherAt: positions.proAt,
    );
    if (!_trackingFramed && _live.framePoints().length > 1) {
      // Pro trouvé : rendez-vous et parties cadrés ensemble, une fois.
      _trackingFramed = true;
      _frameTracking();
    } else {
      unawaited(_keepLiveInView());
    }
  }

  /// La caméra suit les repères qui approchent du bord, sauf si le client
  /// vient de manipuler la carte.
  Future<void> _keepLiveInView() async {
    final moved = _userMovedAt;
    if (moved != null &&
        DateTime.now().difference(moved) < const Duration(seconds: 12)) {
      return;
    }
    final points = _live.framePoints();
    if (points.isEmpty) return;
    try {
      final region = await _mapController?.getVisibleRegion();
      if (!mounted || region == null || liveAllVisible(region, points)) return;
      _frameTracking();
    } catch (_) {}
  }

  void _applyLiveStyles() {
    if (!_mapsEnabled) return;
    final controller = _appController;
    if (controller == null) return;
    String firstName(Object? name) =>
        '${name ?? ''}'.trim().split(RegExp(r'\s+')).first;
    final profile = controller.state.profile;
    final ownPath = '${profile?['avatar_path'] ?? ''}'.trim();
    final me = LivePeerStyle(
      label: tr('Vous'),
      color: liveMeColor,
      avatarUrl: ownPath.isEmpty ? null : controller.repository.avatar(ownPath),
      initial: firstName(profile?['full_name']),
    );
    final proName = firstName(_proContact?['full_name']);
    final pro = LivePeerStyle(
      label: proName.isEmpty ? tr('Professionnel') : proName,
      color: liveOtherColor,
      avatarUrl: _proAvatarUrl,
      initial: proName.isEmpty ? _proInitial : proName,
    );
    final salonName = '${_salon?['name'] ?? ''}'.trim();
    _live.setStyles(
      me: me,
      other: pro,
      destination: _dispatchOrder?['travel_option'] == 'client_moves'
          ? LivePeerStyle(
              label: salonName.isEmpty ? tr('Salon') : salonName,
              color: ReaColors.black,
              icon: Icons.storefront_rounded,
            )
          : me,
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
  }

  void _startPulse() {
    _pulseTimer?.cancel();
    _pulseTimer = Timer.periodic(const Duration(milliseconds: 750), (_) {
      if (!mounted) return;
      if (_phase != _Phase.dispatch) {
        _pulseTimer?.cancel();
        if (_pulseDim) setState(() => _pulseDim = false);
        return;
      }
      setState(() => _pulseDim = !_pulseDim);
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Recherche de prestataires / salons
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _search({bool preserveResults = false}) async {
    final point = _center;
    if (point == null) return;
    final serial = ++_searchSerial;
    final keepResults = preserveResults && _phase == _Phase.results;
    setState(() {
      _refreshing = keepResults;
      _searching = !keepResults;
      _searchError = null;
      _quoteError = null;
      if (!keepResults) {
        _phase = _Phase.searching;
        _quote = null;
        _quoteLoading = false;
        _address = null;
        _providerCount = 0;
        _providerMarkers = const [];
        _customMarkers.clear();
        _minPrice = 0;
        _maxPrice = 0;
        _salons = const [];
        _selectedSalon = null;
      }
    });

    await _resolveAddress(point);
    if (!mounted || serial != _searchSerial) return;

    if (_home) {
      await _searchProviders(point, serial);
    } else {
      await _searchSalons(point, serial);
    }
  }

  Future<void> _searchProviders(LatLng point, int serial) async {
    try {
      final result = await app(context).repository.edge('discover-providers', {
        'service_type': widget.service,
        'currency': widget.currency,
        'lat': point.latitude,
        'lng': point.longitude,
      });
      if (!mounted || serial != _searchSerial) return;
      final data = result is Map ? Json.from(result) : <String, dynamic>{};
      final markers = (data['markers'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => Json.from(e))
          .toList();
      final count = (data['count'] as num?)?.toInt() ?? markers.length;
      final minP = (data['min_price'] as num?)?.toDouble() ?? 0;
      final maxP = (data['max_price'] as num?)?.toDouble() ?? 0;

      setState(() {
        _providerMarkers = markers;
        _providerCount = count;
        _minPrice = minP;
        _maxPrice = maxP;
        _searching = false;
        _refreshing = false;
      });

      // Avatars générés ensemble puis affichés d'un coup, et la caméra
      // recule doucement pour les montrer autour de l'épingle.
      unawaited(
        _buildCustomMarkers(markers).then((_) {
          if (!mounted || serial != _searchSerial) return;
          _frameAroundCenter([
            for (final m in markers)
              if (m['lat'] is num && m['lng'] is num)
                LatLng(
                  (m['lat'] as num).toDouble(),
                  (m['lng'] as num).toDouble(),
                ),
          ]);
        }),
      );

      if (count == 0) {
        setState(() {
          _searchError =
              'Aucun professionnel disponible à proximité pour le moment.';
          _phase = _Phase.results;
        });
        return;
      }
      await _fetchQuote(point, serial);
    } catch (error) {
      if (!mounted || serial != _searchSerial) return;
      setState(() {
        _searching = false;
        _refreshing = false;
        _searchError = friendlyError(error);
        _phase = _Phase.results;
      });
    }
  }

  Future<void> _searchSalons(LatLng point, int serial) async {
    try {
      final result = await app(context).repository.rpc('discover_salons', {
        'p_service': widget.service,
        'p_currency': widget.currency,
      });
      if (!mounted || serial != _searchSerial) return;
      final salons = (result as List? ?? const [])
          .whereType<Map>()
          .map((e) => Json.from(e))
          .map(
            (s) => {
              ...s,
              '_distance_km': _distanceKm(
                point.latitude,
                point.longitude,
                (s['lat'] as num?)?.toDouble() ?? 0,
                (s['lng'] as num?)?.toDouble() ?? 0,
              ),
              '_open_now': _salonOpenNow(s),
            },
          )
          .toList();
      salons.sort((a, b) {
        final aSelectable = _salonSelectable(a);
        final bSelectable = _salonSelectable(b);
        if (aSelectable != bSelectable) return aSelectable ? -1 : 1;
        return ((a['_distance_km'] as num).toDouble()).compareTo(
          (b['_distance_km'] as num).toDouble(),
        );
      });
      setState(() {
        _salons = salons;
        _searching = false;
        _refreshing = false;
        _phase = _Phase.results;
      });
    } catch (error) {
      if (!mounted || serial != _searchSerial) return;
      setState(() {
        _searching = false;
        _refreshing = false;
        _searchError = friendlyError(error);
        _phase = _Phase.results;
      });
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Devis
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _fetchQuote(LatLng point, int serial, {Json? salon}) async {
    if (_quoteLoading) return;
    setState(() {
      _quoteLoading = true;
      _quoteError = null;
    });
    try {
      final address = _displayAddress(point);
      final safeAddress = address.length > 300
          ? address.substring(0, 300)
          : address;
      final payload = {
        'service_type': widget.service,
        'travel_option': salon == null ? 'pro_moves' : 'client_moves',
        'currency': widget.currency,
        'lat': salon == null ? point.latitude : salon['lat'],
        'lng': salon == null ? point.longitude : salon['lng'],
        'address': salon == null ? safeAddress : salon['address'],
        'landmark': '',
        if (salon != null) 'salon_id': salon['id'],
      };
      final result = await app(context).repository.edge('quote-order', payload);
      if (!mounted || serial != _searchSerial) return;
      setState(() {
        _quote = result is Map ? Json.from(result) : null;
        _quoteLoading = false;
        _phase = _Phase.results;
        if (_quote == null) {
          _quoteError = 'Impossible de calculer l\'estimation.';
        }
      });
      if (!_home) _proCardsAnim.forward(from: 0);
    } catch (error) {
      if (!mounted || serial != _searchSerial) return;
      setState(() {
        _quoteLoading = false;
        _quoteError = friendlyError(error);
        _phase = _Phase.results;
      });
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Confirmation de commande (reste sur la même page)
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _confirmOrder() async {
    final quote = _quote;
    if (quote == null || _phase == _Phase.confirming) return;

    // Vérifier que le devis n'est pas expiré
    final expiresAt = DateTime.tryParse('${quote['expires_at']}');
    if (expiresAt != null && !expiresAt.isAfter(DateTime.now())) {
      setState(() {
        _confirmError =
            'Ce devis a expiré. Revenez en arrière pour relancer la recherche.';
      });
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() {
      _phase = _Phase.confirming;
      _confirmError = null;
    });

    try {
      final result = await app(context).repository
          .rpc('confirm_order', {'p_quote': quote['id']});
      if (!mounted) return;

      final orderId = result is Map
          ? result['id']?.toString()
          : result?.toString();

      if (orderId == null || orderId.isEmpty) {
        setState(() {
          _phase = _Phase.results;
          _confirmError = 'Impossible de confirmer la commande. Réessayez.';
        });
        return;
      }

      // Succès — rester sur la carte, passer en mode dispatch
      unawaited(EreaAudioService.play(EreaSound.orderConfirmed));
      setState(() {
        _orderId = orderId;
        _phase = _Phase.dispatch;
        _dispatchConfirmedAt = DateTime.now().toUtc();
        _confirmError = null;
      });
      _startPulse();
      _startDispatchPolling(orderId);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.results;
        _confirmError = friendlyError(error);
      });
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Polling de commande après dispatch
  // ─────────────────────────────────────────────────────────────────────────

  void _startDispatchPolling(String orderId) {
    _dispatchPollTimer?.cancel();
    // Chargement immédiat puis toutes les 5 secondes
    unawaited(_loadOrder(orderId));
    _dispatchPollTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _loadOrder(orderId),
    );
  }

  Future<void> _loadOrder(String orderId) async {
    try {
      var order = (await app(
        context,
      ).repository.rows('orders', field: 'id', value: orderId, limit: 1)).first;

      // Rafraîchissement si en attente
      if (order['status'] == 'pending') {
        order = Json.from(
          await app(context).repository
                  .rpc('refresh_order', {'p_order': orderId})
              as Map,
        );
      }

      if (!mounted) return;

      final previousStatus = _dispatchOrder?['status']?.toString();
      final newStatus = order['status']?.toString();
      final isTrackingStatus =
          newStatus == 'accepted' ||
          newStatus == 'in_progress' ||
          newStatus == 'completed';

      // Transition pending → accepted : son + basculer en mode tracking
      if (previousStatus == 'pending' && newStatus == 'accepted') {
        unawaited(EreaAudioService.play(EreaSound.offerAccepted));
        HapticFeedback.heavyImpact();
        _dispatchPollTimer?.cancel();
        // Polling moins fréquent pour la géolocalisation en temps réel
        _dispatchPollTimer = Timer.periodic(
          const Duration(seconds: 6),
          (_) => _loadOrder(orderId),
        );
        setState(() => _phase = _Phase.tracking);
      } else if (previousStatus == null && isTrackingStatus) {
        // Reprise directe sur un suivi déjà accepté.
        _dispatchPollTimer?.cancel();
        _dispatchPollTimer = Timer.periodic(
          const Duration(seconds: 6),
          (_) => _loadOrder(orderId),
        );
        setState(() => _phase = _Phase.tracking);
      }

      // Le pro signale son arrivée : sonnette côté client.
      if (previousStatus != null &&
          _dispatchOrder?['arrived_at'] == null &&
          order['arrived_at'] != null) {
        unawaited(EreaAudioService.play(EreaSound.proArrived));
        HapticFeedback.mediumImpact();
      }

      // Transition vers completed
      if (newStatus == 'completed' && previousStatus != 'completed') {
        unawaited(EreaAudioService.play(EreaSound.completed));
        _dispatchPollTimer?.cancel();
      }

      // Commande annulée (délai dépassé ou aucun pro disponible) —
      // arrêter le polling et prévenir le client.
      if (newStatus == 'cancelled' && previousStatus != 'cancelled') {
        // Recherche sans réponse → « expirée » ; annulation après
        // acceptation → son d'annulation.
        unawaited(
          EreaAudioService.play(
            previousStatus == 'accepted' || previousStatus == 'in_progress'
                ? EreaSound.cancelled
                : EreaSound.expired,
          ),
        );
        _dispatchPollTimer?.cancel();
      }

      // Commande expirée (search_expires_at dépassé)
      if (newStatus == 'pending') {
        final expiresAt = DateTime.tryParse('${order['search_expires_at']}')
            ?.toUtc();
        if (expiresAt != null && !expiresAt.isAfter(DateTime.now().toUtc())) {
          unawaited(EreaAudioService.play(EreaSound.expired));
          _dispatchPollTimer?.cancel();
        }
      }

      setState(() => _dispatchOrder = order);
      // Au salon : le téléphone du client partage sa position dès l'acceptation.
      app(context).syncClientTravel(order);

      // Contact + avatar du pro (une seule fois) et salle pour l'itinéraire.
      if (isTrackingStatus) {
        unawaited(_loadProIdentity(order));
        unawaited(_loadSalon(order));
      }

      // Positions en temps réel tant que la prestation est active.
      if (newStatus == 'accepted' || newStatus == 'in_progress') {
        _subscribeLocations(orderId);
        unawaited(_loadProLocation(orderId));
      } else {
        _syncLive();
      }
    } catch (error) {
      // The previous order state stays visible; the next poll retries.
      debugPrint('[EstimateMap] Order refresh failed: ${error.runtimeType}');
    }
  }

  /// Charge le contact (nom + téléphone) et l'avatar du professionnel.
  Future<void> _loadProIdentity(Json order) async {
    if (_proIdentityLoaded || _proIdentityLoading) return;
    _proIdentityLoading = true;
    try {
      try {
        final contact = await app(context).repository
            .rpc('order_contact', {'p_order': '${order['id']}'});
        if (mounted && contact is Map) {
          setState(() => _proContact = Json.from(contact));
        }
      } catch (error) {
        debugPrint(
          '[EstimateMap] Pro contact unavailable: ${error.runtimeType}',
        );
      }

      final contact = _proContact;
      final name = '${contact?['full_name'] ?? ''}'.trim();
      final avatarPath = '${contact?['avatar_path'] ?? ''}'.trim();
      if (mounted) {
        setState(() {
          _proAvatarUrl = avatarPath.isEmpty
              ? null
              : app(context).repository.avatar(avatarPath);
          _proInitial = name.isEmpty ? '' : name[0].toUpperCase();
        });
      }

      _applyLiveStyles();
      _proIdentityLoaded = true;
    } finally {
      _proIdentityLoading = false;
    }
  }

  /// Charge le salon du rendez-vous (mode « je me rends au salon »).
  Future<void> _loadSalon(Json order) async {
    if (_salon != null) return;
    final salonId = order['salon_id']?.toString();
    if (salonId == null || salonId.isEmpty) return;
    try {
      final rows = await app(context).repository
          .rows('salons', field: 'id', value: salonId, limit: 1);
      if (mounted && rows.isNotEmpty) {
        setState(() => _salon = rows.first);
        _applyLiveStyles();
        _syncLive();
      }
    } catch (error) {
      debugPrint(
        '[EstimateMap] Salon details unavailable: ${error.runtimeType}',
      );
    }
  }

  /// Abonnement temps réel aux positions de la commande (pro et client).
  void _subscribeLocations(String orderId) {
    if (_locationChannel != null) return;
    try {
      _locationChannel = app(context).repository.db
          .channel('order-live:$orderId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'order_locations',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'order_id',
              value: orderId,
            ),
            callback: (payload) {
              final row = payload.newRecord;
              if (!mounted || row.isEmpty) return;
              _applyLocation(Json.from({...?_proLocation, ...row}));
            },
          )
          .subscribe();
    } catch (error) {
      // Le polling (6 s) reste le filet de sécurité.
      debugPrint('[EstimateMap] Live channel unavailable: ${error.runtimeType}');
    }
  }

  Future<void> _loadProLocation(String orderId) async {
    try {
      final locations = await app(context).repository
          .rows('order_locations', field: 'order_id', value: orderId, limit: 1);
      if (!mounted || locations.isEmpty) return;
      _applyLocation(locations.first);
    } catch (error) {
      debugPrint(
        '[EstimateMap] Pro location unavailable: ${error.runtimeType}',
      );
    }
  }

  void _applyLocation(Json location) {
    if (!mounted) return;
    setState(() => _proLocation = location);
    _syncLive();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Annulation depuis le mode dispatch
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _cancelDispatch() async {
    final orderId = _orderId;
    if (orderId == null) {
      Navigator.of(context).pop();
      return;
    }
    final ok = await confirm(
      context,
      'Annuler la recherche ?',
      'Votre demande sera annulée. Aucun frais ne sera prélevé.',
      action: 'Annuler la demande',
    );
    if (!ok || !mounted || _cancellingDispatch) return;
    setState(() => _cancellingDispatch = true);
    try {
      await app(context).repository
          .rpc('progress_order', {'p_order': orderId, 'p_action': 'cancel'});
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      debugPrint(
        '[EstimateMap] Dispatch cancellation failed: ${error.runtimeType}',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              tr(
                'Annulation non confirmée. Actualisez le suivi avant de relancer une demande.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _cancellingDispatch = false);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Actions du suivi (tout reste sur la carte)
  // ─────────────────────────────────────────────────────────────────────────

  void _openWhatsApp() {
    final phone = '${_proContact?['phone_number'] ?? ''}'.trim();
    if (phone.isEmpty) return;
    unawaited(contact(context, phone));
  }

  void _openItinerary() {
    final order = _dispatchOrder;
    if (order == null) return;
    double? lat;
    double? lng;
    if (order['travel_option'] == 'client_moves') {
      lat = (_salon?['lat'] as num?)?.toDouble();
      lng = (_salon?['lng'] as num?)?.toDouble();
    } else {
      lat = (_proLocation?['origin_lat'] as num?)?.toDouble();
      lng = (_proLocation?['origin_lng'] as num?)?.toDouble();
    }
    if (lat == null || lng == null) return;
    unawaited(
      launchUrl(
        Uri.parse(
          'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
        ),
        mode: LaunchMode.externalApplication,
      ),
    );
  }

  void _openReview() {
    final orderId = _orderId;
    if (orderId == null) return;
    open(context, ReviewPage(orderId));
  }

  void _newRequest() {
    final service =
        _dispatchOrder?['service_type']?.toString() ?? widget.service;
    open(context, RequestPage(service: service));
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Résolution d'adresse
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _resolveAddress(LatLng point) async {
    if (mounted) setState(() => _addressResolving = true);
    try {
      final places = await placemarkFromCoordinates(
        point.latitude,
        point.longitude,
      );
      if (!mounted || places.isEmpty) return;
      final place = places.first;
      final pieces = [
        place.street,
        place.subLocality,
        place.locality,
      ].whereType<String>().map((v) => v.trim()).where((v) => v.isNotEmpty);
      final label = pieces.toSet().join(', ');
      if (label.isNotEmpty) {
        setState(() => _address = label);
      }
    } catch (error) {
      debugPrint(
        '[EstimateMap] Reverse geocoding unavailable: ${error.runtimeType}',
      );
    } finally {
      if (mounted) setState(() => _addressResolving = false);
    }
  }

  String _displayAddress(LatLng point) {
    if (_address != null && _address!.trim().isNotEmpty) return _address!;
    return 'Position GPS · ${point.latitude.toStringAsFixed(4)}, '
        '${point.longitude.toStringAsFixed(4)}';
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Sélection d'un salon
  // ─────────────────────────────────────────────────────────────────────────

  void _selectSalon(Json salon, LatLng point) {
    if (!_salonSelectable(salon)) return;
    final serial = ++_searchSerial;
    final target = LatLng(
      (salon['lat'] as num?)?.toDouble() ?? point.latitude,
      (salon['lng'] as num?)?.toDouble() ?? point.longitude,
    );
    setState(() {
      _selectedSalon = salon;
      _quote = null;
      _quoteError = null;
      _quoteLoading = false;
      _searching = false;
    });
    // On montre le salon sans déplacer l'épingle (votre position).
    _frameAroundCenter([target]);
    unawaited(_fetchQuote(point, serial, salon: salon));
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Marqueurs custom (avatars circulaires des pros)
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _buildCustomMarkers(List<Json> markers) async {
    final pending = <String, Future<BitmapDescriptor>>{};
    for (var i = 0; i < markers.length; i++) {
      final marker = markers[i];
      final initial = marker['initial']?.toString() ?? '?';
      final avatarUrl = marker['avatar_url']?.toString();
      final key = 'pro-$i-$initial-${avatarUrl ?? ''}';
      if (_customMarkers.containsKey(key)) continue;
      pending[key] = buildProAvatarMarker(
        avatarUrl: avatarUrl,
        fallbackInitial: initial,
        // discover-providers ne retourne que des pros en ligne (is_live).
        isOnline: true,
        size: 30,
      );
    }
    if (pending.isEmpty) return;
    final built = <String, BitmapDescriptor>{};
    await Future.wait(
      pending.entries.map((entry) async {
        try {
          built[entry.key] = await entry.value;
        } catch (error) {
          debugPrint(
            '[EstimateMap] Pro avatar marker unavailable: ${error.runtimeType}',
          );
        }
      }),
    );
    // Un seul rafraîchissement : tous les pros apparaissent ensemble.
    if (mounted && built.isNotEmpty) {
      setState(() => _customMarkers.addAll(built));
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Marqueurs Google Maps
  // ─────────────────────────────────────────────────────────────────────────

  Set<Marker> get _markers {
    // Suivi : rendez-vous, pro et (au salon) client, positions interpolées.
    if (_phase == _Phase.tracking) return _live.markers();

    if (_home) {
      // Uniquement les marqueurs dont l'avatar est prêt. Pendant la recherche
      // du pro, ils clignotent doucement (ils reçoivent la demande).
      final alpha = _phase == _Phase.dispatch && _pulseDim ? 0.45 : 1.0;
      final markers = <Marker>{};
      for (var i = 0; i < _providerMarkers.length; i++) {
        final initial = _providerMarkers[i]['initial'] ?? '?';
        final icon =
            _customMarkers['pro-$i-$initial-${_providerMarkers[i]['avatar_url'] ?? ''}'];
        if (icon == null) continue;
        markers.add(
          Marker(
            markerId: MarkerId('provider-$i'),
            position: LatLng(
              (_providerMarkers[i]['lat'] as num?)?.toDouble() ?? 0,
              (_providerMarkers[i]['lng'] as num?)?.toDouble() ?? 0,
            ),
            icon: icon,
            alpha: alpha,
          ),
        );
      }
      return markers;
    }

    if (_phase == _Phase.dispatch) return {};
    return {
      for (var i = 0; i < _salons.length; i++)
        Marker(
          markerId: MarkerId('salon-$i'),
          position: LatLng(
            (_salons[i]['lat'] as num?)?.toDouble() ?? 0,
            (_salons[i]['lng'] as num?)?.toDouble() ?? 0,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            _selectedSalon?['id'] == _salons[i]['id']
                ? BitmapDescriptor.hueGreen
                : BitmapDescriptor.hueAzure,
          ),
        ),
    };
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Build principal
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final center = _center ?? _defaultCenter;
    final size = MediaQuery.sizeOf(context);
    // Zone réservée au panneau : la caméra centre le lieu choisi dans la
    // partie visible de la carte. Valeur FIXE : la carte ne bouge jamais
    // quand le panneau change de contenu.
    final reserve = size.height * 0.40;
    final tracking = _phase == _Phase.tracking;
    final dispatch = _phase == _Phase.dispatch;
    final showPin = !tracking;
    final busy =
        _locating || _searching || _refreshing || _quoteLoading || dispatch;
    final expiresAt = DateTime.tryParse(
      '${_dispatchOrder?['search_expires_at'] ?? ''}',
    );
    final dispatchOver =
        dispatch &&
        (_dispatchOrder?['status'] == 'cancelled' ||
            (expiresAt != null && !expiresAt.isAfter(DateTime.now())));

    return Scaffold(
      backgroundColor: const Color(0xFFE8EEF5),
      body: Stack(
        children: [
          // ── Carte plein écran (taille constante) ───────────────────────
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: _mapReady || !_mapsEnabled ? 1 : 0,
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOut,
              child: _mapsEnabled
                  ? AnimatedBuilder(
                      animation: _live,
                      builder: (context, _) => GoogleMap(
                        initialCameraPosition: CameraPosition(
                          target: center,
                          zoom: 15,
                        ),
                        onMapCreated: (controller) {
                          _mapController = controller;
                          if (tracking || dispatch) {
                            _reveal();
                          } else if (_center != null) {
                            unawaited(
                              _moveCamera(
                                CameraUpdate.newLatLngZoom(_center!, 15),
                                animate: false,
                              ),
                            );
                            _visibleMapCenter = _center;
                            _reveal();
                          } else {
                            _visibleMapCenter = center;
                            // GPS lent : on montre la carte malgré tout.
                            _revealTimer = Timer(
                              const Duration(milliseconds: 1500),
                              _reveal,
                            );
                          }
                        },
                        onCameraMoveStarted: _onCameraMoveStarted,
                        onCameraMove: _onCameraMove,
                        onCameraIdle: _onCameraIdle,
                        padding: EdgeInsets.only(bottom: reserve),
                        myLocationEnabled: false,
                        myLocationButtonEnabled: false,
                        zoomControlsEnabled: false,
                        mapToolbarEnabled: false,
                        compassEnabled: false,
                        rotateGesturesEnabled: false,
                        tiltGesturesEnabled: false,
                        // Avant la commande : le client ajuste le lieu.
                        // Pendant la recherche : carte figée sur son lieu.
                        scrollGesturesEnabled: _canAdjust || tracking,
                        zoomGesturesEnabled: _canAdjust || tracking,
                        markers: _markers,
                        polylines: tracking ? _live.polylines() : const {},
                      ),
                    )
                  : const _FallbackMap(),
            ),
          ),

          // Zone de carte visible au-dessus du panneau.
          Positioned(
            key: const ValueKey('estimate-map-area'),
            left: 0,
            right: 0,
            top: 0,
            bottom: reserve,
            child: IgnorePointer(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // ── Onde de recherche autour du lieu ───────────────────
                  if (showPin)
                    AnimatedOpacity(
                      opacity: busy && !dispatchOver && !_userMoving ? 1 : 0,
                      duration: const Duration(milliseconds: 400),
                      child: busy && !dispatchOver
                          ? ReaRadarWave(
                              size: dispatch ? 260 : 170,
                              waveColor: ReaColors.yellow,
                              centerChild: const SizedBox(
                                width: 12,
                                height: 12,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  // ── Épingle du lieu choisi ─────────────────────────────
                  if (showPin) _CenterPin(lifted: _userMoving),
                ],
              ),
            ),
          ),

          // ── Barre supérieure ───────────────────────────────────────────
          _TopBar(
            service: serviceName(widget.service),
            mode: _home ? 'À domicile' : 'Au salon',
            onBack: () => Navigator.of(context).pop(),
          ),

          // ── Bouton GPS / Recentrer ─────────────────────────────────────
          if (!dispatch)
            Positioned(
              right: 16,
              top: MediaQuery.of(context).padding.top + 82,
              child: tracking
                  ? _RoundButton(
                      icon: Icons.center_focus_strong_rounded,
                      tooltip: 'Recentrer la carte',
                      onPressed: _frameTracking,
                    )
                  : _RoundButton(
                      icon: _locating ? Icons.my_location : Icons.gps_fixed,
                      tooltip: 'Revenir à ma position GPS',
                      onPressed: _locationBusy ? null : _backToGps,
                    ),
            ),

          // ── Fraîcheur de la position suivie ────────────────────────────
          if (tracking &&
              _dispatchOrder?['status'] != 'completed' &&
              (_live.other.hasPoint || _live.me.hasPoint))
            Positioned(
              top: MediaQuery.of(context).padding.top + 86,
              left: 16,
              right: 76,
              child: Align(
                alignment: Alignment.topLeft,
                child: AnimatedBuilder(
                  animation: _live,
                  builder: (context, _) {
                    // Au salon, le client suit d'abord son propre trajet.
                    final mine =
                        _live.me.hasPoint &&
                        _dispatchOrder?['travel_option'] == 'client_moves';
                    final mover = mine ? _live.me : _live.other;
                    final target = mover.target;
                    final destination = _live.destination;
                    return LiveStatusChip(
                      who: tr(mine ? 'de votre téléphone' : 'du professionnel'),
                      updatedAt: mine
                          ? _live.meUpdatedAt
                          : _live.otherUpdatedAt,
                      distanceMeters: target == null || destination == null
                          ? null
                          : liveMetersBetween(target, destination),
                    );
                  },
                ),
              ),
            ),

          // ── Panneau flottant (sa hauteur s'anime, la carte ne bouge pas) ─
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _BottomSheet(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.topCenter,
                  children: [...previous, ?current],
                ),
                child: KeyedSubtree(
                  key: ValueKey(
                    tracking
                        ? 'tracking'
                        : dispatch
                        ? 'dispatch'
                        : 'search',
                  ),
                  child: _sheetContent(center),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Bouton GPS : revient à la position réelle si le client a déplacé
  /// l'épingle, sinon relance la localisation.
  void _backToGps() {
    final gps = _gpsPoint;
    final current = _center;
    if (gps != null &&
        current != null &&
        _distanceKm(
              gps.latitude,
              gps.longitude,
              current.latitude,
              current.longitude,
            ) >
            0.03) {
      unawaited(_moveCamera(CameraUpdate.newLatLngZoom(gps, 15)));
      _visibleMapCenter = gps;
      setState(() {
        _center = gps;
        _address = null;
      });
      unawaited(_search(preserveResults: true));
      return;
    }
    unawaited(_locate());
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Contenu du bottom sheet selon la phase
  // ─────────────────────────────────────────────────────────────────────────

  Widget _sheetContent(LatLng center) {
    switch (_phase) {
      case _Phase.dispatch:
        return _DispatchView(
          order: _dispatchOrder,
          confirmedAt: _dispatchConfirmedAt,
          onCancel: _cancelDispatch,
          onNewRequest: _newRequest,
        );
      case _Phase.tracking:
        return _TrackingView(
          order: _dispatchOrder,
          proLocation: _proLocation,
          contact: _proContact,
          proAvatarUrl: _proAvatarUrl,
          proInitial: _proInitial,
          onWhatsApp: _openWhatsApp,
          onItinerary: _openItinerary,
          onReview: _openReview,
          onHome: () => AppShell.goHome(context),
        );
      default:
        return _SearchView(
          home: _home,
          currency: widget.currency,
          locating: _locating,
          searching: _searching,
          refreshing: _refreshing,
          quoteLoading: _quoteLoading,
          address: _center == null
              ? _locationError != null
                    ? 'Position GPS indisponible'
                    : 'Détection de votre position…'
              : _userMoving
              ? 'Relâchez pour choisir ce lieu'
              : _address ??
                    (_addressResolving
                        ? 'Recherche de l’adresse…'
                        : 'Lieu choisi sur la carte'),
          adjustable: _canAdjust,
          locationError: _locationError,
          searchError: _searchError,
          quoteError: _quoteError,
          confirmError: _confirmError,
          providerCount: _providerCount,
          minPrice: _minPrice,
          maxPrice: _maxPrice,
          salons: _salons,
          selectedSalon: _selectedSalon,
          quote: _quote,
          phase: _phase,
          onLocate: _locationBusy ? null : _locate,
          onSearch: () => _search(preserveResults: _phase == _Phase.results),
          onSelectSalon: (salon) => _selectSalon(salon, center),
          onConfirm:
              _phase == _Phase.results &&
                  _quote != null &&
                  !_refreshing &&
                  !_searching &&
                  !_quoteLoading
              ? _confirmOrder
              : null,
        );
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Helpers géographiques
  // ─────────────────────────────────────────────────────────────────────────

  double _distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const earth = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLng = (lng2 - lng1) * math.pi / 180;
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return earth * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  bool? _salonOpenNow(Json salon) {
    if (salon['share_opening'] != true) return null;
    final hours = salon['hours'];
    if (hours is! Map || hours.isEmpty) return null;
    final now = DateTime.now().toUtc().add(const Duration(hours: 1));
    const days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    final day = hours[days[now.weekday - 1]];
    if (day is! Map) return null;
    if (day['open'] != true) return false;
    final start = _minutes(day['start']);
    final end = _minutes(day['end']);
    if (start == null || end == null) return null;
    final current = now.hour * 60 + now.minute;
    return end >= start
        ? current >= start && current < end
        : current >= start || current < end;
  }

  int? _minutes(dynamic raw) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch('$raw');
    if (match == null) return null;
    final h = int.tryParse(match.group(1)!);
    final m = int.tryParse(match.group(2)!);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  bool _salonSelectable(Json salon) {
    if (salon['available'] != true) return false;
    return _salonOpenNow(salon) != false;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _CenterPin — épingle compacte de la position recherchée
// ─────────────────────────────────────────────────────────────────────────────
