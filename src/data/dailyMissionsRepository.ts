import { AcademicLevelRules, BattleMode, BattleOutcome, EloCalculator } from '../logic/elo';
import { getSubjectsForLevel } from './curriculum';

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

function getSupabaseConfig(): { url: string; anonKey: string } | null {
  const env = (import.meta as unknown as { env?: Record<string, string> }).env;
  const url = env?.VITE_SUPABASE_URL?.trim();
  const anonKey = env?.VITE_SUPABASE_ANON_KEY?.trim();

  if (
    !url ||
    !anonKey ||
    url.includes('your-project.supabase.co') ||
    anonKey === 'your-anon-key'
  ) {
    return null;
  }

  return {
    url: url.replace(/\/+$/, ''),
    anonKey,
  };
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

/**
 * Calls the Supabase RPC `get_or_assign_daily_missions` if available,
 * falling back seamlessly to deterministic class-matched missions.
 */
export async function fetchOrAssignSupabaseDailyMissions(params: {
  userId: string;
  levelId: string;
  existingMissions?: DailyMissionModel[];
}): Promise<DailyMissionModel[]> {
  const { userId, levelId, existingMissions = [] } = params;
  const todayKey = getTodayDateKey();

  const validExisting = existingMissions.filter(
    (m) =>
      m.dateKey === todayKey &&
      AcademicLevelRules.resolveBaseLevel(m.levelId) ===
        AcademicLevelRules.resolveBaseLevel(levelId)
  );

  const cfg = getSupabaseConfig();
  const env = (import.meta as unknown as { env?: Record<string, string> }).env;
  const rpcEnabled = env?.VITE_SUPABASE_DAILY_MISSIONS_RPC === 'true';

  if (!cfg || !rpcEnabled) {
    return validExisting.length === 3
      ? validExisting
      : generateDailyMissionsForStudent({ userId, levelId, dateKey: todayKey });
  }

  try {
    const res = await fetch(`${cfg.url}/rest/v1/rpc/get_or_assign_daily_missions`, {
      method: 'POST',
      headers: {
        apikey: cfg.anonKey,
        Authorization: `Bearer ${cfg.anonKey}`,
        'Content-Type': 'application/json',
        Accept: 'application/json',
      },
      body: JSON.stringify({
        p_user_id: userId,
        p_level_id: levelId,
      }),
    });

    if (res.ok) {
      const rows = await res.json();
      if (Array.isArray(rows) && rows.length > 0) {
        return rows.map((r: Record<string, unknown>, idx: number) => ({
          id: String(r.id ?? `mission-${todayKey}-${idx}`),
          missionKey: String(r.mission_key ?? `daily_${idx}`),
          dateKey: String(r.mission_date ?? todayKey),
          title: String(r.title ?? 'Défi académique'),
          subtitle: String(r.description ?? ''),
          subjectId: AcademicLevelRules.normalizeSubjectId(
            String(r.subject_id ?? 'maths')
          ),
          levelId: String(r.level_id ?? levelId),
          challengeType: (r.challenge_type as DailyChallengeType) || 'win_subject_duel',
          targetCount: Number(r.target_count ?? 1),
          currentProgress: Number(r.current_progress ?? 0),
          eloReward: Number(r.elo_reward ?? 12),
          xpReward: Number(r.xp_reward ?? 40),
          isCompleted: Boolean(r.is_completed),
          isClaimed: Boolean(r.is_claimed),
        }));
      }
    }
  } catch {
    // Fallback to deterministic local missions
  }

  return validExisting.length === 3
    ? validExisting
    : generateDailyMissionsForStudent({ userId, levelId, dateKey: todayKey });
}

/**
 * Syncs the claimed daily mission's Elo + XP reward to Supabase `profiles` (and invokes `claim_daily_mission_elo` RPC when enabled).
 */
export async function syncClaimMissionEloToSupabase(params: {
  userId: string;
  playerTag?: string;
  missionKey: string;
  newElo: number;
  newXp: number;
}): Promise<void> {
  const cfg = getSupabaseConfig();
  if (!cfg) return;

  const env = (import.meta as unknown as { env?: Record<string, string> }).env;
  const rpcEnabled = env?.VITE_SUPABASE_DAILY_MISSIONS_RPC === 'true';

  try {
    if (rpcEnabled) {
      const rpcRes = await fetch(`${cfg.url}/rest/v1/rpc/claim_daily_mission_elo`, {
        method: 'POST',
        headers: {
          apikey: cfg.anonKey,
          Authorization: `Bearer ${cfg.anonKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          p_user_id: params.userId,
          p_mission_key: params.missionKey,
        }),
      });
      if (rpcRes.ok) return;
    }

    if (params.playerTag) {
      await fetch(
        `${cfg.url}/rest/v1/profiles?player_tag=eq.${encodeURIComponent(
          params.playerTag
        )}`,
        {
          method: 'PATCH',
          headers: {
            apikey: cfg.anonKey,
            Authorization: `Bearer ${cfg.anonKey}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify({
            elo: params.newElo,
            total_xp: params.newXp,
            updated_at: new Date().toISOString(),
          }),
        }
      );
    }
  } catch {
    // Non-blocking sync
  }
}
