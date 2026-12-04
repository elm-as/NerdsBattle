import { AcademicLevelRules, BattleMode, BattleOutcome, EloCalculator } from '../logic/elo';
import { findSubjectById, getSubjectsForLevel } from './curriculum';
import { getSupabase } from '../lib/supabaseClient';

export type DailyChallengeType =
  | 'win_subject_duel'
  | 'high_precision_duel'
  | 'play_ranked_duels';

export interface DailyMissionModel {
  id: string;
  missionKey: string;
  dateKey: string;
  title: string;
  subtitle: string;
  subjectId: string;
  levelId: string;
  challengeType: DailyChallengeType;
  targetCount: number;
  currentProgress: number;
  eloReward: number;
  xpReward: number;
  isCompleted: boolean;
  isClaimed: boolean;
}

export function getTodayDateKey(now = new Date()): string {
  const year = now.getFullYear();
  const month = String(now.getMonth() + 1).padStart(2, '0');
  const day = String(now.getDate()).padStart(2, '0');
  return `${year}-${month}-${day}`;
}

function computeDeterministicHash(input: string): number {
  let hash = 2166136261;
  for (let i = 0; i < input.length; i++) {
    hash ^= input.charCodeAt(i);
    hash = Math.imul(hash, 16777619);
  }
  return Math.abs(hash >>> 0);
}

/**
 * Pure deterministic function that assigns 3 unique daily academic challenges
 * strictly matching the student's class/series subjects.
 */
export function generateDailyMissionsForStudent(params: {
  userId?: string | null;
  levelId?: string | null;
  dateKey?: string;
}): DailyMissionModel[] {
  const cleanLevelId = params.levelId?.trim() || 'terminale-c';
  const dateKey = params.dateKey || getTodayDateKey();
  const userId = params.userId?.trim() || 'student-local';

  const validSubjects = getSubjectsForLevel(cleanLevelId);
  const subjectPool =
    validSubjects.length >= 2
      ? validSubjects
      : getSubjectsForLevel('terminale-c');

  const seed1 = computeDeterministicHash(`${userId}:${cleanLevelId}:${dateKey}:m1`);
  const seed2 = computeDeterministicHash(`${userId}:${cleanLevelId}:${dateKey}:m2`);

  const subj1 = subjectPool[seed1 % subjectPool.length];
  let subj2 = subjectPool[seed2 % subjectPool.length];
  if (subj2.id === subj1.id && subjectPool.length > 1) {
    subj2 = subjectPool[(seed1 + 1) % subjectPool.length];
  }

  const classLabel = AcademicLevelRules.formatLevelName(cleanLevelId);

  return [
    {
      id: `mission-${dateKey}-win-${subj1.id}`,
      missionKey: 'daily_win_subject',
      dateKey,
      title: `Duel ${subj1.shortName}`,
      subtitle: '1 victoire classée',
      subjectId: subj1.id,
      levelId: cleanLevelId,
      challengeType: 'win_subject_duel',
      targetCount: 1,
      currentProgress: 0,
      eloReward: 12,
      xpReward: 40,
      isCompleted: false,
      isClaimed: false,
    },
    {
      id: `mission-${dateKey}-precision-${subj2.id}`,
      missionKey: 'daily_precision_subject',
      dateKey,
      title: `80% ${subj2.shortName}`,
      subtitle: 'Précision ≥ 80%',
      subjectId: subj2.id,
      levelId: cleanLevelId,
      challengeType: 'high_precision_duel',
      targetCount: 1,
      currentProgress: 0,
      eloReward: 15,
      xpReward: 50,
      isCompleted: false,
      isClaimed: false,
    },
    {
      id: `mission-${dateKey}-ranked-${cleanLevelId}`,
      missionKey: 'daily_ranked_marathon',
      dateKey,
      title: '2 duels classés',
      subtitle: classLabel,
      subjectId: subj1.id,
      levelId: cleanLevelId,
      challengeType: 'play_ranked_duels',
      targetCount: 2,
      currentProgress: 0,
      eloReward: 18,
      xpReward: 60,
      isCompleted: false,
      isClaimed: false,
    },
  ];
}

