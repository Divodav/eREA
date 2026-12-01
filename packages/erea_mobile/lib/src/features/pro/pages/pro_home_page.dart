import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../controller.dart';
import '../../../domain.dart';
import '../../../ui.dart';
import '../../../order_page.dart';
import '../../../common_pages.dart';
import 'kyc_page.dart';
import 'pro_setup_page.dart';
import 'recharge_page.dart';
import 'reviews_page.dart';
import 'salon_page.dart';
import 'services_page.dart';

class ProHome extends StatelessWidget {
  const ProHome({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocSelector<
        AppController,
        AppState,
        ({
          Json? profile,
          Json? professional,
          Json? wallet,
          Json? settings,
          Json? currentOrder,
          bool busy,
          bool homeDataLoaded,
          bool offline,
        })
      >(
        selector: (state) => (
          profile: state.profile,
          professional: state.professional,
          wallet: state.wallets
              .where((w) => w['currency'] == 'CDF')
              .firstOrNull,
          settings: state.settings,
          currentOrder: state.currentOrder,
          busy: state.busy,
          homeDataLoaded: state.proHomeLoaded,
          offline: state.offline,
        ),
        builder: (context, state) {
          final professional = state.professional;
          const currency = 'CDF';
          final wallet = state.wallet;
          final live = professional?['is_live'] == true;
          final approved = professional?['verification_status'] == 'approved';
          final currentOrder = state.currentOrder;
          final minRequired = _number(state.settings?['minimum_cdf']);
          final balance = _number(wallet?['balance']);
          final balanceEnough = balance >= minRequired;
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final firstName =
              state.profile?['full_name']?.toString().trim().split(' ').first ??
              '';
          final avatarPath = '${state.profile?['avatar_path'] ?? ''}'.trim();
          final avatarUrl = avatarPath.isEmpty
              ? null
              : app(context).repository.avatar(avatarPath);

          final promoLive = state.settings?['promo_live_enabled'] == true;

          final canToggleLive =
              approved && !state.busy && (live || balanceEnough || promoLive);

          return RefreshIndicator(
            onRefresh: () => app(context).refresh(forceWait: true),
            color: ReaColors.yellow,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: state.homeDataLoaded
                      ? Column(
                          key: const ValueKey('pro-dashboard-loaded'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                _ProGreetingAvatar(
                                  avatarUrl: avatarUrl,
                                  initial: firstName.isEmpty
                                      ? 'P'
                                      : firstName.characters.first
                                            .toUpperCase(),
                                  isDark: isDark,
                                  onTap: () =>
                                      open(context, const ProfilePage()),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      AnimatedSwitcher(
                                        duration: const Duration(
                                          milliseconds: 220,
                                        ),
                                        transitionBuilder: (child, animation) =>
                                            FadeTransition(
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
                                          firstName.isEmpty
                                              ? tr('Bonjour')
                                              : '${tr('Bonjour')} $firstName',
                                          key: ValueKey(firstName),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: 'Montserrat',
                                            fontSize: 26,
                                            height: 1.1,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.8,
                                            color: isDark
                                                ? ReaColors.white
                                                : ReaColors.black,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        tr('Votre activité, en un regard.'),
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 12,
                                          color: isDark
                                              ? const Color(0xFFA1A1AA)
                                              : ReaColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _LiveCard(
                              live: live,
                              isInService: currentOrder != null,
                              approved: approved,
                              balanceEnough: balanceEnough,
                              minRequired: minRequired,
                              currency: currency,
                              busy: state.busy,
                              canToggle: canToggleLive,
                              isDark: isDark,
                              promoLive: promoLive,
                              verificationReason:
                                  '${professional?['verification_reason'] ?? ''}'
                                      .trim(),
                              onToggle: (value) =>
                                  _toggleLive(context, value, currency),
                              onKyc: () => open(context, const ProSetupPage()),
                              onRecharge: () =>
                                  open(context, const RechargePage()),
                            ),
                            if (currentOrder != null) ...[
                              const SizedBox(height: 12),
                              _MissionCard(
                                order: currentOrder,
                                isDark: isDark,
                                onTap: () => open(
                                  context,
                                  OrderPage('${currentOrder['id']}'),
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),
                            _WalletCard(
                              currency: currency,
                              balance: balance,
                              minimum: minRequired,
                              isDark: isDark,
                              onRecharge: () =>
                                  open(context, const RechargePage()),
                            ),
                            const SizedBox(height: 22),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    tr('Raccourcis'),
                                    style: TextStyle(
                                      fontFamily: 'Montserrat',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: isDark
                                          ? ReaColors.white
                                          : ReaColors.black,
                                    ),
                                  ),
                                ),
                                Text(
                                  tr('Espace prestataire'),
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12,
                                    color: isDark
                                        ? ReaColors.textSubtle
                                        : ReaColors.textSubtle,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final width = (constraints.maxWidth - 10) / 2;
                                return Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: [
                                    SizedBox(
                                      width: width,
                                      child: _QuickTile(
                                        label: 'Services & tarifs',
                                        icon: Icons.content_cut_rounded,
                                        isDark: isDark,
                                        onTap: () =>
                                            open(context, const ServicesPage()),
                                      ),
                                    ),
                                    SizedBox(
                                      width: width,
                                      child: _QuickTile(
                                        label: 'Salon & horaires',
                                        icon: Icons.storefront_outlined,
                                        isDark: isDark,
                                        onTap: () =>
                                            open(context, const SalonPage()),
                                      ),
                                    ),
                                    SizedBox(
                                      width: width,
                                      child: _QuickTile(
                                        label: 'Mes avis',
                                        icon: Icons.star_outline_rounded,
                                        isDark: isDark,
                                        onTap: () =>
                                            open(context, const ReviewsPage()),
                                      ),
                                    ),
                                    SizedBox(
                                      width: width,
                                      child: _QuickTile(
                                        label: 'Documents KYC',
                                        icon: Icons.badge_outlined,
                                        isDark: isDark,
                                        onTap: () =>
                                            open(context, const KycPage()),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 24),
                            Center(
                              child: Text(
                                tr('eREA Pro · Kinshasa'),
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  color: isDark
                                      ? ReaColors.textSubtle
                                      : ReaColors.textSubtle,
                                ),
                              ),
                            ),
                          ],
                        )
                      : _ProHomeLoading(
                          key: const ValueKey('pro-dashboard-loading'),
                          isDark: isDark,
                          offline: state.offline,
                        ),
                ),
              ],
            ),
          );
        },
      );

  Future<void> _toggleLive(
    BuildContext context,
    bool value,
    String currency,
  ) async {
    if (!value) {
      final keepTracking =
          app(context).state.professional?['is_in_service'] == true ||
          app(context).state.currentOrder != null;
      await app(context).perform(() async {
        await app(context).repository.rpc('set_live', {'p_live': false});
        if (!keepTracking) await app(context).stopPosition();
      });
      return;
    }

    final result = await app(context).perform(() async {
      final position = await app(context).position();
      final response = await app(context).repository.rpc('set_live', {
        'p_live': true,
        'p_currency': currency,
        'p_lat': position.latitude,
        'p_lng': position.longitude,
      });
      if (response['is_live'] == true) {
        await app(context).watchPosition();
      }
      return response;
    });

    if (result != null &&
        result['reason'] == 'insufficient_balance' &&
        context.mounted) {
      final missing = _number(result['missing']);
      open(context, RechargePage(minimum: missing));
    }
  }

  static double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }
}

class _ProGreetingAvatar extends StatelessWidget {
  final String? avatarUrl;
  final String initial;
  final bool isDark;
  final VoidCallback onTap;

  const _ProGreetingAvatar({
    required this.avatarUrl,
    required this.initial,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: ReaColors.yellow.withValues(alpha: 0.16),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: isDark ? ReaColors.yellow : ReaColors.black,
          ),
        ),
      ),
    );

    final image = avatarUrl == null
        ? fallback
        : Image(
            image: ResizeImage(
              NetworkImage(avatarUrl!),
              width: 144,
              height: 144,
            ),
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
                wasSynchronouslyLoaded || frame != null ? child : fallback,
            errorBuilder: (context, error, stackTrace) => fallback,
          );

    return Semantics(
      button: true,
      label: tr('Ouvrir mon profil'),
      onTap: onTap,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 52,
            height: 52,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDark ? ReaColors.darkCard : Colors.white,
              border: Border.all(
                color: ReaColors.yellow.withValues(alpha: 0.7),
                width: 1.5,
              ),
            ),
            child: ClipOval(child: image),
          ),
        ),
      ),
    );
  }
}

