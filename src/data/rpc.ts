import { getSupabase } from '../lib/supabaseClient';
import type { QuizQuestion } from './curriculum';

export type Row = Record<string, unknown>;
export type RpcResult<T, E extends string> = { ok: true; data: T } | { ok: false; error: E | 'network' };

/** Appelle une fonction du serveur qui répond `{ error }` ou un objet. */
export async function callRpc<T, E extends string>(
  fn: string,
  args: Row,
  parse: (d: Row) => T
): Promise<RpcResult<T, E>> {
  const sb = getSupabase();
  if (!sb) return { ok: false, error: 'network' };
  const { data, error } = await sb.rpc(fn, args);
  if (error || !data || typeof data !== 'object') {
    console.warn(`[serveur] ${fn} :`, error?.message);
    return { ok: false, error: 'network' };
  }
  const d = data as Row;
  if (d.error) return { ok: false, error: String(d.error) as E };
  return { ok: true, data: parse(d) };
}

/** Questions du serveur, sans bonne réponse : la correction arrive après celle de l'élève. */
export function parseQuestions(raw: unknown): QuizQuestion[] {
  return (Array.isArray(raw) ? (raw as Row[]) : []).map((q, i) => ({
    id: String(q.id ?? `q-${i}`),
    subject: String(q.subject ?? ''),
    prompt: String(q.prompt ?? ''),
    options: Array.isArray(q.options) ? q.options.map(String) : [],
    correctIndex: -1,
    explanation: '',
    chapterRef: q.chapter ? String(q.chapter) : undefined,
    courseSlug: q.course_id ? String(q.course_id) : undefined,
  }));
}
