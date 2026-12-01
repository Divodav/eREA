import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../controller.dart';
import '../../../domain.dart';
import '../../../ui.dart';
import 'estimate_map_page.dart';
import 'request_page.dart';

/// Accueil client C-01.
///
/// Refonte visuelle uniquement : les destinations, les prix affichés et les
/// règles de commande existantes sont conservés. L'écran est volontairement
/// ramené à quatre blocs : commande active éventuelle, accueil, prestations,
/// parcours + réassurance.
class ClientHome extends StatelessWidget {
  const ClientHome({super.key});

  static const _warmSurface = Color(0xFFF7F4EC);
  static const _activeSurface = Color(0xFFFFF8E1);
  static const _accentInk = Color(0xFF7A5200);
  static const _hairline = Color(0xFFE8E4DA);

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
      AppController,
      AppState,
      ({Json? profile, Json? order, bool homeDataLoaded, bool offline})
    >(
      selector: (state) => (
        profile: state.profile,
        order: state.currentOrder,
        homeDataLoaded: state.clientHomeLoaded,
        offline: state.offline,
      ),
      builder: (context, state) {
        final firstName =
            state.profile?['full_name']?.toString().split(' ').first ?? '';
        final activeOrder = state.order;
        final locked = activeOrder != null;

        return ColoredBox(
          color: Colors.white,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final horizontal = constraints.maxWidth > 600
                  ? (constraints.maxWidth - 560) / 2
                  : 16.0;

              return RefreshIndicator(
                onRefresh: () => app(context).refresh(forceWait: true),
                color: ReaColors.yellow,
                backgroundColor: Colors.white,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 32),
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: state.homeDataLoaded
                          ? Column(
                              key: const ValueKey('client-dashboard-loaded'),
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (activeOrder != null) ...[
                                  _ActiveOrderCard(
                                    order: activeOrder,
                                    onTap: () => open(
                                      context,
                                      EstimateMapPage(
                                        service:
                                            '${activeOrder['service_type'] ?? 'coiffure_homme'}',
                                        travel:
                                            '${activeOrder['travel_option'] ?? 'pro_moves'}',
                                        currency:
                                            '${activeOrder['currency'] ?? 'CDF'}',
                                        orderId: activeOrder['id'] as String,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                ],
                                _HomeHeader(
                                  firstName: firstName,
                                  onSalons: () => open(
                                    context,
                                    const EstimateMapPage(
                                      service: 'coiffure_homme',
                                      travel: 'client_moves',
                                      currency: 'CDF',
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 28),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Prestations',
                                            style: TextStyle(
                                              fontFamily: 'Montserrat',
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: -0.3,
                                              color: ReaColors.black,
                                            ),
                                          ),
                                          SizedBox(height: 3),
                                          Text(
                                            'À domicile ou en salon',
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 12,
                                              color: ReaColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                _ServiceList(
                                  locked: locked,
                                  onSelect: (service) => open(
                                    context,
                                    RequestPage(service: service),
                                  ),
                                ),
                                if (locked) ...[
                                  const SizedBox(height: 12),
                                  const _LockedNotice(),
                                ],
                                const SizedBox(height: 24),
                                const _StepsStrip(),
                                const SizedBox(height: 16),
                                const _TrustLine(),
                              ],
                            )
                          : _ClientHomeLoading(
                              key: const ValueKey('client-dashboard-loading'),
                              offline: state.offline,
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ClientHomeLoading extends StatelessWidget {
  final bool offline;

  const _ClientHomeLoading({super.key, required this.offline});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ReaSkeletonLine(width: 172, height: 26),
                SizedBox(height: 9),
                ReaSkeletonLine(width: 96, height: 11),
              ],
            ),
          ),
          ReaSkeletonPanel(
            height: 44,
            radius: 12,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: const ReaSkeleton(width: 42, height: 12),
          ),
        ],
      ),
      const SizedBox(height: 28),
      const ReaSkeletonLine(width: 112, height: 18),
      const SizedBox(height: 12),
      for (var index = 0; index < 3; index++) ...[
        ReaSkeletonPanel(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          child: Row(
            children: [
              const ReaSkeleton(width: 76, height: 76, radius: 14),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ReaSkeletonLine(width: 140, height: 13),
                    SizedBox(height: 10),
                    ReaSkeletonLine(width: 178, height: 10),
                    SizedBox(height: 12),
                    ReaSkeletonLine(width: 74, height: 10),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (index < 2) const SizedBox(height: 10),
      ],
      if (offline) ...[
        const SizedBox(height: 18),
        Text(
          tr(
            'Connexion en attente. Les données s’afficheront dès la synchronisation.',
          ),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            color: ReaColors.textMuted,
          ),
        ),
      ],
    ],
  );
}

class _HomeHeader extends StatelessWidget {
  final String firstName;
  final VoidCallback onSalons;

  const _HomeHeader({required this.firstName, required this.onSalons});

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final narrow = MediaQuery.sizeOf(context).width < 360 || scale > 1.3;

    final greetingText = firstName.isEmpty ? 'Bonjour' : 'Bonjour, $firstName';
    final greeting = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Text(
        greetingText,
        key: ValueKey(greetingText),
        style: const TextStyle(
          fontFamily: 'Montserrat',
          fontSize: 26,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          height: 1.1,
          color: ReaColors.black,
        ),
      ),
    );

    final location = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.location_on_outlined,
          size: 14,
          color: ReaColors.textMuted,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            'Kinshasa',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: ReaColors.textMuted,
            ),
          ),
        ),
      ],
    );

    final salons = OutlinedButton.icon(
      onPressed: onSalons,
      icon: const Icon(Icons.storefront_outlined, size: 16),
      label: const Text('Salons'),
      style: OutlinedButton.styleFrom(
        foregroundColor: ReaColors.black,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        side: const BorderSide(color: ReaColors.greyBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    if (narrow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          greeting,
          const SizedBox(height: 6),
          location,
          const SizedBox(height: 12),
          salons,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [greeting, const SizedBox(height: 6), location],
          ),
        ),
        const SizedBox(width: 12),
        salons,
      ],
    );
  }
}

