import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../controller.dart';
import '../../../domain.dart';
import '../../../ui.dart';
import 'quote_page.dart';

/// Recherche carte-first : position GPS, découverte anonymisée des
/// professionnels ou des salons, puis estimation.
class EstimateMapPage extends StatefulWidget {
  final String service;
  final String travel;
  final String currency;

  /// Utilisé par les tests de rendu pour éviter le plugin natif.
  final bool autoLocate;
  final LatLng? initialCenter;

  const EstimateMapPage({
    super.key,
    required this.service,
    required this.travel,
    required this.currency,
    this.autoLocate = true,
    this.initialCenter,
  });

  @override
  State<EstimateMapPage> createState() => _EstimateMapPageState();
}

class _EstimateMapPageState extends State<EstimateMapPage> {
  static const _defaultCenter = LatLng(-4.325, 15.3222);
  static const _accentInk = Color(0xFF7A5200);
  static const _hairline = Color(0xFFE8E4DA);

  final bool _mapsEnabled =
      const bool.fromEnvironment('GOOGLE_MAPS_ENABLED') &&
      (!Platform.isIOS ||
          const bool.fromEnvironment('GOOGLE_MAPS_IOS_ENABLED'));

  GoogleMapController? _mapController;
  LatLng? _center;
  LatLng? _lastSearched;
  Timer? _debounce;
  int _searchSerial = 0;
  bool _locating = true;
  bool _searching = false;
  bool _quoteLoading = false;
  bool _manualPosition = false;
  bool _userMoved = false;
  String? _locationError;
  String? _searchError;
  String? _quoteError;
  String? _address;
  int _providerCount = 0;
  double _radiusKm = 8;
  List<Json> _providerMarkers = const [];
  List<Json> _salons = const [];
  Json? _selectedSalon;
  Json? _quote;

  bool get _home => widget.travel == 'pro_moves';

