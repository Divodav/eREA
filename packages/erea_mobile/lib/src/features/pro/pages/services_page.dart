import 'dart:async';

import 'package:flutter/material.dart';

import '../../../controller.dart';
import '../../../core/form_draft.dart';
import '../../../domain.dart';
import '../../../ui.dart';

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

  final _formKey = GlobalKey<FormState>();
  final _values = {
    for (final service in _services) service.$1: TextEditingController(),
  };
  final _selected = <String>{};
  final _saved = <String, Map<String, double>>{};

  late String currency;
  bool _loading = true;
  bool _hasLoaded = false;
  bool _saving = false;
  bool _dirty = false;
  bool _allowPop = false;
  bool _applying = false;
  String? _loadError;
  late final FormDraft _draft;
  bool _draftChecked = false;

  @override
  void initState() {
    super.initState();
    _draft = FormDraft('services', app(context).repository.uid);
    currency = 'CDF';
    for (final entry in _values.entries) {
      entry.value.addListener(_onPriceChanged);
    }
    _load();
  }

  @override
  void dispose() {
    _draft.dispose();
    for (final controller in _values.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onPriceChanged() {
    if (_applying || !mounted) return;
    if (!_dirty) setState(() => _dirty = true);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final rows = await app(context).repository.rows(
        'pro_services',
        field: 'pro_id',
        value: app(context).repository.uid,
      );
      if (!mounted) return;

      _saved.clear();
      for (final row in rows) {
        if (row['is_active'] != true) continue;
        final service = '${row['service_type']}';
        final code = '${row['currency']}';
        if (!_values.containsKey(service)) continue;
        _saved.putIfAbsent(code, () => {})[service] = _number(
          row['base_price'],
        );
      }

      _applying = true;
      _selected.clear();
      final prices = _saved[currency] ?? {};
      for (final service in _services) {
        final value = prices[service.$1];
        if (value == null) {
          _values[service.$1]!.clear();
        } else {
          _selected.add(service.$1);
          _values[service.$1]!.text = _priceText(value);
        }
      }
      _applying = false;

      setState(() {
        _loading = false;
        _hasLoaded = true;
        _dirty = false;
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

  Map<String, dynamic> _snapshot() => {
    'selected': _selected.toList(),
    'prices': {
      for (final entry in _values.entries) entry.key: entry.value.text,
    },
  };

  Future<void> _restoreDraft() async {
    final draft = await _draft.read();
    if (draft == null || !mounted) return;
    final selected = draft['selected'];
    final prices = draft['prices'];
    if (selected is! List || prices is! Map) return;
    _applying = true;
    _selected
      ..clear()
      ..addAll(selected.whereType<String>().where(_values.containsKey));
    for (final entry in _values.entries) {
      final text = prices[entry.key];
      if (text is String) entry.value.text = text;
    }
    _applying = false;
    setState(() => _dirty = true);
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
    if (_saving) return;
    setState(() {
      if (active) {
        _selected.add(service);
      } else {
        _selected.remove(service);
      }
      _dirty = true;
    });
  }

  String? _validatePrice(String? value, String service) {
    if (!_selected.contains(service)) return null;
    final parsed = num.tryParse((value ?? '').trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) {
      return tr('Indiquez un prix valide.');
    }
    if (parsed > 10000000) {
      return tr('Le prix ne peut pas dépasser 10 000 000.');
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving || _selected.isEmpty) return;
    if (app(context).state.currentOrder != null) return;
    if (!_formKey.currentState!.validate()) return;

    final rows = <Json>[];
    for (final service in _services) {
      if (!_selected.contains(service.$1)) continue;
      final price = num.tryParse(
        _values[service.$1]!.text.trim().replaceAll(',', '.'),
      );
      if (price == null) return;
      rows.add({
        'service_type': service.$1,
        'currency': 'CDF',
        'base_price': price,
      });
    }

    setState(() => _saving = true);
    final ok = await app(context).perform(() async {
      await app(context).repository.rpc('save_services', {'p_services': rows});
      return true;
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok == true) {
      _saved[currency] = {
        for (final service in _selected)
          service: _number(_values[service]!.text),
      };
      _dirty = false;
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
      'Vos modifications de tarifs seront perdues.',
      action: 'Quitter',
    );
    if (!leave || !mounted) return;
    unawaited(_draft.clear());
    _allowPop = true;
    _dirty = false;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_dirty && !_saving && !_allowPop) _draft.schedule(_snapshot);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasMission = app(context).state.currentOrder != null;
    final canSave =
        !_loading && !_saving && !hasMission && _selected.isNotEmpty;

    return PopScope(
      canPop: !_dirty || _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmLeave();
      },
      child: Screen(
        'Services & tarifs',
        child: _loading
            ? _hasLoaded
                  ? _servicesForm(isDark: isDark, hasMission: hasMission)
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
            : _servicesForm(isDark: isDark, hasMission: hasMission),
        bottom: !_hasLoaded && (_loading || _loadError != null)
            ? null
            : ReaButton(
                label: hasMission
                    ? tr('Mission en cours')
                    : tr('Enregistrer les tarifs'),
                icon: Icons.check_rounded,
                isLoading: _saving,
                onPressed: canSave ? _save : null,
              ),
      ),
    );
  }

  Widget _servicesForm({
    required bool isDark,
    required bool hasMission,
  }) => Form(
    key: _formKey,
    child: RefreshIndicator(
      color: ReaColors.black,
      backgroundColor: ReaColors.yellow,
      // Pas d'actualisation pendant une saisie : elle écraserait les
      // modifications non enregistrées.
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
            tr('Vos prix, sans conversion automatique.'),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: isDark ? ReaColors.darkTextMuted : ReaColors.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          _CurrencyCard(
            currency: currency,
            activeCount: _selected.length,
            isDark: isDark,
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
              currency: currency,
              active: _selected.contains(service.$1),
              controller: _values[service.$1]!,
              isDark: isDark,
              validator: (value) => _validatePrice(value, service.$1),
              onToggle: (active) => _toggleService(service.$1, active),
            ),
            const SizedBox(height: 9),
          ],
          const SizedBox(height: 8),
          Text(
            tr('Ces tarifs s’appliquent aux demandes à domicile et en salon.'),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.4,
              color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
            ),
          ),
        ],
      ),
    ),
  );

  static double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  static String _priceText(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
}

