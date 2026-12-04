import test from 'node:test';
import assert from 'node:assert/strict';
import { mapServerQuestion, parseRoomResponse } from '../data/onlineDuelRepository';

const serverQuestions = [
  { id: 'q1', subject: 'maths', prompt: 'Combien vaut $2+2$ ?', options: ['3', '4', '5', '6'], type: 'mcq' },
  { id: 'q2', prompt: 'La Terre tourne.', options: ['Vrai', 'Faux'], type: 'truefalse' },
  { id: 'q3', prompt: '', options: ['a', 'b'] },
  { id: 'q4', prompt: 'Sans options', options: [] },
];

test('salle créée (hôte) : pas encore d’adversaire, questions sans bonne réponse', () => {
  const room = parseRoomResponse(
    { room_id: 'r-1', role: 'host', status: 'waiting', questions: serverQuestions },
    'maths'
  );
  assert.ok(room);
  assert.equal(room.role, 'host');
  assert.equal(room.opponent, null);
  assert.deepEqual(room.questions.map((q) => q.id), ['q1', 'q2']); // q3, q4 invalides écartées
  assert.ok(room.questions.every((q) => q.correctIndex === -1 && q.explanation === ''));
  assert.equal(room.questions[1].subject, 'maths');
});

test('salle rejointe (invité) : adversaire connu immédiatement', () => {
  const room = parseRoomResponse(
    {
      room_id: 'r-2',
      role: 'guest',
      opponent_id: 'u-host',
      opponent_name: 'Awa',
      opponent_elo: 612,
      questions: serverQuestions.slice(0, 1),
    },
    'maths'
  );
  assert.deepEqual(room?.opponent, { id: 'u-host', name: 'Awa', elo: 612 });
});

test('réponses serveur invalides ignorées', () => {
  assert.equal(parseRoomResponse(null, 'maths'), null);
  assert.equal(parseRoomResponse({ role: 'host' }, 'maths'), null);
  assert.equal(mapServerQuestion('texte', 'maths', 0), null);
  // une question serveur ne contient jamais la bonne réponse, même si on l'y glisse
  const q = mapServerQuestion({ prompt: 'x ?', options: ['a', 'b'], correct_index: 1 }, 'maths', 0);
  assert.equal(q?.correctIndex, -1);
});
