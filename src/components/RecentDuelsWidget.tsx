import React from 'react';
import { useNavigate } from 'react-router-dom';
import { TrendingUp, TrendingDown, Minus, Swords, Trophy } from 'lucide-react';
import { DuelHistoryRecord } from '../context/AppStateContext';
import { findSubjectById } from '../data/curriculum';
import { BattleOutcome, EloCalculator } from '../logic/elo';
import { RankCrest } from './RankCrest';
import { getSubjectIcon } from './SubjectCard';

interface RecentDuelsWidgetProps {
  duels: DuelHistoryRecord[];
  activeSubjectId?: string;
}

export const RecentDuelsWidget: React.FC<RecentDuelsWidgetProps> = ({
  duels,
  activeSubjectId = 'maths',
}) => {
  const navigate = useNavigate();
  const lastFourDuels = duels.slice(0, 4);

  return (
    <section
      className="space-y-2.5"
      aria-label="Duels récents"
      data-testid="recent-duels-widget"
    >
      <div className="flex items-center justify-between px-0.5">
        <div className="flex items-center gap-2">
          <Trophy className="w-4 h-4 text-[#15803D]" />
          <h2 className="font-display font-extrabold text-sm sm:text-base text-[#111418]">
            Duels récents
          </h2>
        </div>
        <span className="text-xs font-mono tabular-nums font-bold text-[#64748B]">
          {lastFourDuels.length}/4
        </span>
      </div>

      {lastFourDuels.length === 0 ? (
        <div className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-3.5 shadow-[0_3px_0_0_#E4E2DC] flex items-center justify-between gap-3">
          <div className="flex items-center gap-2.5 min-w-0">
            <div className="w-9 h-9 rounded-2xl bg-[#F0FDF4] text-[#15803D] flex items-center justify-center shrink-0">
              <Swords className="w-4 h-4 stroke-[2.2]" />
            </div>
            <div className="min-w-0">
              <div className="font-display font-bold text-xs text-[#111418] truncate">
                Aucun duel récent
              </div>
              <div className="text-[11px] text-[#64748B] truncate">
                Lance un duel classé
              </div>
            </div>
          </div>
          <button
            type="button"
            onClick={() =>
              navigate(`/battle?mode=ranked&subject=${activeSubjectId}`)
            }
            className="h-9 inline-flex items-center justify-center gap-1.5 px-3 rounded-xl bg-[#15803D] hover:bg-[#166534] border-b-3 border-[#0F5328] active:border-b-0 active:translate-y-[2px] text-white text-xs font-display font-bold transition-all cursor-pointer shrink-0"
          >
            <Swords className="w-3.5 h-3.5" />
            <span>Jouer</span>
          </button>
        </div>
      ) : (
        <div className="grid grid-cols-2 gap-2.5">
          {lastFourDuels.map((duel) => {
            const subject = findSubjectById(duel.subjectId);
            const SubjIcon = getSubjectIcon(duel.subjectId);
            const opponentRankLabel = EloCalculator.formatFullRank(
              duel.opponentElo
            );
            const eloIndicator = EloCalculator.formatEloDeltaIndicator(
              duel.eloDelta,
              duel.mode
            );
            const isWin = duel.outcome === BattleOutcome.victory;
            const isDraw = duel.outcome === BattleOutcome.draw;

            const deltaBadgeClass =
              eloIndicator.direction === 'up'
                ? 'bg-[#F0FDF4] text-[#15803D] border-[#BBF7D0]'
                : eloIndicator.direction === 'down'
                ? 'bg-[#FEF2F2] text-[#B91C1C] border-[#FECACA]'
                : 'bg-[#F3F2EE] text-[#525866] border-[#E4E2DC]';

            return (
              <div
                key={duel.id}
                data-testid="recent-duel-row"
                className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-3 shadow-[0_3px_0_0_#E4E2DC] flex flex-col justify-between gap-2.5"
              >
                <div className="flex items-center justify-between gap-1.5">
                  <RankCrest
                    elo={duel.opponentElo}
                    size={26}
                    showDivision={false}
                  />
                  <span
                    data-testid="elo-change-indicator"
                    className={`shrink-0 inline-flex items-center gap-0.5 px-2 py-0.5 rounded-lg border font-mono tabular-nums text-[10px] font-extrabold ${deltaBadgeClass}`}
                  >
                    {eloIndicator.direction === 'up' && (
                      <TrendingUp className="w-3 h-3 shrink-0" />
                    )}
                    {eloIndicator.direction === 'down' && (
                      <TrendingDown className="w-3 h-3 shrink-0" />
                    )}
                    {eloIndicator.direction === 'neutral' && (
                      <Minus className="w-3 h-3 shrink-0" />
                    )}
                    <span>{eloIndicator.text}</span>
                  </span>
                </div>

                <div className="min-w-0">
                  <div className="font-display font-bold text-xs text-[#111418] truncate leading-tight">
                    {duel.opponentName}
                  </div>
                  <div
                    data-testid="opponent-rank-badge"
                    className="font-mono text-[10px] text-[#64748B] truncate leading-tight mt-0.5"
                  >
                    {opponentRankLabel}
                  </div>
                </div>

                <div className="pt-2 border-t border-[#EFECE6] flex items-center justify-between text-[11px]">
                  <span className="inline-flex items-center gap-1 font-semibold text-[#525866] truncate">
                    <SubjIcon className="w-3 h-3 text-[#15803D] shrink-0" />
                    <span className="truncate">{subject.shortName}</span>
                  </span>
                  <span
                    className={`font-mono tabular-nums font-extrabold shrink-0 ${
                      isWin
                        ? 'text-[#15803D]'
                        : isDraw
                        ? 'text-[#B45309]'
                        : 'text-[#B91C1C]'
                    }`}
                  >
                    {duel.playerScore}–{duel.opponentScore}
                  </span>
                </div>
              </div>
            );
          })}
        </div>
      )}
    </section>
  );
};
