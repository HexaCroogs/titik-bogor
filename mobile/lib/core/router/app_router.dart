import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_code_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/reset_password_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/verify_email_screen.dart';
import '../../features/auth/presentation/verify_prompt.dart';
import '../../features/cafes/presentation/cafe_detail_screen.dart';
import '../../features/checkins/presentation/check_in_screen.dart';
import '../../features/directions/presentation/directions_screen.dart';
import '../../features/gamification/presentation/badges_screen.dart';
import '../../features/gamification/presentation/leaderboard_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/onboarding/presentation/onboarding_controller.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../widgets/app_shell.dart';
import 'app_transitions.dart';
import 'splash_minimum.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // GoRouter re-runs `redirect` whenever this notifier changes.
  final changed = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, _) => changed.value++);
  ref.listen(onboardingControllerProvider, (_, _) => changed.value++);
  ref.listen(splashMinimumProvider, (_, _) => changed.value++);
  ref.listen(verifyPromptProvider, (_, _) => changed.value++);
  ref.onDispose(changed.dispose);

  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: changed,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final onboarding = ref.read(onboardingControllerProvider);
      final splash = ref.read(splashMinimumProvider);
      final location = state.matchedLocation;

      // The session check failed: the splash screen offers a retry.
      if (auth.hasError && !auth.isLoading) {
        return location == '/splash' ? null : '/splash';
      }

      // Still starting up: keep the splash screen on.
      if (splash.isLoading || auth.isLoading || onboarding.isLoading) {
        return location == '/splash' ? null : '/splash';
      }

      const authRoutes = {
        '/login',
        '/register',
        '/register/verify',
        '/forgot-password',
        '/reset-password',
      };

      final user = auth.value;

      if (user != null) {
        // Nobody gets past the code screen until the email is verified (admins are exempt).
        final needsVerify = !user.emailVerified && !user.isAdmin;

        if (needsVerify) {
          return location == '/verify-email' ? null : '/verify-email';
        }

        // Verified (or an admin): nothing to do on the code screen.
        if (!needsVerify && location == '/verify-email') return '/';

        final leaving = authRoutes.contains(location) ||
            location == '/splash' ||
            location == '/onboarding';
        return leaving ? '/' : null;
      }

      // Signed out. On the very first launch, show the introduction once.
      final seenOnboarding = onboarding.value ?? true;
      if (!seenOnboarding) {
        return location == '/onboarding' ? null : '/onboarding';
      }

      return authRoutes.contains(location) ? null : '/login';
    },
    routes: [
      GoRoute(
        path: '/splash',
        pageBuilder: (context, state) => fadePage(state, const SplashScreen()),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) => fadePage(state, const OnboardingScreen()),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => fadePage(state, const LoginScreen()),
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (context, state) => slidePage(state, const RegisterScreen()),
      ),
      GoRoute(
        path: '/register/verify',
        pageBuilder: (context, state) => slidePage(
          state,
          RegisterCodeScreen(email: state.extra is String ? state.extra! as String : ''),
        ),
      ),
      GoRoute(
        path: '/forgot-password',
        pageBuilder: (context, state) => slidePage(state, const ForgotPasswordScreen()),
      ),
      GoRoute(
        path: '/reset-password',
        pageBuilder: (context, state) => slidePage(
          state,
          ResetPasswordScreen(email: state.extra is String ? state.extra! as String : ''),
        ),
      ),
      GoRoute(
        path: '/verify-email',
        pageBuilder: (context, state) => slidePage(state, const VerifyEmailScreen()),
      ),
      // Full screen, above the bottom navigation bar.
      GoRoute(
        path: '/cafes/:id',
        pageBuilder: (context, state) => slidePage(
          state,
          CafeDetailScreen(id: int.tryParse(state.pathParameters['id'] ?? '')),
        ),
      ),
      GoRoute(
        path: '/cafes/:id/route',
        pageBuilder: (context, state) => slidePage(
          state,
          DirectionsScreen(id: int.tryParse(state.pathParameters['id'] ?? '')),
        ),
      ),
      GoRoute(
        path: '/cafes/:id/check-in',
        pageBuilder: (context, state) => slidePage(
          state,
          CheckInScreen(id: int.tryParse(state.pathParameters['id'] ?? '')),
        ),
      ),
      GoRoute(
        path: '/notifications',
        pageBuilder: (context, state) => slidePage(state, const NotificationsScreen()),
      ),
      // The main tabs, with the bottom navigation bar.
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) =>
            fadePage(state, AppShell(navigationShell: navigationShell)),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                pageBuilder: (context, state) => const NoTransitionPage<void>(child: HomeScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/leaderboard',
                pageBuilder: (context, state) =>
                    const NoTransitionPage<void>(child: LeaderboardScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/badges',
                pageBuilder: (context, state) =>
                    const NoTransitionPage<void>(child: BadgesScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                pageBuilder: (context, state) =>
                    const NoTransitionPage<void>(child: ProfileScreen()),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(router.dispose);

  return router;
});
