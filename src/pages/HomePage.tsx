import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  Swords,
  BookOpen,
  Users,
  Target,
  Trophy,
  Layers,
} from 'lucide-react';
import { useAppState } from '../context/AppStateContext';
import {
  getSubjectsForLevel,
  findSubjectById,
} from '../data/curriculum';
import { RankCrest } from '../components/RankCrest';
import { RecentDuelsWidget } from '../components/RecentDuelsWidget';
import { DailyStreakTracker } from '../components/DailyStreakTracker';
import { DailyMissionsWidget } from '../components/DailyMissionsWidget';
import { ProgressDashboardWidget } from '../components/ProgressDashboardWidget';
import { SubjectCard } from '../components/SubjectCard';
import { EloCalculator } from '../logic/elo';
import { FriendRoomModal, RewardChestModal } from '../components/Modals';

export const HomePage: React.FC = () => {
  const {
    profile,
    selectedSubjectId,
    setSelectedSubjectId,
    recentDuels,
    retention,
    dailyMissions,
    claimDailyMission,
    getCoursesByClassAndSubject,
    isOnlineAccount,
  } = useAppState();
  const navigate = useNavigate();

  const [friendModalOpen, setFriendModalOpen] = useState(false);
  const [chestModalOpen, setChestModalOpen] = useState(false);

  const levelId = profile?.levelId ?? 'terminale-c';
  const elo = profile?.elo ?? EloCalculator.initialElo;
  const totalXp = profile?.totalXp ?? 0;
  const rawSubjects = getSubjectsForLevel(levelId);
  const availableSubjects = rawSubjects.filter(
    (s) => getCoursesByClassAndSubject(levelId, s.id).length > 0
  );
  const activeSubject =
    availableSubjects.find((s) => s.id === selectedSubjectId) ??
    availableSubjects[0] ??
    findSubjectById(selectedSubjectId);
  const rankLabel = EloCalculator.formatFullRank(elo);
  const activeSubjectCourseCount = getCoursesByClassAndSubject(
    levelId,
    activeSubject.id
  ).length;

  return (
    <div className="w-full space-y-4">
      {/* 1. Daily Learning Streak Tracker */}
      <DailyStreakTracker
        retention={retention}
        onOpenChest={() => setChestModalOpen(true)}
      />

      {/* 2. Compact Arena Status Header Card */}
      <section
        className="bg-[#181C20] text-white border-2 border-[#262B31] rounded-2xl p-4 shadow-[0_4px_0_0_#0F1215] flex items-center justify-between gap-2.5"
        aria-label="Statut d'arène"
      >
        <div className="flex items-center gap-2.5 min-w-0 flex-1 overflow-hidden">
          <button
            type="button"
            onClick={() => navigate('/leaderboard')}
            aria-label="Voir le classement et la ligue"
            className="shrink-0 transition-transform hover:scale-105 active:scale-95 cursor-pointer"
          >
            <RankCrest elo={elo} size={42} shimmer={true} />
          </button>

          <div className="min-w-0 flex-1 overflow-hidden">
            <h1 className="font-display font-extrabold text-base text-white leading-tight truncate">
              Rang {rankLabel}
            </h1>
            <div className="font-mono tabular-nums text-xs font-bold text-[#10B981] truncate mt-0.5">
              {elo} Elo · {activeSubject.shortName}
            </div>
          </div>
        </div>

        <button
          type="button"
          onClick={() => navigate('/leaderboard')}
          className="h-9 px-3 rounded-xl bg-[#23282E] hover:bg-[#2C333B] border border-[#343B44] text-white font-display font-bold text-xs inline-flex items-center gap-1.5 shrink-0 transition-colors cursor-pointer"
        >
          <Trophy className="w-3.5 h-3.5 text-[#FACC15] shrink-0" />
          <span>Ligue</span>
        </button>
      </section>

      {/* 3. Mobile-First 2x2 Icon-Based Navigation Card Grid */}
      <section className="space-y-2" aria-label="Navigation rapide">
        <div className="flex items-center justify-between px-0.5">
          <h2 className="font-display font-extrabold text-sm sm:text-base text-[#111418] tracking-tight">
            Modes & Révisions
          </h2>
          <span className="text-[11px] font-semibold text-[#64748B]">
            5 questions · 15s
          </span>
        </div>

        <div
          data-testid="home-navigation-card-grid"
          className="grid grid-cols-2 gap-2.5"
        >
          {/* Card 1: Duel 1v1 */}
          <button
            type="button"
            data-testid="nav-card-ranked-duel"
            onClick={() =>
              navigate(`/battle?mode=ranked&subject=${activeSubject.id}`)
            }
            className="group text-left rounded-2xl p-3.5 bg-[#15803D] hover:bg-[#166534] border-2 border-[#0D5226] shadow-[0_3px_0_0_#0D5226] active:translate-y-[1px] text-white flex flex-col justify-between gap-2.5 transition-all cursor-pointer"
          >
            <div className="flex items-center justify-between gap-2 w-full">
              <div className="w-10 h-10 rounded-2xl bg-white/15 text-white flex items-center justify-center shrink-0 transition-transform group-hover:scale-105">
                <Swords className="w-5 h-5 stroke-[2.2]" />
              </div>
              <span className="font-mono text-[10px] font-bold text-[#DCFCE7] uppercase whitespace-nowrap">
                +Elo
              </span>
            </div>

            <div className="min-w-0 w-full">
              <div className="font-display font-extrabold text-sm text-white leading-tight truncate">
                Duel 1v1
              </div>
              <div className="text-[11px] text-[#BBF7D0] truncate mt-0.5">
                Match classé
              </div>
            </div>
          </button>

          {/* Card 2: Mode Solo */}
          <button
            type="button"
            data-testid="nav-card-solo-mode"
            onClick={() =>
              navigate(`/battle?mode=solo&subject=${activeSubject.id}`)
            }
            className="group text-left rounded-2xl p-3.5 bg-white hover:border-[#CBD5E1] border-2 border-[#E4E2DC] shadow-[0_3px_0_0_#E4E2DC] active:translate-y-[1px] text-[#111418] flex flex-col justify-between gap-2.5 transition-all cursor-pointer"
          >
            <div className="flex items-center justify-between gap-2 w-full">
              <div className="w-10 h-10 rounded-2xl bg-[#DBEAFE] text-[#1D4ED8] flex items-center justify-center shrink-0 transition-transform group-hover:scale-105">
                <Target className="w-5 h-5 stroke-[2.2]" />
              </div>
              <span className="font-mono text-[10px] font-bold text-[#1D4ED8] whitespace-nowrap">
                0 risque
              </span>
            </div>

            <div className="min-w-0 w-full">
              <div className="font-display font-extrabold text-sm text-[#111418] leading-tight truncate">
                Mode Solo
              </div>
              <div className="text-[11px] text-[#64748B] truncate mt-0.5">
                Sans perte d’Elo
              </div>
            </div>
          </button>

          {/* Card 3: Défier un ami */}
          <button
            type="button"
            data-testid="nav-card-friend-duel"
            onClick={() => setFriendModalOpen(true)}
            className="group text-left rounded-2xl p-3.5 bg-white hover:border-[#CBD5E1] border-2 border-[#E4E2DC] shadow-[0_3px_0_0_#E4E2DC] active:translate-y-[1px] text-[#111418] flex flex-col justify-between gap-2.5 transition-all cursor-pointer"
          >
            <div className="flex items-center justify-between gap-2 w-full">
              <div className="w-10 h-10 rounded-2xl bg-[#FEF3C7] text-[#D97706] flex items-center justify-center shrink-0 transition-transform group-hover:scale-105">
                <Users className="w-5 h-5 stroke-[2.2]" />
              </div>
              <span className="font-mono text-[10px] font-bold text-[#B45309] whitespace-nowrap">
                Salon
              </span>
            </div>

            <div className="min-w-0 w-full">
              <div className="font-display font-extrabold text-sm text-[#111418] leading-tight truncate">
                Défier un ami
              </div>
              <div className="text-[11px] text-[#64748B] truncate mt-0.5">
                Créer ou rejoindre
              </div>
            </div>
          </button>

          {/* Card 4: Fiches de Cours */}
          <button
            type="button"
            data-testid="nav-card-courses"
            onClick={() => navigate('/courses')}
            className="group text-left rounded-2xl p-3.5 bg-white hover:border-[#CBD5E1] border-2 border-[#E4E2DC] shadow-[0_3px_0_0_#E4E2DC] active:translate-y-[1px] text-[#111418] flex flex-col justify-between gap-2.5 transition-all cursor-pointer"
          >
            <div className="flex items-center justify-between gap-2 w-full">
              <div className="w-10 h-10 rounded-2xl bg-[#EDE9FE] text-[#6D28D9] flex items-center justify-center shrink-0 transition-transform group-hover:scale-105">
                <BookOpen className="w-5 h-5 stroke-[2.2]" />
              </div>
              <span className="font-mono text-[10px] font-bold text-[#6D28D9] whitespace-nowrap">
                {activeSubjectCourseCount} cours
              </span>
            </div>

            <div className="min-w-0 w-full">
              <div className="font-display font-extrabold text-sm text-[#111418] leading-tight truncate">
                Fiches Cours
              </div>
              <div className="text-[11px] text-[#64748B] truncate mt-0.5">
                Programme officiel
              </div>
            </div>
          </button>
        </div>
      </section>

      {/* 4. Subject Cards Grid (2 per row with Icons) */}
      <section className="space-y-2" aria-label="Disciplines scolaires">
        <div className="flex items-center justify-between px-0.5">
          <h2 className="font-display font-extrabold text-sm sm:text-base text-[#111418] tracking-tight">
            Matières ({availableSubjects.length})
          </h2>
          <span className="text-[11px] font-semibold text-[#15803D]">
            Active : {activeSubject.shortName}
          </span>
        </div>

        <div className="grid grid-cols-2 gap-2.5">
          {availableSubjects.map((subj) => {
            const isSelected = subj.id === activeSubject.id;
            const courseCount = getCoursesByClassAndSubject(
              levelId,
              subj.id
            ).length;
            return (
              <SubjectCard
                key={subj.id}
                subject={subj}
                isSelected={isSelected}
                badgeText={`${courseCount} cours`}
                onClick={() => setSelectedSubjectId(subj.id)}
                testId={`home-subject-card-${subj.id}`}
              />
            );
          })}
        </div>
      </section>

      {/* 5. Daily Academic Missions Widget (+Elo Rewards) */}
      <DailyMissionsWidget
        missions={dailyMissions}
        onClaimMission={claimDailyMission}
        serverTracked={isOnlineAccount}
      />

      {/* 6. Recharts Progress, Elo Evolution & Daily Streak Dashboard Widget */}
      <ProgressDashboardWidget
        currentElo={elo}
        totalXp={totalXp}
        recentDuels={recentDuels}
        retention={retention}
      />

      {/* 6. Compact Recent Duels Card Grid */}
      <RecentDuelsWidget
        duels={recentDuels}
        activeSubjectId={activeSubject.id}
      />

      <FriendRoomModal
        isOpen={friendModalOpen}
        onClose={() => setFriendModalOpen(false)}
        subjectId={activeSubject.id}
      />
      <RewardChestModal
        isOpen={chestModalOpen}
        onClose={() => setChestModalOpen(false)}
      />
    </div>
  );
};