/**
 * Pure function that updates daily mission progress after a battle finishes.
 */
export function advanceDailyMissionsAfterBattle(params: {
  missions: DailyMissionModel[];
  subjectId: string;
  mode: BattleMode;
  outcome: BattleOutcome;
  precisionPercent: number;
}): DailyMissionModel[] {
  const { missions, subjectId, mode, outcome, precisionPercent } = params;
  const normSub = AcademicLevelRules.normalizeSubjectId(subjectId);

  return missions.map((mission) => {
    if (mission.isClaimed || mission.isCompleted) {
      return mission;
    }

    let delta = 0;
    const missionSub = AcademicLevelRules.normalizeSubjectId(mission.subjectId);

    if (
      mission.challengeType === 'win_subject_duel' &&
      missionSub === normSub &&
      outcome === BattleOutcome.victory
    ) {
      delta = 1;
    } else if (
      mission.challengeType === 'high_precision_duel' &&
      missionSub === normSub &&
      precisionPercent >= 80
    ) {
      delta = 1;
    } else if (
      mission.challengeType === 'play_ranked_duels' &&
      mode !== BattleMode.solo
    ) {
      delta = 1;
    }

    if (delta === 0) return mission;

    const nextProgress = Math.min(
      mission.targetCount,
      mission.currentProgress + delta
    );
    return {
      ...mission,
      currentProgress: nextProgress,
      isCompleted: nextProgress >= mission.targetCount,
    };
  });
}

/**
 * Pure function that validates and claims a completed daily mission's Elo + XP reward.
 */
export function claimDailyMissionReward(params: {
  missions: DailyMissionModel[];
  missionId: string;
  currentElo: number;
  currentXp: number;
}): {
  status: 'claimed' | 'not_found' | 'incomplete' | 'already_claimed';
  updatedMissions: DailyMissionModel[];
  claimedMission?: DailyMissionModel;
  eloReward: number;
  xpReward: number;
  newElo: number;
  newXp: number;
} {
  const { missions, missionId, currentElo, currentXp } = params;
  const target = missions.find(
    (m) => m.id === missionId || m.missionKey === missionId
  );

  if (!target) {
    return {
      status: 'not_found',
      updatedMissions: missions,
      eloReward: 0,
      xpReward: 0,
      newElo: currentElo,
      newXp: currentXp,
    };
  }

  const isDone =
    target.isCompleted || target.currentProgress >= target.targetCount;
  if (!isDone) {
    return {
      status: 'incomplete',
      updatedMissions: missions,
      eloReward: 0,
      xpReward: 0,
      newElo: currentElo,
      newXp: currentXp,
    };
  }

  if (target.isClaimed) {
    return {
      status: 'already_claimed',
      updatedMissions: missions,
      eloReward: 0,
      xpReward: 0,
      newElo: currentElo,
      newXp: currentXp,
    };
  }

  const claimedMission: DailyMissionModel = {
    ...target,
    isCompleted: true,
    isClaimed: true,
  };

  const updatedMissions = missions.map((m) =>
    m.id === target.id ? claimedMission : m
  );

  const newElo = Math.max(
    EloCalculator.minElo,
    currentElo + target.eloReward
  );
  const newXp = currentXp + target.xpReward;

  return {
    status: 'claimed',
    updatedMissions,
    claimedMission,
    eloReward: target.eloReward,
    xpReward: target.xpReward,
    newElo,
    newXp,
  };
}

const CHALLENGE_TYPES: DailyChallengeType[] = [
  'win_subject_duel',
  'high_precision_duel',
  'play_ranked_duels',
];

