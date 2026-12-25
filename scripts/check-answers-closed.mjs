/**
 * Vérifie sur le vrai serveur, avec la clé publique de l'app, que les réponses sont fermées.
 * Lecture seule. Usage : node --env-file=.env scripts/check-answers-closed.mjs
 */
const url = process.env.VITE_SUPABASE_URL?.replace(/\/$/, '');
const key = process.env.VITE_SUPABASE_ANON_KEY;
if (!url || !key) throw new Error('VITE_SUPABASE_URL et VITE_SUPABASE_ANON_KEY sont nécessaires.');
const headers = { apikey: key, Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' };
const read = (path) => fetch(`${url}/rest/v1/${path}`, { headers });
const call = (fn, body) => fetch(`${url}/rest/v1/rpc/${fn}`, { method: 'POST', headers, body: JSON.stringify(body) });

const closed = [
  ['les questions des cours', () => read('courses?select=questions&limit=1')],
  ['les cours en entier', () => read('courses?select=*&limit=1')],
  ['le filtre sur les réponses', () => read('courses?select=id&questions=not.is.null&limit=1')],
  ['les réponses des duels', () => read('game_room_secrets?limit=1')],
  ['les parties en cours', () => read('quiz_sessions?limit=1')],
  ['les défis', () => read('challenges?limit=1')],
  ['les questions générées', () => read('generated_questions?limit=1')],
  ['la correction hors partie', () => call('validate_course_question_answer', { p_course_id: 'x', p_question_index: 0, p_selected_index: 0 })],
  ['l’ancienne liste de questions', () => call('get_public_course_questions', { p_limit: 1 })],
];

let failed = 0;
const report = (ok, text) => {
  if (!ok) failed += 1;
  console.log(`${ok ? 'OK    ' : 'OUVERT'} ${text}`);
};
await Promise.all(
  closed.map(async ([label, request]) => {
    const { status } = await request();
    report([401, 403, 404].includes(status), `${label} (${status})`);
  })
);
const lesson = await read('courses?select=id,title,lesson&limit=1');
report(lesson.ok, `les leçons restent lisibles (${lesson.status})`);
const catalog = await (await read('courses?select=id,subject_id,level_id,slug,title,summary,estimated_minutes&level_id=eq.terminale')).text();
report(catalog.length > 0 && catalog.length < 300 * 1024, `catalogue de Terminale : ${Math.round(catalog.length / 1024)} Ko avant compression`);
process.exitCode = failed ? 1 : 0;
