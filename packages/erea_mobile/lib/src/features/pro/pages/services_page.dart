import 'dart:async';

import 'package:flutter/material.dart';

import '../../../controller.dart';
import '../../../core/form_draft.dart';
import '../../../domain.dart';
import '../../../ui.dart';

/// « Mes services » : le pro choisit les prestations qu'il propose.
///
/// Le tarif de chaque prestation est unique, fixé par eREA dans la console
/// d'administration (table `service_tariffs`). Le pro le voit ici en lecture
/// seule ; le serveur l'applique à chaque devis, quel que soit ce que l'app
/// envoie.
class ServicesPage extends StatefulWidget {
  const ServicesPage({super.key});

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  static const _hairline = ReaColors.hairline;
  static const _services = [
    ('coiffure_homme', Icons.content_cut_rounded),
    ('nails', Icons.spa_outlined),
    ('makeup', Icons.brush_outlined),
  ];

  final _selected = <String>{};
  final _saved = <String>{};
  final _tariffs = <String, num>{};

  bool _loading = true;
  bool _hasLoaded = false;
  bool _saving = false;
  bool _allowPop = false;
  String? _loadError;
  late final FormDraft _draft;
  bool _draftChecked = false;

  bool get _dirty =>
      _selected.length != _saved.length || !_selected.containsAll(_saved);

