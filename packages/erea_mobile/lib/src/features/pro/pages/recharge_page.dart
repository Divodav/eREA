import 'dart:async';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../controller.dart';
import '../../../domain.dart';
import '../../../ui.dart';

const _rechargeHairline = Color(0xFFE8E4DA);

class RechargePage extends StatefulWidget {
  final double? minimum;
  final String? initialPhone;
  final String? initialOperator;

  const RechargePage({
    super.key,
    this.minimum,
    this.initialPhone,
    this.initialOperator,
  });

  String get currency => 'CDF';

  @override
  State<RechargePage> createState() => _RechargePageState();
}

class _RechargePageState extends State<RechargePage> {
  final _formKey = GlobalKey<FormState>();
  final amount = TextEditingController();
  final telephone = TextEditingController();
  String operator = 'mpesa';
  late String requestId;
  bool _submitting = false;

  static const _operators = [
    ('mpesa', 'M-Pesa', 'Vodacom RDC', Color(0xFFE60000)),
    ('orange', 'Orange Money', 'Orange RDC', Color(0xFFFF7900)),
    ('airtel', 'Airtel Money', 'Airtel RDC', Color(0xFFE40000)),
    ('afrimoney', 'Afrimoney', 'Africell RDC', Color(0xFF7B2CBF)),
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.minimum ?? 15000;
    amount.text = initial == initial.roundToDouble()
        ? initial.toInt().toString()
        : initial.toString();
    telephone.text =
        widget.initialPhone ??
        app(context).state.profile?['phone_number'] ??
        '';
    if (_operators.any((entry) => entry.$1 == widget.initialOperator)) {
      operator = widget.initialOperator!;
    }
    requestId = const Uuid().v4();
    amount.addListener(_onFormChanged);
    telephone.addListener(_onFormChanged);
  }

  @override
  void dispose() {
    amount.dispose();
    telephone.dispose();
    super.dispose();
  }

  void _onFormChanged() {
    if (!mounted) return;
    setState(() => requestId = const Uuid().v4());
  }

  double? get _amountValue {
    final value = num.tryParse(amount.text.trim().replaceAll(',', '.'));
    return value == null ? null : value.toDouble();
  }

  List<String> get _presets => ['15000', '25000', '50000', '100000'];

