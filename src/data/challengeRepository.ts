/**
 * Défi par lien : contrat avec les fonctions serveur de la migration 015.
 * Les bonnes réponses n'arrivent qu'après celle du joueur.
 */
import { getSupabase } from '../lib/supabaseClient';
import type { QuizQuestion } from './curriculum';

export type ChallengeError =
  | 'login_required' | 'banned' | 'too_many' | 'no_questions' | 'retry'
  | 'not_found' | 'expired' | 'full' | 'bad_question' | 'network';

export type ChallengeResult<T> = { ok: true; data: T } | { ok: false; error: ChallengeError };

export interface ChallengePlayer {
  name: string;
  score: number;
  isCreator: boolean;
  isMe: boolean;
}

export interface ChallengeView {
  code: string;
  subjectId: string;
  levelId: string;
  total: number;
  expired: boolean;
  creatorName: string;
  /** `null` tant que l'auteur n'a pas fini ses questions. */
  creatorScore: number | null;
  players: ChallengePlayer[];
  mine: { isCreator: boolean; score: number; finished: boolean } | null;
}

export interface ChallengeRun {
  attemptId: string;
  isCreator: boolean;
  /** Questions déjà répondues : on reprend à la suivante. */
  answered: number;
  score: number;
  rivalScore: number;
  questions: QuizQuestion[];
}

export interface ChallengeVerdict {
  isCorrect: boolean;
  selectedIndex: number;
  correctIndex: number;
  explanation: string;
  /** Réponse de l'auteur à la même question ; `null` s'il n'y a pas encore répondu. */
  rivalCorrect: boolean | null;
  score: number;
  finished: boolean;
}

type Row = Record<string, unknown>;
const int = (v: unknown, fallback = 0) => (Number.isFinite(Number(v)) ? Math.trunc(Number(v)) : fallback);
const rows = (v: unknown): Row[] => (Array.isArray(v) ? (v as Row[]) : []);

export function parseChallengeView(d: Row): ChallengeView {
  const mine = d.mine as Row | null | undefined;
  return {
    code: String(d.code),
    subjectId: String(d.subject_id),
    levelId: String(d.level_id),
    total: int(d.total, 5),
    expired: d.expired === true,
    creatorName: String(d.creator_name ?? 'Un élève'),
    creatorScore: d.creator_score == null ? null : int(d.creator_score),
    players: rows(d.players).map((p) => ({
      name: String(p.name ?? 'Élève'),
      score: int(p.score),
      isCreator: p.is_creator === true,
      isMe: p.is_me === true,
    })),
    mine: mine
      ? { isCreator: mine.is_creator === true, score: int(mine.score), finished: mine.finished === true }
      : null,
  };
}

export function parseChallengeRun(d: Row): ChallengeRun {
  return {
    attemptId: String(d.attempt_id),
    isCreator: d.is_creator === true,
    answered: int(d.answered),
    score: int(d.score),
    rivalScore: int(d.rival_score),
    questions: rows(d.questions).map((q, i) => ({
      id: String(q.id ?? `defi-${i}`),
      subject: String(q.subject ?? ''),
      prompt: String(q.prompt ?? ''),
      options: Array.isArray(q.options) ? q.options.map(String) : [],
      correctIndex: -1,
      explanation: '',
      courseSlug: q.course_id ? String(q.course_id) : undefined,
    })),
  };
}

export function parseChallengeVerdict(d: Row): ChallengeVerdict {
  return {
    isCorrect: d.is_correct === true,
    selectedIndex: int(d.selected_index, -1),
    correctIndex: int(d.correct_index, -1),
    explanation: String(d.explanation ?? ''),
    rivalCorrect: typeof d.rival_correct === 'boolean' ? d.rival_correct : null,
    score: int(d.score),
    finished: d.finished === true,
  };
}

async function call<T>(fn: string, args: Row, parse: (d: Row) => T): Promise<ChallengeResult<T>> {
  const sb = getSupabase();
  if (!sb) return { ok: false, error: 'network' };
  const { data, error } = await sb.rpc(fn, args);
  if (error || !data || typeof data !== 'object') {
    console.warn(`[defi] ${fn} :`, error?.message);
    return { ok: false, error: 'network' };
  }
  const d = data as Row;
  if (d.error) return { ok: false, error: String(d.error) as ChallengeError };
  return { ok: true, data: parse(d) };
}

// Jeton de l'élève sans compte : lui permet de reprendre, et évite de rejouer le même défi.
const tokenKey = (code: string) => `nerdsbattle_defi_${code}`;
function readToken(code: string): string | null {
  try {
    return localStorage.getItem(tokenKey(code));
  } catch {
    return null;
  }
}

export const createChallenge = (subjectId: string, levelId: string) =>
  call('create_challenge', { p_subject_id: subjectId, p_level_id: levelId }, (d) => String(d.code));

export const fetchChallenge = (code: string) =>
  call('get_challenge', { p_code: code, p_attempt_id: readToken(code) }, parseChallengeView);

export async function startChallenge(code: string, playerName: string) {
  const res = await call(
    'start_challenge',
    { p_code: code, p_player_name: playerName, p_attempt_id: readToken(code) },
    parseChallengeRun
  );
  if (res.ok) {
    try {
      localStorage.setItem(tokenKey(code), res.data.attemptId);
    } catch {
      // stockage refusé : l'élève pourra jouer, mais pas reprendre
    }
  }
  return res;
}

export const answerChallenge = (attemptId: string, questionIndex: number, selectedIndex: number) =>
  call(
    'answer_challenge',
    { p_attempt_id: attemptId, p_question_index: questionIndex, p_selected_index: selectedIndex },
    parseChallengeVerdict
  );
