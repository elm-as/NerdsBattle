import React, { useEffect, useMemo, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { ArrowRight, Crown, Swords, Timer } from 'lucide-react';
import { fetchWeeklyLeague, WeeklyLeague } from '../data/progressRepository';
import { useAppState } from '../context/AppStateContext';
import { AcademicLevelRules, EloCalculator } from '../logic/elo';
import { StudentAvatar } from '../components/StudentAvatar';
import { RankCrest } from '../components/RankCrest';
import { Delaty } from '../components/Delaty';
import { haptic } from '../lib/haptics';
import { handleArrowKeys } from '../lib/roving';

type Tab = 'group' | 'friends' | 'schools';
const GROUP_SIZE = 12;
const MIN_GROUP = 4;

interface Row {
  id: string;
  name: string;
  elo: number;
  avatarUrl?: string;
  sub: string;
  isMe: boolean;
  /** Elo gagné depuis lundi (ligue de la semaine). */
  weeklyGain?: number;
}

function timeLeft(end: Date): string {
  const ms = end.getTime() - Date.now();
  if (ms <= 0) return 'Nouvelle semaine';
  const d = Math.floor(ms / 86400000);
  const h = Math.floor((ms % 86400000) / 3600000);
  return d > 0 ? `${d} j ${h} h` : `${h} h`;
}

function ordinal(n: number): string {
  return n === 1 ? '1er' : `${n}e`;
}

/**
 * Classement gagnable : au lieu d'un classement général où l'on finit loin,
 * on montre les 12 élèves au niveau le plus proche du tien.
 */
function buildGroup(all: Row[], meId: string): Row[] {
  const sorted = [...all].sort((a, b) => b.elo - a.elo);
  const myIdx = sorted.findIndex((r) => r.id === meId);
  if (myIdx < 0 || sorted.length <= GROUP_SIZE) return sorted;
  const start = Math.max(0, Math.min(myIdx - Math.floor(GROUP_SIZE / 2), sorted.length - GROUP_SIZE));
  return sorted.slice(start, start + GROUP_SIZE);
}

const MEDALS = [
  { ring: '#FFD23F', pedestal: 'bg-lemon text-ink', height: 'h-24' },
  { ring: '#C9C6D6', pedestal: 'bg-white text-ink', height: 'h-16' },
  { ring: '#E8A06A', pedestal: 'bg-white text-ink', height: 'h-12' },
];

function Podium({ rows, score }: { rows: Row[]; score: (r: Row) => string }) {
  // Ordre visuel : 2e, 1er, 3e.
  const order = [1, 0, 2].filter((i) => rows[i]);
  return (
    <div className="grid grid-cols-3 items-end gap-2 pt-6" aria-label="Podium">
      {order.map((i) => {
        const r = rows[i];
        const m = MEDALS[i];
        return (
          <div key={r.id} className="flex flex-col items-center gap-2 min-w-0 nb-rise" style={{ animationDelay: `${i * 90}ms` }}>
            <div className="relative">
              {i === 0 && (
                <Crown className="absolute -top-6 left-1/2 -translate-x-1/2 w-7 h-7 text-lemon fill-lemon" aria-hidden />
              )}
              <div className="rounded-full p-[3px]" style={{ background: m.ring }}>
                <div className="rounded-full p-[2px] bg-paper">
                  <StudentAvatar name={r.name} avatarUrl={r.avatarUrl} size={i === 0 ? 64 : 52} />
                </div>
              </div>
            </div>
            <div className="text-center min-w-0 w-full">
              <div className={`font-bold text-sm truncate ${r.isMe ? 'text-brand' : 'text-ink'}`}>{r.isMe ? 'Toi' : r.name}</div>
              <div className="font-mono text-xs text-muted">{score(r)}</div>
            </div>
            <div className={`w-full ${m.height} ${m.pedestal} rounded-t-2xl flex items-start justify-center pt-2`}>
              <span className="font-display font-extrabold text-2xl">{i + 1}</span>
            </div>
          </div>
        );
      })}
    </div>
  );
}

export const LeaderboardPage: React.FC = () => {
  const navigate = useNavigate();
  const { profile, topPlayers, topSchools, friends, selectedSubjectId, isOnlineAccount, isLoadingLeaderboard, loadLeaderboard } = useAppState();
  const [tab, setTab] = useState<Tab>('group');
  const [weekly, setWeekly] = useState<WeeklyLeague | null>(null);

  useEffect(() => loadLeaderboard(), [loadLeaderboard]);

  useEffect(() => {
    if (!isOnlineAccount) return;
    let alive = true;
    void fetchWeeklyLeague().then((w) => alive && setWeekly(w));
    return () => {
      alive = false;
    };
  }, [isOnlineAccount]);

  const myElo = profile?.elo ?? EloCalculator.initialElo;
  const meId = profile?.id ?? 'me';
  const me: Row = {
    id: meId,
    name: profile?.name ?? 'Toi',
    elo: myElo,
    avatarUrl: profile?.avatarUrl,
    sub: profile?.schoolName && profile.schoolName !== 'Non renseigné' ? profile.schoolName : '',
    isMe: true,
  };

  const groupRows = useMemo(() => {
    if (weekly && weekly.rows.length > 0) {
      return weekly.rows.map((r) => ({
        id: r.id,
        name: r.name,
        elo: r.elo,
        avatarUrl: r.avatarUrl,
        sub: '',
        isMe: r.isMe,
        weeklyGain: r.weeklyGain,
      }));
    }
    const others = topPlayers.filter((p) => p.id !== meId);
    const toRow = (p: (typeof others)[number]): Row => ({
      id: p.id,
      name: p.name,
      elo: p.elo,
      avatarUrl: p.avatarUrl,
      sub: p.schoolName !== 'Non renseigné' ? p.schoolName : '',
      isMe: false,
    });
    // Même classe d'abord ; s'il y a trop peu d'élèves, même niveau, puis tout le monde.
    const myLevel = profile?.levelId ?? '';
    const myBase = AcademicLevelRules.resolveBaseLevel(myLevel);
    const sameClass = others.filter((p) => p.levelId === myLevel);
    const sameBase = others.filter((p) => AcademicLevelRules.resolveBaseLevel(p.levelId) === myBase);
    const pool = sameClass.length >= MIN_GROUP ? sameClass : sameBase.length >= MIN_GROUP ? sameBase : others;
    return buildGroup([...pool.map(toRow), me], meId);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [weekly, topPlayers, meId, myElo, profile?.levelId]);

  const friendRows = useMemo(() => {
    const list: Row[] = friends
      .filter((f) => f.relationshipStatus === undefined || f.relationshipStatus === 'accepted')
      .map((f) => ({ id: f.id, name: f.name, elo: f.elo, avatarUrl: f.avatarUrl, sub: f.schoolName, isMe: false }));
    return [...list, me].sort((a, b) => b.elo - a.elo);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [friends, myElo]);

  const rows = tab === 'group' ? groupRows : friendRows;
  const myPos = rows.findIndex((r) => r.isMe);
  const isWeekly = tab === 'group' && rows.some((r) => r.weeklyGain !== undefined);
  const ahead = myPos > 0 ? rows[myPos - 1] : null;
  const rawScore = (r: Row) => (isWeekly ? r.weeklyGain ?? 0 : r.elo);
  const scoreLabel = (r: Row) => (isWeekly ? `${(r.weeklyGain ?? 0) >= 0 ? '+' : ''}${r.weeklyGain ?? 0}` : `${r.elo}`);
  const gap = ahead && myPos >= 0 ? rawScore(ahead) - rawScore(rows[myPos]) + 1 : 0;
  const nextMilestone = Math.ceil((myElo + 1) / 100) * 100;
  const mySchool = profile?.schoolName && profile.schoolName !== 'Non renseigné' ? profile.schoolName : null;
  const schoolMax = Math.max(1, ...topSchools.map((s) => s.points));

  const tabs: Array<{ id: Tab; label: string }> = [
    { id: 'group', label: 'Mon groupe' },
    { id: 'friends', label: 'Amis' },
    { id: 'schools', label: 'Lycées' },
  ];

  const playRanked = () => {
    haptic('medium');
    navigate(`/battle?mode=ranked&subject=${selectedSubjectId}`);
  };

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h1 className="font-display font-extrabold text-3xl">Ligue</h1>
        <div className="flex items-center gap-2 h-10 pl-1.5 pr-3.5 rounded-full bg-white">
          <RankCrest elo={myElo} size={28} showDivision={false} />
          <span className="text-sm font-bold">{EloCalculator.formatFullRank(myElo)}</span>
        </div>
      </div>

      <div role="tablist" aria-label="Classements" onKeyDown={handleArrowKeys} className="grid grid-cols-3 gap-1 p-1 rounded-2xl bg-line lg:max-w-md">
        {tabs.map((t) => (
          <button
            key={t.id}
            role="tab"
            type="button"
            aria-selected={tab === t.id}
            tabIndex={tab === t.id ? 0 : -1}
            onClick={() => {
              haptic('light');
              setTab(t.id);
            }}
            className={`h-11 rounded-xl text-sm cursor-pointer transition-colors ${
              tab === t.id ? 'bg-white font-bold text-ink' : 'font-semibold text-muted-dark'
            }`}
          >
            {t.label}
          </button>
        ))}
      </div>

      {tab === 'schools' ? (
        <SchoolBoard schools={topSchools} mySchool={mySchool} max={schoolMax} />
      ) : rows.length <= 1 && tab === 'group' && isLoadingLeaderboard ? (
        <div className="space-y-2" aria-label="Chargement du classement">
          <div className="h-56 rounded-[28px] bg-white animate-pulse" />
          {[0, 1, 2, 3].map((k) => (
            <div key={k} className="h-[60px] rounded-2xl bg-white animate-pulse" />
          ))}
        </div>
      ) : rows.length <= 1 ? (
        <div className="nb-card p-6 flex flex-col items-center text-center gap-3">
          <Delaty size={140} pose="defie" />
          <p className="font-display font-extrabold text-xl">
            {tab === 'friends' ? 'Pas encore d’amis ici' : 'Ton groupe se remplit'}
          </p>
          <p className="text-sm text-muted max-w-xs">
            {tab === 'friends'
              ? 'Ajoute des amis depuis ton profil pour vous comparer.'
              : 'Joue des duels classés : les élèves de ton niveau apparaîtront ici.'}
          </p>
          <button
            type="button"
            onClick={() => (tab === 'friends' ? navigate('/profile?tab=friends') : playRanked())}
            className="nb-btn nb-btn-primary w-full"
          >
            {tab === 'friends' ? 'Ajouter des amis' : 'Lancer un duel'}
          </button>
        </div>
      ) : (
        <div className="space-y-4 lg:space-y-0 lg:grid lg:grid-cols-[minmax(0,340px)_minmax(0,1fr)] lg:gap-6 lg:items-start">
          {/* Ta place : la carte qui donne une raison de jouer maintenant */}
          <section className="rounded-[28px] bg-ink text-white p-5 space-y-4 lg:sticky lg:top-8" aria-label="Ta place">
            <div className="flex items-center justify-between gap-3">
              <span className="text-sm text-ink-muted">
                {tab === 'group' ? (isWeekly ? 'Ligue de la semaine' : 'Ton groupe de niveau') : 'Entre amis'}
              </span>
              {isWeekly && weekly?.endsAt && (
                <span className="inline-flex items-center gap-1.5 h-8 px-3 rounded-full bg-white/10 text-xs font-bold">
                  <Timer className="w-3.5 h-3.5" aria-hidden /> {timeLeft(weekly.endsAt)}
                </span>
              )}
            </div>
            <div className="flex items-end gap-3">
              <span className="font-display font-extrabold text-6xl leading-none">{ordinal(myPos + 1)}</span>
              <span className="pb-1.5 text-ink-muted">sur {rows.length}</span>
            </div>
            <p className="text-[15px] leading-snug">
              {ahead && gap <= 40 ? (
                <>
                  Encore <b className="text-lemon">{gap} Elo</b>
                  {isWeekly ? ' cette semaine' : ''} pour passer devant <b>{ahead.name.split(' ')[0]}</b>. Un duel gagné peut suffire.
                </>
              ) : ahead ? (
                <>
                  Prochain palier : <b className="text-lemon">{EloCalculator.formatFullRank(nextMilestone)}</b>, plus que{' '}
                  <b className="text-lemon">{nextMilestone - myElo} Elo</b>. Ensuite, {ahead.name.split(' ')[0]} est à {gap} Elo devant toi.
                </>
              ) : (
                <>Tu es en tête. Les autres te visent : garde ta place.</>
              )}
            </p>
            <button type="button" onClick={playRanked} className="nb-btn nb-btn-lemon w-full">
              <Swords className="w-5 h-5" aria-hidden /> {ahead ? 'Grimper maintenant' : 'Défendre ma place'}
            </button>
          </section>

          <div className="space-y-4 min-w-0">
          {rows.length >= 3 && <Podium rows={rows} score={scoreLabel} />}

          <ol className="space-y-1.5" start={rows.length >= 3 ? 4 : 1}>
            {rows.slice(rows.length >= 3 ? 3 : 0).map((r, k) => {
              const pos = (rows.length >= 3 ? 3 : 0) + k + 1;
              const isNext = ahead?.id === r.id;
              return (
                <li
                  key={r.id}
                  aria-current={r.isMe ? 'true' : undefined}
                  className={`min-h-[60px] rounded-2xl px-3.5 py-2 flex items-center gap-3 nb-rise ${
                    r.isMe ? 'bg-brand text-white ring-4 ring-brand/20' : 'bg-white'
                  }`}
                  style={{ animationDelay: `${Math.min(k, 8) * 40}ms` }}
                >
                  <span className={`w-7 font-mono text-sm ${r.isMe ? 'text-white' : 'text-muted'}`}>{pos}</span>
                  <StudentAvatar name={r.name} avatarUrl={r.avatarUrl} size={36} />
                  <span className="flex-1 min-w-0">
                    <span className="block font-bold truncate">{r.isMe ? 'Toi' : r.name}</span>
                    {(r.sub || isNext) && (
                      <span className={`block text-xs truncate ${r.isMe ? 'text-white/90' : isNext ? 'text-brand font-bold' : 'text-muted'}`}>
                        {isNext ? `Ta prochaine cible · ${gap} Elo` : r.sub}
                      </span>
                    )}
                  </span>
                  <span className="font-mono text-sm font-bold">{scoreLabel(r)}</span>
                </li>
              );
            })}
          </ol>

          {tab === 'group' && (
            <p className="text-center text-sm text-muted px-4">
              {isWeekly
                ? 'Classés sur l’Elo gagné depuis lundi. Tout le monde repart à zéro chaque semaine.'
                : 'Les élèves les plus proches de ton niveau. Chaque victoire te fait monter.'}
            </p>
          )}
          </div>
        </div>
      )}
    </div>
  );
};

function SchoolBoard({
  schools,
  mySchool,
  max,
}: {
  schools: Array<{ id: string; name: string; points: number; activeStudentsCount: number }>;
  mySchool: string | null;
  max: number;
}) {
  const navigate = useNavigate();
  const { profile, completeOnboarding, selectedSubjectId } = useAppState();
  const [draft, setDraft] = useState('');
  const myIdx = mySchool ? schools.findIndex((s) => s.name === mySchool) : -1;
  return (
    <div className="space-y-3 lg:space-y-0 lg:grid lg:grid-cols-[minmax(0,340px)_minmax(0,1fr)] lg:gap-6 lg:items-start">
      <section className="rounded-[28px] bg-ink text-white p-5 space-y-3 lg:sticky lg:top-8" aria-label="Ton lycée">
        {myIdx >= 0 ? (
          <>
            <span className="text-sm text-ink-muted">Ton lycée</span>
            <div className="flex items-end gap-3">
              <span className="font-display font-extrabold text-6xl leading-none">{ordinal(myIdx + 1)}</span>
              <span className="pb-1.5 text-ink-muted truncate">{mySchool}</span>
            </div>
            <p className="text-[15px] leading-snug">
              {myIdx > 0 ? (
                <>
                  <b className="text-lemon">{schools[myIdx - 1].points - schools[myIdx].points + 1} pts</b> pour passer devant {schools[myIdx - 1].name}. Chaque victoire rapporte 3 pts à ton lycée.
                </>
              ) : (
                <>Ton lycée est en tête. Chaque victoire rapporte 3 pts pour le garder là.</>
              )}
            </p>
            <button
              type="button"
              onClick={() => {
                haptic('medium');
                navigate(`/battle?mode=ranked&subject=${selectedSubjectId}`);
              }}
              className="nb-btn nb-btn-lemon w-full"
            >
              <Swords className="w-5 h-5" aria-hidden /> Marquer des points
            </button>
          </>
        ) : (
          <>
            <p className="font-display font-extrabold text-xl">Fais gagner ton lycée</p>
            <p className="text-[15px] text-ink-muted leading-snug">
              Indique ton établissement : chacune de tes victoires lui rapportera 3 pts.
            </p>
            <form
              className="space-y-2.5"
              onSubmit={(e) => {
                e.preventDefault();
                const clean = draft.trim();
                if (clean.length < 3 || !profile) return;
                haptic('strong');
                completeOnboarding({
                  name: profile.name,
                  levelId: profile.levelId,
                  subjects: profile.subjects,
                  schoolName: clean,
                });
              }}
            >
              <input
                value={draft}
                onChange={(e) => setDraft(e.target.value)}
                placeholder="Ex. Lycée Classique d’Abidjan"
                aria-label="Ton établissement"
                list="known-schools"
                className="w-full h-12 px-4 rounded-2xl bg-white/10 text-white placeholder:text-white/60 outline-none focus:ring-2 focus:ring-lemon"
              />
              <datalist id="known-schools">
                {schools.map((s) => (
                  <option key={s.id} value={s.name} />
                ))}
              </datalist>
              <button type="submit" disabled={draft.trim().length < 3} className="nb-btn nb-btn-lemon w-full disabled:opacity-60">
                Représenter ce lycée <ArrowRight className="w-5 h-5" aria-hidden />
              </button>
            </form>
          </>
        )}
      </section>

      <ol className="space-y-1.5">
        {schools.map((s, i) => {
          const mine = s.name === mySchool;
          return (
            <li
              key={s.id}
              className={`rounded-2xl px-4 py-3 space-y-2 nb-rise ${mine ? 'bg-brand text-white ring-4 ring-brand/20' : 'bg-white'}`}
              style={{ animationDelay: `${Math.min(i, 8) * 40}ms` }}
            >
              <div className="flex items-center gap-3">
                <span
                  className={`w-8 h-8 rounded-full shrink-0 inline-flex items-center justify-center font-display font-extrabold text-sm ${
                    i === 0 ? 'bg-lemon text-ink' : i < 3 ? 'bg-paper text-ink' : mine ? 'text-white' : 'text-muted'
                  }`}
                >
                  {i + 1}
                </span>
                <span className="flex-1 min-w-0">
                  <span className="block font-bold truncate">{s.name}</span>
                  <span className={`block text-xs ${mine ? 'text-white/90' : 'text-muted'}`}>
                    {mine ? 'Ton lycée · ' : ''}
                    {s.activeStudentsCount} {s.activeStudentsCount > 1 ? 'élèves' : 'élève'}
                  </span>
                </span>
                <span className="font-mono text-sm font-bold">{s.points} pts</span>
              </div>
              <div className={`h-1.5 rounded-full overflow-hidden ${mine ? 'bg-white/20' : 'bg-paper'}`}>
                <div
                  className={`h-full rounded-full ${mine ? 'bg-lemon' : i === 0 ? 'bg-lemon' : 'bg-brand/40'}`}
                  style={{ width: `${Math.max(4, (s.points / max) * 100)}%` }}
                />
              </div>
            </li>
          );
        })}
      </ol>
    </div>
  );
}
