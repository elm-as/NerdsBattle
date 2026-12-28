/** Séries de progression (courbe d'Elo, jours joués) calculées à partir de l'historique. */
import type { DuelHistoryRecord } from '../context/AppStateContext';
import type { RetentionState } from './retention';
import { BattleMode, EloCalculator } from './elo';

export interface EloEvolutionPoint {
  step: string;
  elo: number;
  delta: number;
  opponent: string;
}

export interface DailyStreakPoint {
  day: string;
  duels: number;
  xp: number;
  isToday: boolean;
  completed: boolean;
}

export interface DashboardSeriesData {
  eloSeries: EloEvolutionPoint[];
  streakSeries: DailyStreakPoint[];
  hasRealRankedMatches: boolean;
  rankedMatchesCount: number;
  netEloChange: number;
  nextMilestoneElo: number;
  eloToNextMilestone: number;
  dailyGoalPercent: number;
}

/**
 * Pure helper that builds the Recharts series strictly from real player data
 * (zero synthetic/fake points when no matches have been played).
 */
export function buildDashboardSeries(params: {
  currentElo: number;
  totalXp: number;
  recentDuels: DuelHistoryRecord[];
  retention: Pick<RetentionState, 'streakDays' | 'duelsToday'>;
  todayDayOfWeek?: number;
}): DashboardSeriesData {
  const {
    currentElo,
    recentDuels,
    retention,
    todayDayOfWeek = new Date().getDay(),
  } = params;

  const rankedDuels = recentDuels
    .filter((d) => d.mode !== BattleMode.solo)
    .slice(0, 6);

  const hasRealRankedMatches = rankedDuels.length > 0;
  const eloSeries: EloEvolutionPoint[] = [];

  if (hasRealRankedMatches) {
    let cursorElo = currentElo;
    const reversedPoints: EloEvolutionPoint[] = [];

    for (let i = 0; i < rankedDuels.length; i++) {
      const duel = rankedDuels[i];
      reversedPoints.push({
        step: `M${rankedDuels.length - i}`,
        elo: cursorElo,
        delta: duel.eloDelta,
        opponent: duel.opponentName,
      });
      cursorElo = Math.max(
        EloCalculator.minElo,
        cursorElo - duel.eloDelta
      );
    }

    eloSeries.push({
      step: 'Départ',
      elo: cursorElo,
      delta: 0,
      opponent: 'Début',
    });
    eloSeries.push(...reversedPoints.reverse());
  } else {
    eloSeries.push({
      step: 'Actuel',
      elo: currentElo,
      delta: 0,
      opponent: 'Aucun match',
    });
  }

  const firstElo = eloSeries[0]?.elo ?? currentElo;
  const netEloChange = hasRealRankedMatches ? currentElo - firstElo : 0;

  const nextMilestoneElo = Math.ceil((currentElo + 1) / 100) * 100;
  const eloToNextMilestone = Math.max(1, nextMilestoneElo - currentElo);

  const weeklyDays = EloCalculator.buildWeeklyStreakDays({
    streakDays: retention.streakDays,
    duelsToday: retention.duelsToday,
    todayDayOfWeek,
  });

  const streakSeries: DailyStreakPoint[] = weeklyDays.map((dayItem) => {
    let duelsCount = 0;
    if (dayItem.isToday) {
      duelsCount = retention.duelsToday;
    } else if (dayItem.status === 'completed') {
      duelsCount = 1;
    }
    return {
      day: dayItem.label,
      duels: duelsCount,
      xp: duelsCount * 45,
      isToday: dayItem.isToday,
      completed: dayItem.status === 'completed',
    };
  });

  const dailyGoalPercent = Math.min(
    100,
    Math.round((retention.duelsToday / 3) * 100)
  );

  return {
    eloSeries,
    streakSeries,
    hasRealRankedMatches,
    rankedMatchesCount: rankedDuels.length,
    netEloChange,
    nextMilestoneElo,
    eloToNextMilestone,
    dailyGoalPercent,
  };
}

