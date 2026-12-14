import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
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
  double _radiusKm = 8;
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

  // Timers de la cascade d'apparition (annulés au dispose).
  final List<Timer> _staggerTimers = [];

  // ── Animation d'entrée des cartes pro ─────────────────────────────────────
  late final AnimationController _proCardsAnim;

  // ── Pro entrant : contact, avatar et marqueur live ───────────────────────
  Json? _proContact;
  Json? _salon;
  String? _proAvatarUrl;
  String _proInitial = '';
  BitmapDescriptor? _proLiveMarker;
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

    // Reprise d'un suivi existant : on reste sur la carte.
    final resumeId = widget.orderId;
    if (resumeId != null && resumeId.isNotEmpty) {
      _orderId = resumeId;
      _phase = _Phase.dispatch;
      _locating = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startDispatchPolling(resumeId);
      });
      return;
    }

    if (widget.initialCenter != null) {
      _center = widget.initialCenter;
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
    for (final timer in _staggerTimers) {
      timer.cancel();
    }
    _proCardsAnim.dispose();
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
        final controller = _mapController;
        if (controller != null) {
          unawaited(
            controller.moveCamera(CameraUpdate.newLatLngZoom(point, 14.5)),
          );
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
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Mouvements de caméra
  // ─────────────────────────────────────────────────────────────────────────

  void _onCameraMove(CameraPosition position) {
    _visibleMapCenter = position.target;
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
        _radiusKm = (data['radius_km'] as num?)?.toDouble() ?? 8;
        _minPrice = minP;
        _maxPrice = maxP;
        _searching = false;
        _refreshing = false;
      });

      // Générer les marqueurs custom (avatars circulaires)
      unawaited(_buildCustomMarkers(markers));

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

      // Transition vers completed
      if (newStatus == 'completed' && previousStatus != 'completed') {
        unawaited(EreaAudioService.play(EreaSound.completed));
        _dispatchPollTimer?.cancel();
      }

      // Commande annulée (délai dépassé ou aucun pro disponible) —
      // arrêter le polling et prévenir le client.
      if (newStatus == 'cancelled' && previousStatus != 'cancelled') {
        unawaited(EreaAudioService.play(EreaSound.expired));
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

      // Contact + avatar du pro (une seule fois) et salle pour l'itinéraire.
      if (isTrackingStatus) {
        unawaited(_loadProIdentity(order));
        unawaited(_loadSalon(order));
      }

      // Charger la position du pro si commande acceptée
      if (newStatus == 'accepted' || newStatus == 'in_progress') {
        unawaited(_loadProLocation(orderId));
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

      final proId = order['pro_id']?.toString();
      if (proId != null && proId.isNotEmpty) {
        try {
          final rows = await app(context).repository
              .rows('profiles', field: 'id', value: proId, limit: 1);
          if (mounted && rows.isNotEmpty) {
            final profile = rows.first;
            final name =
                (profile['full_name'] ?? _proContact?['full_name'] ?? '')
                    .toString()
                    .trim();
            setState(() {
              _proAvatarUrl = profile['avatar_url']?.toString();
              _proInitial = name.isEmpty ? '' : name[0].toUpperCase();
            });
          }
        } catch (error) {
          debugPrint(
            '[EstimateMap] Pro profile unavailable: ${error.runtimeType}',
          );
        }
      }

      await _buildProLiveMarker();
      _proIdentityLoaded = true;
    } finally {
      _proIdentityLoading = false;
    }
  }

  /// Construit le marqueur avatar de la position live du pro.
  Future<void> _buildProLiveMarker() async {
    try {
      final marker = await buildProAvatarMarker(
        avatarUrl: _proAvatarUrl,
        fallbackInitial: _proInitial,
        isOnline: true,
        size: 30,
      );
      if (mounted) setState(() => _proLiveMarker = marker);
    } catch (error) {
      debugPrint('[EstimateMap] Pro marker unavailable: ${error.runtimeType}');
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
      if (mounted && rows.isNotEmpty) setState(() => _salon = rows.first);
    } catch (error) {
      debugPrint(
        '[EstimateMap] Salon details unavailable: ${error.runtimeType}',
      );
    }
  }

  Future<void> _loadProLocation(String orderId) async {
    try {
      final locations = await app(context).repository
          .rows('order_locations', field: 'order_id', value: orderId, limit: 1);
      if (!mounted || locations.isEmpty) return;
      setState(() => _proLocation = locations.first);

      // Animer la caméra sur la position du pro
      final proLat = (locations.first['pro_lat'] as num?)?.toDouble();
      final proLng = (locations.first['pro_lng'] as num?)?.toDouble();
      if (proLat != null && proLng != null) {
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(LatLng(proLat, proLng), 15),
        );
      }
    } catch (error) {
      debugPrint(
        '[EstimateMap] Pro location unavailable: ${error.runtimeType}',
      );
    }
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
    _mapController?.animateCamera(CameraUpdate.newLatLngZoom(target, 15.5));
    unawaited(_fetchQuote(point, serial, salon: salon));
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Marqueurs custom (avatars circulaires des pros)
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _buildCustomMarkers(List<Json> markers) async {
    for (var i = 0; i < markers.length; i++) {
      final marker = markers[i];
      final initial = marker['initial']?.toString() ?? '?';
      final avatarUrl = marker['avatar_url']?.toString();
      final key = 'pro-$i-$initial-$avatarUrl';
      if (_customMarkers.containsKey(key)) continue;
      try {
        final descriptor = await buildProAvatarMarker(
          avatarUrl: avatarUrl,
          fallbackInitial: initial,
          // discover-providers ne retourne que des pros en ligne (is_live).
          isOnline: true,
          size: 30,
        );
        if (mounted) {
          setState(() => _customMarkers[key] = descriptor);
        }
      } catch (error) {
        debugPrint(
          '[EstimateMap] Pro avatar marker unavailable: ${error.runtimeType}',
        );
      }
      // Délai staggeré : effet pop progressif (timer tracé, annulé au dispose).
      if (!mounted) break;
      final wait = Completer<void>();
      _staggerTimers.add(
        Timer(const Duration(milliseconds: 120), wait.complete),
      );
      await wait.future;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Marqueurs Google Maps
  // ─────────────────────────────────────────────────────────────────────────

  Set<Marker> get _markers {
    // Mode dispatch/tracking : afficher uniquement le marqueur du pro
    if (_phase == _Phase.dispatch || _phase == _Phase.tracking) {
      final proLat = (_proLocation?['pro_lat'] as num?)?.toDouble();
      final proLng = (_proLocation?['pro_lng'] as num?)?.toDouble();
      if (proLat != null && proLng != null) {
        return {
          Marker(
            markerId: const MarkerId('pro-live'),
            position: LatLng(proLat, proLng),
            icon:
                _proLiveMarker ??
                BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueAzure,
                ),
          ),
        };
      }
      return {};
    }

    if (_home) {
      // Uniquement les marqueurs dont l'avatar est prêt : pas d'épingle
      // générique surdimensionnée entre-temps.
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
          ),
        );
      }
      return markers;
    }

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

  Set<Circle> get _circles {
    if (_phase == _Phase.dispatch || _phase == _Phase.tracking) return {};
    if (_center == null) return {};
    return {
      Circle(
        circleId: const CircleId('search-radius'),
        center: _center!,
        radius: _radiusKm * 1000,
        fillColor: ReaColors.yellow.withValues(alpha: 0.07),
        strokeColor: ReaColors.yellow.withValues(alpha: 0.7),
        strokeWidth: 2,
      ),
    };
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Build principal
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final center = _center ?? _defaultCenter;
    final showPin = _phase != _Phase.dispatch && _phase != _Phase.tracking;

    // Carte + panneau inférieur compact : la carte occupe l'espace restant et
    // le panneau est dimensionné à son contenu. Aucun défilement nécessaire.
    return Scaffold(
      backgroundColor: const Color(0xFFE8EEF5),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              key: const ValueKey('estimate-map-area'),
              children: [
                // ── Carte ──────────────────────────────────────────────
                Positioned.fill(
                  child: _mapsEnabled
                      ? GoogleMap(
                          initialCameraPosition: CameraPosition(
                            target: center,
                            zoom: 14,
                          ),
                          onMapCreated: (controller) {
                            _mapController = controller;
                            if (_center != null) {
                              unawaited(
                                controller.moveCamera(
                                  CameraUpdate.newLatLngZoom(_center!, 14.5),
                                ),
                              );
                              _visibleMapCenter = _center;
                            } else {
                              _visibleMapCenter = center;
                            }
                          },
                          onCameraMove: _onCameraMove,
                          myLocationEnabled: false,
                          myLocationButtonEnabled: false,
                          zoomControlsEnabled: false,
                          mapToolbarEnabled: false,
                          scrollGesturesEnabled: false,
                          markers: _markers,
                          circles: _circles,
                        )
                      : const _FallbackMap(),
                ),

                // ── Épingle centre (compacte, à l'échelle de la carte) ──
                if (showPin) const _CenterPin(),

                // ── Barre supérieure ───────────────────────────────────
                _TopBar(
                  service: serviceName(widget.service),
                  mode: _home ? 'À domicile' : 'Au salon',
                  onBack: () => Navigator.of(context).pop(),
                ),

                // ── Bouton GPS (caché en dispatch/tracking) ────────────
                if (showPin)
                  Positioned(
                    right: 16,
                    top: MediaQuery.of(context).padding.top + 82,
                    child: _RoundButton(
                      icon: _locating ? Icons.my_location : Icons.gps_fixed,
                      tooltip: 'Actualiser ma position GPS',
                      onPressed: _locationBusy ? null : _locate,
                    ),
                  ),
              ],
            ),
          ),

          // ── Panneau inférieur (hauteur = contenu, plafonné) ─────────
          _BottomSheet(child: _sheetContent(center)),
        ],
      ),
    );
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
              : _displayAddress(center),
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