class _ProHomeLoading extends StatelessWidget {
  final bool isDark;
  final bool offline;

  const _ProHomeLoading({
    super.key,
    required this.isDark,
    required this.offline,
  });

  @override
  Widget build(BuildContext context) {
    Widget bar(double width, double height) =>
        ReaSkeleton(width: width, height: height, radius: height / 2);

    Widget panel(double height, Widget child) =>
        ReaSkeletonPanel(height: height, radius: 22, child: child);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        bar(164, 25),
        const SizedBox(height: 8),
        bar(132, 11),
        const SizedBox(height: 18),
        panel(
          142,
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  const ReaSkeleton(width: 42, height: 42, radius: 13),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      children: [
                        bar(128, 12),
                        const SizedBox(height: 9),
                        bar(176, 9),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const ReaSkeleton(height: 7, radius: 5),
            ],
          ),
        ),
        const SizedBox(height: 14),
        panel(
          100,
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [bar(72, 9), bar(56, 9)],
              ),
              const SizedBox(height: 13),
              bar(126, 17),
              const SizedBox(height: 10),
              const ReaSkeleton(height: 6, radius: 5),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [bar(82, 13), bar(112, 10)],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: List.generate(
                4,
                (_) => SizedBox(
                  width: width,
                  child: ReaSkeletonPanel(
                    height: 76,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        bar(25, 20),
                        const SizedBox(height: 8),
                        bar(82, 9),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 20),
        if (offline)
          Text(
            tr('Connexion en attente. Tirez vers le bas pour réessayer.'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: isDark ? ReaColors.textSubtle : ReaColors.textMuted,
            ),
          )
        else
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: ReaColors.yellow,
                ),
              ),
              const SizedBox(width: 9),
              Text(
                tr('Chargement de votre espace…'),
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: isDark ? ReaColors.textSubtle : ReaColors.textMuted,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _LiveCard extends StatelessWidget {
  final bool live;
  final bool isInService;
  final bool approved;
  final bool balanceEnough;
  final double minRequired;
  final String currency;
  final bool busy;
  final bool canToggle;
  final bool isDark;
  final bool promoLive;
  final String verificationReason;
  final ValueChanged<bool> onToggle;
  final VoidCallback onKyc;
  final VoidCallback onRecharge;

  const _LiveCard({
    required this.live,
    required this.isInService,
    required this.approved,
    required this.balanceEnough,
    required this.minRequired,
    required this.currency,
    required this.busy,
    required this.canToggle,
    required this.isDark,
    required this.promoLive,
    required this.verificationReason,
    required this.onToggle,
    required this.onKyc,
    required this.onRecharge,
  });

  @override
  Widget build(BuildContext context) {
    final blockedByKyc = !approved;
    final blockedByBalance = approved && !balanceEnough && !live && !promoLive;
    final eyebrow = blockedByKyc
        ? 'VALIDATION'
        : isInService
        ? (live ? 'EN PRESTATION · EN LIGNE' : 'EN PRESTATION · HORS LIGNE')
        : live
        ? 'EN LIGNE'
        : 'HORS LIGNE';
    final title = blockedByKyc
        ? 'Validation en attente'
        : isInService
        ? (live ? 'Vous restez en ligne' : 'Prestation en cours')
        : blockedByBalance
        ? 'Rechargez pour passer en ligne'
        : live
        ? 'Vous êtes en ligne'
        : 'Passez en ligne';
    final body = blockedByKyc
        ? (verificationReason.isEmpty
              ? 'Complétez votre dossier pour recevoir des demandes.'
              : verificationReason)
        : isInService
        ? (live
              ? 'Aucune autre demande ne vous sera proposée avant la fin de cette prestation.'
              : 'Vous êtes hors ligne. La prestation en cours continue; aucune autre demande ne vous sera proposée.')
        : blockedByBalance
        ? 'Votre solde doit atteindre ${money(minRequired, currency)} avant de pouvoir recevoir des demandes.'
        : (promoLive && !balanceEnough && !live)
        ? 'Période promotionnelle active : vous pouvez passer en Live sans solde minimum.'
        : live
        ? 'Les demandes proches de vous peuvent vous être envoyées.'
        : 'Activez votre disponibilité pour recevoir des demandes à Kinshasa.';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: live
              ? ReaColors.yellow.withValues(alpha: 0.5)
              : (isDark ? ReaColors.darkBorder : _ProHomeColors.hairline),
          width: live ? 1.4 : 1,
        ),
        boxShadow: live
            ? [
                BoxShadow(
                  color: ReaColors.yellow.withValues(alpha: 0.09),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: ReaColors.yellow.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  live ? Icons.sensors_rounded : Icons.sensors_off_rounded,
                  color: isDark ? ReaColors.yellow : _ProHomeColors.accentInk,
                  size: 22,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(eyebrow),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                        color: isDark
                            ? ReaColors.yellow
                            : _ProHomeColors.accentInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr(title),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 18,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: isDark ? ReaColors.white : ReaColors.black,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: live,
                onChanged: canToggle && !busy ? onToggle : null,
                activeThumbColor: ReaColors.yellow,
                activeTrackColor: ReaColors.yellow.withValues(alpha: 0.35),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            tr(body),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.45,
              color: isDark ? const Color(0xFFA1A1AA) : ReaColors.textMuted,
            ),
          ),
          if (live && approved) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  width: 76,
                  height: 76,
                  child: ReaRadarWave(
                    size: 76,
                    waveColor: ReaColors.yellow,
                    centerChild: Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: ReaColors.yellow,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.sensors,
                        size: 16,
                        color: ReaColors.black,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    tr(
                      isInService
                          ? 'Votre position est partagée pour cette prestation. Aucune autre demande ne vous sera proposée.'
                          : 'Recherche active autour de votre position.',
                    ),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: isDark
                          ? const Color(0xFFD4D4D8)
                          : ReaColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (blockedByKyc) ...[
            const SizedBox(height: 12),
            ReaButton(
              label: tr('Compléter mon dossier'),
              icon: Icons.badge_outlined,
              height: 46,
              onPressed: onKyc,
            ),
          ] else if (blockedByBalance) ...[
            const SizedBox(height: 12),
            ReaButton(
              label: tr('Recharger le wallet'),
              icon: Icons.add_card_rounded,
              height: 46,
              onPressed: onRecharge,
            ),
          ],
        ],
      ),
    );
  }
}

