import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'controller.dart';
import 'domain.dart';
import 'repository.dart';
import 'ui.dart';
import 'common_pages.dart';
import 'client_pages.dart';
import 'pro_pages.dart';
import 'order_page.dart';
export 'domain.dart' show Product;

final _navigatorKey = GlobalKey<NavigatorState>();

Future<void> startErea(Product product) async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  if (url != 'https://jlhxekawyooctjoigbbe.supabase.co' ||
      !key.startsWith('sb_publishable_')) {
    throw StateError(
      'Configuration Supabase PROD manquante ou invalide. Fournissez '
      'SUPABASE_URL et SUPABASE_PUBLISHABLE_KEY au build.',
    );
  }

  await Supabase.initialize(url: url, publishableKey: key, debug: false);
  runApp(EreaApp(product: product));
}

class EreaApp extends StatelessWidget {
  final Product product;
  const EreaApp({super.key, required this.product});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        AppController(product, EreaRepository(Supabase.instance.client))
          ..initialize(),
    child: BlocListener<AppController, AppState>(
      listenWhen: (previous, current) =>
          previous.profile?['is_suspended'] !=
              current.profile?['is_suspended'] ||
          previous.profile?['deleted_at'] != current.profile?['deleted_at'],
      listener: (_, state) {
        if (state.profile?['is_suspended'] == true ||
            state.profile?['deleted_at'] != null) {
          _navigatorKey.currentState?.popUntil((route) => route.isFirst);
        }
      },
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: product == Product.pro ? 'eREA Pro' : 'eREA Client',
        debugShowCheckedModeBanner: false,
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: product == Product.pro ? ReaTheme.dark : ReaTheme.light,
        home: const AppGate(),
      ),
    ),
  );
}

