import React, { useEffect, useMemo, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { ArrowRight, ChevronDown, Flame, Shield, Trophy } from 'lucide-react';
import { useAppState } from '../context/AppStateContext';
import { getSubjectsForLevel, findSubjectById } from '../data/curriculum';
import { AcademicLevelRules, BattleMode, EloCalculator } from '../logic/elo';
import { ClassModal, FriendRoomModal, RewardChestModal, StreakGoalModal } from '../components/Modals';
import { CapsuleGem } from '../components/CapsuleGem';
import { StudentAvatar } from '../components/StudentAvatar';
import { Delaty } from '../components/Delaty';
import { SubjectArt } from '../components/SubjectArt';
import { SubjectTiles } from '../components/SubjectTiles';
import { filterCoursesForClassAndSubject, useCatalog } from '../data/syllabusRepository';
import { haptic } from '../lib/haptics';
import { goalAtRisk, readStreakGoal } from '../logic/streakGoal';
import { daysPlayedThisWeek } from '../logic/retention';

const DAILY_TARGET = 3;

/** Les trois duels du jour, puis la capsule au bout (principe de fermeture). */
function DayTrack({ done, claimed }: { done: number; claimed: boolean }) {
  const count = Math.min(done, DAILY_TARGET);
  return (
    <div className="flex items-center gap-1.5" role="img" aria-label={`${count} duels sur ${DAILY_TARGET} aujourd’hui`}>
      {Array.from({ length: DAILY_TARGET }, (_, i) => (
        <span key={i} className="h-3 flex-1 rounded-full bg-ink/15 overflow-hidden">
          <span
            className="block h-full rounded-full bg-ink transition-[width] duration-700"
            style={{ width: i < count ? '100%' : 0, transitionDelay: `${i * 120}ms` }}
          />
        </span>
      ))}
      <span className={`ml-1 ${claimed ? 'opacity-40' : ''} ${count === DAILY_TARGET && !claimed ? 'nb-float' : ''}`}>
        <CapsuleGem size={30} />
      </span>
    </div>
  );
}

export const HomePage: React.FC = () => {
  const {
    profile,
    selectedSubjectId,
    setSelectedSubjectId,
    recentDuels,
    retention,
  } = useAppState();
  const navigate = useNavigate();
  const [params, setParams] = useSearchParams();

  const [friendOpen, setFriendOpen] = useState(false);
  const [capsuleOpen, setCapsuleOpen] = useState(false);
  const [goalOpen, setGoalOpen] = useState(false);
  const [levelOpen, setLevelOpen] = useState(false);
  const [goal, setGoal] = useState(readStreakGoal);
  useEffect(() => {
    if (profile?.streakGoal) setGoal(profile.streakGoal);
  }, [profile?.streakGoal]);

  // Arrivée depuis l'écran de résultat : on ouvre directement la capsule.
  useEffect(() => {
    if (params.get('capsule') === '1') {
      setCapsuleOpen(true);
      params.delete('capsule');
      setParams(params, { replace: true });
    }
    // Arrivée après un défi ou la création du compte : on propose de lancer le sien.
    if (params.get('defi') === '1') {
      setFriendOpen(true);
      params.delete('defi');
      setParams(params, { replace: true });
    }
  }, [params, setParams]);

  const levelId = profile?.levelId ?? 'terminale-c';
  const elo = profile?.elo ?? EloCalculator.initialElo;
  const firstName = (profile?.name ?? 'toi').split(' ')[0];
  const catalog = useCatalog(levelId);
  // Tant que la liste n'est pas là, on montre toutes les matières de la série.
  const subjects = getSubjectsForLevel(levelId).filter(
    (s) => catalog.courses.length === 0 || filterCoursesForClassAndSubject(catalog.courses, levelId, s.id).length > 0
  );
  const active = subjects.find((s) => s.id === selectedSubjectId) ?? subjects[0] ?? findSubjectById(selectedSubjectId);

  const { duelsToday, chestClaimedToday, streakFreezeAvailable } = retention;
  const dayDone = duelsToday >= DAILY_TARGET;
  const capsuleReady = dayDone && !chestClaimedToday;
  const [pokes, setPokes] = useState(0);
  const played = daysPlayedThisWeek(retention.playedDays, retention.dateKey);
  const atRisk = goalAtRisk(goal, played, duelsToday > 0);

  // Matière la plus fragile d'après la précision des derniers duels.
  const weakest = useMemo(() => {
    const stats = new Map<string, { right: number; total: number }>();
    for (const d of recentDuels) {
      const s = stats.get(d.subjectId) ?? { right: 0, total: 0 };
      s.right += d.playerScore;
      s.total += d.totalQuestions;
      stats.set(d.subjectId, s);
    }
    let best: { id: string; pct: number } | null = null;
    for (const [id, s] of stats) {
      if (s.total < 5) continue;
      const pct = Math.round((s.right / s.total) * 100);
      if (!best || pct < best.pct) best = { id, pct };
    }
    return best;
  }, [recentDuels]);

  const heroTitle = dayDone
    ? chestClaimedToday
      ? 'Journée bouclée. Bravo.'
      : 'Journée bouclée, ta capsule t’attend'
    : DAILY_TARGET - duelsToday === 1
    ? 'Plus qu’un duel aujourd’hui'
    : `${DAILY_TARGET - duelsToday} duels et ta journée est faite`;

  return (
    <div className="space-y-3 lg:space-y-5">
      <header className="flex items-center gap-3">
        <StudentAvatar name={profile?.name ?? 'Élève'} avatarUrl={profile?.avatarUrl} size={44} />
        <div className="flex-1 min-w-0">
          <button
            type="button"
            onClick={() => setLevelOpen(true)}
            className="inline-flex items-center gap-1 min-h-8 -mb-1 pr-2 text-sm text-muted cursor-pointer"
            title="Changer de classe"
          >
            {AcademicLevelRules.formatLevelName(levelId)}
            <ChevronDown className="w-3.5 h-3.5" />
          </button>
          <h1 className="font-display font-extrabold text-2xl leading-tight truncate">Salut {firstName}</h1>
        </div>
        <button
          type="button"
          onClick={() => navigate('/profile')}
          aria-label={`Ton niveau : ${elo} Elo`}
          className="h-11 px-3.5 rounded-full bg-white inline-flex items-center gap-1.5 font-mono text-sm cursor-pointer"
        >
          <Shield className="w-4 h-4 text-brand" fill="currentColor" />
          {elo}
        </button>
      </header>

      <div className="grid gap-3 lg:gap-5 lg:grid-cols-[minmax(0,1.5fr)_minmax(0,1fr)] lg:items-stretch">
      <section aria-label="Ta journée" className="relative rounded-[32px] bg-lemon p-5 pt-6 lg:p-7 space-y-5 mt-9">
        <button
          type="button"
          onClick={() => {
            haptic('light');
            setPokes((n) => n + 1);
          }}
          aria-label="Saluer Delaty"
          className="absolute right-1 -top-10 cursor-pointer"
        >
          <span key={pokes} className={`block ${pokes > 0 ? 'nb-wiggle' : 'nb-rise'}`}>
            <Delaty size={176} pose={dayDone ? 'gagne' : 'defie'} className="w-[clamp(124px,42vw,176px)] h-auto" />
          </span>
        </button>
        <div className="w-[56%] min-h-[96px] flex items-center">
          <h2 className="font-display font-extrabold text-[clamp(21px,6.6vw,25px)] lg:text-3xl leading-[1.08] text-balance">{heroTitle}</h2>
        </div>

        <DayTrack done={duelsToday} claimed={chestClaimedToday} />

        <button
          type="button"
          onClick={() => {
            haptic('medium');
            if (capsuleReady) setCapsuleOpen(true);
            else navigate(`/battle?mode=ranked&subject=${active.id}`);
          }}
          className="nb-btn nb-btn-ink w-full text-[17px]"
        >
          {capsuleReady ? 'Ouvrir la capsule' : `Lancer un duel · ${active.shortName}`}
          <ArrowRight className="w-5 h-5" strokeWidth={2.4} />
        </button>

        <div className="grid grid-cols-2 gap-2">
          <button type="button" onClick={() => navigate(`/battle?mode=${BattleMode.solo}&subject=${active.id}`)} className="h-12 rounded-2xl bg-white/60 font-bold text-[15px] cursor-pointer active:scale-[0.97] transition-transform">
            M’entraîner
          </button>
          <button type="button" onClick={() => setFriendOpen(true)} className="h-12 rounded-2xl bg-white/60 font-bold text-[15px] cursor-pointer active:scale-[0.97] transition-transform">
            Défier un ami
          </button>
        </div>
      </section>

      <div className="lg:order-3 lg:col-span-2 min-w-0">
        <SubjectTiles subjects={subjects} activeId={active.id} onSelect={setSelectedSubjectId} label="Matière du duel" />
      </div>

      <div className="grid gap-3 lg:mt-9 lg:grid-rows-[1fr_auto]">
      <div className="grid grid-cols-2 gap-3">
        <button type="button" onClick={() => setGoalOpen(true)} className="nb-card p-4 text-left space-y-2 cursor-pointer active:scale-[0.98] transition-transform">
          <Flame className="w-6 h-6 text-coral" fill="currentColor" />
          <div className="font-display font-extrabold text-[26px] leading-none">
            {played}
            <span className="text-[15px] text-muted"> / {goal} j</span>
          </div>
          <div className={`text-[13px] ${atRisk ? 'text-coral-ink font-semibold' : 'text-muted'}`}>
            {played >= goal
              ? 'Objectif tenu cette semaine'
              : atRisk
              ? 'Joue aujourd’hui pour tenir ton objectif'
              : streakFreezeAvailable
              ? 'Objectif de la semaine · 1 gel'
              : 'Objectif de la semaine'}
          </div>
        </button>
        <button type="button" onClick={() => navigate('/leaderboard')} className="nb-card p-4 text-left space-y-2 cursor-pointer active:scale-[0.98] transition-transform">
          <Trophy className="w-6 h-6 text-brand" />
          <div className="font-display font-extrabold text-[26px] leading-none truncate">
            {EloCalculator.formatFullRank(elo)}
          </div>
          <div className="text-[13px] text-muted">Voir ta ligue</div>
        </button>
      </div>

      {weakest ? (
        <section aria-label="À travailler" className="nb-card p-4 flex flex-wrap items-center gap-3.5">
          <SubjectArt subjectId={weakest.id} size={56} />
          <div className="flex-1 min-w-[130px] space-y-1">
            <div className="text-xs font-semibold text-coral-ink">À travailler</div>
            <div className="font-bold">{findSubjectById(weakest.id).name}</div>
            <div className="text-[13px] text-muted">{weakest.pct} % de bonnes réponses sur tes derniers duels</div>
          </div>
          <button
            type="button"
            onClick={() => navigate(`/battle?mode=${BattleMode.solo}&subject=${weakest.id}`)}
            className="h-11 px-4 rounded-[14px] bg-brand-soft text-brand font-bold text-sm cursor-pointer shrink-0"
          >
            S’entraîner
          </button>
        </section>
      ) : (
        <section className="nb-card p-4 flex items-center gap-3">
          <Delaty size={72} pose="lit" />
          <p className="text-sm text-muted flex-1">
            Après quelques duels, je te montrerai ici la matière à travailler en priorité.
          </p>
        </section>
      )}

      </div>
      </div>

      <FriendRoomModal isOpen={friendOpen} onClose={() => setFriendOpen(false)} subjectId={active.id} />
      <RewardChestModal isOpen={capsuleOpen} onClose={() => setCapsuleOpen(false)} />
      <StreakGoalModal isOpen={goalOpen} onClose={() => setGoalOpen(false)} onSaved={setGoal} />
      <ClassModal isOpen={levelOpen} onClose={() => setLevelOpen(false)} />
    </div>
  );
};
