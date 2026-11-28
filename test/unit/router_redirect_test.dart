import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/app/app_router.dart';
import 'package:nerdsbattle_app/profile/data/player_profile.dart';

void main() {
  const completedProfile = PlayerProfile(
    id: 'user-1',
    name: 'Kouamé',
    elo: 1120,
    levelId: 'terminale-c',
    schoolName: 'Lycée Classique',
    subjects: ['maths', 'physique'],
  );

  const incompleteProfile = PlayerProfile(
    id: 'user-2',
    name: 'Awa',
    elo: 1000,
  );

  group('resolveRouteRedirect — Aliases de routes (compatibilité NerdsBattle)', () {
    test('redirige /login vers /sign-in?mode=signin', () {
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/login'),
          isAuthenticated: false,
          isProfileLoading: false,
          profile: null,
        ),
        '/sign-in?mode=signin',
      );
    });

    test('redirige /signup et /register vers /sign-in?mode=signup en préservant ?next', () {
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/signup?next=%2Fbattles'),
          isAuthenticated: false,
          isProfileLoading: false,
          profile: null,
        ),
        '/sign-in?mode=signup&next=%2Fbattles',
      );
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/register'),
          isAuthenticated: false,
          isProfileLoading: false,
          profile: null,
        ),
        '/sign-in?mode=signup',
      );
    });

    test('redirige /leaderboards vers /leaderboard et /friends vers /profile?tab=friends', () {
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/leaderboards'),
          isAuthenticated: false,
          isProfileLoading: false,
          profile: null,
        ),
        '/leaderboard',
      );
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/friends'),
          isAuthenticated: true,
          isProfileLoading: false,
          profile: completedProfile,
        ),
        '/profile?tab=friends',
      );
    });

    test('redirige /course/:slug vers /courses/:slug et /play vers /', () {
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/course/cinematique'),
          isAuthenticated: false,
          isProfileLoading: false,
          profile: null,
        ),
        '/courses/cinematique',
      );
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/play'),
          isAuthenticated: false,
          isProfileLoading: false,
          profile: null,
        ),
        '/',
      );
    });
  });

  group('resolveRouteRedirect — Garde Invité (Non authentifié)', () {
    test('autorise /, /courses, /leaderboard, /battle?mode=solo et /quiz/:slug en invité', () {
      for (final url in [
        '/',
        '/courses',
        '/courses/cinematique',
        '/leaderboard',
        '/battle?mode=solo',
        '/quiz/equations-differentielles?subject=maths',
      ]) {
        expect(
          resolveRouteRedirect(
            uri: Uri.parse(url),
            isAuthenticated: false,
            isProfileLoading: false,
            profile: null,
          ),
          isNull,
          reason: 'La route $url doit être accessible en mode invité',
        );
      }
    });

    test('bloque /profile, /onboarding et /battle classé en invité avec redirection ?next', () {
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/profile'),
          isAuthenticated: false,
          isProfileLoading: false,
          profile: null,
        ),
        '/sign-in?next=%2Fprofile',
      );
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/battle?mode=ranked&subject=maths'),
          isAuthenticated: false,
          isProfileLoading: false,
          profile: null,
        ),
        '/sign-in?next=%2Fbattle%3Fmode%3Dranked%26subject%3Dmaths',
      );
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/onboarding'),
          isAuthenticated: false,
          isProfileLoading: false,
          profile: null,
        ),
        '/sign-in',
      );
    });
  });

  group('resolveRouteRedirect — Utilisateur Authentifié & Onboarding', () {
    test('redirige vers /onboarding si profile est null ou incomplet (hors chargement)', () {
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/'),
          isAuthenticated: true,
          isProfileLoading: false,
          profile: null,
        ),
        '/onboarding',
      );
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/sign-in?next=%2Fcourses'),
          isAuthenticated: true,
          isProfileLoading: false,
          profile: incompleteProfile,
        ),
        '/onboarding?next=%2Fcourses',
      );
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/sign-in?next=%2Fquiz%2Fequations-differentielles'),
          isAuthenticated: true,
          isProfileLoading: false,
          profile: incompleteProfile,
        ),
        '/onboarding?next=%2Fquiz%2Fequations-differentielles',
      );
    });

    test('redirige un utilisateur onboardé depuis /sign-in ou /onboarding vers ?next ou /', () {
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/sign-in?next=%2Fprofile'),
          isAuthenticated: true,
          isProfileLoading: false,
          profile: completedProfile,
        ),
        '/profile',
      );
      expect(
        resolveRouteRedirect(
          uri: Uri.parse('/onboarding'),
          isAuthenticated: true,
          isProfileLoading: false,
          profile: completedProfile,
        ),
        '/',
      );
    });
  });
}
