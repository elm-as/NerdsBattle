import test from 'node:test';
import assert from 'node:assert/strict';
import type { User } from '@supabase/supabase-js';
import { resolveRouteRedirect } from './elo';
import { mapProfileRow, translateAuthError } from '../data/authRepository';

const user = {
  id: '0b6f1c1e-1111-4222-8333-944455556666',
  email: 'awa.kone@lycee.ci',
  user_metadata: {},
} as unknown as User;

test('un invité peut ouvrir /sign-in pour créer un vrai compte', () => {
  assert.equal(
    resolveRouteRedirect({ isAuthenticated: true, isProfileCompleted: true, pathname: '/sign-in', isGuest: true }),
    null
  );
  // compte réel déjà connecté : renvoyé vers l'accueil
  assert.equal(
    resolveRouteRedirect({ isAuthenticated: true, isProfileCompleted: true, pathname: '/sign-in' }),
    '/'
  );
  // lien « mot de passe oublié » : toujours accessible
  assert.equal(
    resolveRouteRedirect({
      isAuthenticated: true,
      isProfileCompleted: true,
      pathname: '/sign-in',
      search: '?mode=reset',
    }),
    null
  );
});

test('les erreurs Supabase sont traduites pour l’élève', () => {
  assert.equal(translateAuthError({ message: 'Invalid login credentials' }), 'E-mail ou mot de passe incorrect.');
  assert.match(translateAuthError({ message: 'Email not confirmed' }), /Confirme/);
  assert.match(translateAuthError({ message: 'User already registered' }), /existe déjà/);
  assert.match(translateAuthError(new Error('Failed to fetch')), /Internet/);
  assert.equal(translateAuthError({ message: '???' }), 'Une erreur est survenue. Réessaie.');
});

test('profil serveur : statistiques reprises, profil incomplet sans classe ni matières', () => {
  const complete = mapProfileRow(
    {
      name: 'Awa',
      elo: 612,
      wins: 9,
      losses: 3,
      win_streak: 2,
      total_xp: 840,
      level_id: 'terminale-d',
      subjects: ['maths', 'svt'],
      school_name: 'Lycée Classique',
      player_tag: 'NERD-AB12CD',
    },
    user
  );
  assert.equal(complete.id, user.id);
  assert.equal(complete.elo, 612);
  assert.equal(complete.winStreak, 2);
  assert.equal(complete.totalXp, 840);
  assert.equal(complete.isProfileCompleted, true);

  const fresh = mapProfileRow({}, user);
  assert.equal(fresh.elo, 400);
  assert.equal(fresh.name, 'Awa kone');
  assert.equal(fresh.isProfileCompleted, false);
});