  @override
  void initState() {
    super.initState();
    if (widget.initialCenter != null) {
      _center = widget.initialCenter;
      _lastSearched = widget.initialCenter;
      _locating = false;
    }
    if (widget.autoLocate) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
    } else if (widget.initialCenter != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scheduleSearch(immediate: true),
      );
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    try {
      final position = await app(context).position();
      if (!mounted) return;
      final point = LatLng(position.latitude, position.longitude);
      setState(() {
        _center = point;
        _locating = false;
        _manualPosition = false;
      });
      _lastSearched = point;
      _mapController?.animateCamera(CameraUpdate.newLatLngZoom(point, 14.5));
      _scheduleSearch(immediate: true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _manualPosition = true;
        _center = _defaultCenter;
        _locationError = friendlyError(error);
      });
      _lastSearched = null;
    }
  }

  void _onCameraMove(CameraPosition position) {
    _center = position.target;
  }

  void _onCameraIdle() {
    final point = _center;
    if (point == null || _locating) return;
    if (_manualPosition && !_userMoved) return;
    _userMoved = false;
    if (_lastSearched != null && _distance(_lastSearched!, point) < 0.12) {
      return;
    }
    _lastSearched = point;
    _scheduleSearch();
  }

  void _scheduleSearch({bool immediate = false}) {
    _debounce?.cancel();
    if (immediate) {
      unawaited(_search());
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 650), () {
      unawaited(_search());
    });
  }

  Future<void> _search() async {
    final point = _center;
    if (point == null) return;
    final serial = ++_searchSerial;
    setState(() {
      _searching = true;
      _searchError = null;
      _quoteError = null;
      _quote = null;
      _quoteLoading = false;
      _address = null;
      _providerCount = 0;
      _providerMarkers = const [];
      _salons = const [];
      _selectedSalon = null;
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
      setState(() {
        _providerMarkers = markers;
        _providerCount = count;
        _radiusKm = (data['radius_km'] as num?)?.toDouble() ?? 8;
        _searching = false;
      });
      if (count == 0) {
        setState(() {
          _searchError =
              'Aucun professionnel disponible dans ce rayon pour cette devise.';
        });
        return;
      }
      await _fetchQuote(point, serial);
    } catch (error) {
      if (!mounted || serial != _searchSerial) return;
      setState(() {
        _searching = false;
        _searchError = friendlyError(error);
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
      });
    } catch (error) {
      if (!mounted || serial != _searchSerial) return;
      setState(() {
        _searching = false;
        _searchError = friendlyError(error);
      });
    }
  }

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
        if (_quote == null) {
          _quoteError = 'Impossible de calculer l’estimation.';
        }
      });
    } catch (error) {
      if (!mounted || serial != _searchSerial) return;
      setState(() {
        _quoteLoading = false;
        _quoteError = friendlyError(error);
      });
    }
  }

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
    } catch (_) {
      // Le libellé de coordonnées sert de repli.
    }
  }

  String _displayAddress(LatLng point) {
    if (_address != null && _address!.trim().isNotEmpty) return _address!;
    return 'Position GPS · ${point.latitude.toStringAsFixed(4)}, '
        '${point.longitude.toStringAsFixed(4)}';
  }

  void _selectSalon(Json salon, LatLng point) {
    if (!_salonSelectable(salon)) return;
    final serial = ++_searchSerial;
    final target = LatLng(
      (salon['lat'] as num?)?.toDouble() ?? point.latitude,
      (salon['lng'] as num?)?.toDouble() ?? point.longitude,
    );
    _lastSearched = target;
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

  Set<Marker> get _markers {
    if (_home) {
      return {
        for (var i = 0; i < _providerMarkers.length; i++)
          Marker(
            markerId: MarkerId('provider-$i'),
            position: LatLng(
              (_providerMarkers[i]['lat'] as num?)?.toDouble() ?? 0,
              (_providerMarkers[i]['lng'] as num?)?.toDouble() ?? 0,
            ),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueYellow,
            ),
            alpha: 0.85,
          ),
      };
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

  Set<Circle> get _circles => {
    if (_center != null)
      Circle(
        circleId: const CircleId('search-radius'),
        center: _center!,
        radius: _radiusKm * 1000,
        fillColor: ReaColors.yellow.withValues(alpha: 0.07),
        strokeColor: ReaColors.yellow.withValues(alpha: 0.7),
        strokeWidth: 2,
      ),
  };

  @override
  Widget build(BuildContext context) {
    final center = _center ?? _defaultCenter;

    return Scaffold(
      backgroundColor: const Color(0xFFE8EEF5),
      body: Stack(
        children: [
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
                        controller.animateCamera(
                          CameraUpdate.newLatLngZoom(_center!, 14.5),
                        );
                      }
                    },
                    onCameraMove: _onCameraMove,
                    onCameraMoveStarted: () => _userMoved = true,
                    onCameraIdle: _onCameraIdle,
                    myLocationEnabled: false,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                    mapToolbarEnabled: false,
                    markers: _markers,
                    circles: _circles,
                  )
                : _FallbackMap(
                    center: center,
                    onTap: (point) {
                      _userMoved = true;
                      setState(() {
                        _center = point;
                        _manualPosition = true;
                      });
                      _onCameraIdle();
                    },
                  ),
          ),
          IgnorePointer(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 36),
                child: Icon(
                  Icons.location_on,
                  size: 48,
                  color: ReaColors.yellow,
                  shadows: const [
                    Shadow(color: Colors.black45, blurRadius: 10),
                  ],
                ),
              ),
            ),
          ),
          _TopBar(
            service: serviceName(widget.service),
            mode: _home ? 'À domicile' : 'Au salon',
            onBack: () => Navigator.of(context).pop(),
          ),
          Positioned(
            right: 16,
            top: MediaQuery.of(context).padding.top + 82,
            child: _RoundButton(
              icon: _locating ? Icons.my_location : Icons.gps_fixed,
              tooltip: 'Ma position',
              onPressed: _locating ? null : _locate,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: MediaQuery.sizeOf(context).height * 0.44,
            child: _sheet(center),
          ),
        ],
      ),
    );
  }

  Widget _sheet(LatLng center) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 24,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F4EC),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  widget.currency,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _home ? 'Recherche autour de vous' : 'Salons autour de vous',
                  style: const TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_searching || _quoteLoading)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.my_location, size: 14, color: _accentInk),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _locating
                      ? 'Détection de votre position…'
                      : _displayAddress(center),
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
          if (_locationError != null) ...[
            const SizedBox(height: 10),
            _Notice(
              icon: Icons.location_off_outlined,
              color: ReaColors.warning,
              text: _locationError!,
              action: 'Réessayer',
              onAction: _locating ? null : _locate,
            ),
          ],
          if (_manualPosition && _locationError == null) ...[
            const SizedBox(height: 10),
            const _Notice(
              icon: Icons.touch_app_outlined,
              color: ReaColors.info,
              text: 'Déplacez la carte pour ajuster votre position. La recherche se met à jour automatiquement.',
            ),
          ],
          const SizedBox(height: 16),
          if (_searchError != null)
            _EmptyResult(
              message: _searchError!,
              onRetry: _locating ? null : _search,
            )
          else if (_searching)
            const _Searching()
          else if (_manualPosition && _lastSearched == null)
            _EmptyResult(
              message: 'Déplacez la carte pour choisir votre position, puis la recherche démarrera.',
              onRetry: null,
            )
          else if (_home)
            _homeResults(center)
          else
            _salonResults(center),
          if (!_home && _salons.isNotEmpty) ...[
            const SizedBox(height: 14),
            _estimateSection(),
          ],
          const SizedBox(height: 8),
          const Text(
            'Paiement en espèces à la fin · Prix confirmé avant la commande',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: ReaColors.textSubtle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _homeResults(LatLng center) {
    if (_providerCount == 0) {
      return _EmptyResult(
        message:
            _searchError ??
            'Aucun professionnel disponible dans cette zone pour le moment.',
        onRetry: _search,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$_providerCount professionnel${_providerCount > 1 ? 's' : ''} '
          'disponible${_providerCount > 1 ? 's' : ''} autour de vous',
          style: const TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: ReaColors.black,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Les artisans sont contactés automatiquement selon leur proximité.',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            height: 1.4,
            color: ReaColors.textMuted,
          ),
        ),
        const SizedBox(height: 14),
        _estimateSection(),
      ],
    );
  }

  Widget _salonResults(LatLng center) {
    if (_salons.isEmpty) {
      return _EmptyResult(
        message:
            'Aucun salon disponible pour cette prestation dans cette devise.',
        onRetry: _search,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_salons.any(_salonSelectable)) ...[
          const _Notice(
            icon: Icons.schedule_outlined,
            color: ReaColors.warning,
            text: 'Aucun salon ouvert et disponible à cette heure. Les salons proches restent visibles ci-dessous.',
          ),
          const SizedBox(height: 10),
        ],
        for (var i = 0; i < _salons.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _SalonTile(
            salon: _salons[i],
            currency: widget.currency,
            selected: _selectedSalon?['id'] == _salons[i]['id'],
            onTap: () => _selectSalon(_salons[i], center),
          ),
        ],
      ],
    );
  }

  Widget _estimateSection() {
    if (_quoteLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 10),
            Text(
              'Calcul de l’estimation…',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: ReaColors.textMuted,
              ),
            ),
          ],
        ),
      );
    }
    if (_quoteError != null) {
      return _EmptyResult(message: _quoteError!, onRetry: _search);
    }
    final quote = _quote;
    if (quote == null) return const SizedBox.shrink();

    final distance = (quote['distance_km'] as num?)?.toDouble() ?? 0;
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
              color: _accentInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            money(quote['total'], widget.currency),
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: ReaColors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            distance > 0
                ? '${distance.toStringAsFixed(1)} km · ${_home ? 'déplacement inclus' : 'salon sélectionné'}'
                : 'Prix de la prestation au salon',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              color: ReaColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          ReaButton(
            label: tr('Continuer'),
            icon: Icons.arrow_forward_rounded,
            height: 48,
            onPressed: () => open(context, QuotePage(quote)),
          ),
        ],
      ),
    );
  }

  double _distance(LatLng a, LatLng b) =>
      _distanceKm(a.latitude, a.longitude, b.latitude, b.longitude);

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
                        fontSize: 11.5,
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
              style: TextStyle(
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
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                tr(action!),
                style: const TextStyle(
                  fontSize: 11.5,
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
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 18),
      child: Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Recherche des disponibilités autour de vous…',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: ReaColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyResult extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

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
              fontSize: 12.5,
              height: 1.45,
              color: ReaColors.textMuted,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 36),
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
                color: selected
                    ? ReaColors.yellow
                    : _EstimateMapPageState._hairline,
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
                    color: _EstimateMapPageState._accentInk,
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
                              fontSize: 11,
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
                        fontSize: 12.5,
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
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _FallbackMap extends StatelessWidget {
  final LatLng center;
  final ValueChanged<LatLng> onTap;

  const _FallbackMap({required this.center, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;
            if (width <= 0 || height <= 0) return;
            final dx = details.localPosition.dx / width - 0.5;
            final dy = details.localPosition.dy / height - 0.5;
            onTap(
              LatLng(
                center.latitude - dy * 0.018,
                center.longitude + dx * 0.018,
              ),
            );
          },
          child: CustomPaint(
            painter: _FallbackMapPainter(),
            child: const Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Aperçu cartographique',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9.5,
                    color: ReaColors.textMuted,
                  ),
                ),
              ),
            ),
          ),
        );
      },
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
