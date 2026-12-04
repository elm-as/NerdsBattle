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

export type ChestClaim =
  | { status: 'claimed'; xpAwarded: number; newTotalXp: number | null }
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
    return { status: 'claimed', xpAwarded: toNumberOrNull(d.xp_awarded) ?? 0, newTotalXp };
  }
  if (d.reason === 'already_claimed' || d.reason === 'not_enough_games') {
    return { status: d.reason, newTotalXp };
  }
  return null;
}