  @override
  void initState() {
    super.initState();
    _draft = FormDraft('services', app(context).repository.uid);
    _load();
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final repository = app(context).repository;
      final results = await Future.wait([
        repository.rows('pro_services', field: 'pro_id', value: repository.uid),
        repository.rows('service_tariffs'),
      ]);
      if (!mounted) return;

      _saved.clear();
      for (final row in results[0]) {
        if (row['is_active'] != true || row['currency'] != 'CDF') continue;
        final service = '${row['service_type']}';
        if (_services.any((s) => s.$1 == service)) _saved.add(service);
      }
      _tariffs.clear();
      for (final row in results[1]) {
        final price = row['price_cdf'];
        final amount = price is num ? price : num.tryParse('$price');
        if (row['is_active'] == true && amount != null) {
          _tariffs['${row['service_type']}'] = amount;
        }
      }
      _selected
        ..clear()
        ..addAll(_saved.where(_tariffs.containsKey));

      setState(() {
        _loading = false;
        _hasLoaded = true;
      });
      if (!_draftChecked) {
        _draftChecked = true;
        await _restoreDraft();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = friendlyError(error);
      });
    }
  }

  Map<String, dynamic> _snapshot() => {'selected': _selected.toList()};

  Future<void> _restoreDraft() async {
    final draft = await _draft.read();
    if (draft == null || !mounted) return;
    final selected = draft['selected'];
    if (selected is! List) return;
    final restored = selected.whereType<String>().where(_tariffs.containsKey);
    setState(
      () => _selected
        ..clear()
        ..addAll(restored),
    );
    if (!_dirty) return;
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

  void _toggleService(String service, bool active) {
    if (_saving || !_tariffs.containsKey(service)) return;
    setState(() {
      if (active) {
        _selected.add(service);
      } else {
        _selected.remove(service);
      }
    });
  }

  Future<void> _save() async {
    if (_saving || _selected.isEmpty) return;
    if (app(context).state.currentOrder != null) return;

    // Seul le choix des prestations part au serveur : le tarif est celui
    // fixé par eREA.
    final rows = <Json>[
      for (final service in _services)
        if (_selected.contains(service.$1))
          {'service_type': service.$1, 'currency': 'CDF'},
    ];

    setState(() => _saving = true);
    final ok = await app(context).perform(() async {
      await app(context).repository.rpc('save_services', {'p_services': rows});
      return true;
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok == true) {
      _saved
        ..clear()
        ..addAll(_selected);
      _allowPop = true;
      unawaited(_draft.clear());
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  Future<void> _confirmLeave() async {
    if (_saving) return;
    final leave = await confirm(
      context,
      'Quitter sans enregistrer ?',
      'Vos changements de prestations seront perdus.',
      action: 'Quitter',
    );
    if (!leave || !mounted) return;
    unawaited(_draft.clear());
    _allowPop = true;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_dirty && !_saving && !_allowPop && _hasLoaded) {
      _draft.schedule(_snapshot);
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasMission = app(context).state.currentOrder != null;
    final canSave =
        !_loading && !_saving && !hasMission && _selected.isNotEmpty;

    return PopScope(
      canPop: !_dirty || _allowPop || !_hasLoaded,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmLeave();
      },
      child: Screen(
        'Mes services',
        child: _loading
            ? _hasLoaded
                  ? _servicesList(isDark: isDark, hasMission: hasMission)
                  : const ReaSkeletonForm(fieldCount: 3)
            : _loadError != null && !_hasLoaded
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Info(
                    'Services indisponibles',
                    _loadError!,
                    action: ActionButton('Réessayer', onPressed: _load),
                  ),
                ],
              )
            : _servicesList(isDark: isDark, hasMission: hasMission),
        bottom: !_hasLoaded && (_loading || _loadError != null)
            ? null
            : ReaButton(
                label: hasMission
                    ? tr('Mission en cours')
                    : tr('Enregistrer mes services'),
                icon: Icons.check_rounded,
                isLoading: _saving,
                onPressed: canSave ? _save : null,
              ),
      ),
    );
  }

  Widget _servicesList({required bool isDark, required bool hasMission}) {
    final muted = isDark ? ReaColors.darkTextMuted : ReaColors.textMuted;
    return RefreshIndicator(
      color: ReaColors.black,
      backgroundColor: ReaColors.yellow,
      notificationPredicate: (n) => n.depth == 0 && !_dirty && !_saving,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          if (_loading) ...[
            const LinearProgressIndicator(minHeight: 2),
            const SizedBox(height: 10),
          ],
          if (_loadError != null) ...[
            Info(
              'Actualisation impossible',
              _loadError!,
              action: ActionButton('Réessayer', onPressed: _load),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            tr(
              'Choisissez les prestations que vous proposez. Le tarif de chaque prestation est fixé par eREA, identique pour tous les professionnels.',
            ),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              height: 1.4,
              color: muted,
            ),
          ),
          if (hasMission) ...[
            const SizedBox(height: 12),
            _MissionWarning(isDark: isDark),
          ],
          if (_dirty) ...[
            const SizedBox(height: 10),
            Text(
              tr('Modifications non enregistrées'),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: isDark ? ReaColors.yellow : ReaColors.accentInk,
              ),
            ),
          ],
          const SizedBox(height: 14),
          for (final service in _services) ...[
            _ServiceCard(
              service: service.$1,
              icon: service.$2,
              tariff: _tariffs[service.$1],
              active: _selected.contains(service.$1),
              isDark: isDark,
              onToggle: hasMission
                  ? null
                  : (active) => _toggleService(service.$1, active),
            ),
            const SizedBox(height: 9),
          ],
          const SizedBox(height: 8),
          Text(
            tr(
              'Le client paie ce tarif, plus le déplacement et la majoration de nuit éventuelle.',
            ),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.4,
              color: ReaColors.textSubtle,
            ),
          ),
        ],
      ),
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
              tr(
                'Vos services ne peuvent pas être modifiés pendant une mission.',
              ),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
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

class _ServiceCard extends StatelessWidget {
  final String service;
  final IconData icon;
  final num? tariff;
  final bool active;
  final bool isDark;
  final ValueChanged<bool>? onToggle;

  const _ServiceCard({
    required this.service,
    required this.icon,
    required this.tariff,
    required this.active,
    required this.isDark,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final available = tariff != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active
              ? ReaColors.yellow.withValues(alpha: isDark ? 0.45 : 0.6)
              : (isDark ? ReaColors.darkBorder : _ServicesPageState._hairline),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: ReaColors.yellow.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              icon,
              size: 17,
              color: isDark ? ReaColors.yellow : ReaColors.accentInk,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(serviceName(service)),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  available
                      ? '${tr('Tarif eREA')} · ${money(tariff)}'
                      : tr('Indisponible pour le moment'),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? ReaColors.textSubtle : ReaColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: active,
            onChanged: available ? onToggle : null,
            activeThumbColor: ReaColors.yellow,
            activeTrackColor: ReaColors.yellow.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}
