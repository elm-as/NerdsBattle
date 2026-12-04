import React from 'react';
import { useNavigate } from 'react-router-dom';
import { Target, Swords, Check, Sparkles } from 'lucide-react';
import { DailyMissionModel } from '../data/dailyMissionsRepository';
import { getSubjectIcon, getSubjectTint } from './SubjectCard';

interface DailyMissionsWidgetProps {
  missions: DailyMissionModel[];
  onClaimMission: (missionId: string) => void;
  /** Compte en ligne : seuls les duels classés contre un vrai joueur font avancer les missions. */
  serverTracked?: boolean;
}

export const DailyMissionsWidget: React.FC<DailyMissionsWidgetProps> = ({
  missions,
  onClaimMission,
  serverTracked = false,
}) => {
  const navigate = useNavigate();

  if (!missions || missions.length === 0) return null;

  const completedCount = missions.filter(
    (m) => m.isCompleted || m.currentProgress >= m.targetCount
  ).length;

  return (
    <section
      aria-label="Missions académiques du jour"
      data-testid="daily-missions-widget"
      className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-3.5 shadow-[0_3px_0_0_#E4E2DC] space-y-2.5"
    >
      {/* Compact Header */}
      <div className="flex items-center justify-between gap-2">
        <div className="flex items-center gap-2 min-w-0 flex-1 overflow-hidden">
          <div className="w-8 h-8 rounded-xl bg-[#FEF3C7] text-[#B45309] flex items-center justify-center shrink-0">
            <Target className="w-4 h-4 stroke-[2.2]" />
          </div>
          <div className="min-w-0 flex-1 overflow-hidden">
            <h2 className="font-display font-extrabold text-sm text-[#111418] truncate leading-tight">
              Missions du jour
            </h2>
            <p className="text-[11px] text-[#64748B] truncate leading-tight mt-0.5">
              {serverTracked
                ? 'Duels classés contre un vrai joueur'
                : 'Défis académiques · Récompenses Elo'}
            </p>
          </div>
        </div>

        <span className="px-2 py-0.5 rounded-lg bg-[#FAF9F5] border border-[#E4E2DC] font-mono tabular-nums text-[11px] font-extrabold text-[#15803D] shrink-0 whitespace-nowrap">
          {completedCount}/{missions.length}
        </span>
      </div>

      {/* Mission Rows */}
      <div className="space-y-2">
        {missions.map((mission) => {
          const SubjectIcon = getSubjectIcon(mission.subjectId);
          const tint = getSubjectTint(mission.subjectId);
          const isReadyToClaim =
            (mission.isCompleted ||
              mission.currentProgress >= mission.targetCount) &&
            !mission.isClaimed;

          return (
            <div
              key={mission.id}
              data-testid={`daily-mission-row-${mission.missionKey}`}
              className={`p-2.5 rounded-xl border flex items-center justify-between gap-2.5 transition-colors ${
                mission.isClaimed
                  ? 'bg-[#FAF9F5] border-[#E4E2DC] opacity-75'
                  : isReadyToClaim
                  ? 'bg-[#F0FDF4] border-[#86EFAC]'
                  : 'bg-[#FAF9F5] border-[#E4E2DC]'
              }`}
            >
              <div className="flex items-center gap-2.5 min-w-0 flex-1 overflow-hidden">
                <div
                  className={`w-8 h-8 rounded-xl flex items-center justify-center shrink-0 ${tint.iconBg}`}
                >
                  <SubjectIcon className="w-4 h-4 stroke-[2.2]" />
                </div>

                <div className="min-w-0 flex-1 overflow-hidden">
                  <div className="flex items-center gap-1.5 min-w-0">
                    <span className="font-display font-bold text-xs text-[#111418] truncate leading-tight">
                      {mission.title}
                    </span>
                    <span className="font-mono text-[10px] font-extrabold text-[#15803D] whitespace-nowrap shrink-0 leading-tight">
                      +{mission.eloReward} Elo
                    </span>
                  </div>
                  <div className="text-[11px] text-[#64748B] truncate leading-tight mt-0.5">
                    {mission.subtitle} ·{' '}
                    <span className="font-mono font-bold text-[#111418]">
                      {mission.currentProgress}/{mission.targetCount}
                    </span>
                  </div>
                </div>
              </div>

              {mission.isClaimed ? (
                <span
                  data-testid={`mission-claimed-${mission.missionKey}`}
                  className="h-8 px-2.5 rounded-lg bg-white border border-[#BBF7D0] text-[#15803D] font-display font-bold text-[11px] inline-flex items-center gap-1 shrink-0 whitespace-nowrap"
                >
                  <Check className="w-3.5 h-3.5 shrink-0" />
                  <span>+{mission.eloReward} Elo</span>
                </span>
              ) : isReadyToClaim ? (
                <button
                  type="button"
                  data-testid={`mission-claim-btn-${mission.missionKey}`}
                  onClick={() => onClaimMission(mission.id)}
                  className="h-8 px-2.5 rounded-lg bg-[#15803D] hover:bg-[#166534] border-b-2 border-[#0F5328] active:border-b-0 active:translate-y-[1px] text-white font-display font-bold text-[11px] inline-flex items-center gap-1 shrink-0 whitespace-nowrap cursor-pointer transition-all"
                >
                  <Sparkles className="w-3 h-3 shrink-0" />
                  <span>+{mission.eloReward} Elo</span>
                </button>
              ) : (
                <button
                  type="button"
                  data-testid={`mission-play-btn-${mission.missionKey}`}
                  onClick={() =>
                    navigate(`/battle?mode=ranked&subject=${mission.subjectId}`)
                  }
                  className="h-8 px-2.5 rounded-lg bg-white hover:bg-[#F3F2EE] border border-[#D8D5CE] text-[#111418] font-display font-bold text-[11px] inline-flex items-center gap-1 shrink-0 whitespace-nowrap cursor-pointer transition-colors"
                >
                  <Swords className="w-3 h-3 text-[#15803D] shrink-0" />
                  <span>Jouer</span>
                </button>
              )}
            </div>
          );
        })}
      </div>
    </section>
  );
};