class _ActiveOrderCard extends StatelessWidget {
  final Json order;
  final VoidCallback onTap;

  const _ActiveOrderCard({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final status = statusName(order['status']);

    return Semantics(
      button: true,
      label: 'Commande en cours : $status. Touchez pour suivre la prestation.',
      child: Material(
        color: ClientHome._activeSurface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: ReaColors.yellow,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.radar_rounded,
                    size: 22,
                    color: ReaColors.black,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'COMMANDE EN COURS',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: ClientHome._accentInk,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        status,
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: ReaColors.black,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Suivre la prestation',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: ReaColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: ReaColors.black,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ServiceList extends StatefulWidget {
  final bool locked;
  final ValueChanged<String> onSelect;

  const _ServiceList({required this.locked, required this.onSelect});

  @override
  State<_ServiceList> createState() => _ServiceListState();
}

class _ServiceListState extends State<_ServiceList>
    with TickerProviderStateMixin {
  static const _services = [
    _ServiceItem(
      id: 'coiffure_homme',
      title: 'Coiffure homme',
      description: 'Coupe, dégradé et finitions nettes.',
      price: 'Dès 10 000 FC',
      image: 'assets/images/coiffure-homme.jpg',
    ),
    _ServiceItem(
      id: 'nails',
      title: 'Manucure',
      description: 'Manucure, pose et finition soignée.',
      price: 'Dès 15 000 FC',
      image: 'assets/images/manucure.jpg',
    ),
    _ServiceItem(
      id: 'makeup',
      title: 'Maquillage',
      description: 'Maquillage professionnel pour vos occasions.',
      price: 'Dès 30 000 FC',
      image: 'assets/images/maquillage.jpg',
    ),
  ];

  late final List<AnimationController> _controllers;
  late final List<Animation<double>> _fades;
  late final List<Animation<Offset>> _slides;
  final List<Timer> _staggerTimers = [];

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(_services.length, (i) {
      return AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 420),
      );
    });
    _fades = _controllers.map((c) {
      return CurvedAnimation(parent: c, curve: Curves.easeOut);
    }).toList();
    _slides = _controllers.map((c) {
      return Tween<Offset>(
        begin: const Offset(0, 0.18),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: c, curve: Curves.easeOutCubic));
    }).toList();

    // Lancement échelonné (timers tracés pour annulation propre au dispose)
    for (var i = 0; i < _controllers.length; i++) {
      _staggerTimers.add(
        Timer(Duration(milliseconds: 60 * i + 80), () {
          if (mounted) _controllers[i].forward();
        }),
      );
    }
  }

