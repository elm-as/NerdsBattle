/**
 * Preuve que les bonnes réponses sont hors de portée avant que l'élève ait répondu,
 * et qu'un duel classé entre deux comptes va jusqu'au bout.
 * Lancer : npm run test:db
 */
import assert from 'node:assert/strict';
import { before, beforeEach, test } from 'node:test';
import { as, makeDb, rpc } from './db.mjs';

const id = (n) => `00000000-0000-4000-8000-${String(n).padStart(12, '0')}`;
const [AWA, KOFI, YAO, MARIAM] = [1, 2, 3, 4].map(id);
let db;

/** 6 questions par cours. « BON » marque la bonne réponse, rangée en 2e place comme souvent en base. */
const questions = (course) =>
  JSON.stringify(
    [1, 2, 3, 4, 5, 6].map((i) => ({
      type: 'mcq',
      prompt: `${course} question ${i}`,
      options: ['faux 1', 'BON', 'faux 2', 'faux 3'],
      answer: '1',
      explanation: `SECRET ${course} ${i}`,
    }))
  );

before(async () => {
  db = await makeDb();
  for (const [course, subject, level] of [
    ['m1', 'maths', 'terminale'], ['m2', 'maths', 'terminale'], ['p1', 'physique', 'terminale'], ['s1', 'maths', 'sixieme'],
  ]) {
    await db.query(
      `insert into public.courses (id, slug, title, subject_id, level_id, lesson, questions) values ($1, $1, $1, $2, $3, 'leçon', $4)`,
      [course, subject, level, questions(course)]
    );
  }
  for (const [user, name, level, elo] of [
    [AWA, 'Awa', 'terminale-c', 500], [KOFI, 'Kofi', 'terminale-c', 520],
    [YAO, 'Yao', 'terminale-d', 500], [MARIAM, 'Mariam', 'terminale-c', 900],
  ]) {
    await db.query(`insert into auth.users (id, email, raw_user_meta_data) values ($1, $2, $3)`, [user, `${name}@test.ci`, { name }]);
    await db.query(
      `insert into public.profiles (id, name, level_id, elo) values ($1, $2, $3, $4)
       on conflict (id) do update set name = excluded.name, level_id = excluded.level_id, elo = excluded.elo`,
      [user, name, level, elo]
    );
  }
});

beforeEach(() => db.exec('delete from public.game_rooms'));

const refused = (promise) => assert.rejects(promise, /permission denied/);
const noAnswer = (value) => assert.doesNotMatch(JSON.stringify(value), /correct_index|explanation|SECRET|"answer"/);

// --- Lecture directe ------------------------------------------------------------------

test('aucune table ne laisse lire les réponses, avec ou sans compte', async () => {
  for (const who of [null, AWA]) {
    await refused(as(db, who, 'select questions from public.courses'));
    await refused(as(db, who, 'select * from public.courses'));
    for (const table of ['generated_questions', 'game_room_secrets', 'quiz_sessions', 'challenges']) {
      await refused(as(db, who, `select * from public.${table}`));
    }
    // Le filtre ne doit pas non plus permettre de deviner la réponse.
    await refused(as(db, who, `select id from public.courses where questions::text like '%BON%'`));
    const rows = await as(db, who, 'select id, title, lesson from public.courses');
    assert.equal(rows.length, 4, 'les cours restent lisibles');
  }
});

test('seules les fonctions prévues sont appelables', async () => {
  const callable = async (role) =>
    (await db.query(
      `select distinct proname from pg_proc where pronamespace = 'public'::regnamespace
       and prorettype <> 'trigger'::regtype and has_function_privilege($1, oid, 'execute') order by 1`, [role]
    )).rows.map((r) => r.proname);
  const pure = ['compute_elo_delta', 'resolve_elo_division', 'resolve_elo_rank', 'resolve_question_correct_index'];
  const visitor = ['answer_challenge', 'answer_quiz', 'get_challenge', 'get_leaderboard_by_level', 'get_leaderboard_by_subject',
    'get_top_schools', 'start_challenge', 'start_quiz', ...pure];
  const student = [
    ...visitor, 'claim_daily_chest_xp', 'claim_daily_mission', 'create_challenge', 'create_or_join_ranked_room',
    'delete_user_account', 'finish_battle_match', 'forfeit_battle_match', 'get_my_profile', 'get_or_assign_daily_missions',
    'get_weekly_league', 'set_streak_goal', 'submit_battle_answer', 'touch_last_seen',
  ];
  assert.deepEqual((await callable('anon')).filter((f) => !visitor.includes(f)), []);
  assert.deepEqual((await callable('authenticated')).filter((f) => !student.includes(f)), []);
});

