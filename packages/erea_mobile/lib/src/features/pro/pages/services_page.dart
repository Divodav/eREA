import 'package:flutter/material.dart';

import '../../../controller.dart';
import '../../../domain.dart';
import '../../../ui.dart';

class ServicesPage extends StatefulWidget {
  const ServicesPage({super.key});

  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  static const _hairline = Color(0xFFE8E4DA);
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
  bool _saving = false;
  bool _dirty = false;
  bool _allowPop = false;
  bool _applying = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    final active = app(context).state.professional?['active_currency'];
    currency = active == 'USD' ? 'USD' : 'CDF';
    for (final entry in _values.entries) {
      entry.value.addListener(_onPriceChanged);
    }
    _load();
  }

  @override
  void dispose() {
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
        _dirty = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = friendlyError(error);
      });
    }
  }

  Future<void> _changeCurrency(String next) async {
    if (next == currency || _loading || _saving) return;
    if (_dirty) {
      final confirmed = await confirm(
        context,
        'Changer de devise ?',
        'Vos modifications non enregistrées seront perdues.',
        action: 'Changer',
      );
      if (!confirmed || !mounted) return;
    }

    _applying = true;
    _selected.clear();
    final prices = _saved[next] ?? {};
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
      currency = next;
      _dirty = false;
    });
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
    for (final entry in _saved.entries) {
      if (entry.key == currency) continue;
      for (final price in entry.value.entries) {
        rows.add({
          'service_type': price.key,
          'currency': entry.key,
          'base_price': price.value,
        });
      }
    }
    for (final service in _services) {
      if (!_selected.contains(service.$1)) continue;
      final price = num.tryParse(
        _values[service.$1]!.text.trim().replaceAll(',', '.'),
      );
      if (price == null) return;
      rows.add({
        'service_type': service.$1,
        'currency': currency,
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
    _allowPop = true;
    _dirty = false;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  Widget build(BuildContext context) {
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
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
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
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    Text(
                      tr('Vos prix, sans conversion automatique.'),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFFA1A1AA)
                            : ReaColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _CurrencyCard(
                      currency: currency,
                      activeCount: _selected.length,
                      isDark: isDark,
                      onChanged: _changeCurrency,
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
                          fontSize: 10.5,
                          color: isDark
                              ? ReaColors.yellow
                              : const Color(0xFF7A5200),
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
                        onToggle: (active) =>
                            _toggleService(service.$1, active),
                      ),
                      const SizedBox(height: 9),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      tr(
                        'Ces tarifs s’appliquent aux demandes à domicile et en salon.',
                      ),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10.5,
                        height: 1.4,
                        color: isDark
                            ? const Color(0xFF71717A)
                            : ReaColors.textSubtle,
                      ),
                    ),
                  ],
                ),
              ),
        bottom: _loading || _loadError != null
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
  final ValueChanged<String> onChanged;

  const _CurrencyCard({
    required this.currency,
    required this.activeCount,
    required this.isDark,
    required this.onChanged,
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
              for (var i = 0; i < 2; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _CurrencyOption(
                    code: i == 0 ? 'CDF' : 'USD',
                    selected: currency == (i == 0 ? 'CDF' : 'USD'),
                    isDark: isDark,
                    onTap: () => onChanged(i == 0 ? 'CDF' : 'USD'),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 9),
          Text(
            activeCount == 1
                ? '1 ${tr('service actif')} · $currency'
                : '$activeCount ${tr('services actifs')} · $currency',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10.5,
              color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrencyOption extends StatelessWidget {
  final String code;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _CurrencyOption({
    required this.code,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? ReaColors.yellow
              : (isDark ? const Color(0xFF26262B) : ReaColors.grey),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          code,
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: selected
                ? ReaColors.black
                : (isDark ? ReaColors.white : ReaColors.black),
          ),
        ),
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
                fontSize: 10.5,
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
                  color: isDark ? ReaColors.yellow : const Color(0xFF7A5200),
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
                  fontSize: 10,
                  color: isDark
                      ? const Color(0xFF71717A)
                      : ReaColors.textSubtle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