  @override
  void dispose() {
    for (final t in _staggerTimers) {
      t.cancel();
    }
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final largeText = scale > 1.3;

    return Column(
      children: [
        for (var i = 0; i < _services.length; i++) ...[
          if (i > 0)
            Divider(
              height: 1,
              thickness: 1,
              indent: largeText ? 76 : 102,
              color: ClientHome._hairline,
            ),
          FadeTransition(
            opacity: _fades[i],
            child: SlideTransition(
              position: _slides[i],
              child: _ServiceRow(
                item: _services[i],
                onTap: widget.locked
                    ? null
                    : () => widget.onSelect(_services[i].id),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ServiceItem {
  final String id;
  final String title;
  final String description;
  final String price;
  final String image;

  const _ServiceItem({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.image,
  });
}

class _ServiceRow extends StatelessWidget {
  final _ServiceItem item;
  final VoidCallback? onTap;

  const _ServiceRow({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final largeText = scale > 1.3;
    final imageSize = largeText ? 64.0 : 88.0;

    return Semantics(
      button: enabled,
      enabled: enabled,
      label: '${item.title}, ${item.price}. ${item.description}',
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      item.image,
                      width: imageSize,
                      height: imageSize,
                      fit: BoxFit.cover,
                      cacheWidth: 264,
                      cacheHeight: 264,
                      filterQuality: FilterQuality.medium,
                      excludeFromSemantics: true,
                      errorBuilder: (context, error, stackTrace) => Container(
                        width: imageSize,
                        height: imageSize,
                        color: const Color(0xFFF1EEE6),
                        child: const Icon(
                          Icons.image_not_supported_outlined,
                          size: 22,
                          color: ReaColors.textSubtle,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: largeText ? 12 : 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: largeText ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: ReaColors.black,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.description,
                          maxLines: largeText ? 3 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            height: 1.35,
                            color: ReaColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          item.price,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: ReaColors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    enabled ? Icons.chevron_right_rounded : Icons.lock_outline,
                    size: enabled ? 22 : 18,
                    color: enabled ? ReaColors.textMuted : ReaColors.textSubtle,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LockedNotice extends StatelessWidget {
  const _LockedNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ClientHome._warmSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 16, color: ReaColors.textMuted),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Terminez votre commande en cours pour réserver une nouvelle prestation.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                height: 1.4,
                color: ReaColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepsStrip extends StatelessWidget {
  const _StepsStrip();

  static const _steps = [
    ('01', 'Choisir'),
    ('02', 'Confirmer'),
    ('03', 'Payer'),
  ];

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final vertical = scale > 1.3;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ClientHome._warmSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: vertical
          ? Column(
              children: [
                for (var i = 0; i < _steps.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 20,
                      thickness: 1,
                      color: Color(0xFFE5DFD2),
                    ),
                  _Step(number: _steps[i].$1, label: _steps[i].$2),
                ],
              ],
            )
          : Row(
              children: [
                for (var i = 0; i < _steps.length; i++) ...[
                  if (i > 0)
                    Container(
                      width: 1,
                      height: 28,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      color: const Color(0xFFE5DFD2),
                    ),
                  Expanded(
                    child: _Step(number: _steps[i].$1, label: _steps[i].$2),
                  ),
                ],
              ],
            ),
    );
  }
}

class _Step extends StatelessWidget {
  final String number;
  final String label;

  const _Step({required this.number, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          number,
          style: const TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
            color: ClientHome._accentInk,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.25,
              color: ReaColors.black,
            ),
          ),
        ),
      ],
    );
  }
}

class _TrustLine extends StatelessWidget {
  const _TrustLine();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Artisans vérifiés · Prix confirmé · Paiement en espèces',
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 12,
        height: 1.5,
        color: ReaColors.textMuted,
      ),
    );
  }
}
