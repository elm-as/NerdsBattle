/**
 * Duel classé en ligne : contrat avec les RPC serveur de la migration 001
 * (create_or_join_ranked_room, submit_battle_answer, finish_battle_match,
 * forfeit_battle_match) et canal Realtime entre les deux joueurs.
 *
 * Le serveur est l'unique arbitre : les bonnes réponses ne quittent jamais
 * `game_room_secrets`, chaque réponse est validée et horodatée côté Postgres,
 * et l'Elo est calculé une seule fois (results_committed).
 */
import type { RealtimeChannel } from '@supabase/supabase-js';
import { getSupabase } from '../lib/supabaseClient';
import type { QuizQuestion } from './curriculum';

export interface OnlineOpponent {
  id: string;
  name: string;
  elo: number;
}

export interface OnlineRoom {
  roomId: string;
  role: 'host' | 'guest';
  questions: QuizQuestion[];
  /** Connu immédiatement pour l'invité (salle rejointe) ; l'hôte l'apprend par le canal. */
  opponent: OnlineOpponent | null;
}

export interface AnswerVerdict {
  isCorrect: boolean;
  correctIndex: number;
  explanation: string;
  hostScore: number;
  guestScore: number;
  duplicate: boolean;
}

export interface MatchSettlement {
  hostScore: number;
  guestScore: number;
  winnerId: string | null;
  /** Le serveur refuse de clore : l'adversaire n'a pas fini et le temps n'est pas écoulé. */
  pending: boolean;
  retryAfterMs: number;
}

const UNKNOWN_CORRECT_INDEX = -1;

function toInt(v: unknown, fallback = 0): number {
  const n = Number(v);
  return Number.isFinite(n) ? Math.trunc(n) : fallback;
}

/** Question serveur (sans bonne réponse) → format de l'app ; la correction arrive après la réponse. */
export function mapServerQuestion(raw: unknown, subjectId: string, idx: number): QuizQuestion | null {
  if (!raw || typeof raw !== 'object') return null;
  const q = raw as Record<string, unknown>;
  const prompt = String(q.prompt ?? '').trim();
  const options = Array.isArray(q.options) ? (q.options as unknown[]).map((o) => String(o ?? '')) : [];
  if (!prompt || options.length < 2) return null;
  return {
    id: String(q.id ?? `online-${idx}`),
    subject: String(q.subject ?? subjectId),
    prompt,
    options,
    correctIndex: UNKNOWN_CORRECT_INDEX,
    explanation: '',
  };
}

export function parseRoomResponse(raw: unknown, subjectId: string): OnlineRoom | null {
  if (!raw || typeof raw !== 'object') return null;
  const data = raw as Record<string, unknown>;
  const roomId = String(data.room_id ?? '');
  if (!roomId) return null;
  const questions = (Array.isArray(data.questions) ? data.questions : [])
    .map((q, i) => mapServerQuestion(q, subjectId, i))
    .filter((q): q is QuizQuestion => q !== null);
  const role = data.role === 'guest' ? 'guest' : 'host';
  const opponent =
    role === 'guest' && data.opponent_id
      ? {
          id: String(data.opponent_id),
          name: String(data.opponent_name ?? 'Adversaire'),
          elo: toInt(data.opponent_elo, 400),
        }
      : null;
  return { roomId, role, questions, opponent };
}

export async function createOrJoinRankedRoom(subjectId: string, levelId: string): Promise<OnlineRoom | null> {
  const sb = getSupabase();
  if (!sb) return null;
  const { data, error } = await sb.rpc('create_or_join_ranked_room', {
    p_subject_id: subjectId,
    p_level_id: levelId,
    p_mode: '1v1',
  });
  if (error) {
    console.warn('[duel] matchmaking serveur indisponible :', error.message);
    return null;
  }
  return parseRoomResponse(data, subjectId);
}