/** Titre et sous-titre affichés, construits à partir du type de défi et de la matière. */
export function describeDailyMission(
  challengeType: DailyChallengeType,
  subjectId: string,
  levelId: string,
  targetCount: number
): { title: string; subtitle: string } {
  const short = findSubjectById(subjectId).shortName;
  switch (challengeType) {
    case 'win_subject_duel':
      return { title: `Duel ${short}`, subtitle: '1 victoire classée' };
    case 'high_precision_duel':
      return { title: `80% ${short}`, subtitle: 'Précision ≥ 80%' };
    default:
      return {
        title: `${targetCount} duels classés`,
        subtitle: AcademicLevelRules.formatLevelName(levelId),
      };
  }
}

/** Convertit une ligne `daily_missions` du serveur en modèle d'affichage. */
export function parseServerDailyMission(
  row: Record<string, unknown>,
  fallbackLevelId: string
): DailyMissionModel | null {
  const challengeType = row.challenge_type as DailyChallengeType;
  if (!CHALLENGE_TYPES.includes(challengeType)) return null;
  const subjectId = AcademicLevelRules.normalizeSubjectId(String(row.subject_id ?? 'maths'));
  const levelId = String(row.level_id ?? fallbackLevelId);
  const targetCount = Math.max(1, Number(row.target_count ?? 1));
  return {
    id: String(row.id),
    missionKey: String(row.mission_key),
    dateKey: String(row.mission_date ?? getTodayDateKey()),
    ...describeDailyMission(challengeType, subjectId, levelId, targetCount),
    subjectId,
    levelId,
    challengeType,
    targetCount,
    currentProgress: Number(row.current_progress ?? 0),
    eloReward: Number(row.elo_reward ?? 0),
    xpReward: Number(row.xp_reward ?? 0),
    isCompleted: Boolean(row.is_completed),
    isClaimed: Boolean(row.is_claimed),
  };
}

/**
 * Compte en ligne : missions du jour tirées et suivies par le serveur
 * (la progression avance quand un duel classé est clos par le serveur).
 * Renvoie `null` si le serveur est injoignable.
 */
export async function fetchServerDailyMissions(
  levelId: string
): Promise<DailyMissionModel[] | null> {
  const sb = getSupabase();
  if (!sb) return null;
  const { data, error } = await sb.rpc('get_or_assign_daily_missions');
  if (error || !Array.isArray(data)) {
    console.warn('[missions] chargement serveur impossible :', error?.message);
    return null;
  }
  const missions = data
    .map((row) => parseServerDailyMission(row as Record<string, unknown>, levelId))
    .filter((m): m is DailyMissionModel => m !== null);
  return missions.length > 0 ? missions : null;
}

export type ServerClaimResult =
  | { status: 'claimed'; eloReward: number; xpReward: number; newElo: number; newXp: number }
  | { status: 'not_found' | 'incomplete' | 'already_claimed' };

/** Réclame la récompense d'une mission auprès du serveur, seul juge de la complétion. */
export async function claimServerDailyMission(
  missionKey: string
): Promise<ServerClaimResult | null> {
  const sb = getSupabase();
  if (!sb) return null;
  const { data, error } = await sb.rpc('claim_daily_mission', { p_mission_key: missionKey });
  if (error || !data || typeof data !== 'object') {
    console.warn('[missions] réclamation serveur impossible :', error?.message);
    return null;
  }
  const d = data as Record<string, unknown>;
  if (d.status === 'claimed') {
    return {
      status: 'claimed',
      eloReward: Number(d.elo_reward ?? 0),
      xpReward: Number(d.xp_reward ?? 0),
      newElo: Number(d.new_elo ?? 0),
      newXp: Number(d.new_xp ?? 0),
    };
  }
  if (d.status === 'not_found' || d.status === 'incomplete' || d.status === 'already_claimed') {
    return { status: d.status };
  }
  return null;
}
