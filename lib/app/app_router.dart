import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/logic/auth_providers.dart';
import '../auth/ui/sign_in_screen.dart';
import '../battle/logic/battle_state.dart';
import '../battle/ui/battle_screen.dart';
import '../home/ui/home_screen.dart';
import '../leaderboard/ui/leaderboard_screen.dart';
import '../play/ui/play_screen.dart';
import '../profile/ui/profile_screen.dart';
import '../subjects/ui/course_detail_screen.dart';
import '../subjects/ui/courses_screen.dart';
import 'main_scaffold.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final isAllowed = ref.read(sessionProvider).value != null || ref.read(guestModeProvider);
      final isOnSignIn = state.matchedLocation == '/sign-in';
      if (!isAllowed) return isOnSignIn ? null : '/sign-in';
      return isOnSignIn ? '/' : null;
    },
    routes: [
      GoRoute(
        path: '/sign-in',
        builder: (_, _) => const SignInScreen(),
      ),
      GoRoute(
        path: '/battle',
        builder: (context, state) {
          final modeStr = state.uri.queryParameters['mode'];
          final room = state.uri.queryParameters['room'];
          final mode = modeStr == 'solo'
              ? BattleMode.solo
              : (modeStr == 'friend' ? BattleMode.friend : BattleMode.ranked);
          return BattleScreen(mode: mode, roomCode: room);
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
                path: '/play',
                builder: (_, _) => const PlayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/courses',
                builder: (_, _) => const CoursesScreen(),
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
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.listen(sessionProvider, (_, _) => router.refresh());
  ref.listen(guestModeProvider, (_, _) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
});

