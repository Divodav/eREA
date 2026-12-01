import 'dart:async';

import 'package:flutter/material.dart';

import '../../../controller.dart';
import '../../../ui.dart';

class SalonPage extends StatefulWidget {
  const SalonPage({super.key});

  @override
  State<SalonPage> createState() => _SalonPageState();
}

class _SalonPageState extends State<SalonPage> {
  static const _hairline = Color(0xFFE8E4DA);
  static const _accentInk = Color(0xFF7A5200);
  static const _days = [
    ('Lun', 'Lundi'),
    ('Mar', 'Mardi'),
    ('Mer', 'Mercredi'),
    ('Jeu', 'Jeudi'),
    ('Ven', 'Vendredi'),
    ('Sam', 'Samedi'),
    ('Dim', 'Dimanche'),
  ];

  final _formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final address = TextEditingController();
  final lat = TextEditingController();
  final lng = TextEditingController();
  final _photos = <String>[];
  final hours = <String, Map<String, dynamic>>{};

  bool enabled = false;
  bool share = false;
  bool loading = true;
  bool hasLoaded = false;
  bool saving = false;
  bool uploadingPhoto = false;
  bool dirty = false;
  bool allowPop = false;
  bool applying = false;
  String? loadError;
  String? hoursError;
  String? coordinatesError;

  @override
  void initState() {
    super.initState();
    _resetHours();
    for (final controller in [name, address, lat, lng]) {
      controller.addListener(_markDirty);
    }
    _load();
  }

  @override
  void dispose() {
    name.dispose();
    address.dispose();
    lat.dispose();
    lng.dispose();
    super.dispose();
  }

  void _resetHours() {
    hours
      ..clear()
      ..addAll({
        for (final day in _days)
          day.$1: <String, dynamic>{
            'open': day.$1 != 'Dim',
            'start': '09:00',
            'end': '18:00',
          },
      });
  }