// --- Entraînement et duel contre Delaty -----------------------------------------------

for (const [label, who] of [['sans compte', null], ['avec un compte', AWA]]) {
  test(`entraînement ${label} : la réponse n'arrive qu'après celle de l'élève`, async () => {
    const quiz = await rpc(db, who, 'start_quiz', { p_subject_id: 'maths', p_level_id: 'terminale-c' });
    assert.equal(quiz.questions.length, 5);
    assert.ok(quiz.questions.every((q) => /^m[12] /.test(q.prompt)), 'questions de la bonne classe');
    noAnswer(quiz);

    const skip = await rpc(db, who, 'answer_quiz', { p_session_id: quiz.session_id, p_question_index: 3, p_selected_index: 0 });
    assert.deepEqual(skip, { error: 'bad_question' }, 'impossible de sauter à une question suivante');

    for (let i = 0; i < 5; i++) {
      const good = quiz.questions[i].options.indexOf('BON');
      const pick = i === 0 ? (good + 1) % 4 : good;
      const v = await rpc(db, who, 'answer_quiz', { p_session_id: quiz.session_id, p_question_index: i, p_selected_index: pick });
      assert.equal(v.is_correct, i !== 0);
      assert.equal(v.correct_index, good);
      assert.match(v.explanation, /^SECRET m[12] \d$/);
      assert.ok(v.explanation.endsWith(quiz.questions[i].prompt.at(-1)), 'explication de la bonne question');
      assert.equal(v.finished, i === 4);
      if (i === 4) assert.equal(v.score, 4);
      if (i === 4 && who) assert.equal(v.reward.xp_gained, 90, 'XP calculée sur le score du serveur');
    }
    const again = await rpc(db, who, 'answer_quiz', { p_session_id: quiz.session_id, p_question_index: 0, p_selected_index: quiz.questions[0].options.indexOf('BON') });
    assert.equal(again.is_correct, false, 'la première réponse reste');
    assert.equal(again.score, 4);
  });
}

test('la partie d’un élève est inutilisable par un autre, et le quiz d’un cours reste sur ce cours', async () => {
  const quiz = await rpc(db, AWA, 'start_quiz', { p_subject_id: 'physique', p_level_id: 'terminale-c', p_course_id: 'p1' });
  assert.ok(quiz.questions.every((q) => q.course_id === 'p1'));
  for (const other of [KOFI, null]) {
    const r = await rpc(db, other, 'answer_quiz', { p_session_id: quiz.session_id, p_question_index: 0, p_selected_index: 0 });
    assert.deepEqual(r, { error: 'not_found' });
  }
});

test('les choix sont mélangés, sauf quand l’explication les cite par leur place', async () => {
  const seen = [0, 0, 0, 0];
  for (let i = 0; i < 80; i++) {
    const quiz = await rpc(db, null, 'start_quiz', { p_subject_id: 'maths', p_level_id: 'terminale' });
    for (const q of quiz.questions) seen[q.options.indexOf('BON')] += 1;
  }
  for (const n of seen) assert.ok(n > 60 && n < 140, `400 tirages, attendu vers 100 par place : ${seen}`);

  const order = async (q) => (await db.query('select public.question_option_order($1) o', [q])).rows[0].o;
  const options = ['un', 'deux', 'trois', 'quatre'];
  for (let i = 0; i < 12; i++) {
    assert.deepEqual(await order({ options, explanation: 'La réponse B est juste.' }), [0, 1, 2, 3]);
    assert.deepEqual(await order({ options, explanation: 'Option 1 is incorrect.' }), [0, 1, 2, 3]);
    assert.deepEqual(await order({ options: ['x', 'y', 'A et B', 'z'], explanation: '' }), [0, 1, 2, 3]);
    assert.deepEqual(await order({ type: 'truefalse', explanation: '' }), [0, 1]);
  }
  const mixed = new Set();
  for (let i = 0; i < 12; i++) mixed.add(String(await order({ options, explanation: 'La réponse est simple. Choix à faire.' })));
  assert.ok(mixed.size > 1);
});

// --- Défi par lien --------------------------------------------------------------------

