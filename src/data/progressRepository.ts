import { getSupabase } from '../lib/supabaseClient';

/**
 * XP hors duel classé (solo, bot, ami) et coffre du jour pour un compte en ligne.
 * Le serveur applique ses propres limites et renvoie le total d'XP qui fait foi.
 */

export interface TrainingReward {
  xpGained: number;
  newTotalXp: number | null;
  /** Récompense refusée par le serveur : trop de parties aujourd'hui ou parties trop rapprochées. */
  limited: 'daily' | 'too_fast' | null;
}

function toNumberOrNull(value: unknown): number | null {
  const n = Number(value);
  return value !== null && value !== undefined && Number.isFinite(n) ? n : null;
}

export async function submitTrainingResult(params: {
  courseId: string;
  subjectId: string;
  correct: number;
  total: number;
}): Promise<TrainingReward | null> {
  const sb = getSupabase();
  if (!sb) return null;
  const { data, error } = await sb.rpc('submit_solo_quiz_result', {
    p_course_id: params.courseId,
    p_subject_id: params.subjectId,
    p_correct: params.correct,
    p_total: params.total,
  });
  if (error || !data || typeof data !== 'object') {
    console.warn('[progression] XP d’entraînement non enregistrée :', error?.message);
    return null;
  }
  const d = data as Record<string, unknown>;
  return {
    xpGained: toNumberOrNull(d.xp_gained) ?? 0,
    newTotalXp: toNumberOrNull(d.new_total_xp),
    limited: d.limited === 'daily' || d.limited === 'too_fast' ? d.limited : null,
  };
}

export type CapsuleRarity = 'common' | 'uncommon' | 'rare' | 'legendary';

export interface CapsuleReward {
  xp: number;
  rarity: CapsuleRarity;
}

/** Même tirage que le serveur (migration 008), pour le mode invité. */
export function rollCapsuleReward(roll = Math.random()): CapsuleReward {
  if (roll < 0.03) return { xp: 300, rarity: 'legendary' };
  if (roll < 0.13) return { xp: 150, rarity: 'rare' };
  if (roll < 0.4) return { xp: 80, rarity: 'uncommon' };
  return { xp: 50, rarity: 'common' };
}

function toRarity(value: unknown): CapsuleRarity {
  return value === 'uncommon' || value === 'rare' || value === 'legendary' ? value : 'common';
}

export type ChestClaim =
  | { status: 'claimed'; xpAwarded: number; rarity: CapsuleRarity; newTotalXp: number | null }
  | { status: 'already_claimed' | 'not_enough_games'; newTotalXp: number | null };

export async function claimServerDailyChest(): Promise<ChestClaim | null> {
  const sb = getSupabase();
  if (!sb) return null;
  const { data, error } = await sb.rpc('claim_daily_chest_xp');
  if (error || !data || typeof data !== 'object') {
    console.warn('[progression] coffre non réclamé :', error?.message);
    return null;
  }
  const d = data as Record<string, unknown>;
  const newTotalXp = toNumberOrNull(d.new_total_xp);
  if (d.claimed === true) {
    return {
      status: 'claimed',
      xpAwarded: toNumberOrNull(d.xp_awarded) ?? 0,
      rarity: toRarity(d.rarity),
      newTotalXp,
    };
  }
  if (d.reason === 'already_claimed' || d.reason === 'not_enough_games') {
    return { status: d.reason, newTotalXp };
  }
  return null;
}

export interface WeeklyLeagueRow {
  id: string;
  name: string;
  avatarUrl?: string;
  elo: number;
  weeklyGain: number;
  isMe: boolean;
}

export interface WeeklyLeague {
  rows: WeeklyLeagueRow[];
  endsAt: Date | null;
}

/** Ligue de la semaine : 12 élèves de la classe, classés sur l'Elo gagné depuis lundi. */
export async function fetchWeeklyLeague(): Promise<WeeklyLeague | null> {
  const sb = getSupabase();
  if (!sb) return null;
  const { data, error } = await sb.rpc('get_weekly_league');
  if (error || !Array.isArray(data)) {
    console.warn('[ligue] classement de la semaine indisponible :', error?.message);
    return null;
  }
  const rows = (data as Array<Record<string, unknown>>).map((r) => ({
    id: String(r.id),
    name: String(r.name ?? 'Élève'),
    avatarUrl: typeof r.avatar_url === 'string' ? r.avatar_url : undefined,
    elo: toNumberOrNull(r.elo) ?? 0,
    weeklyGain: toNumberOrNull(r.weekly_gain) ?? 0,
    isMe: r.is_me === true,
  }));
  const end = data[0] && typeof (data[0] as Record<string, unknown>).week_ends_at === 'string'
    ? new Date(String((data[0] as Record<string, unknown>).week_ends_at))
    : null;
  return { rows, endsAt: end };
}
