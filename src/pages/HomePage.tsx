import React, { useEffect, useMemo, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { ArrowRight, ChevronDown, Flame, Shield, Trophy } from 'lucide-react';
import { useAppState } from '../context/AppStateContext';
import { getSubjectsForLevel, findSubjectById } from '../data/curriculum';
import { AcademicLevelRules, BattleMode, EloCalculator } from '../logic/elo';
import { FriendRoomModal, LevelUpgradeModal, RewardChestModal, StreakGoalModal } from '../components/Modals';
import { CapsuleGem } from '../components/CapsuleGem';
import { StudentAvatar } from '../components/StudentAvatar';
import { Delaty } from '../components/Delaty';
import { haptic } from '../lib/haptics';
import { daysPlayedThisWeek, goalAtRisk, readStreakGoal } from '../logic/streakGoal';

const DAILY_TARGET = 3;

/** Anneau du jour : complet ou pas, rien d'autre (principe de fermeture). */
function DayRing({ done }: { done: number }) {
  const r = 36;
  const c = 2 * Math.PI * r;
  const ratio = Math.min(1, done / DAILY_TARGET);
  return (
    <svg width="88" height="88" viewBox="0 0 88 88" role="img" aria-label={`${Math.min(done, DAILY_TARGET)} duels sur ${DAILY_TARGET} aujourd’hui`} className="shrink-0">
      <circle cx="44" cy="44" r={r} fill="none" stroke="#2E2A45" strokeWidth="10" />
      <circle
        cx="44"
        cy="44"
        r={r}
        fill="none"
        stroke="#FFD23F"
        strokeWidth="10"
        strokeLinecap="round"
        strokeDasharray={`${ratio * c} ${c}`}
        transform="rotate(-90 44 44)"
        style={{ transition: 'stroke-dasharray 700ms cubic-bezier(.2,.8,.2,1)' }}
      />
      <text x="44" y="50" textAnchor="middle" fontFamily="DM Mono, monospace" fontSize="18" fill="#FFFFFF">
        {Math.min(done, DAILY_TARGET)}/{DAILY_TARGET}
      </text>
    </svg>
  );
}

export const HomePage: React.FC = () => {
  const {
    profile,
    selectedSubjectId,
    setSelectedSubjectId,
    recentDuels,
    retention,
    getCoursesByClassAndSubject,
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
  const subjects = getSubjectsForLevel(levelId).filter(
    (s) => getCoursesByClassAndSubject(levelId, s.id).length > 0
  );
  const active = subjects.find((s) => s.id === selectedSubjectId) ?? subjects[0] ?? findSubjectById(selectedSubjectId);

  const { duelsToday, chestClaimedToday, streakDays, streakFreezeAvailable } = retention;
  const dayDone = duelsToday >= DAILY_TARGET;
  const played = daysPlayedThisWeek(streakDays, duelsToday);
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
    ? 'Un duel et ta journée est bouclée'
    : `${DAILY_TARGET - duelsToday} duels pour boucler ta journée`;

  return (
    <div className="space-y-3">
      <header className="flex items-center gap-3">
        <StudentAvatar name={profile?.name ?? 'Élève'} avatarUrl={profile?.avatarUrl} size={44} />
        <div className="flex-1 min-w-0">
          <button
            type="button"
            onClick={() => setLevelOpen(true)}
            className="inline-flex items-center gap-1 text-sm text-muted cursor-pointer"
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
          className="h-10 px-3.5 rounded-full bg-white inline-flex items-center gap-1.5 font-mono text-sm cursor-pointer"
        >
          <Shield className="w-4 h-4 text-brand" fill="currentColor" />
          {elo}
        </button>
      </header>

      <section aria-label="Ta journée" className="rounded-[28px] bg-ink text-white p-5 space-y-5 mt-2">
        <div className="flex items-center gap-4">
          {dayDone && !chestClaimedToday ? (
            <button type="button" onClick={() => setCapsuleOpen(true)} aria-label="Ouvrir la capsule du jour" className="nb-float cursor-pointer w-[88px] flex justify-center">
              <CapsuleGem size={64} />
            </button>
          ) : (
            <DayRing done={duelsToday} />
          )}
          <div className="space-y-1">
            <div className="font-display font-extrabold text-[22px] leading-tight">{heroTitle}</div>
            <div className="text-sm text-ink-muted">
              {dayDone ? 'Tu peux continuer, pour le plaisir.' : 'La capsule du jour s’ouvre à 3/3'}
            </div>
          </div>
        </div>

        <button
          type="button"
          onClick={() => {
            haptic('medium');
            if (dayDone && !chestClaimedToday) setCapsuleOpen(true);
            else navigate(`/battle?mode=ranked&subject=${active.id}`);
          }}
          className="nb-btn nb-btn-lemon w-full text-[17px]"
        >
          {dayDone && !chestClaimedToday ? 'Ouvrir la capsule' : 'Lancer un duel'}
          <ArrowRight className="w-5 h-5" strokeWidth={2.4} />
        </button>

        <div className="flex gap-2 overflow-x-auto -mx-1 px-1 nb-noscroll" role="radiogroup" aria-label="Matière du duel">
          {subjects.map((s) => {
            const on = s.id === active.id;
            return (
              <button
                key={s.id}
                type="button"
                role="radio"
                aria-checked={on}
                onClick={() => {
                  haptic('light');
                  setSelectedSubjectId(s.id);
                }}
                className={`h-9 px-3.5 rounded-full text-sm font-semibold whitespace-nowrap cursor-pointer transition-colors ${
                  on ? 'bg-white text-ink' : 'bg-white/10 text-white/80 hover:bg-white/15'
                }`}
              >
                {s.shortName}
              </button>
            );
          })}
        </div>

        <div className="flex justify-between text-sm text-ink-muted">
          <button type="button" onClick={() => navigate(`/battle?mode=${BattleMode.solo}&subject=${active.id}`)} className="cursor-pointer hover:text-white">
            Entraînement sans Elo
          </button>
          <button type="button" onClick={() => setFriendOpen(true)} className="font-semibold text-white cursor-pointer">
            Défier un ami
          </button>
        </div>
      </section>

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
        <section aria-label="À travailler" className="nb-card p-4 flex items-center gap-3.5">
          <div className="flex-1 min-w-0 space-y-1">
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
          <Delaty size={64} />
          <p className="text-sm text-muted flex-1">
            Après quelques duels, je te montrerai ici la matière à travailler en priorité.
          </p>
        </section>
      )}

      <FriendRoomModal isOpen={friendOpen} onClose={() => setFriendOpen(false)} subjectId={active.id} />
      <RewardChestModal isOpen={capsuleOpen} onClose={() => setCapsuleOpen(false)} />
      <StreakGoalModal isOpen={goalOpen} onClose={() => setGoalOpen(false)} onSaved={setGoal} />
      <LevelUpgradeModal isOpen={levelOpen} onClose={() => setLevelOpen(false)} />
    </div>
  );
};
