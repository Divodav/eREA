import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'secure_auth_storage.dart';
import 'core/external_navigation.dart';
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

typedef _GateSelection = ({
  bool ready,
  bool onboardingSeen,
  bool offline,
  bool recovering,
  Json? profile,
  Json? professional,
  String? maintenanceMessage,
  String? error,
});

Future<void> startErea(
  Product product, {
  required FirebaseOptions firebaseOptions,
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await EreaDeepLinks.initialize();
  try {
    await Firebase.initializeApp(options: firebaseOptions);
    await EreaPushNotifications.initialize(product: product);
  } catch (_) {
    // Push is optional; a Firebase outage must not block account access.
  }
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  if (url != 'https://jlhxekawyooctjoigbbe.supabase.co' ||
      !key.startsWith('sb_publishable_')) {
    throw StateError(
      'Configuration Supabase PROD manquante ou invalide. Fournissez '
      'SUPABASE_URL et SUPABASE_PUBLISHABLE_KEY au build.',
    );
  }

  final authStorage = SecureSupabaseAuthStorage(
    persistSessionKey: 'sb-${Uri.parse(url).host.split('.').first}-auth-token',
  );
  await Supabase.initialize(
    url: url,
    publishableKey: key,
    authOptions: FlutterAuthClientOptions(
      localStorage: authStorage,
      pkceAsyncStorage: authStorage,
    ),
    debug: false,
  );
  runApp(EreaApp(product: product));
}

class EreaApp extends StatelessWidget {
  final Product product;
  const EreaApp({super.key, required this.product});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AppController(
      product,
      EreaRepository(Supabase.instance.client, product: product),
    )..initialize(),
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
        // Tablettes, pliables, iPad : colonne centrée au lieu d'écrans étirés.
        builder: (context, child) =>
            ReaAdaptiveFrame(child: child ?? const SizedBox.shrink()),
        home: const AppGate(),
      ),
    ),
  );
}

