/**
 * Objectif de série choisi par l'élève : nombre de jours de jeu visés
 * par semaine. Une série choisie motive, une série imposée angoisse.
 */
import { EloCalculator } from './elo';

export type StreakGoal = 3 | 5 | 7;

export const STREAK_GOALS: Array<{ days: StreakGoal; name: string; desc: string }> = [
  { days: 3, name: 'Tranquille', desc: 'Idéal en période de contrôles' },
  { days: 5, name: 'Régulier', desc: 'Deux jours de repos au choix' },
  { days: 7, name: 'Intense', desc: 'Tous les jours, gel conseillé' },
];

const GOAL_KEY = 'nb.streakGoal';

export function readStreakGoal(): StreakGoal {
  const raw = Number(globalThis.localStorage?.getItem(GOAL_KEY));
  return raw === 3 || raw === 7 ? raw : 5;
}

export function saveStreakGoal(goal: StreakGoal): void {
  globalThis.localStorage?.setItem(GOAL_KEY, String(goal));
}

/** Jours joués depuis lundi, d'après la série en cours. */
export function daysPlayedThisWeek(streakDays: number, duelsToday: number): number {
  return EloCalculator.buildWeeklyStreakDays({ streakDays, duelsToday }).filter(
    (d) => d.status === 'completed'
  ).length;
}

/** Jours restants dans la semaine, aujourd'hui compris. */
export function daysLeftThisWeek(today = new Date()): number {
  return 7 - ((today.getDay() + 6) % 7);
}

/** Vrai quand l'objectif n'est plus atteignable sans jouer aujourd'hui. */
export function goalAtRisk(goal: StreakGoal, played: number, playedToday: boolean): boolean {
  if (playedToday || played >= goal) return false;
  return goal - played >= daysLeftThisWeek();
}
