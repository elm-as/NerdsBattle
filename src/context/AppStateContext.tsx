import React, { createContext, useContext, useState, useEffect } from 'react';
import type { Session } from '@supabase/supabase-js';
import {
  BattleMode,
  BattleOutcome,
  EloCalculator,
  AcademicLevelRules,
} from '../logic/elo';
import {
  CourseSummary,
  LeaderboardEntry,
  OFFICIAL_COURSES,
  SchoolLeaderboardEntry,
} from '../data/curriculum';
import {
  fetchDatabaseCourses,
  filterCoursesForClassAndSubject,
} from '../data/syllabusRepository';
import {
  DEFAULT_INCOMING_FRIEND_REQUESTS,
  dispatchFriendRequest,
  fetchSupabaseProfilesAndLeaderboard,
  generateScalablePlayerTag,
   resolveCompetitiveLeagueGroup,
  respondToIncomingFriendRequest,
  searchSupabaseProfile,
} from '../data/socialRepository';
import {
  AntiCheatViolation,
  AnswerTelemetrySample,
  evaluateMatchIntegrity,
  MatchIntegrityReport,
} from '../logic/antiCheat';
import {
  DailyMissionModel,
  generateDailyMissionsForStudent,
  advanceDailyMissionsAfterBattle,
  claimDailyMissionReward,
  fetchOrAssignSupabaseDailyMissions,
  syncClaimMissionEloToSupabase,
  getTodayDateKey,
} from '../data/dailyMissionsRepository';
import { getSupabase } from '../lib/supabaseClient';
import {
  AuthResult,
  loadOrCreateProfile,
  sendPasswordReset as sendPasswordResetRequest,
  signInWithGoogle as startGoogleSignIn,
  signInWithPassword,
  signOutEverywhere,
  signUpWithPassword,
  updateOwnProfile,
  updatePassword as updateAccountPassword,
} from '../data/authRepository';

export type { AuthResult } from '../data/authRepository';

export interface PlayerProfile {
  id: string;
  name: string;
  email: string;
  elo: number;
  levelId: string;
  playerTag: string;
  schoolName: string;
  subjects: string[];
  wins: number;
  losses: number;
  winStreak: number;
  totalXp: number;
  trustScore?: number;
  avatarUrl?: string;
  pseudoLockedUntil?: number;
  isPublicProfile?: boolean;
  isProfileCompleted: boolean;
}

export interface FriendModel {
  id: string;
  name: string;
  playerTag: string;
  elo: number;
  levelId: string;
  schoolName: string;
  avatarUrl?: string;
  isOnline?: boolean;
  relationshipStatus?: 'none' | 'pending_sent' | 'pending_received' | 'accepted' | 'blocked';
}

export interface LevelUpgradeRequest {
  id: string;
  userId: string;
  currentLevel: string;
  targetLevel: string;
  documentName: string;
  schoolName: string;
  annualAverage: number;
  status: 'pending' | 'approved';
  submittedAt: string;
}

export interface DuelHistoryRecord {
  id: string;
  dateLabel: string;
  subjectId: string;
  mode: BattleMode;
  opponentName: string;
  opponentElo: number;
  opponentSchool?: string;
  playerScore: number;
  opponentScore: number;
  totalQuestions: number;
  outcome: BattleOutcome;
  eloDelta: number;
  integrityScore?: number;
  auditSignature?: string;
}

export interface RetentionState {
  streakDays: number;
  duelsToday: number;
  chestClaimedToday: boolean;
  streakFreezeAvailable: boolean;
}

