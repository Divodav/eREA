import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../presentation/auth/bloc/auth_cubit.dart';
import '../../presentation/auth/pages/splash_page.dart';
import '../../presentation/auth/pages/onboarding_page.dart';
import '../../presentation/auth/pages/login_page.dart';
import '../../presentation/auth/pages/register_page.dart';
import '../../presentation/auth/pages/otp_page.dart';
import '../../presentation/auth/pages/forgot_password_page.dart';
import '../../presentation/shell/shell_page.dart';
import '../../presentation/home/pages/home_page.dart';
import '../../presentation/search/pages/search_page.dart';
import '../../presentation/bookings/pages/bookings_page.dart';
import '../../presentation/favorites/pages/favorites_page.dart';
import '../../presentation/profile/pages/profile_page.dart';
import '../../presentation/provider_profile/pages/provider_profile_page.dart';
import '../../presentation/booking/pages/booking_flow_page.dart';
import '../../presentation/messages/pages/messages_page.dart';

// ── Noms des routes ──────────────────────────────────────────────────────────

abstract class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const otp = '/otp';
  static const forgotPassword = '/forgot-password';
  static const home = '/home';
  static const search = '/search';
  static const bookings = '/bookings';
  static const favorites = '/favorites';
  static const profile = '/profile';
  static const messages = '/messages';
  static const providerProfile = '/provider/:id';
}

// ── AuthCubit global ─────────────────────────────────────────────────────────

final authCubit = AuthCubit();

// ── Router ───────────────────────────────────────────────────────────────────

final appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  routes: [
    // Splash
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => BlocProvider.value(
        value: authCubit,
        child: const SplashPage(),
      ),
    ),

    // Auth (sans shell)
    GoRoute(
      path: AppRoutes.onboarding,
      builder: (context, state) => const OnboardingPage(),
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => BlocProvider.value(
        value: authCubit,
        child: const LoginPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.register,
      builder: (context, state) => BlocProvider.value(
        value: authCubit,
        child: const RegisterPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.otp,
      builder: (context, state) {
        final email = state.extra as String? ?? '';
        return BlocProvider.value(
          value: authCubit,
          child: OtpPage(email: email),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      builder: (context, state) => BlocProvider.value(
        value: authCubit,
        child: const ForgotPasswordPage(),
      ),
    ),

    // Shell (bottom nav)
    ShellRoute(
      builder: (context, state, child) => BlocProvider.value(
        value: authCubit,
        child: ShellPage(child: child),
      ),
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (context, state) => const HomePage(),
        ),
        GoRoute(
          path: AppRoutes.search,
          builder: (context, state) => const SearchPage(),
        ),
        GoRoute(
          path: AppRoutes.bookings,
          builder: (context, state) => const BookingsPage(),
        ),
        GoRoute(
          path: AppRoutes.favorites,
          builder: (context, state) => const FavoritesPage(),
        ),
        GoRoute(
          path: AppRoutes.profile,
          builder: (context, state) => BlocProvider.value(
            value: authCubit,
            child: const ProfilePage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.messages,
          builder: (context, state) => const MessagesPage(),
        ),
      ],
    ),

    // Routes standalone (hors shell)
    GoRoute(
      path: AppRoutes.providerProfile,
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? '';
        return ProviderProfilePage(providerId: id);
      },
    ),
    GoRoute(
      path: '/booking/:providerId/:serviceId',
      builder: (context, state) => BookingFlowPage(
        providerId: state.pathParameters['providerId'] ?? '',
        serviceId: state.pathParameters['serviceId'] ?? '',
      ),
    ),
  ],
);
