import 'dart:async';

import 'package:flutter/material.dart';

import '../../../controller.dart';
import '../../../core/form_draft.dart';
import '../../../ui.dart';

part 'salon_widgets.dart';
part 'salon_photos_hours.dart';

class SalonPage extends StatefulWidget {
  const SalonPage({super.key});

  @override
  State<SalonPage> createState() => _SalonPageState();
}

class _SalonPageState extends State<SalonPage> {
  static const _hairline = ReaColors.hairline;
  static const _accentInk = ReaColors.accentInk;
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
  late final FormDraft _draft;
  bool _draftChecked = false;

  @override
  void initState() {
    super.initState();
    _draft = FormDraft('salon', app(context).repository.uid);
    _resetHours();
    for (final controller in [name, address, lat, lng]) {
      controller.addListener(_markDirty);
    }
    _load();
  }

  @override
  void dispose() {
    _draft.dispose();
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
      if (!_draftChecked) {
        _draftChecked = true;
        await _restoreDraft();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        loading = false;
        loadError = friendlyError(error);
      });
    }
  }

  Map<String, dynamic> _snapshot() => {
    'enabled': enabled,
    'share': share,
    'name': name.text,
    'address': address.text,
    'lat': lat.text,
    'lng': lng.text,
    'photos': List<String>.from(_photos),
    'hours': hours,
  };

  Future<void> _restoreDraft() async {
    final draft = await _draft.read();
    if (draft == null || !mounted) return;
    applying = true;
    enabled = draft['enabled'] == true;
    share = draft['share'] == true;
    name.text = '${draft['name'] ?? ''}';
    address.text = '${draft['address'] ?? ''}';
    lat.text = '${draft['lat'] ?? ''}';
    lng.text = '${draft['lng'] ?? ''}';
    final photos = draft['photos'];
    if (photos is List) {
      _photos
        ..clear()
        ..addAll(photos.whereType<String>());
    }
    final savedHours = draft['hours'];
    if (savedHours is Map) {
      for (final entry in savedHours.entries) {
        final value = entry.value;
        if (!hours.containsKey(entry.key) || value is! Map) continue;
        hours['${entry.key}'] = {
          'open': value['open'] == true,
          'start': '${value['start'] ?? '09:00'}',
          'end': '${value['end'] ?? '18:00'}',
        };
      }
    }
    applying = false;
    setState(() => dirty = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          tr('Vos modifications non enregistrées ont été restaurées.'),
        ),
        action: SnackBarAction(
          label: tr('Annuler'),
          onPressed: () async {
            await _draft.clear();
            if (mounted) await _load();
          },
        ),
      ),
    );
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
      unawaited(_draft.clear());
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
    unawaited(_draft.clear());
    allowPop = true;
    dirty = false;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (dirty && !saving && !allowPop) _draft.schedule(_snapshot);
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
                child: RefreshIndicator(
                  color: ReaColors.black,
                  backgroundColor: ReaColors.yellow,
                  // Pas d'actualisation pendant une saisie : elle écraserait les
                  // modifications non enregistrées.
                  notificationPredicate: (n) => n.depth == 0 && !dirty,
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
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
                            fontSize: 12,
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
                                    lat.text = point.latitude.toStringAsFixed(
                                      6,
                                    );
                                    lng.text = point.longitude.toStringAsFixed(
                                      6,
                                    );
                                    dirty = true;
                                    coordinatesError = null;
                                  });
                                },
                              ),
                              if (coordinatesError != null)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    8,
                                    4,
                                    8,
                                    0,
                                  ),
                                  child: Text(
                                    coordinatesError!,
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 12,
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
                                        ? ReaColors.darkTextSoft
                                        : ReaColors.textMuted,
                                  ),
                                ),
                                iconColor: ReaColors.yellow,
                                collapsedIconColor: isDark
                                    ? ReaColors.textSubtle
                                    : ReaColors.textSubtle,
                                children: [
                                  if (MediaQuery.textScalerOf(context)
                                          .scale(1) >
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
                                ? ReaColors.textSubtle
                                : ReaColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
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
      fontSize: 11,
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
