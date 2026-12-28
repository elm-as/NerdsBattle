/**
 * Journée et série de l'élève. Tout part des jours réellement joués (`playedDays`) :
 * le compteur du jour repart à zéro à minuit, et un gel couvre un seul jour raté.
 */
export interface RetentionState {
  /** Jour auquel se rapportent `duelsToday` et `chestClaimedToday` (AAAA-MM-JJ). */
  dateKey: string;
  duelsToday: number;
  chestClaimedToday: boolean;
  streakFreezeAvailable: boolean;
  /** Jours de jeu qui se suivent (un jour gelé ne casse pas la série). */
  streakDays: number;
  /** Jours joués, du plus ancien au plus récent. */
  playedDays: string[];
  /** Jours ratés couverts par un gel. */
  frozenDays: string[];
}

const MAX_DAYS = 400;
const DAY_KEY = /^\d{4}-\d{2}-\d{2}$/;

export function dayKey(date: Date = new Date()): string {
  const month = String(date.getMonth() + 1).padStart(2, '0');
  return `${date.getFullYear()}-${month}-${String(date.getDate()).padStart(2, '0')}`;
}

/** Décale une date de `delta` jours, en UTC pour ignorer les changements d'heure. */
export function shiftDay(key: string, delta: number): string {
  const [y, m, d] = key.split('-').map(Number);
  return new Date(Date.UTC(y, m - 1, d + delta)).toISOString().slice(0, 10);
}

const cleanDays = (days: unknown): string[] =>
  Array.isArray(days)
    ? [...new Set(days.filter((d): d is string => typeof d === 'string' && DAY_KEY.test(d)))].sort().slice(-MAX_DAYS)
    : [];

export function emptyRetention(today: string): RetentionState {
  return {
    dateKey: today,
    duelsToday: 0,
    chestClaimedToday: false,
    streakFreezeAvailable: false,
    streakDays: 0,
    playedDays: [],
    frozenDays: [],
  };
}

/** Jours joués d'affilée jusqu'à aujourd'hui, ou jusqu'à hier si l'élève n'a pas encore joué. */
export function countStreak(playedDays: string[], frozenDays: string[], today: string): number {
  const played = new Set(playedDays);
  const frozen = new Set(frozenDays);
  let day = played.has(today) ? today : shiftDay(today, -1);
  let streak = 0;
  while (played.has(day) || frozen.has(day)) {
    if (played.has(day)) streak += 1;
    day = shiftDay(day, -1);
  }
  return streak;
}

/** Passe au jour `today` : compteur et capsule à zéro, gel utilisé si un seul jour a été raté. */
export function rolloverRetention(state: RetentionState, today: string): RetentionState {
  if (state.dateKey === today) return state;
  const yesterday = shiftDay(today, -1);
  const dayBefore = shiftDay(today, -2);
  const covered = (day: string) => state.playedDays.includes(day) || state.frozenDays.includes(day);
  const useFreeze =
    state.streakFreezeAvailable && !covered(yesterday) && !state.playedDays.includes(today) && covered(dayBefore);
  const frozenDays = useFreeze ? cleanDays([...state.frozenDays, yesterday]) : state.frozenDays;
  return {
    ...state,
    dateKey: today,
    duelsToday: 0,
    chestClaimedToday: false,
    streakFreezeAvailable: useFreeze ? false : state.streakFreezeAvailable,
    frozenDays,
    streakDays: countStreak(state.playedDays, frozenDays, today),
  };
}

/** Une partie terminée aujourd'hui. */
export function recordPlayedGame(state: RetentionState, today: string): RetentionState {
  const current = rolloverRetention(state, today);
  const playedDays = cleanDays([...current.playedDays, today]);
  return {
    ...current,
    duelsToday: current.duelsToday + 1,
    playedDays,
    streakDays: countStreak(playedDays, current.frozenDays, today),
  };
}

/** Ajoute l'historique du compte : la série suit l'élève quand il change de téléphone. */
export function mergeServerHistory(
  state: RetentionState,
  server: { playedAt: string[]; lastChestDay?: string | null },
  today: string
): RetentionState {
  const current = rolloverRetention(state, today);
  const serverDays = server.playedAt
    .map((iso) => new Date(iso))
    .filter((d) => !Number.isNaN(d.getTime()))
    .map(dayKey);
  const playedDays = cleanDays([...current.playedDays, ...serverDays]);
  return {
    ...current,
    playedDays,
    duelsToday: Math.max(current.duelsToday, serverDays.filter((d) => d === today).length),
    chestClaimedToday: current.chestClaimedToday || server.lastChestDay === today,
    streakDays: countStreak(playedDays, current.frozenDays, today),
  };
}

/**
 * Relit l'état enregistré sur le téléphone. Les anciennes versions ne notaient aucune date :
 * on retrouve les jours joués grâce à l'heure contenue dans l'identifiant des derniers duels.
 */
export function restoreRetention(saved: unknown, recentDuelIds: string[], today: string): RetentionState {
  const base = emptyRetention(today);
  if (!saved || typeof saved !== 'object') return base;
  const s = saved as Partial<RetentionState>;
  const freeze = s.streakFreezeAvailable === true;

  if (typeof s.dateKey === 'string' && DAY_KEY.test(s.dateKey)) {
    const playedDays = cleanDays(s.playedDays);
    const frozenDays = cleanDays(s.frozenDays);
    const state: RetentionState = {
      dateKey: s.dateKey,
      duelsToday: Math.max(0, Number(s.duelsToday) || 0),
      chestClaimedToday: s.chestClaimedToday === true,
      streakFreezeAvailable: freeze,
      playedDays,
      frozenDays,
      streakDays: countStreak(playedDays, frozenDays, s.dateKey),
    };
    return rolloverRetention(state, today);
  }

  const days = recentDuelIds
    .map((id) => Number(/^duel-(\d{12,})-/.exec(id)?.[1]))
    .filter((ms) => Number.isFinite(ms))
    .map((ms) => dayKey(new Date(ms)));
  const playedDays = cleanDays(days);
  const duelsToday = days.filter((d) => d === today).length;
  return {
    ...base,
    duelsToday,
    chestClaimedToday: s.chestClaimedToday === true && duelsToday >= 3,
    streakFreezeAvailable: freeze,
    playedDays,
    streakDays: countStreak(playedDays, [], today),
  };
}

/** Jours joués depuis lundi : ils n'ont pas besoin de se suivre. */
export function daysPlayedThisWeek(playedDays: string[], today: string): number {
  const weekday = (new Date(`${today}T00:00:00Z`).getUTCDay() + 6) % 7;
  const monday = shiftDay(today, -weekday);
  return playedDays.filter((d) => d >= monday && d <= today).length;
}