export async function submitAnswer(
  roomId: string,
  questionIndex: number,
  selectedIndex: number
): Promise<AnswerVerdict | 'network' | null> {
  const sb = getSupabase();
  if (!sb) return null;
  const send = () =>
    sb.rpc('submit_battle_answer', {
      p_room_id: roomId,
      p_question_index: questionIndex,
      p_selected_index: selectedIndex,
    });
  let { data, error } = await send();
  // Réseau mobile : une coupure courte ne doit pas coûter la question.
  for (const pause of [800, 2000]) {
    if (!error) break;
    await new Promise((r) => setTimeout(r, pause));
    ({ data, error } = await send());
  }
  if (error || !data || typeof data !== 'object') {
    console.warn('[duel] validation serveur indisponible :', error?.message);
    return 'network'; // la réponse n'est pas partie : l'élève peut la renvoyer
  }
  const d = data as Record<string, unknown>;
  if (d.error && !d.duplicate) return null;
  return {
    isCorrect: Boolean(d.is_correct),
    correctIndex: toInt(d.correct_index, UNKNOWN_CORRECT_INDEX),
    explanation: String(d.explanation ?? ''),
    hostScore: toInt(d.host_score),
    guestScore: toInt(d.guest_score),
    duplicate: Boolean(d.duplicate),
  };
}

export async function finishMatch(roomId: string): Promise<MatchSettlement | null> {
  const sb = getSupabase();
  if (!sb) return null;
  const { data, error } = await sb.rpc('finish_battle_match', { p_room_id: roomId });
  if (error || !data || typeof data !== 'object') {
    console.warn('[duel] finalisation serveur impossible :', error?.message);
    return null;
  }
  return parseSettlement(data);
}

export function parseSettlement(data: object): MatchSettlement {
  const d = data as Record<string, unknown>;
  return {
    hostScore: toInt(d.host_score),
    guestScore: toInt(d.guest_score),
    winnerId: d.winner_id ? String(d.winner_id) : null,
    pending: d.pending === true,
    retryAfterMs: Math.min(5000, Math.max(1000, toInt(d.retry_after_ms, 2000))),
  };
}

/**
 * Clôt le duel en réessayant tant que le serveur répond « pas encore »
 * (migration 002), au plus `maxWaitMs`. Sans la migration 002, un seul appel suffit.
 */
export async function finishMatchWhenReady(
  roomId: string,
  maxWaitMs: number,
  isCancelled: () => boolean = () => false
): Promise<MatchSettlement | null> {
  const deadline = Date.now() + maxWaitMs;
  let settlement = await finishMatch(roomId);
  while (settlement?.pending && Date.now() < deadline && !isCancelled()) {
    await new Promise((r) => setTimeout(r, settlement!.retryAfterMs));
    settlement = await finishMatch(roomId);
  }
  return settlement;
}

/** Annule une salle en attente, ou déclare forfait pendant un duel commencé. */
export async function forfeitMatch(roomId: string): Promise<void> {
  const sb = getSupabase();
  if (!sb) return;
  const { error } = await sb.rpc('forfeit_battle_match', { p_room_id: roomId });
  if (error) console.warn('[duel] forfait non enregistré :', error.message);
}

/**
 * Secours si le temps réel ne passe pas : l'hôte relit sa salle pour savoir si un invité
 * l'a rejointe. `null` si la lecture est refusée (RLS) ou si personne n'est encore là.
 */
export async function fetchRoomGuest(roomId: string): Promise<OnlineOpponent | null> {
  const sb = getSupabase();
  if (!sb) return null;
  const { data, error } = await sb
    .from('game_rooms')
    .select('guest_id, guest_name, guest_elo, status')
    .eq('id', roomId)
    .maybeSingle();
  if (error || !data) return null;
  const row = data as Record<string, unknown>;
  if (!row.guest_id || row.status !== 'playing') return null;
  return { id: String(row.guest_id), name: String(row.guest_name ?? 'Adversaire'), elo: toInt(row.guest_elo, 400) };
}

