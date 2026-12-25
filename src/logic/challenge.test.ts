import test from 'node:test';
import assert from 'node:assert/strict';
import { challengeMessage, challengeUrl, parseChallengeCode, whatsappUrl } from './challenge';
import { parseChallengeRun, parseChallengeVerdict, parseChallengeView } from '../data/challengeRepository';
import { resolveRouteRedirect } from './elo';

const url = challengeUrl('https://nerdsbattle.netlify.app/', 'ABC234');

test('un code se lit tapé à la main ou collé avec tout le message', () => {
  assert.equal(url, 'https://nerdsbattle.netlify.app/defi/ABC234');
  assert.equal(parseChallengeCode(' abc-234 '), 'ABC234');
  assert.equal(parseChallengeCode(`Tu fais mieux ? ${url}?utm=1`), 'ABC234');
  assert.equal(parseChallengeCode('NB-4821'), null); // ancien format, sans serveur derrière
  assert.equal(parseChallengeCode('ABC10O'), null);
});

test('le message annonce le bon résultat et garde le lien dans WhatsApp', () => {
  const base = { subject: 'Maths', total: 5, url };
  assert.match(challengeMessage({ ...base, score: 4 }), /J'ai fait 4\/5, tu fais mieux \? https:/);
  const rival = { name: 'Awa', score: 3 };
  assert.match(challengeMessage({ ...base, score: 4, rival }), /battu Awa 4 à 3/);
  assert.match(challengeMessage({ ...base, score: 3, rival }), /égalité avec Awa, 3 partout/);
  assert.match(challengeMessage({ ...base, score: 1, rival }), /J'ai fait 1\/5, Awa fait 3/);
  const message = challengeMessage({ ...base, score: 4 });
  assert.equal(new URL(whatsappUrl(message)).searchParams.get('text'), message);
});

test('les réponses du serveur sont lues sans jamais inventer une bonne réponse', () => {
  const run = parseChallengeRun({
    attempt_id: 'a', answered: 1, rival_score: 1,
    questions: [{ id: 'q', prompt: 'x', options: ['a', 'b'], course_id: 'c1', correct_index: 1 }],
  });
  assert.equal(run.questions[0].correctIndex, -1);
  assert.equal(run.questions[0].courseSlug, 'c1');
  const view = parseChallengeView({ code: 'ABC234', creator_score: null, players: null, mine: null });
  assert.equal(view.creatorScore, null);
  assert.deepEqual(view.players, []);
  assert.equal(parseChallengeVerdict({ rival_correct: null }).rivalCorrect, null);
  assert.equal(parseChallengeVerdict({ rival_correct: false }).rivalCorrect, false);
});

test('un lien de défi s’ouvre sans compte et sans passer par la configuration', () => {
  for (const isAuthenticated of [true, false]) {
    assert.equal(
      resolveRouteRedirect({ isAuthenticated, isProfileCompleted: false, pathname: '/defi/ABC234' }),
      null
    );
  }
});

test('un nouveau visiteur atteint la connexion sans passer par la configuration', () => {
  const base = { isAuthenticated: true, isProfileCompleted: false, pathname: '/sign-in', search: '?mode=signup&next=%2F%3Fdefi%3D1' };
  assert.equal(resolveRouteRedirect({ ...base, isGuest: true }), null);
  // Compte connecté mais pas encore configuré : la configuration garde la destination.
  assert.equal(resolveRouteRedirect({ ...base, isGuest: false }), '/onboarding?next=%2F%3Fdefi%3D1');
});
