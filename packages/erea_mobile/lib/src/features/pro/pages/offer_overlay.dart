import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/audio_service.dart';
import '../../../domain.dart';
import '../../../ui.dart';
import '../../../order_page.dart';

class OfferOverlay extends StatefulWidget {
  final Json offer;
  const OfferOverlay(this.offer, {super.key});

  @override
  State<OfferOverlay> createState() => _OfferOverlayState();
}

class _OfferOverlayState extends State<OfferOverlay> {
  Timer? _timer;
  int _remaining = 0;
  String? _action;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
    EreaAudioService.play(EreaSound.newOffer);
  }

  @override
  void didUpdateWidget(covariant OfferOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ('${oldWidget.offer['id']}' != '${widget.offer['id']}') {
      _action = null;
      _error = null;
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _remaining = _secondsLeft();
    if (_remaining <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final left = _secondsLeft();
      setState(() => _remaining = left);
      if (left <= 10 && left > 0 && left % 2 == 0) {
        EreaAudioService.play(EreaSound.countdown);
      }
      if (left <= 0) _timer?.cancel();
    });
  }

  int _secondsLeft() {
    final expiry = DateTime.tryParse('${widget.offer['expires_at']}');
    if (expiry == null) return 0;
    final seconds = expiry.difference(DateTime.now()).inSeconds;
    return seconds < 0 ? 0 : seconds;
  }

  bool get _expired => _remaining <= 0;

  Future<void> _respond(bool accept) async {
    if (_action != null || _expired) return;
    setState(() {
      _action = accept ? 'accept' : 'refuse';
      _error = null;
    });

    var completed = false;
    final result = await app(context).perform(() async {
      final response = await app(context).repository.rpc('respond_offer', {
        'p_offer': widget.offer['id'],
        'p_accept': accept,
      });
      completed = true;
      return response;
    });
    if (!mounted) return;

    if (!completed) {
      setState(() {
        _action = null;
        _error =
            app(context).state.error ??
            tr('Impossible de répondre à cette demande.');
      });
      return;
    }

    setState(() => _action = null);
    if (accept && result is String) {
      open(context, OrderPage(result));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final service = '${widget.offer['service_type']}';
    final mode = widget.offer['travel_option'] == 'pro_moves'
        ? 'À domicile'
        : 'Au salon';
    final amount = _number(widget.offer['amount']);
    final snapshotRate = widget.offer['commission_rate'];
    final snapshotCommission = widget.offer['commission_amount'];
    final rate = snapshotRate is num
        ? snapshotRate.toDouble()
        : _number(app(context).state.settings?['commission_rate']);
    final commission = snapshotCommission is num
        ? snapshotCommission.toDouble()
        : amount * rate;
    final net = amount - commission;
    final rateLabel = (rate * 100)
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'\.?0+$'), '')
        .replaceAll('.', ',');
    final distance = _distance(widget.offer['distance_km']);

    return Material(
      color: Colors.black.withValues(alpha: 0.82),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark ? ReaColors.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: ReaColors.yellow.withValues(alpha: 0.55),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: ReaColors.yellow.withValues(alpha: 0.12),
                      blurRadius: 32,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr('NOUVELLE DEMANDE'),
                            style: TextStyle(
                              fontFamily: 'Montserrat',
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                              color: isDark
                                  ? ReaColors.yellow
                                  : const Color(0xFF7A5200),
                            ),
                          ),
                        ),
                        _TimerPill(remaining: _remaining, expired: _expired),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr(
                        _expired
                            ? 'Demande expirée'
                            : 'Une prestation vous attend',
                      ),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 21,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: isDark ? ReaColors.white : ReaColors.black,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tr(
                        _expired
                            ? 'Cette demande n’est plus disponible.'
                            : 'Répondez avant la fin du compte à rebours.',
                      ),
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : ReaColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF26262B)
                            : const Color(0xFFF7F4EC),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: ReaColors.yellow.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(
                              _serviceIcon(service),
                              color: isDark
                                  ? ReaColors.yellow
                                  : const Color(0xFF7A5200),
                              size: 21,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tr(serviceName(service)),
                                  style: TextStyle(
                                    fontFamily: 'Montserrat',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? ReaColors.white
                                        : ReaColors.black,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$mode${distance == null ? '' : ' · $distance'}',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 10.5,
                                    color: isDark
                                        ? const Color(0xFF9CA3AF)
                                        : ReaColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF26262B)
                            : const Color(0xFFF7F4EC),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          _MoneyRow(
                            label: 'Montant client',
                            value: money(amount, widget.offer['currency']),
                            isDark: isDark,
                            strong: true,
                          ),
                          const SizedBox(height: 7),
                          _MoneyRow(
                            label: 'Commission eREA · $rateLabel %',
                            value:
                                '−${money(commission, widget.offer['currency'])}',
                            isDark: isDark,
                          ),
                          const SizedBox(height: 7),
                          _MoneyRow(
                            label: 'Net estimé après commission',
                            value: money(net, widget.offer['currency']),
                            isDark: isDark,
                            highlight: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 11),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: isDark
                              ? const Color(0xFF71717A)
                              : ReaColors.textSubtle,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            tr(
                              'L’adresse exacte sera affichée après acceptation.',
                            ),
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              height: 1.35,
                              color: isDark
                                  ? const Color(0xFF71717A)
                                  : ReaColors.textSubtle,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10.5,
                          height: 1.35,
                          color: ReaColors.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (_expired)
                      ReaButton(label: tr('Demande expirée'), onPressed: null)
                    else
                      ReaButton(
                        label: tr('Accepter la demande'),
                        icon: Icons.check_rounded,
                        isLoading: _action == 'accept',
                        onPressed: _action == null
                            ? () => _respond(true)
                            : null,
                      ),
                    const SizedBox(height: 4),
                    if (_expired)
                      TextButton(
                        onPressed: () => app(context).refresh(forceWait: true),
                        child: Text(tr('Fermer')),
                      )
                    else
                      ReaButton(
                        label: tr('Refuser'),
                        isSecondary: true,
                        isLoading: _action == 'refuse',
                        onPressed: _action == null
                            ? () => _respond(false)
                            : null,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String? _distance(dynamic value) {
    if (value is! num) return null;
    return '${value.toStringAsFixed(1).replaceAll('.', ',')} km';
  }

  static double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  static IconData _serviceIcon(String service) => switch (service) {
    'coiffure_homme' => Icons.content_cut_rounded,
    'nails' => Icons.spa_outlined,
    'makeup' => Icons.brush_outlined,
    _ => Icons.design_services_outlined,
  };
}

class _TimerPill extends StatelessWidget {
  final int remaining;
  final bool expired;

  /// Durée totale de l'offre (défaut 90 secondes).
  static const int _totalSeconds = 90;

  const _TimerPill({required this.remaining, required this.expired});

  @override
  Widget build(BuildContext context) {
    final color = expired || remaining <= 10
        ? ReaColors.error
        : ReaColors.yellow;
    final progress = expired
        ? 0.0
        : (remaining / _totalSeconds).clamp(0.0, 1.0);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: progress, end: progress),
      duration: const Duration(milliseconds: 400),
      builder: (context, value, _) {
        return SizedBox(
          width: 72,
          height: 72,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: value,
                strokeWidth: 5,
                backgroundColor: color.withValues(alpha: 0.15),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
              Center(
                child: Text(
                  '$remaining',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MoneyRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;
  final bool strong;
  final bool highlight;

  const _MoneyRow({
    required this.label,
    required this.value,
    required this.isDark,
    this.strong = false,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            tr(label),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: strong ? 16 : 11.5,
              fontWeight: FontWeight.w800,
              color: highlight
                  ? (isDark ? ReaColors.yellow : const Color(0xFF7A5200))
                  : (isDark ? ReaColors.white : ReaColors.black),
            ),
          ),
        ),
      ],
    );
  }
}