/** Elo actuel du compte, relu après le calcul serveur. */
export async function fetchOwnElo(userId: string): Promise<number | null> {
  const sb = getSupabase();
  if (!sb) return null;
  const { data, error } = await sb.from('profiles').select('elo').eq('id', userId).maybeSingle();
  if (error || !data) return null;
  const elo = Number((data as { elo?: unknown }).elo);
  return Number.isFinite(elo) ? elo : null;
}

// ---------------------------------------------------------------------------
// Canal temps réel entre les deux joueurs (Realtime Broadcast)
// ---------------------------------------------------------------------------

export interface DuelChannelHandlers {
  onOpponentPresent: (opponent: OnlineOpponent) => void;
  onOpponentAnswer: (questionIndex: number, correct: boolean) => void;
  onOpponentLeft: () => void;
}

/**
 * Poignée de main robuste : chacun envoie `hello` toutes les 1,5 s tant qu'il n'a pas vu
 * l'autre (un message émis avant l'abonnement de l'autre serait perdu) ; l'hôte répond à
 * chaque `hello`, l'invité non, ce qui évite tout ping-pong infini.
 */
export class DuelChannel {
  private channel: RealtimeChannel | null = null;
  private helloTimer: ReturnType<typeof setInterval> | null = null;
  private opponentSeen = false;

  constructor(
    private readonly roomId: string,
    private readonly role: 'host' | 'guest',
    private readonly self: OnlineOpponent,
    private readonly handlers: DuelChannelHandlers
  ) {}

  join(): boolean {
    const sb = getSupabase();
    if (!sb) return false;
    const ch = sb.channel(`duel:${this.roomId}`, { config: { broadcast: { self: false } } });
    this.channel = ch;

    ch.on('broadcast', { event: 'hello' }, ({ payload }) => {
      const p = payload as Partial<OnlineOpponent>;
      if (!p?.id || p.id === this.self.id) return;
      if (this.role === 'host') this.sendHello();
      if (!this.opponentSeen) {
        this.opponentSeen = true;
        this.stopHello();
        this.handlers.onOpponentPresent({ id: p.id, name: String(p.name ?? 'Adversaire'), elo: toInt(p.elo, 400) });
      }
    });
    ch.on('broadcast', { event: 'answer' }, ({ payload }) => {
      const p = payload as { id?: string; questionIndex?: number; correct?: boolean };
      if (p?.id === this.self.id) return;
      this.handlers.onOpponentAnswer(toInt(p?.questionIndex, -1), Boolean(p?.correct));
    });
    ch.on('broadcast', { event: 'leave' }, ({ payload }) => {
      if ((payload as { id?: string })?.id === this.self.id) return;
      this.handlers.onOpponentLeft();
    });

    ch.subscribe((status) => {
      if (status === 'SUBSCRIBED') {
        this.sendHello();
        this.helloTimer = setInterval(() => this.sendHello(), 1500);
      }
    });
    return true;
  }

  private send(event: string, payload: Record<string, unknown>) {
    void this.channel?.send({ type: 'broadcast', event, payload: { id: this.self.id, ...payload } });
  }

  private sendHello() {
    this.send('hello', { name: this.self.name, elo: this.self.elo });
  }

  private stopHello() {
    if (this.helloTimer) clearInterval(this.helloTimer);
    this.helloTimer = null;
  }

  /** Le score de l'adversaire n'est qu'un affichage en direct : le score final vient du serveur. */
  announceAnswer(questionIndex: number, correct: boolean) {
    this.send('answer', { questionIndex, correct });
  }

  /** Encore attendu par les versions de l'app d'avant décembre 2026. */
  announceFinished() {
    this.send('finished', {});
  }

  leave(announce: boolean) {
    this.stopHello();
    if (announce) this.send('leave', {});
    const sb = getSupabase();
    const ch = this.channel;
    this.channel = null;
    if (sb && ch) void sb.removeChannel(ch);
  }
}