class AppGate extends StatelessWidget {
  const AppGate({super.key});
  @override
  Widget build(
    BuildContext context,
  ) => BlocSelector<AppController, AppState, _GateSelection>(
    selector: (state) => (
      ready: state.ready,
      onboardingSeen: state.onboardingSeen,
      offline: state.offline,
      recovering: state.recovering,
      profile: state.profile,
      professional: state.professional,
      maintenanceMessage: state.settings?['maintenance_message'] is String
          ? state.settings!['maintenance_message'] as String
          : null,
      error: state.error,
    ),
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
                  const ReaSkeletonPanel(
                    height: 64,
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ReaSkeletonLine(width: 148, height: 10),
                        SizedBox(height: 8),
                        ReaSkeletonLine(width: 202, height: 8),
                      ],
                    ),
                  ),
                TextButton(
                  onPressed: () => app(context).signOut(),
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
                  onPressed: () => app(context).signOut(),
                  child: Text(tr('Se déconnecter')),
                ),
              ],
            ),
          ),
        );
      final role = state.profile!['role'];
      final maintenance = state.maintenanceMessage;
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
      // Compte unique : un compte client ou pro ouvre les deux apps. Dans
      // eREA Pro, un compte encore client est conduit vers l'inscription pro
      // ci-dessous. Seuls les comptes administrateurs restent exclus.
      if (role != 'client' && role != 'pro') {
        const roleLabel = 'Administrateur eREA';
        final targetApp = expected == 'pro' ? 'eREA Pro' : 'eREA Client';
        return Screen(
          'Compte différent',
          child: Info(
            'Compte enregistré comme $roleLabel',
            'Cette adresse email est associée à un compte $roleLabel. Ouvrez l’application correspondante ou déconnectez-vous pour utiliser un compte $targetApp.',
            action: ActionButton(
              'Se déconnecter et changer de compte',
              onPressed: () => app(context).signOut(),
            ),
          ),
        );
      }
      // Numéro WhatsApp obligatoire pour tous (appel après acceptation).
      if ('${state.profile!['phone_number'] ?? ''}'.trim().isEmpty ||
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
        // Une fois par téléphone : écran d'autorisations avant l'accueil.
        child: const PermissionsGate(child: AppShell()),
      );
    },
  );
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  /// Onglets de la barre de navigation.
  static const homeTab = 0, historyTab = 1, profileTab = 2;

  /// Bascule sur un onglet de la coquille. Renvoie `false` hors coquille
  /// (page ouverte par-dessus), pour que l'appelant ouvre la page lui-même.
  static bool showTab(BuildContext context, int tab) {
    final shell = context.findAncestorStateOfType<_AppShellState>();
    if (shell == null || !shell.mounted) return false;
    HapticFeedback.selectionClick();
    shell._select(tab);
    return true;
  }

  /// Ferme toutes les pages ouvertes par-dessus la coquille et affiche
  /// l'onglet Accueil, même si le client venait de l'Historique.
  static void goHome(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    final shell = _AppShellState._active;
    if (shell != null && shell.mounted) shell._select(homeTab);
  }

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  /// Coquille affichée (une seule à la fois), pour [AppShell.goHome].
  static _AppShellState? _active;

  int index = 0;

  void _select(int tab) {
    if (index != tab) setState(() => index = tab);
  }

  StreamSubscription<Uri>? _deepLinkSubscription;
  StreamSubscription<RemoteMessage>? _pushOpenedSubscription;
  StreamSubscription<RemoteMessage>? _pushForegroundSubscription;

  @override
  void initState() {
    super.initState();
    _active = this;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Côté client, le suivi reste sur la carte : aucun écran de commande
      // ne s'ouvre automatiquement. Seul le parcours Pro l'utilise encore.
      if (app(context).product == Product.pro) {
        final o = app(context).state.currentOrder;
        if (o != null && mounted) open(context, OrderPage(o['id']));
      }
      _deepLinkSubscription = EreaDeepLinks.events.listen((uri) {
        unawaited(_openExternalTarget(EreaDeepLinks.targetFromUri(uri)));
      });
      _pushOpenedSubscription = EreaPushNotifications.opened.listen(
        _handlePushOpened,
      );
      _pushForegroundSubscription = EreaPushNotifications.foreground.listen(
        (_) => unawaited(app(context).refresh()),
      );
      final pendingLink = EreaDeepLinks.takePending();
      if (pendingLink != null) {
        unawaited(
          _openExternalTarget(EreaDeepLinks.targetFromUri(pendingLink)),
        );
      }
      final pendingPush = EreaPushNotifications.takePending();
      if (pendingPush != null) unawaited(_handlePushOpened(pendingPush));
    });
  }

  @override
  void dispose() {
    if (identical(_active, this)) _active = null;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_deepLinkSubscription?.cancel());
    unawaited(_pushOpenedSubscription?.cancel());
    unawaited(_pushForegroundSubscription?.cancel());
    super.dispose();
  }

  Future<void> _handlePushOpened(RemoteMessage message) async {
    final notificationId = '${message.data['notification_id'] ?? ''}';
    if (RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      caseSensitive: false,
    ).hasMatch(notificationId)) {
      try {
        await app(context).repository
            .rpc('mark_notifications_read', {'p_id': notificationId});
      } catch (_) {
        // The target still opens if marking read is temporarily unavailable.
      }
    }
    if (!mounted) return;
    await _openExternalTarget(EreaDeepLinks.targetFromMessage(message));
  }

  Future<void> _openExternalTarget(EreaExternalTarget? target) async {
    if (target == null || !mounted) return;
    if (target.type == 'wallet-return') {
      if (app(context).product != Product.pro) return;
      await app(context).refresh(forceWait: true);
      if (!mounted) return;
      final eligible =
          app(context).state.professional?['wallet_eligible'] == true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            eligible
                ? 'Votre compte de facturation est à jour. Activez votre disponibilité pour recevoir des demandes.'
                : 'La mise à jour de votre compte de facturation est en cours de confirmation. Le statut sera actualisé automatiquement.',
          ),
        ),
      );
      return;
    }
    try {
      final opened = await openNotificationTarget(
        context,
        type: target.type,
        id: target.id,
      );
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Cette notification n’est plus accessible.')),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Impossible d’ouvrir cette notification.'))),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(app(context).refresh());
  }

  @override
  Widget build(BuildContext context) {
    final pro = app(context).product == Product.pro;
    final pages = pro
        ? const [ProHome(), HistoryPage(), ProfilePage()]
        : const [ClientHome(), HistoryPage(), ProfilePage()];
    final labels = pro
        ? ['Accueil', 'Historique', 'Profil']
        : ['Accueil', 'Activité', 'Profil'];
    final icons = pro
        ? [Icons.home_outlined, Icons.history_outlined, Icons.person_outline]
        : [Icons.home_outlined, Icons.history_outlined, Icons.person_outline];
    final selectedIcons = pro
        ? [Icons.home_rounded, Icons.history_rounded, Icons.person_rounded]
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
                      fontSize: 11,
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
                icon: const _NotificationBadge(),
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
        if (pro) const Positioned.fill(child: _OfferOverlaySlot()),
      ],
    );
  }
}

class _NotificationBadge extends StatelessWidget {
  const _NotificationBadge();

  @override
  Widget build(BuildContext context) =>
      BlocSelector<
        AppController,
        AppState,
        ({int unread, bool notificationsLoaded})
      >(
        selector: (state) => (
          unread: state.notifications.where(notificationUnread).length,
          notificationsLoaded: state.notificationsLoaded,
        ),
        builder: (context, badgeState) => Badge(
          isLabelVisible:
              badgeState.notificationsLoaded && badgeState.unread > 0,
          backgroundColor: ReaColors.yellow,
          textColor: ReaColors.black,
          label: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Text(
              '${badgeState.unread}',
              key: ValueKey(badgeState.unread),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10),
            ),
          ),
          child: const Icon(Icons.notifications_none_outlined),
        ),
      );
}

class _OfferOverlaySlot extends StatelessWidget {
  const _OfferOverlaySlot();

  @override
  Widget build(BuildContext context) =>
      BlocSelector<AppController, AppState, Json?>(
        selector: (state) => state.offers.isEmpty ? null : state.offers.first,
        builder: (context, offer) =>
            offer == null ? const SizedBox.shrink() : OfferOverlay(offer),
      );
}
