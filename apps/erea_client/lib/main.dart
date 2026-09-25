import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:erea_core/erea_core.dart';
import 'core/router/app_router.dart';
import 'package:erea_ui/erea_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Portrait uniquement
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  // ── Initialisation Supabase ────────────────────────────────────────────────
  await Supabase.initialize(
    url: AppConstants.supabaseUrl,
    publishableKey: AppConstants.supabaseAnonKey,
    debug: false,
  );
  // ───────────────────────────────────────────────────────────────────────────

  runApp(const ReaApp());
}

/// Accès global au client Supabase (raccourci)
final supabase = Supabase.instance.client;

class ReaApp extends StatelessWidget {
  const ReaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'REA',
      debugShowCheckedModeBanner: false,
      theme: ReaTheme.light,
      routerConfig: appRouter,
    );
  }
}
