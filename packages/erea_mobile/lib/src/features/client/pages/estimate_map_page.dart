import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../controller.dart';
import '../../../core/audio_service.dart';
import '../../../domain.dart';
import '../../../ui.dart';
import '../../order/review_page.dart';
import 'request_page.dart';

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
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(_search()),
      );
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
      final movementThresholdKm = math.max(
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
        debugPrint('[EstimateMap] Pro contact unavailable: ${error.runtimeType}');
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
          debugPrint('[EstimateMap] Pro profile unavailable: ${error.runtimeType}');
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
      debugPrint('[EstimateMap] Salon details unavailable: ${error.runtimeType}');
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
      debugPrint('[EstimateMap] Pro location unavailable: ${error.runtimeType}');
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
      debugPrint('[EstimateMap] Dispatch cancellation failed: ${error.runtimeType}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              tr('Annulation non confirmée. Actualisez le suivi avant de relancer une demande.'),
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
      debugPrint('[EstimateMap] Reverse geocoding unavailable: ${error.runtimeType}');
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
        debugPrint('[EstimateMap] Pro avatar marker unavailable: ${error.runtimeType}');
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
          onConfirm: _phase == _Phase.results &&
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

class _CenterPin extends StatelessWidget {
  const _CenterPin();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.center,
        child: Transform.translate(
          offset: const Offset(0, -13),
          child: Icon(
            Icons.location_on_rounded,
            size: 30,
            color: ReaColors.yellow,
            shadows: const [Shadow(color: Colors.black26, blurRadius: 6)],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _BottomSheet — panneau inférieur compact (hauteur = contenu)
// ─────────────────────────────────────────────────────────────────────────────

class _BottomSheet extends StatelessWidget {
  final Widget child;

  const _BottomSheet({required this.child});

  @override
  Widget build(BuildContext context) {
    // Plafond : le panneau ne doit jamais couvrir plus de 62 % de l'écran.
    final maxHeight = MediaQuery.sizeOf(context).height * 0.62;

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 24,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          // Filet de sécurité pour très petits écrans : le contenu est compact,
          // il n'y a normalement aucun défilement.
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: child,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SearchView — phase recherche + résultats + confirmation
// ─────────────────────────────────────────────────────────────────────────────

class _SearchView extends StatelessWidget {
  final bool home;
  final String currency;
  final bool locating;
  final bool searching;
  final bool refreshing;
  final bool quoteLoading;
  final String address;
  final String? locationError;
  final String? searchError;
  final String? quoteError;
  final String? confirmError;
  final int providerCount;
  final double minPrice;
  final double maxPrice;
  final List<Json> salons;
  final Json? selectedSalon;
  final Json? quote;
  final _Phase phase;
  final VoidCallback? onLocate;
  final Future<void> Function() onSearch;
  final void Function(Json) onSelectSalon;
  final VoidCallback? onConfirm;

  const _SearchView({
    required this.home,
    required this.currency,
    required this.locating,
    required this.searching,
    required this.refreshing,
    required this.quoteLoading,
    required this.address,
    required this.locationError,
    required this.searchError,
    required this.quoteError,
    required this.confirmError,
    required this.providerCount,
    required this.minPrice,
    required this.maxPrice,
    required this.salons,
    required this.selectedSalon,
    required this.quote,
    required this.phase,
    required this.onLocate,
    required this.onSearch,
    required this.onSelectSalon,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // En-tête compact : devise + titre
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F4EC),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                currency,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                home
                    ? 'Professionnels autour de vous'
                    : 'Salons autour de vous',
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (locating || searching || refreshing || quoteLoading)
              const ReaSkeleton(width: 14, height: 14, circle: true),
          ],
        ),
        const SizedBox(height: 4),
        // Adresse
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.my_location, size: 13, color: Color(0xFF7A5200)),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                address,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  height: 1.3,
                  color: ReaColors.textMuted,
                ),
              ),
            ),
          ],
        ),
        // Erreur GPS
        if (locationError != null) ...[
          const SizedBox(height: 8),
          _Notice(
            icon: Icons.location_off_outlined,
            color: ReaColors.warning,
            text: locationError!,
            action: 'Réessayer',
            onAction: onLocate,
          ),
        ],
        const SizedBox(height: 12),
        // Contenu principal
        if (searchError != null)
          _EmptyResult(message: searchError!, onRetry: onSearch)
        else if (locationError != null && phase != _Phase.results)
          _EmptyResult(
            message: 'Activez la localisation GPS puis réessayez.',
            onRetry: onLocate,
          )
        else if (searching)
          const _Searching()
        else if (home)
          _HomeResults(
            providerCount: providerCount,
            minPrice: minPrice,
            maxPrice: maxPrice,
            currency: currency,
            quote: quote,
            quoteLoading: quoteLoading,
            quoteError: quoteError,
            confirmError: confirmError,
            onConfirm: onConfirm,
            onRetry: onSearch,
            phase: phase,
          )
        else ...[
          // Liste bornée : les salons défilent à l'intérieur, la page reste
          // sur un seul écran.
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 208),
            child: SingleChildScrollView(
              child: _SalonResults(
                salons: salons,
                currency: currency,
                selectedSalon: selectedSalon,
                onSelectSalon: onSelectSalon,
                onRetry: onSearch,
              ),
            ),
          ),
          if (salons.isNotEmpty) ...[
            const SizedBox(height: 12),
            _SalonEstimateSection(
              quote: quote,
              quoteLoading: quoteLoading,
              quoteError: quoteError,
              confirmError: confirmError,
              currency: currency,
              onConfirm: onConfirm,
              onRetry: onSearch,
              phase: phase,
            ),
          ],
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _HomeResults — résultats mode domicile avec fourchette + cartes pros
// ─────────────────────────────────────────────────────────────────────────────