class _CurrencyCard extends StatelessWidget {
  final String currency;
  final int activeCount;
  final bool isDark;
  const _CurrencyCard({
    required this.currency,
    required this.activeCount,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : _ServicesPageState._hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.payments_outlined, size: 16),
              const SizedBox(width: 8),
              Text(
                'CDF',
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: isDark ? ReaColors.white : ReaColors.black,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            activeCount == 1
                ? '1 ${tr('service actif')} · $currency'
                : '$activeCount ${tr('services actifs')} · $currency',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: isDark ? ReaColors.textSubtle : ReaColors.textMuted,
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
                'Les tarifs ne peuvent pas être modifiés pendant une mission.',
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
  final String currency;
  final bool active;
  final TextEditingController controller;
  final bool isDark;
  final String? Function(String?) validator;
  final ValueChanged<bool> onToggle;

  const _ServiceCard({
    required this.service,
    required this.icon,
    required this.currency,
    required this.active,
    required this.controller,
    required this.isDark,
    required this.validator,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 0),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active
              ? ReaColors.yellow.withValues(alpha: isDark ? 0.45 : 0.6)
              : (isDark ? ReaColors.darkBorder : _ServicesPageState._hairline),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                child: Text(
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
              ),
              Switch(
                value: active,
                onChanged: onToggle,
                activeThumbColor: ReaColors.yellow,
                activeTrackColor: ReaColors.yellow.withValues(alpha: 0.35),
              ),
            ],
          ),
          if (active)
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 4),
              child: Field(
                'Prix de base · $currency',
                controller,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
                icon: Icons.payments_outlined,
                validator: validator,
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(left: 41, bottom: 11),
              child: Text(
                tr('Service désactivé'),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
