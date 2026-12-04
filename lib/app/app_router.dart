import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/logic/auth_providers.dart';
import '../auth/ui/onboarding_screen.dart';
import '../auth/ui/sign_in_screen.dart';
import '../battle/logic/battle_state.dart';
import '../battle/ui/battle_screen.dart';
import '../home/ui/home_screen.dart';
import '../leaderboard/ui/leaderboard_screen.dart';
import '../profile/data/player_profile.dart';
import '../profile/logic/profile_providers.dart';
import '../profile/ui/profile_screen.dart';
import '../subjects/ui/course_detail_screen.dart';
import '../subjects/ui/courses_screen.dart';
import 'main_scaffold.dart';

/// Fonction pure de résolution des redirections de routes et d'authentification.
///
/// Garantit :
/// - La redirection des alias (`/login`, `/signup`, `/register`, `/friends`, `/leaderboards`, `/course/:slug`).
/// - L'onboarding obligatoire dès qu'une session est active mais que `profile == null` ou `!profile.isProfileCompleted`.
/// - La préservation de la destination `?next=...` à travers `/sign-in` et `/onboarding`.
/// - La protection de `/profile` et des duels classés/amis (`/battle?mode=ranked|friend`) pour les invités.
String? resolveRouteRedirect({
  required bool isAuthenticated,
  required bool isProfileLoading,
  required PlayerProfile? profile,
  required Uri uri,
}) {
  final path = uri.path;
  final nextParam = uri.queryParameters['next'];
  final encodedNext =
      (nextParam != null && nextParam.isNotEmpty) ? Uri.encodeComponent(nextParam) : null;

  // 1. Normalisation des alias de routes (compatibilité Web / Deep-links)
  if (path == '/login') {
    return encodedNext != null
        ? '/sign-in?mode=signin&next=$encodedNext'
        : '/sign-in?mode=signin';
  }
  if (path == '/signup' || path == '/register') {
    return encodedNext != null
        ? '/sign-in?mode=signup&next=$encodedNext'
        : '/sign-in?mode=signup';
  }
  if (path == '/auth/callback' || path == '/play') return '/';
  if (path == '/leaderboards') return '/leaderboard';
  if (path == '/friends') return '/profile?tab=friends';
  if (path.startsWith('/course/')) {
    final slug = path.substring('/course/'.length);
    return slug.isEmpty ? '/courses' : '/courses/$slug';
  }

  // 2. Utilisateur authentifié
  if (isAuthenticated) {
    if (isProfileLoading) return null;

    final isOnboarded = profile != null && profile.isProfileCompleted;
    if (!isOnboarded) {
      if (path == '/onboarding') return null;
      final candidateNext = nextParam ??
          ((path != '/' && path != '/sign-in') ? uri.toString() : null);
      if (candidateNext != null && candidateNext.isNotEmpty) {
        return '/onboarding?next=${Uri.encodeComponent(candidateNext)}';
      }
      return '/onboarding';
    }

    if (path == '/onboarding' || path == '/sign-in') {
      if (nextParam != null && nextParam.startsWith('/')) {
        return nextParam;
      }
      return '/';
    }

    return null;
  }

  // 3. Visiteur non authentifié (mode invité)
  if (path == '/onboarding') {
    return '/sign-in';
  }

  if (path == '/profile') {
    return '/sign-in?next=${Uri.encodeComponent(uri.toString())}';
  }

  if (path == '/battle') {
    final mode = uri.queryParameters['mode'] ?? 'ranked';
    if (mode != 'solo') {
      return '/sign-in?next=${Uri.encodeComponent(uri.toString())}';
    }
  }

  return null;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final session = ref.read(sessionProvider).value;
      final profileAsync = ref.read(currentProfileProvider);

      return resolveRouteRedirect(
        isAuthenticated: session != null,
        isProfileLoading: profileAsync.isLoading,
        profile: profileAsync.value,
        uri: state.uri,
      );
    },
    routes: [
      GoRoute(
        path: '/sign-in',
        builder: (_, state) {
          final isSignUp = state.uri.queryParameters['mode'] == 'signup';
          final nextPath = state.uri.queryParameters['next'];
          return SignInScreen(
            initialSignUp: isSignUp,
            nextPath: nextPath,
          );
        },
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, state) {
          final nextPath = state.uri.queryParameters['next'];
          return OnboardingScreen(nextPath: nextPath);
        },
      ),
      GoRoute(
        path: '/battle',
        builder: (context, state) {
          final modeStr = state.uri.queryParameters['mode'];
          final room = state.uri.queryParameters['room'];
          final stepStr = state.uri.queryParameters['step'];
          final subject = state.uri.queryParameters['subject'];
          final courseSlug = state.uri.queryParameters['course'];
          final step = stepStr != null ? int.tryParse(stepStr) : null;
          final mode = modeStr == 'solo'
              ? BattleMode.solo
              : (modeStr == 'friend' ? BattleMode.friend : BattleMode.ranked);
          return BattleScreen(
            mode: mode,
            roomCode: room,
            stepIndex: step,
            subject: subject,
            courseSlug: courseSlug,
          );
        },
      ),
      GoRoute(
        path: '/quiz/:slug',
        builder: (context, state) {
          final slug = state.pathParameters['slug'] ?? '';
          final subject = state.uri.queryParameters['subject'];
          return BattleScreen(
            mode: BattleMode.solo,
            subject: subject,
            courseSlug: slug,
          );
        },
      ),
      GoRoute(
        path: '/courses/:slug',
        builder: (context, state) {
          final slug = state.pathParameters['slug'] ?? '';
          return CourseDetailScreen(slug: slug);
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/courses',
                builder: (_, state) => CoursesScreen(
                  initialSubjectId: state.uri.queryParameters['subject'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/leaderboard',
                builder: (_, _) => const LeaderboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, state) {
                  final initialTab =
                      state.uri.queryParameters['tab'] == 'friends' ? 1 : 0;
                  return ProfileScreen(initialTabIndex: initialTab);
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.listen(sessionProvider, (_, _) => router.refresh());
  ref.listen(currentProfileProvider, (_, _) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
});