  void _markDirty() {
    if (applying || !mounted) return;
    if (!dirty || coordinatesError != null) {
      setState(() {
        dirty = true;
        coordinatesError = null;
      });
    }
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      loadError = null;
    });
    try {
      final rows = await app(context).repository
          .rows('salons', field: 'pro_id', value: app(context).repository.uid);
      if (!mounted) return;

      applying = true;
      _resetHours();
      _photos.clear();
      enabled = false;
      share = false;
      name.clear();
      address.clear();
      lat.clear();
      lng.clear();

      final salon = rows.firstOrNull;
      if (salon != null) {
        enabled = salon['is_active'] == true;
        name.text = '${salon['name'] ?? ''}';
        address.text = '${salon['address'] ?? ''}';
        lat.text = _numberText(salon['lat']);
        lng.text = _numberText(salon['lng']);
        share = salon['share_opening'] == true;

        final rawPhotos = salon['photos'];
        if (rawPhotos is List) {
          _photos.addAll(rawPhotos.whereType<String>());
        }

        final rawHours = salon['hours'];
        if (rawHours is Map) {
          for (final entry in rawHours.entries) {
            if (!hours.containsKey(entry.key)) continue;
            final value = entry.value;
            if (value is! Map) continue;
            hours[entry.key] = {
              'open': value['open'] == true,
              'start': '${value['start'] ?? '09:00'}',
              'end': '${value['end'] ?? '18:00'}',
            };
          }
        }
      }
      applying = false;

      setState(() {
        loading = false;
        hasLoaded = true;
        dirty = false;
        hoursError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        loading = false;
        loadError = friendlyError(error);
      });
    }
  }

  void _toggleSalon(bool value) {
    if (saving) return;
    setState(() {
      enabled = value;
      dirty = true;
      hoursError = null;
    });
  }

  void _toggleDay(String day, bool value) {
    if (saving) return;
    setState(() {
      hours[day]!['open'] = value;
      dirty = true;
      hoursError = null;
    });
  }

  Future<void> _pickTime(String day, String field) async {
    if (saving) return;
    final current = hours[day]!;
    final initial = _timeOfDay('${current[field]}');
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    setState(() {
      current[field] =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      dirty = true;
      hoursError = null;
    });
  }

  TimeOfDay _timeOfDay(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return const TimeOfDay(hour: 9, minute: 0);
    return TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 9,
      minute: int.tryParse(parts[1]) ?? 0,
    );
  }

  bool _validateHours() {
    for (final day in _days) {
      final value = hours[day.$1]!;
      if (value['open'] != true) continue;
      final start = _minutes('${value['start']}');
      final end = _minutes('${value['end']}');
      if (start == null || end == null || end <= start) return false;
    }
    return true;
  }

  int? _minutes(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return hour * 60 + minute;
  }

  Future<void> _usePosition() async {
    if (saving) return;
    try {
      final position = await app(context).position();
      if (!mounted) return;
      setState(() {
        lat.text = position.latitude.toStringAsFixed(6);
        lng.text = position.longitude.toStringAsFixed(6);
        dirty = true;
        coordinatesError = null;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(friendlyError(error)),
        ),
      );
    }
  }

  Future<void> _uploadPhoto() async {
    if (saving ||
        uploadingPhoto ||
        _photos.length >= 5 ||
        app(context).state.currentOrder != null) {
      return;
    }
    setState(() => uploadingPhoto = true);
    try {
      final path = await app(context).repository.upload('salons');
      if (!mounted) return;
      if (path != null) {
        setState(() {
          _photos.add(path);
          dirty = true;
        });
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(friendlyError(error)),
        ),
      );
    } finally {
      if (mounted) setState(() => uploadingPhoto = false);
    }
  }

  Future<void> _save() async {
    if (saving) return;
    final hasMission = app(context).state.currentOrder != null;
    if (hasMission) return;

    if (enabled) {
      if (!_formKey.currentState!.validate()) return;
      if (!_validateHours()) {
        setState(() {
          hoursError = tr(
            'Vérifiez les horaires : l’ouverture doit précéder la fermeture.',
          );
        });
        return;
      }
    }

    double? latitude;
    double? longitude;
    if (enabled) {
      latitude = double.tryParse(lat.text.replaceAll(',', '.'));
      longitude = double.tryParse(lng.text.replaceAll(',', '.'));
      if (latitude == null ||
          latitude < -90 ||
          latitude > 90 ||
          longitude == null ||
          longitude < -180 ||
          longitude > 180) {
        setState(() {
          coordinatesError = tr(
            'Indiquez une position valide sur la carte ou dans les coordonnées GPS.',
          );
        });
        return;
      }
    }
    setState(() {
      coordinatesError = null;
      saving = true;
    });
    final ok = await app(context).perform(() async {
      await app(context).repository.rpc('save_salon', {
        'p_salon': enabled
            ? {
                'name': name.text.trim(),
                'address': address.text.trim(),
                'lat': latitude,
                'lng': longitude,
                'photos': _photos,
                'hours': hours,
                'share_opening': share,
              }
            : null,
      });
      return true;
    });
    if (!mounted) return;
    setState(() => saving = false);
    if (ok == true) {
      dirty = false;
      allowPop = true;
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  Future<void> _confirmLeave() async {
    if (saving) return;
    final leave = await confirm(
      context,
      'Quitter sans enregistrer ?',
      'Vos modifications du salon seront perdues.',
      action: 'Quitter',
    );
    if (!leave || !mounted) return;
    allowPop = true;
    dirty = false;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasMission = app(context).state.currentOrder != null;
    final canSave = !loading && !saving && !hasMission;

    return PopScope(
      canPop: !dirty || allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmLeave();
      },
      child: Screen(
        'Mon salon',
        child: loading && !hasLoaded
            ? const ReaSkeletonForm(fieldCount: 5)
            : loadError != null && !hasLoaded
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Info(
                    'Salon indisponible',
                    loadError!,
                    action: ActionButton('Réessayer', onPressed: _load),
                  ),
                ],
              )
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    if (loading) ...[
                      const LinearProgressIndicator(minHeight: 2),
                      const SizedBox(height: 10),
                    ],
                    if (loadError != null) ...[
                      Info(
                        'Actualisation impossible',
                        loadError!,
                        action: ActionButton('Réessayer', onPressed: _load),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _SalonHero(
                      enabled: enabled,
                      isDark: isDark,
                      onChanged: _toggleSalon,
                    ),
                    if (hasMission) ...[
                      const SizedBox(height: 10),
                      _MissionWarning(isDark: isDark),
                    ],
                    if (dirty) ...[
                      const SizedBox(height: 9),
                      Text(
                        tr('Modifications non enregistrées'),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10,
                          color: isDark ? ReaColors.yellow : _accentInk,
                        ),
                      ),
                    ],
                    if (enabled) ...[
                      const SizedBox(height: 18),
                      _sectionTitle('IDENTITÉ', isDark),
                      const SizedBox(height: 9),
                      _Surface(
                        isDark: isDark,
                        child: Column(
                          children: [
                            Field(
                              'Nom du salon',
                              name,
                              icon: Icons.storefront_outlined,
                              validator: (value) {
                                final length = (value ?? '').trim().length;
                                if (length < 2) {
                                  return tr('Indiquez le nom du salon.');
                                }
                                if (length > 120) {
                                  return tr('Le nom est trop long.');
                                }
                                return null;
                              },
                            ),
                            Field(
                              'Adresse du salon',
                              address,
                              icon: Icons.place_outlined,
                              validator: (value) {
                                if ((value ?? '').trim().length < 3) {
                                  return tr('Indiquez l’adresse du salon.');
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      _sectionTitle('LOCALISATION', isDark),
                      const SizedBox(height: 9),
                      _Surface(
                        isDark: isDark,
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          children: [
                            EreaMap(
                              lat: double.tryParse(
                                lat.text.replaceAll(',', '.'),
                              ),
                              lng: double.tryParse(
                                lng.text.replaceAll(',', '.'),
                              ),
                              height: 190,
                              label: 'Position du salon',
                              showOpenMaps: false,
                              onTap: (point) {
                                setState(() {
                                  lat.text = point.latitude.toStringAsFixed(6);
                                  lng.text = point.longitude.toStringAsFixed(6);
                                  dirty = true;
                                  coordinatesError = null;
                                });
                              },
                            ),
                            if (coordinatesError != null)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                                child: Text(
                                  coordinatesError!,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 10,
                                    color: ReaColors.error,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 8),
                            ReaButton(
                              label: tr('Utiliser ma position'),
                              icon: Icons.my_location_rounded,
                              isSecondary: true,
                              height: 44,
                              onPressed: _usePosition,
                            ),
                            ExpansionTile(
                              tilePadding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              childrenPadding: const EdgeInsets.fromLTRB(
                                8,
                                0,
                                8,
                                8,
                              ),
                              title: Text(
                                tr('Coordonnées GPS'),
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? const Color(0xFFD4D4D8)
                                      : ReaColors.textMuted,
                                ),
                              ),
                              iconColor: ReaColors.yellow,
                              collapsedIconColor: isDark
                                  ? ReaColors.textSubtle
                                  : ReaColors.textSubtle,
                              children: [
                                if (MediaQuery.textScalerOf(context).scale(1) >
                                    1.3)
                                  Column(
                                    children: [
                                      _coordinateField(
                                        'Latitude',
                                        lat,
                                        true,
                                        isDark,
                                      ),
                                      _coordinateField(
                                        'Longitude',
                                        lng,
                                        false,
                                        isDark,
                                      ),
                                    ],
                                  )
                                else
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: _coordinateField(
                                          'Latitude',
                                          lat,
                                          true,
                                          isDark,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _coordinateField(
                                          'Longitude',
                                          lng,
                                          false,
                                          isDark,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      _sectionTitle('PHOTOS', isDark),
                      const SizedBox(height: 9),
                      _PhotosGrid(
                        photos: _photos,
                        isDark: isDark,
                        uploading: uploadingPhoto,
                        disabled: hasMission,
                        onAdd: _uploadPhoto,
                        onRemove: (path) {
                          setState(() {
                            _photos.remove(path);
                            dirty = true;
                          });
                        },
                      ),
                      const SizedBox(height: 18),
                      _sectionTitle('HORAIRES', isDark),
                      const SizedBox(height: 9),
                      for (final day in _days) ...[
                        _DayHours(
                          key: ValueKey(day.$1),
                          dayKey: day.$1,
                          label: day.$2,
                          value: hours[day.$1]!,
                          isDark: isDark,
                          onToggle: (open) => _toggleDay(day.$1, open),
                          onStart: () => _pickTime(day.$1, 'start'),
                          onEnd: () => _pickTime(day.$1, 'end'),
                        ),
                        const SizedBox(height: 7),
                      ],
                      if (hoursError != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          hoursError!,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: ReaColors.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      _ShareHours(
                        value: share,
                        isDark: isDark,
                        onChanged: (value) {
                          setState(() {
                            share = value;
                            dirty = true;
                          });
                        },
                      ),
                    ] else ...[
                      const SizedBox(height: 14),
                      Text(
                        tr(
                          'Sans salon, vous recevez uniquement les demandes à domicile.',
                        ),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          height: 1.4,
                          color: isDark
                              ? const Color(0xFF9CA3AF)
                              : ReaColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
        bottom: !hasLoaded && (loading || loadError != null)
            ? null
            : ReaButton(
                label: hasMission
                    ? tr('Mission en cours')
                    : enabled
                    ? tr('Enregistrer le salon')
                    : tr('Enregistrer sans salon'),
                icon: Icons.check_rounded,
                isLoading: saving,
                onPressed: canSave ? _save : null,
              ),
      ),
    );
  }

  Widget _sectionTitle(String title, bool isDark) => Text(
    tr(title),
    style: TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 10,
      fontWeight: FontWeight.w800,
      letterSpacing: 1,
      color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
    ),
  );

  Widget _coordinateField(
    String label,
    TextEditingController controller,
    bool latitude,
    bool isDark,
  ) => Field(
    label,
    controller,
    keyboard: TextInputType.numberWithOptions(signed: latitude, decimal: true),
    validator: (value) {
      final parsed = double.tryParse((value ?? '').replaceAll(',', '.'));
      if (parsed == null) return tr('Coordonnée invalide.');
      if (latitude && (parsed < -90 || parsed > 90)) {
        return tr('Latitude invalide.');
      }
      if (!latitude && (parsed < -180 || parsed > 180)) {
        return tr('Longitude invalide.');
      }
      return null;
    },
  );

  static String _numberText(dynamic value) {
    if (value is num) return value.toStringAsFixed(6);
    return '${value ?? ''}';
  }
}

class _SalonHero extends StatelessWidget {
  final bool enabled;
  final bool isDark;
  final ValueChanged<bool> onChanged;

  const _SalonHero({
    required this.enabled,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: enabled
            ? ReaColors.yellow.withValues(alpha: 0.1)
            : (isDark ? ReaColors.darkCard : Colors.white),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: enabled
              ? ReaColors.yellow.withValues(alpha: 0.45)
              : (isDark ? ReaColors.darkBorder : _SalonPageState._hairline),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: ReaColors.yellow.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              enabled ? Icons.storefront_rounded : Icons.home_work_outlined,
              size: 19,
              color: isDark ? ReaColors.yellow : _SalonPageState._accentInk,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Salon actif'),
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  enabled
                      ? tr('Votre salon est visible par les clients.')
                      : tr('Vous proposez uniquement à domicile.'),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    height: 1.35,
                    color: isDark
                        ? const Color(0xFF9CA3AF)
                        : ReaColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: enabled,
            onChanged: onChanged,
            activeThumbColor: ReaColors.yellow,
            activeTrackColor: ReaColors.yellow.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}

class _Surface extends StatelessWidget {
  final bool isDark;
  final Widget child;
  final EdgeInsets padding;

  const _Surface({
    required this.isDark,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(12, 12, 12, 0),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark ? ReaColors.darkCard : Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? ReaColors.darkBorder : _SalonPageState._hairline,
        ),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _MissionWarning extends StatelessWidget {
  final bool isDark;

  const _MissionWarning({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ReaColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ReaColors.warning.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: ReaColors.warning,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr('Le salon ne peut pas être modifié pendant une mission.'),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                height: 1.35,
                color: isDark
                    ? const Color(0xFFFCD34D)
                    : const Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotosGrid extends StatelessWidget {
  final List<String> photos;
  final bool isDark;
  final bool uploading;
  final bool disabled;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  const _PhotosGrid({
    required this.photos,
    required this.isDark,
    required this.uploading,
    required this.disabled,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = (constraints.maxWidth - 16) / 3;
        final cacheSize = (size * MediaQuery.devicePixelRatioOf(context))
            .round();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final path in photos)
                  SizedBox(
                    width: size,
                    height: size,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Image.network(
                            app(context).repository.salonPhoto(path),
                            cacheWidth: cacheSize,
                            cacheHeight: cacheSize,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stack) => Container(
                              color: isDark
                                  ? const Color(0xFF26262B)
                                  : ReaColors.grey,
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: isDark
                                    ? ReaColors.textSubtle
                                    : ReaColors.textSubtle,
                              ),
                            ),
                          ),
                        ),
                        if (!disabled)
                          Positioned(
                            top: 4,
                            right: 4,
                            child: InkWell(
                              onTap: () => onRemove(path),
                              borderRadius: BorderRadius.circular(99),
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (photos.length < 5)
                  SizedBox(
                    width: size,
                    height: size,
                    child: Material(
                      color: isDark ? ReaColors.darkCard : Colors.white,
                      borderRadius: BorderRadius.circular(11),
                      child: InkWell(
                        onTap: disabled || uploading ? null : onAdd,
                        borderRadius: BorderRadius.circular(11),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: isDark
                                  ? ReaColors.darkBorder
                                  : _SalonPageState._hairline,
                            ),
                          ),
                          child: uploading
                              ? const Center(
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              : Icon(
                                  Icons.add_photo_alternate_outlined,
                                  color: isDark
                                      ? ReaColors.yellow
                                      : _SalonPageState._accentInk,
                                  size: 24,
                                ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${photos.length}/5 · ${tr('JPG, PNG ou WebP')}',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DayHours extends StatelessWidget {
  final String dayKey;
  final String label;
  final Map<String, dynamic> value;
  final bool isDark;
  final ValueChanged<bool> onToggle;
  final VoidCallback onStart;
  final VoidCallback onEnd;

  const _DayHours({
    super.key,
    required this.dayKey,
    required this.label,
    required this.value,
    required this.isDark,
    required this.onToggle,
    required this.onStart,
    required this.onEnd,
  });

  @override
  Widget build(BuildContext context) {
    final open = value['open'] == true;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : _SalonPageState._hairline,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr(label),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
              ),
              Switch(
                value: open,
                onChanged: onToggle,
                activeThumbColor: ReaColors.yellow,
                activeTrackColor: ReaColors.yellow.withValues(alpha: 0.35),
              ),
            ],
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: _TimePill(
                      value: '${value['start']}',
                      label: 'Ouverture',
                      isDark: isDark,
                      onTap: onStart,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: _TimePill(
                      value: '${value['end']}',
                      label: 'Fermeture',
                      isDark: isDark,
                      onTap: onEnd,
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 8, right: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  tr('Fermé'),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TimePill extends StatelessWidget {
  final String value;
  final String label;
  final bool isDark;
  final VoidCallback onTap;

  const _TimePill({
    required this.value,
    required this.label,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF26262B) : ReaColors.grey,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(label),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareHours extends StatelessWidget {
  final bool value;
  final bool isDark;
  final ValueChanged<bool> onChanged;

  const _ShareHours({
    required this.value,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 2, 6, 2),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : _SalonPageState._hairline,
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.share_outlined, size: 17, color: ReaColors.yellow),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr('Partager mes horaires d’ouverture'),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: ReaColors.yellow,
            activeTrackColor: ReaColors.yellow.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}
