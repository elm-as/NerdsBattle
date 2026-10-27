import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/logic/auth_providers.dart';
import '../auth/ui/sign_in_screen.dart';
import '../battle/ui/battle_screen.dart';
import '../home/ui/home_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final isSignedIn = ref.read(sessionProvider).value != null;
      final isOnSignIn = state.matchedLocation == '/sign-in';
      if (!isSignedIn) return isOnSignIn ? null : '/sign-in';
      return isOnSignIn ? '/' : null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/sign-in', builder: (_, _) => const SignInScreen()),
      GoRoute(path: '/battle', builder: (_, _) => const BattleScreen()),
    ],
  );
  ref.listen(sessionProvider, (_, _) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
});