class _MissionCard extends StatelessWidget {
  final Json order;
  final bool isDark;
  final VoidCallback onTap;

  const _MissionCard({
    required this.order,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark ? const Color(0xFF2A2412) : const Color(0xFFFFFAE5),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: ReaColors.yellow.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: ReaColors.yellow,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.assignment_turned_in_outlined,
                  color: ReaColors.black,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Mission en cours'),
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: isDark
                            ? ReaColors.yellow
                            : _ProHomeColors.accentInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${tr(serviceName(order['service_type']))} · ${tr(statusName('${order['status']}'))}',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isDark ? ReaColors.white : ReaColors.black,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${tr('Depuis')} ${displayDate(order['accepted_at'] ?? order['created_at'])}',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: isDark
                            ? const Color(0xFFA1A1AA)
                            : ReaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: ReaColors.yellow,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WalletCard extends StatelessWidget {
  final String currency;
  final double balance;
  final double minimum;
  final bool isDark;
  final VoidCallback onRecharge;

  const _WalletCard({
    required this.currency,
    required this.balance,
    required this.minimum,
    required this.isDark,
    required this.onRecharge,
  });

  @override
  Widget build(BuildContext context) {
    final enough = balance >= minimum;
    final progress = minimum <= 0 ? 1.0 : (balance / minimum).clamp(0, 1);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : _ProHomeColors.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                tr('WALLET'),
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                currency,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isDark ? ReaColors.yellow : _ProHomeColors.accentInk,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: onRecharge,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  foregroundColor: isDark ? ReaColors.yellow : ReaColors.black,
                ),
                child: Text(
                  tr('Recharger'),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.06),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: Text(
              money(balance, currency),
              key: ValueKey(money(balance, currency)),
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: progress.toDouble()),
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              builder: (context, animatedProgress, _) =>
                  LinearProgressIndicator(
                    value: animatedProgress,
                    minHeight: 5,
                    backgroundColor: isDark
                        ? const Color(0xFF2E2E34)
                        : const Color(0xFFE8E4DA),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      enough ? ReaColors.success : ReaColors.warning,
                    ),
                  ),
            ),
          ),
          const SizedBox(height: 5),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Text(
              enough
                  ? '${tr('Minimum Live atteint')} · ${money(minimum, currency)}'
                  : '${tr('Il manque')} ${money(minimum - balance, currency)} ${tr('pour le Live')}',
              key: ValueKey('$enough:$balance:$minimum'),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: enough
                    ? (isDark ? const Color(0xFFA1A1AA) : ReaColors.textMuted)
                    : ReaColors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isDark;
  final VoidCallback onTap;

  const _QuickTile({
    required this.label,
    required this.icon,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark ? ReaColors.darkCard : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 84),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? ReaColors.darkBorder : _ProHomeColors.hairline,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: ReaColors.yellow.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 17,
                  color: isDark ? ReaColors.yellow : _ProHomeColors.accentInk,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                tr(label),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  color: isDark ? ReaColors.white : ReaColors.black,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProHomeColors {
  static const hairline = Color(0xFFE8E4DA);
  static const accentInk = Color(0xFF7A5200);
}