  double get _balance {
    final wallet = app(context).state.wallets
        .where((w) => w['currency'] == widget.currency)
        .firstOrNull;
    final value = wallet?['balance'];
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_submitting) {
      return Screen(
        'Envoi du paiement',
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: ReaColors.yellow),
                const SizedBox(height: 22),
                Text(
                  tr('Envoi de votre demande Mobile Money…'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  tr(
                    'Le suivi de cette tentative et sa référence s’afficheront dès que la demande sera créée. Gardez votre téléphone à proximité.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    height: 1.45,
                    color: isDark
                        ? const Color(0xFFD4D4D8)
                        : ReaColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final balance = _balance;
    final parsedAmount = _amountValue ?? 0;
    final futureBalance = balance + parsedAmount;

    return Screen(
      'Recharger le wallet',
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 118),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? ReaColors.darkCard : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark ? ReaColors.darkBorder : _rechargeHairline,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _BalanceColumn(
                      label: 'SOLDE ACTUEL',
                      amount: balance,
                      currency: widget.currency,
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _BalanceColumn(
                      label: 'APRÈS RECHARGE',
                      amount: futureBalance,
                      currency: widget.currency,
                      isDark: isDark,
                      highlight: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _sectionTitle('MONTANT', isDark),
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              decoration: BoxDecoration(
                color: isDark ? ReaColors.darkCard : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark ? ReaColors.darkBorder : _rechargeHairline,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Field(
                    'Montant à ajouter',
                    amount,
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    icon: Icons.payments_outlined,
                    validator: (value) {
                      final parsed = num.tryParse(
                        (value ?? '').trim().replaceAll(',', '.'),
                      );
                      return parsed == null || parsed <= 0
                          ? tr('Indiquez un montant valide.')
                          : null;
                    },
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _presets.map((preset) {
                      final selected = amount.text.trim() == preset;
                      return InkWell(
                        onTap: () {
                          amount.text = preset;
                          setState(() => requestId = const Uuid().v4());
                        },
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? ReaColors.yellow
                                : (isDark
                                      ? const Color(0xFF26262B)
                                      : ReaColors.grey),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Text(
                            money(num.parse(preset), widget.currency),
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? ReaColors.black
                                  : (isDark
                                        ? ReaColors.white
                                        : ReaColors.black),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _sectionTitle('OPÉRATEUR', isDark),
            const SizedBox(height: 9),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = (constraints.maxWidth - 10) / 2;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _operators.map((op) {
                    final selected = operator == op.$1;
                    return SizedBox(
                      width: width,
                      child: _OperatorCard(
                        name: op.$2,
                        subtitle: op.$3,
                        color: op.$4,
                        selected: selected,
                        isDark: isDark,
                        onTap: () {
                          setState(() {
                            operator = op.$1;
                            requestId = const Uuid().v4();
                          });
                        },
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 20),
            _sectionTitle('NUMÉRO À DÉBITER', isDark),
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 2),
              decoration: BoxDecoration(
                color: isDark ? ReaColors.darkCard : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark ? ReaColors.darkBorder : _rechargeHairline,
                ),
              ),
              child: Field(
                'Numéro Mobile Money',
                telephone,
                keyboard: TextInputType.phone,
                icon: Icons.phone_android_outlined,
                hint: '+243 81 000 0000',
                validator: (value) {
                  try {
                    phone(value ?? '');
                    return null;
                  } catch (error) {
                    return friendlyError(error);
                  }
                },
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: ReaColors.yellow.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: ReaColors.yellow.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    color: ReaColors.yellow,
                    size: 18,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      tr(
                        'Vous recevrez une demande de confirmation sur votre téléphone. Votre PIN Mobile Money ne doit jamais être saisi dans eREA.',
                      ),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        height: 1.4,
                        color: isDark
                            ? const Color(0xFFD4D4D8)
                            : ReaColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottom: ReaButton(
        label: tr('Continuer'),
        icon: Icons.arrow_forward_rounded,
        isLoading: _submitting,
        onPressed: _submitting ? null : _continue,
      ),
    );
  }

  Widget _sectionTitle(String title, bool isDark) {
    return Text(
      tr(title),
      style: TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 10,
        fontWeight: FontWeight.w800,
        letterSpacing: 1,
        color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
      ),
    );
  }

  Future<void> _continue() async {
    if (!_formKey.currentState!.validate()) return;
    final parsed = _amountValue;
    if (parsed == null || parsed <= 0) return;
    final normalizedPhone = phone(telephone.text.trim());
    final operatorLabel = _operators.firstWhere((op) => op.$1 == operator).$2;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _RechargeConfirmation(
        currency: widget.currency,
        amount: parsed,
        operator: operatorLabel,
        phone: normalizedPhone,
        balance: _balance,
        isDark: Theme.of(context).brightness == Brightness.dark,
      ),
    );
    if (confirmed != true || !mounted) return;
    await _pay(parsed, normalizedPhone);
  }

  Future<void> _pay(double parsed, String normalizedPhone) async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _submitting = true);
    final result = await app(context).perform(
      () => app(context).repository.edge('process-recharge', {
        'amount': parsed,
        'currency': widget.currency,
        'phone': normalizedPhone,
        'operator': operator,
        'idempotency_key': requestId,
      }),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (result is Map && result['id'] != null) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => RechargeResultPage(
            '${result['id']}',
            existingAttempt: result['reused_existing'] == true,
          ),
        ),
      );
    }
  }
}

class _BalanceColumn extends StatelessWidget {
  final String label;
  final double amount;
  final String currency;
  final bool isDark;
  final bool highlight;

  const _BalanceColumn({
    required this.label,
    required this.amount,
    required this.currency,
    required this.isDark,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(label),
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            money(amount, currency),
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: highlight ? 17 : 15,
              fontWeight: FontWeight.w800,
              color: highlight
                  ? ReaColors.yellow
                  : (isDark ? ReaColors.white : ReaColors.black),
            ),
          ),
        ),
      ],
    );
  }
}

class _OperatorCard extends StatelessWidget {
  final String name;
  final String subtitle;
  final Color color;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _OperatorCard({
    required this.name,
    required this.subtitle,
    required this.color,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? ReaColors.yellow.withValues(alpha: isDark ? 0.12 : 0.16)
          : (isDark ? ReaColors.darkCard : Colors.white),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 66),
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? ReaColors.yellow
                  : (isDark ? ReaColors.darkBorder : _rechargeHairline),
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark ? ReaColors.white : ReaColors.black,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        color: isDark
                            ? ReaColors.textSubtle
                            : ReaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 15,
                  color: ReaColors.yellow,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RechargeConfirmation extends StatelessWidget {
  final String currency;
  final double amount;
  final String operator;
  final String phone;
  final double balance;
  final bool isDark;

  const _RechargeConfirmation({
    required this.currency,
    required this.amount,
    required this.operator,
    required this.phone,
    required this.balance,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('Confirmer la recharge'),
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              tr('Vérifiez les informations avant de lancer le paiement.'),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: ReaColors.yellow.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: ReaColors.yellow.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                children: [
                  _ConfirmRow(
                    label: 'Montant',
                    value: money(amount, currency),
                    isDark: isDark,
                  ),
                  _ConfirmRow(
                    label: 'Opérateur',
                    value: operator,
                    isDark: isDark,
                  ),
                  _ConfirmRow(label: 'Numéro', value: phone, isDark: isDark),
                  Divider(
                    height: 20,
                    color: isDark ? ReaColors.darkBorder : _rechargeHairline,
                  ),
                  _ConfirmRow(
                    label: 'Nouveau solde',
                    value: money(balance + amount, currency),
                    isDark: isDark,
                    strong: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              tr(
                'Vous recevrez une demande de confirmation sur votre téléphone.',
              ),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.4,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
            ),
            const SizedBox(height: 18),
            ReaButton(
              label: tr('Confirmer le paiement'),
              icon: Icons.lock_open_rounded,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: 2),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(tr('Annuler')),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfirmRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;
  final bool strong;

  const _ConfirmRow({
    required this.label,
    required this.value,
    required this.isDark,
    this.strong = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              tr(label),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: strong ? 14 : 12,
                fontWeight: FontWeight.w700,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RechargeResultPage extends StatefulWidget {
  final String id;
  final bool existingAttempt;
  const RechargeResultPage(this.id, {super.key, this.existingAttempt = false});

  @override
  State<RechargeResultPage> createState() => _RechargeResultPageState();
}

class _RechargeResultPageState extends State<RechargeResultPage> {
  late Future<List<Json>> _future;
  Json? _previousRequest;
  Timer? _timer;
  Timer? _reconcileTimer;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (mounted) _reload();
    });
    _reconcileTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      unawaited(_reconcileIfPending());
    });
  }

  void _load() {
    _future = app(context).repository
        .rows('recharge_requests', field: 'id', value: widget.id, limit: 1);
  }

  void _reload() {
    setState(_load);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _reconcileTimer?.cancel();
    super.dispose();
  }

  Future<void> _reconcileIfPending() async {
    if (!mounted || _checking) return;
    try {
      final rows = await _future;
      final request = rows.firstOrNull;
      final status = request?['status'];
      final createdAt = DateTime.tryParse('${request?['created_at']}');
      final rolloutStart = DateTime.utc(2026, 11, 23);
      if ((status == 'pending' || status == 'unknown') &&
          request?['flexpaie_reference'] != null &&
          createdAt != null &&
          !createdAt.isBefore(rolloutStart)) {
        await _checkNow();
      }
    } catch (_) {
      // The visible refresh/error state remains available; the next interval retries.
    }
  }

  Future<void> _checkNow() async {
    setState(() => _checking = true);
    await app(context).perform(
      () =>
          app(context).repository.edge('reconcile-recharge', {'id': widget.id}),
    );
    if (!mounted) return;
    setState(() {
      _checking = false;
      _load();
    });
  }

  void _support() {
    final configured = app(context).state.settings?['support_phone']
        ?.toString();
    final number = (configured == null || configured.isEmpty)
        ? '+243817947605'
        : configured;
    contact(context, number);
  }

  Future<void> _startNewAttempt(Json request) async {
    final amount = num.tryParse('${request['amount']}')?.toDouble() ?? 15000;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Relancer la recharge ?')),
        content: Text(
          tr(
            'La recharge précédente est encore en attente ou sa réponse est incertaine. Si votre compte Mobile Money a déjà été débité, ou si cette demande aboutit plus tard, une nouvelle tentative peut entraîner un second débit. Elle enverra un nouveau push avec une référence différente. Vérifiez votre solde avant de continuer.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(tr('Annuler')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(tr('Envoyer un nouveau push')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final storedPhone = '${request['phone'] ?? ''}'.replaceFirst('+', '');
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => RechargePage(
          minimum: amount,
          initialPhone: storedPhone.isEmpty ? null : '+$storedPhone',
          initialOperator: '${request['operator'] ?? ''}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Screen(
      'Suivi de la tentative',
      child: FutureBuilder<List<Json>>(
        future: _future,
        builder: (context, snapshot) {
          final request = snapshot.data?.firstOrNull ?? _previousRequest;
          if (snapshot.connectionState != ConnectionState.done) {
            if (request != null) return _buildAttempt(context, request);
            return const ReaSkeletonForm(fieldCount: 3);
          }
          if (request == null) {
            if (snapshot.hasError) {
              return Info(
                'Vérification indisponible',
                friendlyError(snapshot.error!),
                action: ActionButton('Réessayer', onPressed: _reload),
              );
            }
            return Info(
              'Recharge introuvable',
              'Cette tentative n’est plus disponible. Actualisez son état ou contactez le support.',
              action: ActionButton('Réessayer', onPressed: _reload),
            );
          }
          _previousRequest = request;
          return _buildAttempt(
            context,
            request,
            refreshError: snapshot.hasError ? snapshot.error : null,
          );
        },
      ),
    );
  }

  Widget _buildAttempt(
    BuildContext context,
    Json request, {
    Object? refreshError,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = '${request['status']}';
    final isCdf = request['currency'] == 'CDF';
    final success = status == 'success';
    final failed = status == 'failed';
    final unknown = status == 'unknown';
    final color = success
        ? ReaColors.success
        : failed
        ? ReaColors.error
        : unknown
        ? ReaColors.warning
        : ReaColors.info;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        if (refreshError != null) ...[
          Info(
            'Actualisation impossible',
            friendlyError(refreshError),
            action: ActionButton('Réessayer', onPressed: _reload),
          ),
          const SizedBox(height: 12),
        ],
        if (widget.existingAttempt && !success && !failed) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ReaColors.warning.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: ReaColors.warning.withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              tr(
                'Cette recharge est encore en attente. Vous pouvez relancer depuis cet écran; si la première aboutit aussi, un second débit peut survenir.',
              ),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.4,
                color: isDark
                    ? const Color(0xFFFCD34D)
                    : const Color(0xFF92400E),
              ),
            ),
          ),
        ],
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: color.withValues(alpha: isDark ? 0.12 : 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  success
                      ? Icons.check_rounded
                      : failed
                      ? Icons.error_outline_rounded
                      : unknown
                      ? Icons.help_outline_rounded
                      : Icons.phone_android_rounded,
                  color: color,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(rechargeStatusName(status)),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: isDark ? ReaColors.white : ReaColors.black,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      !isCdf
                          ? (success
                                ? 'Cette demande antérieure a été traitée. Contactez le support pour son rapprochement.'
                                : 'Cette demande antérieure doit être vérifiée par le support. Ne relancez pas le paiement.')
                          : success
                          ? 'Votre wallet a été crédité en CDF.'
                          : safeCurrencyMessage(
                              request['message'] ??
                                  (failed
                                      ? 'Le paiement n’a pas abouti.'
                                      : unknown
                                      ? 'Nous vérifions votre paiement.'
                                      : 'Confirmez le paiement sur votre téléphone.'),
                            ),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        height: 1.4,
                        color: isDark
                            ? const Color(0xFFD4D4D8)
                            : ReaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? ReaColors.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark ? ReaColors.darkBorder : _rechargeHairline,
            ),
          ),
          child: Column(
            children: [
              _ResultRow(
                label: 'Montant',
                value: isCdf
                    ? money(request['amount'], 'CDF')
                    : 'À vérifier par le support',
                isDark: isDark,
              ),
              _ResultRow(
                label: 'Opérateur',
                value: operatorName('${request['operator']}'),
                isDark: isDark,
              ),
              _ResultRow(
                label: 'Numéro',
                value: displayPhone('${request['phone']}'),
                isDark: isDark,
              ),
              _ResultRow(
                label: 'Référence de cette tentative',
                value: '${request['reference'] ?? ''}',
                isDark: isDark,
              ),
              _ResultRow(
                label: 'Date',
                value: displayDate(request['created_at']),
                isDark: isDark,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (success)
          ReaButton(
            label: tr('Retour au wallet'),
            icon: Icons.account_balance_wallet_outlined,
            onPressed: () => Navigator.of(context).pop(),
          )
        else if (!isCdf) ...[
          TextButton.icon(
            onPressed: _support,
            icon: const Icon(Icons.support_agent_rounded, size: 17),
            label: Text(tr('Contacter le support')),
          ),
        ] else if (failed) ...[
          ReaButton(
            label: tr('Réessayer'),
            icon: Icons.refresh_rounded,
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const RechargePage()),
              );
            },
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(tr('Retour au wallet')),
          ),
        ] else ...[
          ReaButton(
            label: tr(_checking ? 'Vérification…' : 'Vérifier maintenant'),
            icon: Icons.refresh_rounded,
            isLoading: _checking,
            onPressed: _checking ? null : _checkNow,
          ),
          const SizedBox(height: 8),
          ReaButton(
            label: tr('Relancer la recharge'),
            icon: Icons.replay_rounded,
            isSecondary: true,
            onPressed: () => _startNewAttempt(request),
          ),
          if (unknown) ...[
            const SizedBox(height: 12),
            Text(
              tr(
                'Le résultat de la précédente recharge reste incertain. Une nouvelle tentative est possible, mais un second débit peut survenir si la première aboutit aussi.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.4,
                color: isDark
                    ? const Color(0xFFFCD34D)
                    : const Color(0xFF92400E),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            Text(
              tr(
                'Le statut sera actualisé automatiquement. Vous pouvez aussi vérifier maintenant.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.4,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
            ),
          ],
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _support,
            icon: const Icon(Icons.support_agent_rounded, size: 17),
            label: Text(tr('Contacter le support')),
          ),
        ],
      ],
    );
  }
}

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;

  const _ResultRow({
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              tr(label),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
