import React, { useEffect, useMemo, useState } from 'react';
import { fetchWeeklyLeague, WeeklyLeague } from '../data/progressRepository';
import { useNavigate } from 'react-router-dom';
import { useAppState } from '../context/AppStateContext';
import { EloCalculator } from '../logic/elo';
import { StudentAvatar } from '../components/StudentAvatar';
import { Delaty } from '../components/Delaty';
import { haptic } from '../lib/haptics';

type Tab = 'group' | 'friends' | 'schools';
const GROUP_SIZE = 12;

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
  return d > 0 ? `Fin dans ${d} j ${h} h` : `Fin dans ${h} h`;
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

export const LeaderboardPage: React.FC = () => {
  const navigate = useNavigate();
  const { profile, topPlayers, topSchools, friends, selectedSubjectId, isOnlineAccount } = useAppState();
  const [tab, setTab] = useState<Tab>('group');
  const [weekly, setWeekly] = useState<WeeklyLeague | null>(null);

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
    sub: EloCalculator.formatFullRank(myElo),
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
    const others: Row[] = topPlayers
      .filter((p) => p.id !== meId && p.levelId === (profile?.levelId ?? p.levelId))
      .map((p) => ({ id: p.id, name: p.name, elo: p.elo, sub: p.schoolName, isMe: false }));
    return buildGroup([...others, me], meId);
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
  const score = (r: Row) => (isWeekly ? r.weeklyGain ?? 0 : r.elo);
  const gap = ahead && myPos >= 0 ? score(ahead) - score(rows[myPos]) + 1 : 0;

  const tabs: Array<{ id: Tab; label: string }> = [
    { id: 'group', label: 'Mon groupe' },
    { id: 'friends', label: 'Amis' },
    { id: 'schools', label: 'Lycées' },
  ];

  return (
    <div className="space-y-4">
      <div className="flex items-end justify-between">
        <h1 className="font-display font-extrabold text-3xl">Ligue</h1>
        <span className="text-sm text-muted">
          {isWeekly && weekly?.endsAt ? timeLeft(weekly.endsAt) : `${EloCalculator.formatFullRank(myElo)} · ${myElo} Elo`}
        </span>
      </div>

      <div role="tablist" aria-label="Classements" className="grid grid-cols-3 gap-1 p-1 rounded-2xl bg-line">
        {tabs.map((t) => (
          <button
            key={t.id}
            role="tab"
            type="button"
            aria-selected={tab === t.id}
            onClick={() => {
              haptic('light');
              setTab(t.id);
            }}
            className={`h-10 rounded-xl text-sm cursor-pointer transition-colors ${
              tab === t.id ? 'bg-white font-bold text-ink' : 'font-semibold text-muted-dark'
            }`}
          >
            {t.label}
          </button>
        ))}
      </div>

      {tab !== 'schools' && (
        <p className="text-muted-dark leading-relaxed">
          {tab === 'group'
            ? isWeekly
              ? 'Les 12 élèves de ta classe les plus proches de ton niveau, classés sur l’Elo gagné depuis lundi. Tout le monde repart à zéro chaque semaine.'
              : 'Les 12 élèves de ta classe les plus proches de ton niveau.'
            : 'Toi et tes amis, du plus fort au moins fort.'}{' '}
          {ahead ? (
            <>
              <b className="text-brand">{gap} Elo</b>{isWeekly ? ' à gagner cette semaine' : ''} pour passer devant {ahead.name.split(' ')[0]}.
            </>
          ) : rows.length > 1 ? (
            <b className="text-brand">Tu es en tête.</b>
          ) : null}
        </p>
      )}

      {tab === 'schools' ? (
        <ol className="space-y-1.5">
          {topSchools.map((s, i) => (
            <li key={s.id} className="nb-card h-14 px-4 flex items-center gap-3">
              <span className="w-6 font-mono text-sm text-muted">{i + 1}</span>
              <span className="flex-1 min-w-0">
                <span className="block font-semibold truncate">{s.name}</span>
                <span className="block text-xs text-muted">{s.activeStudentsCount} {s.activeStudentsCount > 1 ? 'élèves' : 'élève'}</span>
              </span>
              <span className="font-mono text-sm">{s.points} pts</span>
            </li>
          ))}
        </ol>
      ) : rows.length <= 1 ? (
        <div className="nb-card p-6 flex flex-col items-center text-center gap-3">
          <Delaty size={110} />
          <p className="font-bold">
            {tab === 'friends' ? 'Pas encore d’amis ici' : 'Ton groupe se remplit'}
          </p>
          <p className="text-sm text-muted max-w-xs">
            {tab === 'friends'
              ? 'Ajoute des amis depuis ton profil pour vous comparer.'
              : 'Joue des duels classés : les élèves de ton niveau apparaîtront ici.'}
          </p>
          <button
            type="button"
            onClick={() => navigate(tab === 'friends' ? '/profile' : `/battle?mode=ranked&subject=${selectedSubjectId}`)}
            className="nb-btn nb-btn-primary w-full"
          >
            {tab === 'friends' ? 'Ajouter des amis' : 'Lancer un duel'}
          </button>
        </div>
      ) : (
        <ol className="space-y-1.5">
          {rows.map((r, i) => (
            <li
              key={r.id}
              aria-current={r.isMe ? 'true' : undefined}
              className={`h-[52px] rounded-2xl px-3.5 flex items-center gap-3 ${
                r.isMe ? 'bg-brand text-white' : i < 3 ? 'bg-lemon-soft' : 'bg-white'
              }`}
            >
              <span className={`w-6 font-mono text-sm ${r.isMe ? 'text-white' : 'text-muted'}`}>{i + 1}</span>
              <StudentAvatar name={r.name} avatarUrl={r.avatarUrl} size={30} />
              <span className="flex-1 min-w-0 font-semibold truncate">{r.isMe ? 'Toi' : r.name}</span>
              <span className="font-mono text-sm">
                {r.weeklyGain !== undefined ? `${r.weeklyGain >= 0 ? '+' : ''}${r.weeklyGain}` : r.elo}
              </span>
            </li>
          ))}
        </ol>
      )}
    </div>
  );
};