class AppGate extends StatelessWidget {
  const AppGate({super.key});
  @override
  Widget build(BuildContext context) => BlocBuilder<AppController, AppState>(
    builder: (context, state) {
      if (!state.ready) {
        return ReaAnimatedSplash(
          title: app(context).product == Product.pro
              ? 'eREA Pro'
              : 'eREA Client',
        );
      }
      final hasSession = app(context).repository.db.auth.currentUser != null;
      if (hasSession && state.profile == null) {
        final offline = state.offline;
        final failed = state.error != null && state.error!.trim().isNotEmpty;
        return Screen(
          failed
              ? offline
                    ? 'Pas de connexion'
                    : 'Connexion indisponible'
              : 'Préparation de votre compte',
          child: Info(
            failed
                ? offline
                      ? 'Pas de connexion'
                      : 'Impossible de charger votre compte'
                : 'Connexion réussie. Chargement de votre profil…',
            failed
                ? state.error!
                : 'Votre session est active. Nous préparons votre espace eREA.',
            icon: failed
                ? offline
                      ? Icons.cloud_off_rounded
                      : Icons.info_outline
                : Icons.hourglass_top_rounded,
            action: Column(
              children: [
                if (failed)
                  ActionButton('Réessayer', onPressed: app(context).refresh)
                else
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ),
                TextButton(
                  onPressed: () => app(context).repository.db.auth.signOut(),
                  child: Text(tr('Se déconnecter')),
                ),
              ],
            ),
          ),
        );
      }
      if (!hasSession && !state.onboardingSeen) {
        return const OnboardingPage();
      }
      if (state.profile == null) return const AuthPage();
      if (state.recovering) return const PasswordPage(update: true);
      if (state.profile!['is_suspended'] == true ||
          state.profile!['deleted_at'] != null)
        return Screen(
          'Compte indisponible',
          child: Info(
            'Accès suspendu',
            '${state.profile!['suspension_reason'] ?? tr('Contactez le support pour votre compte.')}',
            action: Column(
              children: [
                ActionButton(
                  'Contacter le support',
                  onPressed: () => open(context, const HelpPage()),
                ),
                TextButton(
                  onPressed: () => app(context).repository.db.auth.signOut(),
                  child: Text(tr('Se déconnecter')),
                ),
              ],
            ),
          ),
        );
      final role = state.profile!['role'];
      final maintenance = state.settings?['maintenance_message'];
      if (maintenance is String && maintenance.trim().isNotEmpty) {
        return Screen(
          'Maintenance',
          child: Info(
            'Service momentanément indisponible',
            maintenance,
            action: ActionButton('Actualiser', onPressed: app(context).refresh),
          ),
        );
      }
      final expected = app(context).product.name;
      if (role != expected &&
          !(expected == 'pro' &&
              role == 'client' &&
              state.professional == null)) {
        final roleLabel = role == 'pro'
            ? 'Prestataire eREA Pro'
            : role == 'admin'
            ? 'Administrateur eREA'
            : 'Client eREA';
        final targetApp = expected == 'pro' ? 'eREA Pro' : 'eREA Client';
        return Screen(
          'Compte différent',
          child: Info(
            'Compte enregistré comme $roleLabel',
            'Cette adresse email est associée à un compte $roleLabel. Ouvrez l’application correspondante ou déconnectez-vous pour utiliser un compte $targetApp.',
            action: ActionButton(
              'Se déconnecter et changer de compte',
              onPressed: () => app(context).repository.db.auth.signOut(),
            ),
          ),
        );
      }
      if (state.profile!['phone_number'] == null ||
          (state.profile!['full_name'] ?? '').toString().length < 2 ||
          (expected == 'pro' && state.professional == null))
        return const EditProfilePage(requiredProfile: true);
      return BlocListener<AppController, AppState>(
        listenWhen: (previous, current) =>
            current.error != null && current.error != previous.error,
        listener: (context, current) {
          final message = current.error!;
          final messenger = ScaffoldMessenger.of(context);
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
              content: Text(
                message,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ),
          );
          final controller = app(context);
          Future<void>.delayed(const Duration(milliseconds: 250), () {
            if (controller.state.error == message) {
              controller.dismissError();
            }
          });
        },
        child: const AppShell(),
      );
    },
  );
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int index = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Côté client, le suivi reste sur la carte : aucun écran de commande
      // ne s'ouvre automatiquement. Seul le parcours Pro l'utilise encore.
      if (app(context).product != Product.pro) return;
      final o = app(context).state.currentOrder;
      if (o != null && mounted) open(context, OrderPage(o['id']));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(app(context).refresh());
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AppController, AppState>(
    builder: (context, state) {
      final pro = app(context).product == Product.pro;
      final pages = pro
          ? const [ProHome(), WalletPage(), HistoryPage(), ProfilePage()]
          : const [ClientHome(), HistoryPage(), ProfilePage()];
      final labels = pro
          ? ['Accueil', 'Wallet', 'Historique', 'Profil']
          : ['Accueil', 'Activité', 'Profil'];
      final icons = pro
          ? [
              Icons.home_outlined,
              Icons.account_balance_wallet_outlined,
              Icons.history_outlined,
              Icons.person_outline,
            ]
          : [Icons.home_outlined, Icons.history_outlined, Icons.person_outline];
      final selectedIcons = pro
          ? [
              Icons.home_rounded,
              Icons.account_balance_wallet_rounded,
              Icons.history_rounded,
              Icons.person_rounded,
            ]
          : [Icons.home_rounded, Icons.history_rounded, Icons.person_rounded];
      return Stack(
        children: [
          Scaffold(
            appBar: AppBar(
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ReaLogo(height: 32, isDark: pro, heroTag: 'app_logo'),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: pro
                          ? ReaColors.yellow.withValues(alpha: 0.18)
                          : ReaColors.black.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: pro
                            ? ReaColors.yellow.withValues(alpha: 0.4)
                            : Colors.transparent,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      pro ? 'PRO' : 'CLIENT',
                      style: TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: pro ? ReaColors.yellow : ReaColors.black,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                const ConnectionButton(),
                IconButton(
                  tooltip: tr('Notifications'),
                  icon: Badge(
                    isLabelVisible: state.notifications.any(notificationUnread),
                    backgroundColor: ReaColors.yellow,
                    textColor: ReaColors.black,
                    label: Text(
                      '${state.notifications.where(notificationUnread).length}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                    child: const Icon(Icons.notifications_none_outlined),
                  ),
                  onPressed: () => open(context, const NotificationsPage()),
                ),
              ],
            ),
            body: SafeArea(
              child: IndexedStack(index: index, children: pages),
            ),
            bottomNavigationBar: Container(
              decoration: BoxDecoration(
                color: pro ? ReaColors.black : ReaColors.white,
                border: Border(
                  top: BorderSide(
                    color: pro ? ReaColors.darkBorder : ReaColors.greyBorder,
                    width: 1,
                  ),
                ),
              ),
              child: NavigationBar(
                selectedIndex: index,
                elevation: 0,
                backgroundColor: pro ? ReaColors.black : ReaColors.white,
                onDestinationSelected: (v) {
                  HapticFeedback.selectionClick();
                  setState(() => index = v);
                },
                destinations: List.generate(
                  labels.length,
                  (i) => NavigationDestination(
                    icon: Icon(icons[i]),
                    selectedIcon: Icon(selectedIcons[i]),
                    label: tr(labels[i]),
                  ),
                ),
              ),
            ),
          ),
          if (pro && state.offers.isNotEmpty)
            Positioned.fill(child: OfferOverlay(state.offers.first)),
        ],
      );
    },
  );
}