interface AppStateContextValue {
  isAuthenticated: boolean;
  profile: PlayerProfile | null;
  retention: RetentionState;
  isPremium: boolean;
  duelsSinceLastAd: number;
  friends: FriendModel[];
  friendRequestsSent: FriendModel[];
  friendRequestsReceived: FriendModel[];
  blockedUsers: FriendModel[];
  recentDuels: DuelHistoryRecord[];
  pendingUpgrade: LevelUpgradeRequest | null;
  topPlayers: LeaderboardEntry[];
  topSchools: SchoolLeaderboardEntry[];
  courses: CourseSummary[];
  isLoadingCourses: boolean;
  getCoursesByClassAndSubject: (
    levelId?: string | null,
    subjectId?: string | null
  ) => CourseSummary[];
  selectedSubjectId: string;
  setSelectedSubjectId: (id: string) => void;
  /** Identifiant Supabase du compte connecté ; `null` en mode invité / démo. */
  accountId: string | null;
  /** Vrai quand un vrai compte Supabase est connecté (Elo et stats autoritatifs serveur). */
  isOnlineAccount: boolean;
  /** Faux tant que la session Supabase n'a pas été restaurée au démarrage. */
  authReady: boolean;
  signInWithEmail: (email: string, password: string) => Promise<AuthResult>;
  signUpWithEmail: (name: string, email: string, password: string) => Promise<AuthResult>;
  signInWithGoogle: (nextPath?: string) => Promise<AuthResult>;
  sendPasswordReset: (email: string) => Promise<AuthResult>;
  updatePassword: (password: string) => Promise<AuthResult>;
  signInDemoStudent: () => void;
  signOut: () => Promise<void>;
  /** Recharge le profil depuis le serveur (après un duel classé en ligne). */
  refreshProfile: () => Promise<void>;
  completeOnboarding: (data: {
    name: string;
    levelId: string;
    subjects: string[];
    schoolName: string;
  }) => void;
  updateProfileName: (newName: string, lockedUntilMs?: number) => void;
  updateProfileAvatar: (avatarUrl: string) => void;
  toggleProfilePrivacy: () => void;
  recordBattleResult: (params: {
    subjectId: string;
    mode: BattleMode;
    opponentName: string;
    opponentElo: number;
    opponentSchool?: string;
    playerScore: number;
    opponentScore: number;
    totalQuestions: number;
    violations?: AntiCheatViolation[];
    telemetry?: AnswerTelemetrySample[];
    /** Résultat calculé par le serveur (duel en ligne) : fait foi pour l'Elo. */
    serverElo?: { eloDelta: number; newElo: number };
  }) => {
    eloDelta: number;
    xpGained: number;
    outcome: BattleOutcome;
    integrityReport: MatchIntegrityReport;
  };
  claimDailyChest: () => number;
  dailyMissions: DailyMissionModel[];
  claimDailyMission: (missionId: string) => number;
  unlockPremium: () => void;
  searchFriendByTag: (query: string) => Promise<FriendModel | null>;
  addFriend: (
    friend: FriendModel
  ) => 'added' | 'request_sent' | 'already_sent' | 'already_friend' | 'self' | 'blocked';
  acceptFriendRequest: (friendId: string) => void;
  declineFriendRequest: (friendId: string) => void;
  cancelFriendRequest: (friendId: string) => void;
  removeFriend: (friendId: string) => void;
  blockUser: (user: FriendModel) => void;
  unblockUser: (userId: string) => void;
  submitLevelUpgrade: (params: {
    targetLevel: string;
    documentName: string;
    schoolName: string;
    annualAverage: number;
  }) => void;
}

const INITIAL_STUDENT_PROFILE: PlayerProfile = {
  id: 'student-local',
  name: 'Élève',
  email: '',
  elo: EloCalculator.initialElo,
  levelId: 'terminale-c',
  playerTag: 'NERD-7K9M2X',
  schoolName: 'Non renseigné',
  subjects: ['maths', 'physique', 'svt', 'philosophie'],
  wins: 0,
  losses: 0,
  winStreak: 0,
  totalXp: 0,
  isPublicProfile: true,
  isProfileCompleted: true,
};

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const LEGACY_STORAGE_KEY = 'nerdsbattle_studio_state_v1';
const STORAGE_KEY = 'nerdsbattle_live_state_v2';

const AppStateContext = createContext<AppStateContextValue | undefined>(undefined);

function loadInitialSavedState() {
  try {
    localStorage.removeItem(LEGACY_STORAGE_KEY);
    const raw = localStorage.getItem(STORAGE_KEY);
    if (!raw) return null;
    return JSON.parse(raw);
  } catch {
    return null;
  }
}