class _HomeResults extends StatelessWidget {
  final int providerCount;
  final double minPrice;
  final double maxPrice;
  final String currency;
  final Json? quote;
  final bool quoteLoading;
  final String? quoteError;
  final String? confirmError;
  final VoidCallback? onConfirm;
  final Future<void> Function() onRetry;
  final _Phase phase;

  const _HomeResults({
    required this.providerCount,
    required this.minPrice,
    required this.maxPrice,
    required this.currency,
    required this.quote,
    required this.quoteLoading,
    required this.quoteError,
    required this.confirmError,
    required this.onConfirm,
    required this.onRetry,
    required this.phase,
  });

  @override
  Widget build(BuildContext context) {
    if (providerCount == 0) {
      return _EmptyResult(
        message:
            'Aucun professionnel n’est disponible à proximité pour cette prestation. Réessayez ou choisissez un autre service.',
        onRetry: onRetry,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$providerCount professionnel${providerCount > 1 ? 's' : ''} '
          'disponible${providerCount > 1 ? 's' : ''}',
          style: const TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: ReaColors.black,
          ),
        ),
        const SizedBox(height: 8),
        // Fourchette de prix ou devis + bouton de confirmation
        _PriceRangeSection(
          minPrice: minPrice,
          maxPrice: maxPrice,
          quote: quote,
          quoteLoading: quoteLoading,
          quoteError: quoteError,
          confirmError: confirmError,
          currency: currency,
          onConfirm: onConfirm,
          onRetry: onRetry,
          phase: phase,
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _PriceRangeSection — fourchette de prix + bouton Confirmer
// ─────────────────────────────────────────────────────────────────────────────

class _PriceRangeSection extends StatelessWidget {
  final double minPrice;
  final double maxPrice;
  final Json? quote;
  final bool quoteLoading;
  final String? quoteError;
  final String? confirmError;
  final String currency;
  final VoidCallback? onConfirm;
  final Future<void> Function() onRetry;
  final _Phase phase;

  const _PriceRangeSection({
    required this.minPrice,
    required this.maxPrice,
    required this.quote,
    required this.quoteLoading,
    required this.quoteError,
    required this.confirmError,
    required this.currency,
    required this.onConfirm,
    required this.onRetry,
    required this.phase,
  });

  @override
  Widget build(BuildContext context) {
    if (quoteLoading) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F4EC),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ReaSkeleton(width: 84, height: 9),
                Spacer(),
                ReaSkeleton(width: 28, height: 9),
              ],
            ),
            SizedBox(height: 12),
            ReaSkeleton(height: 20),
            SizedBox(height: 10),
            ReaSkeleton(width: 190, height: 9),
          ],
        ),
      );
    }
    if (quoteError != null) {
      return _EmptyResult(message: quoteError!, onRetry: onRetry);
    }
    if (quote == null) return const SizedBox.shrink();

    // Fourchette : si minPrice == maxPrice, montrer prix fixe ; sinon fourchette
    final showRange = maxPrice > 0 && maxPrice != minPrice;
    final rangeText = showRange
        ? 'Entre ${money(minPrice, currency)} et ${money(maxPrice, currency)}'
        : quote != null
        ? money(quote!['total'], currency)
        : '—';

    final isConfirming = phase == _Phase.confirming;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F4EC),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'ESTIMATION',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: Color(0xFF7A5200),
                  ),
                ),
              ),
              if (showRange)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: ReaColors.yellow.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${(quote!['distance_km'] as num?)?.toStringAsFixed(1) ?? '0'} km',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF7A5200),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            rangeText,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: showRange ? 17.0 : 24.0,
              fontWeight: FontWeight.w800,
              color: ReaColors.black,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            showRange
                ? 'Prix selon le professionnel sélectionné + déplacement'
                : 'Déplacement inclus · prestataire le plus proche',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              color: ReaColors.textMuted,
            ),
          ),
          if (confirmError != null) ...[
            const SizedBox(height: 8),
            Text(
              confirmError!,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                color: ReaColors.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
          ReaButton(
            label: isConfirming
                ? tr('Confirmation en cours…')
                : tr('Confirmer la commande'),
            icon: isConfirming ? null : Icons.check_circle_outline,
            isLoading: isConfirming,
            onPressed: isConfirming ? null : onConfirm,
            height: 50,
          ),
          const SizedBox(height: 6),
          const Text(
            'Annulation gratuite · Paiement en espèces à la fin',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              color: ReaColors.textSubtle,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SalonResults — liste des salons
// ─────────────────────────────────────────────────────────────────────────────

class _SalonResults extends StatelessWidget {
  final List<Json> salons;
  final String currency;
  final Json? selectedSalon;
  final void Function(Json) onSelectSalon;
  final Future<void> Function() onRetry;

  const _SalonResults({
    required this.salons,
    required this.currency,
    required this.selectedSalon,
    required this.onSelectSalon,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (salons.isEmpty) {
      return _EmptyResult(
        message:
            'Aucun salon disponible pour cette prestation dans cette devise.',
        onRetry: onRetry,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!salons.any(
          (s) => s['available'] == true && s['_open_now'] != false,
        )) ...[
          const _Notice(
            icon: Icons.schedule_outlined,
            color: ReaColors.warning,
            text: 'Aucun salon ouvert et disponible à cette heure. Les salons proches restent visibles ci-dessous.',
          ),
          const SizedBox(height: 10),
        ],
        for (var i = 0; i < salons.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _SalonTile(
            salon: salons[i],
            currency: currency,
            selected: selectedSalon?['id'] == salons[i]['id'],
            onTap: () => onSelectSalon(salons[i]),
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _SalonEstimateSection — devis salon + confirmation
// ─────────────────────────────────────────────────────────────────────────────

class _SalonEstimateSection extends StatelessWidget {
  final Json? quote;
  final bool quoteLoading;
  final String? quoteError;
  final String? confirmError;
  final String currency;
  final VoidCallback? onConfirm;
  final Future<void> Function() onRetry;
  final _Phase phase;

  const _SalonEstimateSection({
    required this.quote,
    required this.quoteLoading,
    required this.quoteError,
    required this.confirmError,
    required this.currency,
    required this.onConfirm,
    required this.onRetry,
    required this.phase,
  });

  @override
  Widget build(BuildContext context) {
    if (quoteLoading) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F4EC),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReaSkeleton(width: 84, height: 9),
            SizedBox(height: 12),
            ReaSkeleton(height: 20),
            SizedBox(height: 10),
            ReaSkeleton(width: 190, height: 9),
          ],
        ),
      );
    }
    if (quoteError != null) {
      return _EmptyResult(message: quoteError!, onRetry: onRetry);
    }
    if (quote == null) return const SizedBox.shrink();

    final isConfirming = phase == _Phase.confirming;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F4EC),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'ESTIMATION',
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              color: Color(0xFF7A5200),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            money(quote!['total'], currency),
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: ReaColors.black,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Prix de la prestation au salon',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              color: ReaColors.textMuted,
            ),
          ),
          if (confirmError != null) ...[
            const SizedBox(height: 8),
            Text(
              confirmError!,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                color: ReaColors.error,
              ),
            ),
          ],
          const SizedBox(height: 12),
          ReaButton(
            label: isConfirming
                ? tr('Confirmation en cours…')
                : tr('Confirmer la commande'),
            icon: isConfirming ? null : Icons.check_circle_outline,
            isLoading: isConfirming,
            onPressed: isConfirming ? null : onConfirm,
            height: 50,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _DispatchView — compte à rebours actif après confirmation
// ─────────────────────────────────────────────────────────────────────────────

class _DispatchView extends StatelessWidget {
  final Json? order;
  final DateTime? confirmedAt;
  final VoidCallback onCancel;
  final VoidCallback onNewRequest;

  const _DispatchView({
    required this.order,
    required this.confirmedAt,
    required this.onCancel,
    required this.onNewRequest,
  });

  @override
  Widget build(BuildContext context) {
    final expiresAt = DateTime.tryParse('${order?['search_expires_at'] ?? ''}')
        ?.toUtc();
    final remaining = expiresAt != null
        ? expiresAt.difference(DateTime.now().toUtc()).inSeconds.clamp(0, 600)
        : 0;
    final cancelled = order?['status']?.toString() == 'cancelled';
    final expired = cancelled || (remaining <= 0 && expiresAt != null);
    // Fenêtre totale du dispatch : dérivée de search_expires_at (source de
    // vérité serveur), avec repli 90 s si l'instant de confirmation est
    // inconnu (ex. reprise après redémarrage).
    final confirmed = confirmedAt;
    final totalSeconds = confirmed != null && expiresAt != null
        ? expiresAt.difference(confirmed).inSeconds.clamp(1, 600).toInt()
        : 90;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'RECHERCHE EN COURS',
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
            color: Color(0xFF7A5200),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          expired
              ? 'Aucun professionnel n\'a répondu dans le délai.'
              : 'Votre demande est envoyée aux professionnels proches.',
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            height: 1.4,
            color: ReaColors.textMuted,
          ),
        ),
        const SizedBox(height: 20),
        // Compte à rebours circulaire centré
        if (expiresAt != null)
          Center(
            child: _CountdownRing(
              expiresAt: expiresAt,
              totalSeconds: totalSeconds,
            ),
          ),
        const SizedBox(height: 16),
        if (!expired) ...[
          // Avatars en attente (pulsation)
          _PulsingDots(),
          const SizedBox(height: 20),
        ],
        if (!expired)
          ReaButton(
            label: tr('Annuler la recherche'),
            isSecondary: true,
            onPressed: onCancel,
            height: 48,
          )
        else ...[
          ReaButton(
            label: tr('Relancer la recherche'),
            icon: Icons.refresh_rounded,
            onPressed: onNewRequest,
            height: 48,
          ),
          const SizedBox(height: 8),
          ReaButton(
            label: tr('Fermer'),
            isSecondary: true,
            onPressed: onCancel,
            height: 44,
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _TrackingView — le pro est en route
// ─────────────────────────────────────────────────────────────────────────────

class _TrackingView extends StatelessWidget {
  final Json? order;
  final Json? proLocation;
  final Json? contact;
  final String? proAvatarUrl;
  final String proInitial;
  final VoidCallback? onWhatsApp;
  final VoidCallback? onItinerary;
  final VoidCallback? onReview;

  const _TrackingView({
    required this.order,
    required this.proLocation,
    required this.contact,
    required this.proAvatarUrl,
    required this.proInitial,
    required this.onWhatsApp,
    required this.onItinerary,
    required this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    final status = order?['status']?.toString() ?? 'accepted';
    final arrived = order?['arrived_at'] != null;
    final completed = status == 'completed';

    String title;
    String subtitle;
    IconData icon;
    Color color;

    if (completed) {
      final amount = money(
        order?['estimated_price'],
        '${order?['currency'] ?? 'CDF'}',
      );
      title = 'Prestation terminée';
      subtitle = 'Réglez $amount en espèces, puis laissez votre avis.';
      icon = Icons.check_rounded;
      color = ReaColors.success;
    } else if (arrived) {
      title = 'Votre professionnel est arrivé !';
      subtitle = 'Il vous attend sur place. Vous pouvez le contacter.';
      icon = Icons.location_on_rounded;
      color = ReaColors.success;
    } else if (status == 'in_progress') {
      title = 'Prestation en cours';
      subtitle = 'Profitez de votre moment. Paiement en espèces à la fin.';
      icon = Icons.auto_awesome_rounded;
      color = ReaColors.black;
    } else {
      title = 'Votre professionnel est en route !';
      subtitle = 'Suivez-le en direct sur la carte.';
      icon = Icons.directions_car_filled_rounded;
      color = ReaColors.info;
    }

    final name = '${contact?['full_name'] ?? ''}'.trim();
    final phone = '${contact?['phone_number'] ?? ''}'.trim();
    final initial = proInitial.isNotEmpty
        ? proInitial
        : (name.isNotEmpty ? name[0].toUpperCase() : '');
    final hasContact = name.isNotEmpty || phone.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Bandeau de statut ──────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(title),
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: ReaColors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr(subtitle),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        height: 1.35,
                        color: ReaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── Contact du professionnel ───────────────────────────────────
        if (hasContact) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              ProAvatar(
                avatarUrl: proAvatarUrl,
                initial: initial,
                size: 40,
                showOnlineBadge: true,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Votre professionnel',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        color: ReaColors.textMuted,
                      ),
                    ),
                    Text(
                      name.isNotEmpty ? name : 'Professionnel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: ReaColors.black,
                      ),
                    ),
                    if (phone.isNotEmpty)
                      Text(
                        phone,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10,
                          color: ReaColors.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],

        // ── Actions ────────────────────────────────────────────────────
        if (phone.isNotEmpty || onItinerary != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              if (phone.isNotEmpty)
                Expanded(
                  child: ReaButton(
                    label: tr('WhatsApp'),
                    icon: Icons.chat_bubble_outline_rounded,
                    height: 44,
                    customBackground: const Color(0xFF25D366),
                    customForeground: Colors.white,
                    onPressed: onWhatsApp,
                  ),
                ),
              if (phone.isNotEmpty && onItinerary != null)
                const SizedBox(width: 8),
              if (onItinerary != null)
                Expanded(
                  child: ReaButton(
                    label: tr('Itinéraire'),
                    icon: Icons.navigation_outlined,
                    isSecondary: true,
                    height: 44,
                    onPressed: onItinerary,
                  ),
                ),
            ],
          ),
        ],
        if (completed && onReview != null) ...[
          const SizedBox(height: 8),
          ReaButton(
            label: tr('Noter la prestation'),
            icon: Icons.star_outline_rounded,
            height: 44,
            onPressed: onReview,
          ),
        ],
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _CountdownRing — compte à rebours circulaire animé
// ─────────────────────────────────────────────────────────────────────────────

class _CountdownRing extends StatefulWidget {
  final DateTime expiresAt;
  final int totalSeconds;

  const _CountdownRing({required this.expiresAt, required this.totalSeconds});

  @override
  State<_CountdownRing> createState() => _CountdownRingState();
}

class _CountdownRingState extends State<_CountdownRing>
    with WidgetsBindingObserver {
  Timer? _timer;
  int _remaining = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _remaining = _calc();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _remaining <= 0) return;
      // Décompte local fluide : la resynchronisation serveur se fait via
      // `didUpdateWidget` (polling de la commande) et au retour au premier plan.
      setState(() => _remaining -= 1);
      // Son tick pour les 10 dernières secondes
      if (_remaining <= 10 && _remaining > 0 && _remaining % 2 == 0) {
        unawaited(EreaAudioService.play(EreaSound.countdown));
      }
    });
  }

  @override
  void didUpdateWidget(covariant _CountdownRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    // `search_expires_at` est la source de vérité : à chaque rafraîchissement
    // de la commande, on recale l'affichage sur l'échéance serveur.
    if (oldWidget.expiresAt != widget.expiresAt ||
        oldWidget.totalSeconds != widget.totalSeconds) {
      setState(() => _remaining = _calc());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() => _remaining = _calc());
    }
  }

  int _calc() {
    final diff = widget.expiresAt.difference(DateTime.now().toUtc()).inSeconds;
    return diff.clamp(0, widget.totalSeconds);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.totalSeconds > 0
        ? _remaining / widget.totalSeconds
        : 0.0;
    final isUrgent = _remaining <= 10;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: progress + 0.001, end: progress),
      duration: const Duration(milliseconds: 900),
      builder: (context, value, _) {
        return SizedBox(
          width: 100,
          height: 100,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: value.clamp(0.0, 1.0),
                  strokeWidth: 6,
                  backgroundColor: const Color(0xFFE5E7EB),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isUrgent ? ReaColors.error : ReaColors.yellow,
                  ),
                  strokeCap: StrokeCap.round,
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${_remaining ~/ 60}:${(_remaining % 60).toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: isUrgent ? ReaColors.error : ReaColors.black,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _PulsingDots — trois points animés (attente)
// ─────────────────────────────────────────────────────────────────────────────

class _PulsingDots extends StatefulWidget {
  @override
  State<_PulsingDots> createState() => _PulsingDotsState();
}

class _PulsingDotsState extends State<_PulsingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        return AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            final phase = (_ctrl.value - i * 0.15).clamp(0.0, 1.0);
            final scale = 0.6 + 0.4 * math.sin(phase * math.pi);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: ReaColors.yellow,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Widgets privés existants (conservés intacts)
// ─────────────────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final String service;
  final String mode;
  final VoidCallback onBack;

  const _TopBar({
    required this.service,
    required this.mode,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Row(
            children: [
              _RoundButton(icon: Icons.arrow_back, onPressed: onBack),
              const SizedBox(width: 10),
              Expanded(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(color: Colors.black12, blurRadius: 8),
                      ],
                    ),
                    child: Text(
                      '$service · $mode',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 54),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  const _RoundButton({
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: Colors.black26,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 21),
        tooltip: tooltip,
        color: ReaColors.black,
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  const _Notice({
    required this.icon,
    required this.color,
    required this.text,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr(text),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.35,
                color: ReaColors.textMuted,
              ),
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                tr(action!),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Searching extends StatelessWidget {
  const _Searching();

  @override
  Widget build(BuildContext context) {
    // Squelette compact : ligne de compte + bloc d'estimation + bouton,
    // c'est-à-dire exactement ce que le panneau affichera une fois prêt.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            ReaSkeleton(width: 14, height: 14, circle: true),
            SizedBox(width: 8),
            Expanded(child: ReaSkeleton(height: 13)),
          ],
        ),
        const SizedBox(height: 8),
        const ReaSkeleton(width: 220, height: 10),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F4EC),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ReaSkeleton(width: 84, height: 9),
                  Spacer(),
                  ReaSkeleton(width: 28, height: 9),
                ],
              ),
              SizedBox(height: 12),
              ReaSkeleton(height: 24),
              SizedBox(height: 10),
              ReaSkeleton(width: 190, height: 9),
              SizedBox(height: 14),
              ReaSkeleton(height: 48, radius: 12),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyResult extends StatelessWidget {
  final String message;
  final dynamic onRetry; // VoidCallback | Future<void> Function()

  const _EmptyResult({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F4EC),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 26,
            color: ReaColors.textMuted,
          ),
          const SizedBox(height: 8),
          Text(
            tr(message),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.45,
              color: ReaColors.textMuted,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: () {
                final r = onRetry;
                if (r is VoidCallback) r();
                if (r is Future<void> Function()) unawaited(r());
              },
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 48),
                alignment: Alignment.centerLeft,
              ),
              child: Text(
                tr('Réessayer'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SalonTile extends StatelessWidget {
  final Json salon;
  final String currency;
  final bool selected;
  final VoidCallback onTap;

  const _SalonTile({
    required this.salon,
    required this.currency,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final available = salon['available'] == true;
    final open = salon['_open_now'] as bool?;
    final selectable = available && open != false;
    final distance = (salon['_distance_km'] as num?)?.toDouble() ?? 0;

    return Opacity(
      opacity: selectable ? 1 : 0.58,
      child: Material(
        color: selected ? const Color(0xFFFFF8E1) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: selectable ? onTap : null,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? ReaColors.yellow : const Color(0xFFE8E4DA),
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F4EC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.storefront_outlined,
                    size: 21,
                    color: Color(0xFF7A5200),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        salon['name']?.toString() ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Text(
                            '${distance.toStringAsFixed(1)} km',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              color: ReaColors.textMuted,
                            ),
                          ),
                          _MiniBadge(
                            label: open == null
                                ? 'Horaires inconnus'
                                : open
                                ? 'Ouvert'
                                : 'Fermé',
                            color: open == null
                                ? ReaColors.textMuted
                                : open
                                ? ReaColors.success
                                : ReaColors.error,
                          ),
                          _MiniBadge(
                            label: available ? 'Disponible' : 'Indisponible',
                            color: available
                                ? ReaColors.success
                                : ReaColors.textMuted,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      tr('Dès'),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        color: ReaColors.textMuted,
                      ),
                    ),
                    Text(
                      money(salon['base_price'], currency),
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _MiniBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        tr(label),
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _FallbackMap extends StatelessWidget {
  const _FallbackMap();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _FallbackMapPainter(),
      child: const Align(
        alignment: Alignment.bottomLeft,
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Aperçu cartographique',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              color: ReaColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _FallbackMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFE8EEF5),
    );
    final river = Paint()..color = const Color(0xFFBFDBFE);
    final path = Path()
      ..moveTo(0, size.height * 0.08)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.22,
        size.width,
        size.height * 0.05,
      )
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(path, river);

    final road = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    for (final p in [
      [Offset(0.18, 0), Offset(0.36, 1)],
      [Offset(0.76, 0), Offset(0.58, 1)],
      [Offset(0, 0.72), Offset(1, 0.66)],
      [Offset(0.06, 0.32), Offset(0.92, 0.44)],
    ]) {
      canvas.drawLine(
        Offset(p[0].dx * size.width, p[0].dy * size.height),
        Offset(p[1].dx * size.width, p[1].dy * size.height),
        road,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
