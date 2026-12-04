import React, { useState, useMemo } from 'react';
import {
  ResponsiveContainer,
  AreaChart,
  Area,
  BarChart,
  Bar,
  XAxis,
  YAxis,
  Tooltip,
  CartesianGrid,
  Cell,
} from 'recharts';
import { TrendingUp, Flame, BarChart3 } from 'lucide-react';
import { DuelHistoryRecord, RetentionState } from '../context/AppStateContext';
import { BattleMode, EloCalculator } from '../logic/elo';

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
  retention: RetentionState;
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

export interface ProgressDashboardWidgetProps {
  currentElo: number;
  totalXp: number;
  recentDuels: DuelHistoryRecord[];
  retention: RetentionState;
}

export const ProgressDashboardWidget: React.FC<ProgressDashboardWidgetProps> = ({
  currentElo,
  totalXp,
  recentDuels,
  retention,
}) => {
  const [activeChart, setActiveChart] = useState<'elo' | 'streak'>('elo');

  const data = useMemo(
    () =>
      buildDashboardSeries({
        currentElo,
        totalXp,
        recentDuels,
        retention,
      }),
    [currentElo, totalXp, recentDuels, retention]
  );

  const minEloDomain = useMemo(() => {
    const minVal = Math.min(...data.eloSeries.map((d) => d.elo));
    return Math.max(100, Math.floor((minVal - 20) / 10) * 10);
  }, [data.eloSeries]);

  const maxEloDomain = useMemo(() => {
    const maxVal = Math.max(...data.eloSeries.map((d) => d.elo));
    return Math.ceil((maxVal + 20) / 10) * 10;
  }, [data.eloSeries]);

  return (
    <section
      data-testid="home-dashboard-widget"
      aria-label="Tableau de bord de progression"
      className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-3.5 shadow-[0_3px_0_0_#E4E2DC] space-y-2.5"
    >
      {/* Compact Header + Chart Switcher */}
      <div className="flex items-center justify-between gap-2">
        <div className="flex items-center gap-2 min-w-0 flex-1 overflow-hidden">
          <div className="w-8 h-8 rounded-xl bg-[#DCFCE7] text-[#15803D] flex items-center justify-center shrink-0">
            <BarChart3 className="w-4 h-4 stroke-[2.2]" />
          </div>
          <div className="min-w-0 flex-1 overflow-hidden">
            <div className="flex items-center gap-1.5">
              <h2 className="font-display font-extrabold text-sm text-[#111418] leading-tight truncate">
                Courbe Elo
              </h2>
              <span
                className={`font-mono text-[11px] font-extrabold shrink-0 ${
                  data.netEloChange > 0
                    ? 'text-[#15803D]'
                    : data.netEloChange < 0
                    ? 'text-[#DC2626]'
                    : 'text-[#64748B]'
                }`}
              >
                {data.netEloChange > 0
                  ? `+${data.netEloChange} Elo`
                  : `${data.netEloChange} Elo`}
              </span>
            </div>
            <p className="text-[11px] text-[#64748B] truncate">
              {data.hasRealRankedMatches
                ? `${data.rankedMatchesCount} match(s) · ${currentElo} Elo`
                : `Départ ${currentElo} Elo · 0 match`}
            </p>
          </div>
        </div>

        <div
          role="tablist"
          aria-label="Vue graphique"
          className="inline-flex rounded-xl bg-[#FAF9F5] border border-[#E4E2DC] p-0.5 shrink-0"
        >
          <button
            role="tab"
            aria-selected={activeChart === 'elo'}
            type="button"
            data-testid="dashboard-tab-elo"
            onClick={() => setActiveChart('elo')}
            className={`px-2.5 py-1 rounded-lg font-display font-bold text-[11px] inline-flex items-center gap-1 transition-colors cursor-pointer ${
              activeChart === 'elo'
                ? 'bg-[#181C20] text-white'
                : 'text-[#64748B] hover:text-[#111418]'
            }`}
          >
            <TrendingUp className="w-3 h-3" />
            <span>Elo</span>
          </button>

          <button
            role="tab"
            aria-selected={activeChart === 'streak'}
            type="button"
            data-testid="dashboard-tab-streak"
            onClick={() => setActiveChart('streak')}
            className={`px-2.5 py-1 rounded-lg font-display font-bold text-[11px] inline-flex items-center gap-1 transition-colors cursor-pointer ${
              activeChart === 'streak'
                ? 'bg-[#181C20] text-white'
                : 'text-[#64748B] hover:text-[#111418]'
            }`}
          >
            <Flame className="w-3 h-3" />
            <span>7j</span>
          </button>
        </div>
      </div>

      {/* Real-Data Chart or Honest Empty State */}
      {activeChart === 'elo' && !data.hasRealRankedMatches ? (
        <div
          data-testid="dashboard-empty-real-state"
          className="px-3 py-2.5 rounded-xl bg-[#FAF9F5] border border-dashed border-[#D8D5CE] flex items-center justify-between gap-2"
        >
          <span className="text-xs text-[#525866] truncate">
            1 duel classé trace ta courbe
          </span>
          <span className="font-mono text-xs font-bold text-[#15803D] shrink-0">
            {currentElo} Elo
          </span>
        </div>
      ) : (
        <div className="w-full h-32 pt-1">
          {activeChart === 'elo' ? (
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart
                data={data.eloSeries}
                margin={{ top: 6, right: 8, left: -22, bottom: 0 }}
              >
                <defs>
                  <linearGradient id="eloAreaFill" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="5%" stopColor="#15803D" stopOpacity={0.28} />
                    <stop offset="95%" stopColor="#15803D" stopOpacity={0.02} />
                  </linearGradient>
                </defs>
                <CartesianGrid
                  strokeDasharray="3 3"
                  vertical={false}
                  stroke="#EFECE6"
                />
                <XAxis
                  dataKey="step"
                  tick={{
                    fontSize: 10,
                    fill: '#64748B',
                    fontFamily: 'JetBrains Mono, monospace',
                  }}
                  axisLine={false}
                  tickLine={false}
                />
                <YAxis
                  domain={[minEloDomain, maxEloDomain]}
                  tick={{
                    fontSize: 10,
                    fill: '#64748B',
                    fontFamily: 'JetBrains Mono, monospace',
                  }}
                  axisLine={false}
                  tickLine={false}
                />
                <Tooltip
                  formatter={(value: any) => [`${value} Elo`, 'Score']}
                  labelFormatter={(label: any) => `Match : ${label}`}
                  contentStyle={{
                    backgroundColor: '#181C20',
                    borderColor: '#262B31',
                    borderRadius: '12px',
                    color: '#FFFFFF',
                    fontSize: '11px',
                    fontFamily: 'JetBrains Mono, monospace',
                  }}
                />
                <Area
                  type="monotone"
                  dataKey="elo"
                  stroke="#15803D"
                  strokeWidth={2.5}
                  fillOpacity={1}
                  fill="url(#eloAreaFill)"
                  activeDot={{
                    r: 5,
                    fill: '#15803D',
                    stroke: '#FFFFFF',
                    strokeWidth: 2,
                  }}
                />
              </AreaChart>
            </ResponsiveContainer>
          ) : (
            <ResponsiveContainer width="100%" height="100%">
              <BarChart
                data={data.streakSeries}
                margin={{ top: 6, right: 8, left: -26, bottom: 0 }}
              >
                <CartesianGrid
                  strokeDasharray="3 3"
                  vertical={false}
                  stroke="#EFECE6"
                />
                <XAxis
                  dataKey="day"
                  tick={{
                    fontSize: 10,
                    fill: '#64748B',
                    fontFamily: 'JetBrains Mono, monospace',
                  }}
                  axisLine={false}
                  tickLine={false}
                />
                <YAxis
                  allowDecimals={false}
                  tick={{
                    fontSize: 10,
                    fill: '#64748B',
                    fontFamily: 'JetBrains Mono, monospace',
                  }}
                  axisLine={false}
                  tickLine={false}
                />
                <Tooltip
                  formatter={(value: any) => [`${value} duel(s)`, 'Activité']}
                  labelFormatter={(label: any) => `Jour : ${label}`}
                  contentStyle={{
                    backgroundColor: '#181C20',
                    borderColor: '#262B31',
                    borderRadius: '12px',
                    color: '#FFFFFF',
                    fontSize: '11px',
                    fontFamily: 'JetBrains Mono, monospace',
                  }}
                />
                <Bar dataKey="duels" radius={[6, 6, 0, 0]} maxBarSize={24}>
                  {data.streakSeries.map((entry, idx) => (
                    <Cell
                      key={`cell-${idx}`}
                      fill={
                        entry.isToday
                          ? '#15803D'
                          : entry.completed
                          ? '#10B981'
                          : '#E4E2DC'
                      }
                    />
                  ))}
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          )}
        </div>
      )}
    </section>
  );
};
