import React from 'react';
import { Flame, Check, Shield, Gift } from 'lucide-react';
import { RetentionState } from '../context/AppStateContext';
import { EloCalculator } from '../logic/elo';

interface DailyStreakTrackerProps {
  retention: RetentionState;
  onOpenChest: () => void;
}

export const DailyStreakTracker: React.FC<DailyStreakTrackerProps> = ({
  retention,
  onOpenChest,
}) => {
  const { streakDays, duelsToday, chestClaimedToday, streakFreezeAvailable } =
    retention;
  const isStreakActive = streakDays > 0;
  const weekDays = EloCalculator.buildWeeklyStreakDays({
    streakDays,
    duelsToday,
  });
  const clampedDuels = Math.min(3, duelsToday);
  const canClaimChest = duelsToday >= 3 && !chestClaimedToday;

  return (
    <section
      className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-3.5 shadow-[0_3px_0_0_#E4E2DC] space-y-3"
      aria-label="Suivi de série quotidienne"
      data-testid="daily-streak-tracker"
    >
      {/* Top Row: Flame Icon + Consecutive Day Count + Chest Trigger */}
      <div className="flex items-center justify-between gap-2.5">
        <div className="flex items-center gap-2.5 min-w-0">
          <div
            data-testid="streak-flame-badge"
            className={`w-11 h-11 rounded-2xl flex items-center justify-center shrink-0 border-2 transition-colors ${
              isStreakActive
                ? 'bg-[#FEF3C7] border-[#F59E0B] text-[#D97706] shadow-[0_2px_0_0_#F59E0B]'
                : 'bg-[#FAF9F5] border-[#E4E2DC] text-[#94A3B8]'
            }`}
          >
            <Flame
              className={`w-5 h-5 ${
                isStreakActive ? 'fill-[#F59E0B] text-[#D97706]' : ''
              }`}
            />
          </div>

          <div className="min-w-0">
            <div className="flex items-baseline gap-1.5 flex-wrap">
              <span
                data-testid="streak-day-count"
                className="font-mono tabular-nums font-extrabold text-xl leading-none text-[#111418]"
              >
                {streakDays}
              </span>
              <span className="font-display font-bold text-sm text-[#111418]">
                {streakDays > 1 ? 'jours' : 'jour'}
              </span>
              {streakFreezeAvailable && (
                <span className="inline-flex items-center gap-1 px-1.5 py-0.5 rounded-md bg-[#EFF6FF] border border-[#BFDBFE] text-[10px] font-bold text-[#1D4ED8]">
                  <Shield className="w-2.5 h-2.5" />
                  Gel
                </span>
              )}
            </div>
            <p className="text-[11px] text-[#64748B] mt-0.5">
              {duelsToday > 0 ? 'Série validée' : 'Série quotidienne'}
            </p>
          </div>
        </div>

        {/* Daily Chest Quick Button */}
        <button
          type="button"
          onClick={onOpenChest}
          className={`min-h-[40px] px-3 py-1.5 rounded-xl border-2 font-display font-bold text-xs flex items-center gap-1.5 shrink-0 transition-all cursor-pointer active:translate-y-[1px] ${
            canClaimChest
              ? 'bg-[#FEF3C7] border-[#F59E0B] text-[#92400E] shadow-[0_2px_0_0_#F59E0B]'
              : 'bg-[#FAF9F5] border-[#E4E2DC] text-[#111418] hover:bg-[#F3F2EE]'
          }`}
        >
          <Gift
            className={`w-4 h-4 ${
              canClaimChest ? 'text-[#D97706]' : 'text-[#525866]'
            }`}
          />
          <span className="font-mono tabular-nums">{clampedDuels}/3</span>
        </button>
      </div>

      {/* 7-Day Weekly Learning Tracker (L M M J V S D) */}
      <div className="grid grid-cols-7 gap-1.5">
        {weekDays.map((day) => {
          const isDone = day.status === 'completed';
          const isTodayPending = day.status === 'today-pending';
          return (
            <div
              key={day.key}
              className={`py-1.5 rounded-xl border flex flex-col items-center justify-center gap-1 ${
                isDone
                  ? 'bg-[#FFFBEB] border-[#F59E0B] text-[#B45309]'
                  : isTodayPending
                  ? 'bg-[#FAF9F5] border-dashed border-[#94A3B8] text-[#111418]'
                  : 'bg-[#FAF9F5] border-[#E4E2DC] text-[#94A3B8]'
              }`}
            >
              <span className="text-[10px] font-bold uppercase leading-none">
                {day.label}
              </span>
              <div
                className={`w-4 h-4 rounded-full flex items-center justify-center ${
                  isDone
                    ? 'bg-[#F59E0B] text-white'
                    : isTodayPending
                    ? 'bg-[#E4E2DC] text-[#525866]'
                    : 'bg-[#EAE8E1] text-transparent'
                }`}
              >
                {isDone ? (
                  <Check className="w-2.5 h-2.5 stroke-[3]" />
                ) : (
                  <span className="w-1.5 h-1.5 rounded-full bg-current" />
                )}
              </div>
            </div>
          );
        })}
      </div>
    </section>
  );
};