export const AppStateProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const saved = React.useMemo(() => loadInitialSavedState(), []);

  const [isAuthenticated, setIsAuthenticated] = useState<boolean>(
    typeof saved?.isAuthenticated === 'boolean' ? saved.isAuthenticated : true
  );
  const [profile, setProfile] = useState<PlayerProfile | null>(
    saved?.profile !== undefined ? saved.profile : INITIAL_STUDENT_PROFILE
  );
  const [retention, setRetention] = useState<RetentionState>(
    saved?.retention ?? {
      streakDays: 0,
      duelsToday: 0,
      chestClaimedToday: false,
      streakFreezeAvailable: false,
    }
  );
  const [isPremium, setIsPremium] = useState<boolean>(
    typeof saved?.isPremium === 'boolean' ? saved.isPremium : false
  );
  const [duelsSinceLastAd, setDuelsSinceLastAd] = useState<number>(0);
  const [friends, setFriends] = useState<FriendModel[]>(
    Array.isArray(saved?.friends) ? saved.friends : []
  );
  const [friendRequestsSent, setFriendRequestsSent] = useState<FriendModel[]>(
    Array.isArray(saved?.friendRequestsSent) ? saved.friendRequestsSent : []
  );
  const [friendRequestsReceived, setFriendRequestsReceived] = useState<FriendModel[]>(
    saved?.friendSystemVersion === 2 && Array.isArray(saved?.friendRequestsReceived)
      ? saved.friendRequestsReceived
      : DEFAULT_INCOMING_FRIEND_REQUESTS
  );
  const [blockedUsers, setBlockedUsers] = useState<FriendModel[]>(
    Array.isArray(saved?.blockedUsers) ? saved.blockedUsers : []
  );
  const [recentDuels, setRecentDuels] = useState<DuelHistoryRecord[]>(() => {
    if (!Array.isArray(saved?.recentDuels)) return [];
    return saved.recentDuels.map((d: DuelHistoryRecord) => {
      if (typeof d?.opponentName === 'string' && /^salon\s+/i.test(d.opponentName)) {
        return {
          ...d,
          opponentSchool: d.opponentName,
          opponentName: 'Camarade invité',
        };
      }
      return d;
    });
  });
  const [pendingUpgrade, setPendingUpgrade] = useState<LevelUpgradeRequest | null>(
    saved?.pendingUpgrade ?? null
  );
  const [selectedSubjectId, setSelectedSubjectId] = useState<string>(
    saved?.selectedSubjectId ?? 'maths'
  );
  const [dailyMissions, setDailyMissions] = useState<DailyMissionModel[]>(() => {
    const today = getTodayDateKey();
    const initialLevel = saved?.profile?.levelId ?? INITIAL_STUDENT_PROFILE.levelId;
    const initialUserId = saved?.profile?.id ?? INITIAL_STUDENT_PROFILE.id;
    if (Array.isArray(saved?.dailyMissions) && saved.dailyMissions.length === 3) {
      const matchesTodayAndLevel = saved.dailyMissions.every(
        (m: DailyMissionModel) =>
          m.dateKey === today &&
          AcademicLevelRules.resolveBaseLevel(m.levelId) ===
            AcademicLevelRules.resolveBaseLevel(initialLevel)
      );
      if (matchesTodayAndLevel) {
        return saved.dailyMissions;
      }
    }
    return generateDailyMissionsForStudent({
      userId: initialUserId,
      levelId: initialLevel,
      dateKey: today,
    });
  });
  const [courses, setCourses] = useState<CourseSummary[]>(OFFICIAL_COURSES);
  const [isLoadingCourses, setIsLoadingCourses] = useState<boolean>(true);
  const [dbPlayers, setDbPlayers] = useState<LeaderboardEntry[]>([]);
  const [dbSchools, setDbSchools] = useState<SchoolLeaderboardEntry[]>([]);
  const [accountId, setAccountId] = useState<string | null>(null);
  const [authReady, setAuthReady] = useState<boolean>(() => getSupabase() === null);

  // Session Supabase : restauration au démarrage puis suivi des connexions / déconnexions.
  useEffect(() => {
    const sb = getSupabase();
    if (!sb) return;
    let active = true;

    // Un profil de compte (UUID) sans session valide redevient le profil invité local.
    const dropOrphanAccountProfile = () => {
      setProfile((prev) => (prev && UUID_PATTERN.test(prev.id) ? INITIAL_STUDENT_PROFILE : prev));
    };

    const applySession = async (session: Session | null) => {
      if (!session?.user) {
        if (active) {
          dropOrphanAccountProfile();
          setAuthReady(true);
        }
        return;
      }
      const serverProfile = await loadOrCreateProfile(session.user);
      if (!active) return;
      setAccountId(session.user.id);
      setIsAuthenticated(true);
      setProfile((prev) => ({
        ...serverProfile,
        // Préférences purement locales conservées pour le même compte.
        ...(prev && prev.id === serverProfile.id
          ? {
              trustScore: prev.trustScore,
              pseudoLockedUntil: prev.pseudoLockedUntil,
              isPublicProfile: prev.isPublicProfile,
              avatarUrl: serverProfile.avatarUrl ?? prev.avatarUrl,
            }
          : {}),
      }));
      setAuthReady(true);
    };

    sb.auth.getSession().then(({ data }) => applySession(data.session));
    const { data: sub } = sb.auth.onAuthStateChange((event, session) => {
      if (event === 'SIGNED_OUT') {
        setAccountId(null);
        dropOrphanAccountProfile();
        return;
      }
      if (event === 'SIGNED_IN' || event === 'USER_UPDATED') {
        // Hors du callback : appeler Supabase ici bloquerait le verrou d'auth.
        setTimeout(() => applySession(session), 0);
      }
    });
    return () => {
      active = false;
      sub.subscription.unsubscribe();
    };
  }, []);

  const refreshProfile = React.useCallback(async () => {
    const sb = getSupabase();
    if (!sb) return;
    const { data } = await sb.auth.getUser();
    if (!data.user) return;
    const serverProfile = await loadOrCreateProfile(data.user);
    setProfile((prev) =>
      prev && prev.id === serverProfile.id
        ? {
            ...prev,
            elo: serverProfile.elo,
            wins: serverProfile.wins,
            losses: serverProfile.losses,
            winStreak: serverProfile.winStreak,
            totalXp: serverProfile.totalXp,
          }
        : serverProfile
    );
  }, []);

  // Refresh daily missions if student changes class or a new day begins
  useEffect(() => {
    const activeLevel = profile?.levelId ?? INITIAL_STUDENT_PROFILE.levelId;
    const activeUserId = profile?.id ?? INITIAL_STUDENT_PROFILE.id;
    const today = getTodayDateKey();

    let cancelled = false;
    fetchOrAssignSupabaseDailyMissions({
      userId: activeUserId,
      levelId: activeLevel,
      existingMissions: dailyMissions,
    }).then((resolved) => {
      if (!cancelled) {
        setDailyMissions((prev) => {
          const prevMatches =
            prev.length === 3 &&
            prev.every(
              (m) =>
                m.dateKey === today &&
                AcademicLevelRules.resolveBaseLevel(m.levelId) ===
                  AcademicLevelRules.resolveBaseLevel(activeLevel)
            );
          return prevMatches ? prev : resolved;
        });
      }
    });

    return () => {
      cancelled = true;
    };
  }, [profile?.id, profile?.levelId]);

  useEffect(() => {
    let active = true;
    fetchDatabaseCourses()
      .then((dbCourses) => {
        if (active && dbCourses.length > 0) {
          setCourses(dbCourses);
        }
      })
      .catch(() => {
        // Keep official curriculum fallback
      })
      .finally(() => {
        if (active) setIsLoadingCourses(false);
      });

    fetchSupabaseProfilesAndLeaderboard()
      .then(({ players, schools }) => {
        if (!active) return;
        if (players.length > 0) setDbPlayers(players);
        if (schools.length > 0) setDbSchools(schools);
      })
      .catch(() => {
        // Keep local state if offline
      });

    return () => {
      active = false;
    };
  }, []);

  const getCoursesByClassAndSubject = React.useCallback(
    (levelId?: string | null, subjectId?: string | null) =>
      filterCoursesForClassAndSubject(courses, levelId, subjectId),
    [courses]
  );

  useEffect(() => {
    try {
      localStorage.setItem(
        STORAGE_KEY,
        JSON.stringify({
          friendSystemVersion: 2,
          isAuthenticated,
          profile,
          retention,
          isPremium,
          friends,
          friendRequestsSent,
          friendRequestsReceived,
          blockedUsers,
          recentDuels,
          pendingUpgrade,
          selectedSubjectId,
          dailyMissions,
        })
      );
    } catch {
      // Ignore storage write errors
    }
  }, [
    isAuthenticated,
    profile,
    retention,
    isPremium,
    friends,
    friendRequestsSent,
    friendRequestsReceived,
    blockedUsers,
    recentDuels,
    pendingUpgrade,
    selectedSubjectId,
    dailyMissions,
  ]);

  const isOnlineAccount = accountId !== null;

  const signInWithEmail = async (email: string, password: string): Promise<AuthResult> => {
    if (!getSupabase()) {
      // Sans serveur configuré (développement hors ligne) : profil local.
      const derivedName = email.split('@')[0].replace(/[._]/g, ' ');
      setIsAuthenticated(true);
      setProfile(
        (prev) =>
          prev ?? {
            ...INITIAL_STUDENT_PROFILE,
            name: derivedName.charAt(0).toUpperCase() + derivedName.slice(1) || 'Élève',
            email,
          }
      );
      return { ok: true };
    }
    return signInWithPassword(email, password);
  };

  const signUpWithEmail = async (
    name: string,
    email: string,
    password: string
  ): Promise<AuthResult> => {
    if (!getSupabase()) {
      setIsAuthenticated(true);
      setProfile({
        ...INITIAL_STUDENT_PROFILE,
        id: `user-${Date.now()}`,
        name: name.trim(),
        email: email.trim(),
        playerTag: generateScalablePlayerTag(),
        schoolName: '',
        subjects: ['maths', 'physique'],
        isProfileCompleted: false,
      });
      return { ok: true };
    }
    return signUpWithPassword(name, email, password);
  };

  const signInDemoStudent = () => {
    setIsAuthenticated(true);
    setProfile((prev) => prev ?? INITIAL_STUDENT_PROFILE);
  };

  const signOut = async () => {
    if (accountId) {
      try {
        await signOutEverywhere();
      } catch {
        // Session déjà expirée : on nettoie quand même l'état local.
      }
    }
    setAccountId(null);
    setIsAuthenticated(false);
    setProfile(null);
  };

  const completeOnboarding = (data: {
    name: string;
    levelId: string;
    subjects: string[];
    schoolName: string;
  }) => {
    const randomTag = profile?.playerTag ?? generateScalablePlayerTag();
    setIsAuthenticated(true);
    setProfile({
      id: profile?.id ?? `user-${Date.now()}`,
      name: data.name.trim() || profile?.name || 'Élève',
      email: profile?.email ?? '',
      elo: profile?.elo ?? EloCalculator.initialElo,
      levelId: data.levelId,
      playerTag: randomTag,
      schoolName: data.schoolName.trim() || 'Non renseigné',
      subjects: data.subjects.length > 0 ? data.subjects : ['maths'],
      wins: profile?.wins ?? 0,
      losses: profile?.losses ?? 0,
      winStreak: profile?.winStreak ?? 0,
      totalXp: profile?.totalXp ?? 0,
      avatarUrl: profile?.avatarUrl,
      isPublicProfile: profile?.isPublicProfile ?? true,
      isProfileCompleted: true,
    });
    if (accountId) {
      void updateOwnProfile(accountId, {
        name: data.name.trim() || profile?.name || 'Élève',
        level_id: data.levelId,
        school_name: data.schoolName.trim() || 'Non renseigné',
        subjects: data.subjects.length > 0 ? data.subjects : ['maths'],
      });
    }
  };

  const updateProfileName = (newName: string, lockedUntilMs?: number) => {
    const clean = newName.trim();
    if (!clean || !profile) return;
    setProfile({
      ...profile,
      name: clean,
      pseudoLockedUntil: lockedUntilMs ?? profile.pseudoLockedUntil,
    });
    if (accountId) void updateOwnProfile(accountId, { name: clean });
  };

  const updateProfileAvatar = (avatarUrl: string) => {
    if (!profile) return;
    setProfile({
      ...profile,
      avatarUrl: avatarUrl.trim() || undefined,
    });
    if (accountId) void updateOwnProfile(accountId, { avatar_url: avatarUrl.trim() || null });
  };

  const toggleProfilePrivacy = () => {
    if (!profile) return;
    setProfile({
      ...profile,
      isPublicProfile: !(profile.isPublicProfile ?? true),
    });
  };

  const recordBattleResult = (params: {
    subjectId: string;
    mode: BattleMode;
    opponentName: string;
    opponentElo: number;
    opponentSchool?: string;
    playerScore: number;
    opponentScore: number;
    totalQuestions: number;
    violations?: AntiCheatViolation[];
    telemetry?: AnswerTelemetrySample[];
    serverElo?: { eloDelta: number; newElo: number };
  }) => {
    const {
      subjectId,
      mode,
      opponentName,
      opponentElo,
      opponentSchool,
      playerScore,
      opponentScore,
      totalQuestions,
      violations = [],
      telemetry = [],
      serverElo,
    } = params;

    const rawOutcome =
      playerScore > opponentScore
        ? BattleOutcome.victory
        : playerScore < opponentScore
        ? BattleOutcome.defeat
        : BattleOutcome.draw;

    const currentElo = profile?.elo ?? EloCalculator.initialElo;
    const rawEloDelta =
      mode === BattleMode.solo
        ? 0
        : EloCalculator.calculateDelta({
            playerElo: currentElo,
            opponentElo,
            outcome: rawOutcome,
          });

    const recentOpponentNames = recentDuels
      .filter((d) => d.mode !== BattleMode.solo)
      .map((d) => d.opponentName);

    const integrityReport = evaluateMatchIntegrity({
      playerId: profile?.id ?? 'student-local',
      mode,
      rawOutcome,
      rawEloDelta,
      violations,
      telemetry,
      opponentName,
      recentOpponentNames,
    });

    const outcome = integrityReport.enforcedOutcome;
    // Compte en ligne : seul le serveur fait évoluer l'Elo (duel classé en ligne) ;
    // un duel contre un bot ou entre amis reste un entraînement sans effet sur le classement.
    const eloDelta = serverElo
      ? serverElo.eloDelta
      : accountId
      ? 0
      : integrityReport.adjustedEloDelta;
    const xpGained =
      integrityReport.status === 'disqualified'
        ? 0
        : EloCalculator.calculateXpGained(playerScore, outcome);

    if (profile) {
      const updatedElo = serverElo
        ? serverElo.newElo
        : mode === BattleMode.solo
        ? profile.elo
        : Math.max(EloCalculator.minElo, profile.elo + eloDelta);
      const countsForStats = !accountId || Boolean(serverElo);
      const prevTrust = profile.trustScore ?? 100;
      const nextTrust =
        integrityReport.totalStrikes === 0
          ? Math.min(100, prevTrust + 2)
          : Math.max(
              0,
              Math.round((prevTrust * 0.65 + integrityReport.integrityScore * 0.35))
            );

      setProfile({
        ...profile,
        elo: updatedElo,
        wins:
          countsForStats && outcome === BattleOutcome.victory ? profile.wins + 1 : profile.wins,
        losses:
          countsForStats && outcome === BattleOutcome.defeat ? profile.losses + 1 : profile.losses,
        winStreak: !countsForStats
          ? profile.winStreak
          : outcome === BattleOutcome.victory
          ? profile.winStreak + 1
          : 0,
        totalXp: profile.totalXp + xpGained,
        trustScore: nextTrust,
      });
    }

    setRetention((prev) => ({
      ...prev,
      duelsToday: prev.duelsToday + 1,
      streakDays: Math.max(1, prev.streakDays),
    }));

    setDuelsSinceLastAd((prev) => (isPremium ? 0 : prev + 1));

    const now = new Date();
    const hours = String(now.getHours()).padStart(2, '0');
    const mins = String(now.getMinutes()).padStart(2, '0');

    const newRecord: DuelHistoryRecord = {
      id: `duel-${Date.now()}-${Math.random().toString(36).slice(2, 6)}`,
      dateLabel: `Aujourd'hui · ${hours}:${mins}`,
      subjectId,
      mode,
      opponentName,
      opponentElo,
      opponentSchool,
      playerScore,
      opponentScore,
      totalQuestions,
      outcome,
      eloDelta,
      integrityScore: integrityReport.integrityScore,
      auditSignature: integrityReport.auditSignature,
    };
    setRecentDuels((prev) => [newRecord, ...prev.slice(0, 19)]);

    if (integrityReport.status !== 'disqualified') {
      const precisionPercent = Math.round(
        (playerScore / Math.max(1, totalQuestions)) * 100
      );
      setDailyMissions((prev) =>
        advanceDailyMissionsAfterBattle({
          missions: prev,
          subjectId,
          mode,
          outcome,
          precisionPercent,
        })
      );
    }

    return { eloDelta, xpGained, outcome, integrityReport };
  };

  const claimDailyMission = (missionId: string): number => {
    const currentElo = profile?.elo ?? EloCalculator.initialElo;
    const currentXp = profile?.totalXp ?? 0;

    const result = claimDailyMissionReward({
      missions: dailyMissions,
      missionId,
      currentElo,
      currentXp,
    });

    if (result.status !== 'claimed' || !result.claimedMission) {
      return 0;
    }

    setDailyMissions(result.updatedMissions);
    if (profile) {
      setProfile({
        ...profile,
        elo: result.newElo,
        totalXp: result.newXp,
      });
      syncClaimMissionEloToSupabase({
        userId: profile.id,
        playerTag: profile.playerTag,
        missionKey: result.claimedMission.missionKey,
        newElo: result.newElo,
        newXp: result.newXp,
      });
    }

    return result.eloReward;
  };

  const claimDailyChest = () => {
    if (retention.duelsToday < 3 || retention.chestClaimedToday) return 0;
    const bonusXp = 75;
    setRetention((prev) => ({
      ...prev,
      chestClaimedToday: true,
      streakFreezeAvailable: true,
    }));
    if (profile) {
      setProfile({
        ...profile,
        totalXp: profile.totalXp + bonusXp,
      });
    }
    return bonusXp;
  };

  const unlockPremium = () => {
    setIsPremium(true);
    setDuelsSinceLastAd(0);
  };

  const searchFriendByTag = async (query: string): Promise<FriendModel | null> => {
    const clean = query.trim().replace(/^#/, '');
    if (!clean) return null;
    const upper = clean.toUpperCase();

    // 1. Search live/cached Supabase profiles first (e.g. NERD-9901 -> Elmas RT)
    const dbMatch = await searchSupabaseProfile(clean);
    if (dbMatch) {
      return dbMatch;
    }

    // 2. Search among existing friends or requests
    const existingFriend = [...friends, ...friendRequestsSent, ...friendRequestsReceived].find(
      (f) =>
        f.playerTag.toUpperCase() === upper ||
        f.name.toUpperCase().includes(upper)
    );
    if (existingFriend) return existingFriend;

    // 3. Search among real opponents encountered in recentDuels
    const fromHistory = recentDuels.find(
      (d) =>
        d.mode !== BattleMode.solo &&
        d.opponentName.toUpperCase().includes(upper)
    );
    if (fromHistory) {
      return {
        id: `rival-${fromHistory.id}`,
        name: fromHistory.opponentName,
        playerTag: `NERD-${Math.abs(fromHistory.opponentElo)}`,
        elo: fromHistory.opponentElo,
        levelId: AcademicLevelRules.formatLevelName(profile?.levelId),
        schoolName: fromHistory.opponentSchool || 'Adversaire Récemment Affronté',
        isOnline: true,
      };
    }

    return null;
  };

  const addFriend = (
    friend: FriendModel
  ): 'added' | 'request_sent' | 'already_sent' | 'already_friend' | 'self' | 'blocked' => {
    const result = dispatchFriendRequest({
      currentUserId: profile?.id,
      currentUserTag: profile?.playerTag,
      currentUserName: profile?.name,
      target: friend,
      friends,
      sentRequests: friendRequestsSent,
      receivedRequests: friendRequestsReceived,
      blockedUsers,
    });

    setFriends(result.nextFriends);
    setFriendRequestsSent(result.nextSentRequests);
    setFriendRequestsReceived(result.nextReceivedRequests);

    if (result.status === 'accepted_mutual') {
      return 'added';
    }
    return result.status;
  };

  const acceptFriendRequest = (friendId: string) => {
    const result = respondToIncomingFriendRequest({
      requestId: friendId,
      action: 'accept',
      friends,
      receivedRequests: friendRequestsReceived,
    });
    setFriends(result.nextFriends);
    setFriendRequestsReceived(result.nextReceivedRequests);
  };

  const declineFriendRequest = (friendId: string) => {
    const result = respondToIncomingFriendRequest({
      requestId: friendId,
      action: 'decline',
      friends,
      receivedRequests: friendRequestsReceived,
    });
    setFriends(result.nextFriends);
    setFriendRequestsReceived(result.nextReceivedRequests);
  };

  const cancelFriendRequest = (friendId: string) => {
    setFriendRequestsSent((prev) => prev.filter((r) => r.id !== friendId));
  };

  const removeFriend = (friendId: string) => {
    setFriends((prev) => prev.filter((f) => f.id !== friendId));
  };

  const blockUser = (user: FriendModel) => {
    setFriends((prev) => prev.filter((f) => f.id !== user.id));
    setFriendRequestsSent((prev) => prev.filter((r) => r.id !== user.id));
    setFriendRequestsReceived((prev) => prev.filter((r) => r.id !== user.id));
    if (!blockedUsers.some((b) => b.id === user.id)) {
      setBlockedUsers((prev) => [
        ...prev,
        { ...user, relationshipStatus: 'blocked' },
      ]);
    }
  };

  const unblockUser = (userId: string) => {
    setBlockedUsers((prev) => prev.filter((b) => b.id !== userId));
  };

  const submitLevelUpgrade = (params: {
    targetLevel: string;
    documentName: string;
    schoolName: string;
    annualAverage: number;
  }) => {
    if (!profile) return;
    setPendingUpgrade({
      id: `REQ-${1000 + Math.floor(Math.random() * 9000)}`,
      userId: profile.id,
      currentLevel: profile.levelId,
      targetLevel: params.targetLevel,
      documentName: params.documentName,
      schoolName: params.schoolName || profile.schoolName,
      annualAverage: params.annualAverage,
      status: 'pending',
      submittedAt: new Date().toISOString(),
    });
  };

  // Merge live Supabase players + active player (never inject room codes or generic duel labels)
  const topPlayers: LeaderboardEntry[] = React.useMemo(() => {
    const map = new Map<string, LeaderboardEntry>();

    for (const p of dbPlayers) {
      if (/^(salon|adversaire)\s+/i.test(p.name.trim())) continue;
      const leagueInfo = resolveCompetitiveLeagueGroup(p.elo, 1);
      map.set(p.playerTag || p.id, {
        ...p,
        leagueGroup: leagueInfo.leagueGroupName,
      });
    }

    if (profile) {
      const totalGames = profile.wins + profile.losses;
      const leagueInfo = resolveCompetitiveLeagueGroup(profile.elo, 1);
      map.set(profile.playerTag || profile.id, {
        id: profile.id,
        name: profile.name,
        playerTag: profile.playerTag,
        elo: profile.elo,
        levelId: AcademicLevelRules.formatLevelName(profile.levelId),
        schoolName: profile.schoolName || 'Non renseigné',
        rank: 1,
        winRate:
          totalGames > 0 ? Math.round((profile.wins / totalGames) * 100) : 0,
        leagueGroup: leagueInfo.leagueGroupName,
      });
    }

    const list = Array.from(map.values()).sort((a, b) => b.elo - a.elo);
    return list.map((item, idx) => ({ ...item, rank: idx + 1 }));
  }, [dbPlayers, profile]);

  const topSchools: SchoolLeaderboardEntry[] = React.useMemo(() => {
    const map = new Map<string, SchoolLeaderboardEntry>();

    for (const s of dbSchools) {
      map.set(s.name, { ...s });
    }

    if (
      profile &&
      profile.schoolName &&
      profile.schoolName !== 'Non renseigné'
    ) {
      const pts = profile.wins * 3 + profile.losses;
      const existing = map.get(profile.schoolName);
      if (existing) {
        existing.points += pts;
      } else {
        map.set(profile.schoolName, {
          id: 'school-user',
          name: profile.schoolName,
          points: pts,
          activeStudentsCount: 1,
          rank: 1,
          city: 'Abidjan',
        });
      }
    }

    const list = Array.from(map.values()).sort((a, b) => b.points - a.points);
    return list.map((item, idx) => ({ ...item, rank: idx + 1 }));
  }, [dbSchools, profile]);

  return (
    <AppStateContext.Provider
      value={{
        isAuthenticated,
        profile,
        retention,
        isPremium,
        duelsSinceLastAd,
        friends,
        friendRequestsSent,
        friendRequestsReceived,
        blockedUsers,
        recentDuels,
        pendingUpgrade,
        topPlayers,
        topSchools,
        courses,
        isLoadingCourses,
        getCoursesByClassAndSubject,
        selectedSubjectId,
        setSelectedSubjectId,
        accountId,
        isOnlineAccount,
        authReady,
        signInWithEmail,
        signUpWithEmail,
        signInWithGoogle: startGoogleSignIn,
        sendPasswordReset: sendPasswordResetRequest,
        updatePassword: updateAccountPassword,
        signInDemoStudent,
        signOut,
        refreshProfile,
        completeOnboarding,
        updateProfileName,
        updateProfileAvatar,
        toggleProfilePrivacy,
        recordBattleResult,
        claimDailyChest,
        dailyMissions,
        claimDailyMission,
        unlockPremium,
        searchFriendByTag,
        addFriend,
        acceptFriendRequest,
        declineFriendRequest,
        cancelFriendRequest,
        removeFriend,
        blockUser,
        unblockUser,
        submitLevelUpgrade,
      }}
    >
      {children}
    </AppStateContext.Provider>
  );
};

export function useAppState(): AppStateContextValue {
  const ctx = useContext(AppStateContext);
  if (!ctx) throw new Error('useAppState must be used within AppStateProvider');
  return ctx;
}