test('défi : réponses cachées, choix identiques pour tous, XP du score serveur', async () => {
  const { code } = await rpc(db, KOFI, 'create_challenge', { p_subject_id: 'maths', p_level_id: 'terminale-c' });
  const run = await rpc(db, KOFI, 'start_challenge', { p_code: code, p_player_name: '', p_attempt_id: null });
  const guest = await rpc(db, null, 'start_challenge', { p_code: code, p_player_name: 'Ami', p_attempt_id: null });
  noAnswer(run);
  noAnswer(guest);
  noAnswer(await rpc(db, null, 'get_challenge', { p_code: code, p_attempt_id: null }));
  assert.deepEqual(run.questions, guest.questions);

  const xp = async () => (await db.query('select total_xp from public.profiles where id = $1', [KOFI])).rows[0].total_xp;
  const start = await xp();
  for (let i = 0; i < 5; i++) {
    const v = await rpc(db, KOFI, 'answer_challenge', {
      p_attempt_id: run.attempt_id, p_question_index: i, p_selected_index: run.questions[i].options.indexOf('BON'),
    });
    assert.equal(v.is_correct, true);
  }
  assert.equal(await xp(), start + 110);
});

// --- Duel classé ----------------------------------------------------------------------

const search = (user, subject = 'maths') =>
  rpc(db, user, 'create_or_join_ranked_room', { p_subject_id: subject, p_level_id: 'terminale-c', p_mode: '1v1' });

test('duel : jamais deux séries différentes, même si l’app ment sur la classe', async () => {
  assert.equal((await search(AWA)).role, 'host');
  assert.equal((await search(YAO)).role, 'host', 'Yao est en Terminale D : pas d’adversaire');
  assert.equal((await search(KOFI, 'physique')).role, 'host', 'autre matière');
  const joined = await search(KOFI);
  assert.equal(joined.role, 'guest');
  assert.equal(joined.opponent_id, AWA);
});

test('duel : l’Elo le plus proche d’abord', async () => {
  // Deux salles ouvertes en même temps, comme si les deux élèves étaient arrivés ensemble.
  await search(MARIAM);
  await db.exec(`update public.game_rooms set level_id = 'attente'`);
  await search(AWA);
  await db.exec(`update public.game_rooms set level_id = 'terminale-c'`);
  assert.equal((await search(KOFI)).opponent_id, AWA, 'Kofi (520) : Awa (500) avant Mariam (900)');
});

test('duel : une salle que son hôte va abandonner n’est plus rejointe', async () => {
  await search(AWA);
  await db.exec(`update public.game_rooms set created_at = now() - interval '14.5 seconds'`);
  assert.equal((await search(KOFI)).role, 'host');
});

test('duel entre deux comptes, jusqu’au bout', async () => {
  const host = await search(AWA);
  const guest = await search(KOFI);
  assert.equal(guest.room_id, host.room_id);
  assert.deepEqual(guest.questions, host.questions, 'mêmes questions, même ordre des choix');
  assert.doesNotMatch(JSON.stringify(host.questions), /m[12]_|course_id/, 'le chapitre reste caché pendant le duel');
  noAnswer(host);
  noAnswer(guest);
  await refused(as(db, AWA, 'select * from public.game_rooms'));
  assert.equal((await as(db, AWA, 'select guest_id, guest_name, guest_elo, status from public.game_rooms'))[0].guest_id, KOFI);
  await refused(as(db, AWA, `update public.game_rooms set host_score = 5`));

  const play = async (user, rights) => {
    for (let i = 0; i < 5; i++) {
      const good = host.questions[i].options.indexOf('BON');
      const v = await rpc(db, user, 'submit_battle_answer', {
        p_room_id: host.room_id, p_question_index: i, p_selected_index: i < rights ? good : (good + 1) % 4,
      });
      assert.equal(v.is_correct, i < rights);
      assert.equal(v.correct_index, good);
    }
  };
  await play(AWA, 5);
  assert.equal((await rpc(db, AWA, 'finish_battle_match', { p_room_id: host.room_id })).pending, true, 'Kofi joue encore');
  await play(KOFI, 2);
  const end = await rpc(db, KOFI, 'finish_battle_match', { p_room_id: host.room_id });
  assert.equal(end.winner_id, AWA);
  assert.deepEqual([end.host_score, end.guest_score], [5, 2]);

  const elo = Object.fromEntries((await db.query('select name, elo, wins, losses from public.profiles')).rows.map((r) => [r.name, r]));
  assert.ok(elo.Awa.elo > 500 && elo.Awa.wins === 1);
  assert.ok(elo.Kofi.elo < 520 && elo.Kofi.losses === 1);
  const twice = await rpc(db, AWA, 'finish_battle_match', { p_room_id: host.room_id });
  assert.equal(twice.already_committed, true, 'l’Elo ne bouge qu’une fois');
});
