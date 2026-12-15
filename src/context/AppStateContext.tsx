import React, { createContext, useCallback, useContext, useState, useEffect, useRef } from 'react';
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
  fetchSupabaseProfilesAndLeaderboard,
  generateScalablePlayerTag,
  resolveCompetitiveLeagueGroup,
} from '../data/socialRepository';
import { uploadProfilePhoto } from '../data/avatarRepository';
import {
  acceptFriendship,
  blockPlayer,
  deleteFriendship,
  type FriendActionStatus,
  type FriendGraph,
  loadFriendGraph,
  requestFriendship,
  searchPlayers,
  touchLastSeen,
} from '../data/friendsRepository';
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
  fetchServerDailyMissions,
  claimServerDailyMission,
  getTodayDateKey,
} from '../data/dailyMissionsRepository';
import { readStreakGoal, saveStreakGoal } from '../logic/streakGoal';
import { isNativeApp, PUBLIC_WEB_URL } from '../lib/native';
import { getSupabase } from '../lib/supabaseClient';
import {
  CapsuleReward,
  claimServerDailyChest,
  rollCapsuleReward,
  submitTrainingResult,
} from '../data/progressRepository';
import {
  AuthResult,
  CheckoutResult,
  fetchServerPremium,
  startPremiumCheckout,
  loadOrCreateProfile,
  saveServerStreakGoal,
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
  /** Objectif de série choisi (jours par semaine), enregistré sur le compte. */
  streakGoal?: 3 | 5 | 7;
  /** Pass sans publicité payé (lu depuis le serveur). */
  isPremium?: boolean;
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
  /** Ligne `friendships` côté serveur (comptes en ligne). */
  friendshipId?: string;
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
  /** Une pub vient d'être affichée : le compteur repart de zéro. */
  markAdShown: () => void;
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
  isLoadingLeaderboard: boolean;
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
  /** Avatar prédéfini ou photo (data URL, envoyée dans le stockage pour un compte). */
  updateProfileAvatar: (avatarUrl: string) => Promise<boolean>;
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
  claimDailyChest: () => Promise<CapsuleReward | null>;
  dailyMissions: DailyMissionModel[];
  claimDailyMission: (missionId: string) => number;
  /** Lance le paiement du pass. Les invités doivent d'abord créer un compte. */
  unlockPremium: () => Promise<CheckoutResult>;
  /** Revérifie le pass auprès du serveur après un paiement (retour dans l'app). */
  verifyPremiumPayment: () => void;
  searchFriendByTag: (query: string) => Promise<FriendModel | null>;
  /** Plusieurs élèves correspondant à un pseudo ou un tag (serveur). */
  searchPlayersByQuery: (query: string) => Promise<FriendModel[]>;
  /** Demande d'ami réelle ; `login_required` pour un invité. */
  addFriend: (friend: FriendModel) => Promise<FriendActionStatus>;
  acceptFriendRequest: (friendId: string) => Promise<boolean>;
  declineFriendRequest: (friendId: string) => Promise<boolean>;
  cancelFriendRequest: (friendId: string) => Promise<boolean>;
  removeFriend: (friendId: string) => Promise<boolean>;
  blockUser: (user: FriendModel) => Promise<boolean>;
  unblockUser: (userId: string) => Promise<boolean>;
  /** Relit amis et demandes depuis le serveur. */
  refreshFriends: () => Promise<void>;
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
    saved?.profile !== undefined ? saved.profile : { ...INITIAL_STUDENT_PROFILE, isProfileCompleted: false }
  );
  const profileRef = useRef(profile);
  profileRef.current = profile;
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
  // Version 3 : amis réels (serveur). Les anciennes listes locales de démonstration sont oubliées.
  const savedFriendLists = saved?.friendSystemVersion === 3;
  const [friends, setFriends] = useState<FriendModel[]>(
    savedFriendLists && Array.isArray(saved?.friends) ? saved.friends : []
  );
  const [friendRequestsSent, setFriendRequestsSent] = useState<FriendModel[]>(
    savedFriendLists && Array.isArray(saved?.friendRequestsSent) ? saved.friendRequestsSent : []
  );
  const [friendRequestsReceived, setFriendRequestsReceived] = useState<FriendModel[]>(
    savedFriendLists && Array.isArray(saved?.friendRequestsReceived) ? saved.friendRequestsReceived : []
  );
  const [blockedUsers, setBlockedUsers] = useState<FriendModel[]>(
    savedFriendLists && Array.isArray(saved?.blockedUsers) ? saved.blockedUsers : []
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
  const [isLoadingLeaderboard, setIsLoadingLeaderboard] = useState<boolean>(true);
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
      let serverProfile = await loadOrCreateProfile(session.user);
      if (!active) return;
      // Compte tout neuf créé depuis le profil invité : on envoie dans la base
      // ce que l'élève a renseigné à l'accueil (classe, matières, lycée, rythme).
      const guest = profileRef.current;
      if (guest && !UUID_PATTERN.test(guest.id) && guest.isProfileCompleted && !serverProfile.isProfileCompleted) {
        const schoolName = guest.schoolName && guest.schoolName !== 'Non renseigné' ? guest.schoolName : 'Non renseigné';
        // Le prénom tapé à l'accueil remplace le nom tiré de l'e-mail ou de Google.
        const guestName = guest.name?.trim();
        const keepGuestName = Boolean(guestName) && guestName !== 'Élève' && guestName !== INITIAL_STUDENT_PROFILE.name;
        const saved = await updateOwnProfile(session.user.id, {
          ...(keepGuestName ? { name: guestName } : {}),
          level_id: guest.levelId,
          subjects: guest.subjects,
          school_name: schoolName,
          ...(guest.avatarUrl && !guest.avatarUrl.startsWith('data:') ? { avatar_url: guest.avatarUrl } : {}),
        });
        if (saved) {
          serverProfile = {
            ...serverProfile,
            ...(keepGuestName ? { name: guestName as string } : {}),
            levelId: guest.levelId,
            subjects: guest.subjects,
            schoolName,
            avatarUrl: serverProfile.avatarUrl ?? (guest.avatarUrl?.startsWith('data:') ? undefined : guest.avatarUrl),
            isProfileCompleted: true,
          };
          if (!serverProfile.streakGoal) void saveServerStreakGoal(readStreakGoal());
        }
        if (!active) return;
      }
      // Le compte fait foi pour l'objectif de série.
      if (serverProfile.streakGoal) saveStreakGoal(serverProfile.streakGoal);
      setIsPremium(serverProfile.isPremium === true);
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

  // Compte en ligne : missions tirées et suivies par le serveur.
  const refreshDailyMissions = useCallback(async () => {
    if (!accountId) return;
    const missions = await fetchServerDailyMissions(
      profile?.levelId ?? INITIAL_STUDENT_PROFILE.levelId
    );
    if (missions) setDailyMissions(missions);
  }, [accountId, profile?.levelId]);

  // Nouvelle journée, changement de classe ou de compte : on recharge les missions.
  useEffect(() => {
    if (accountId) {
      void refreshDailyMissions();
      return;
    }
    const activeLevel = profile?.levelId ?? INITIAL_STUDENT_PROFILE.levelId;
    const activeUserId = profile?.id ?? INITIAL_STUDENT_PROFILE.id;
    const today = getTodayDateKey();
    setDailyMissions((prev) => {
      const prevMatches =
        prev.length === 3 &&
        prev.every(
          (m) =>
            m.dateKey === today &&
            AcademicLevelRules.resolveBaseLevel(m.levelId) ===
              AcademicLevelRules.resolveBaseLevel(activeLevel)
        );
      return prevMatches
        ? prev
        : generateDailyMissionsForStudent({ userId: activeUserId, levelId: activeLevel, dateKey: today });
    });
  }, [accountId, profile?.id, profile?.levelId, refreshDailyMissions]);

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
      })
      .finally(() => {
        if (active) setIsLoadingLeaderboard(false);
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
          friendSystemVersion: 3,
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
      ...(profile ?? INITIAL_STUDENT_PROFILE),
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

  const updateProfileAvatar = async (avatarUrl: string): Promise<boolean> => {
    if (!profile) return false;
    let finalUrl = avatarUrl.trim();
    // Photo importée : envoyée dans le stockage, le profil ne garde que son adresse.
    if (accountId && finalUrl.startsWith('data:image/')) {
      setProfile((prev) => (prev ? { ...prev, avatarUrl: finalUrl } : prev)); // aperçu immédiat
      const uploaded = await uploadProfilePhoto(accountId, finalUrl);
      if (!uploaded) {
        setProfile((prev) => (prev ? { ...prev, avatarUrl: profile.avatarUrl } : prev));
        return false;
      }
      finalUrl = uploaded;
    }
    setProfile((prev) => (prev ? { ...prev, avatarUrl: finalUrl || undefined } : prev));
    if (accountId) {
      const ok = await updateOwnProfile(accountId, { avatar_url: finalUrl || null });
      return ok !== false;
    }
    return true;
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

    if (accountId) {
      if (serverElo) {
        // Duel classé clos par le serveur : missions et XP viennent de lui.
        void refreshDailyMissions();
        void refreshProfile();
      } else if (integrityReport.status !== 'disqualified') {
        // Entraînement : le serveur enregistre l'XP dans ses limites et renvoie le total.
        void submitTrainingResult({
          courseId: `${mode}_drill`,
          subjectId,
          correct: playerScore,
          total: totalQuestions,
        }).then((reward) => {
          const total = reward?.newTotalXp;
          if (total != null) {
            setProfile((prev) => (prev ? { ...prev, totalXp: total } : prev));
          }
        });
      }
    } else if (integrityReport.status !== 'disqualified') {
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

    if (accountId) {
      // Affichage immédiat, puis le serveur tranche et donne les vrais totaux.
      const missionKey = result.claimedMission.missionKey;
      void claimServerDailyMission(missionKey).then((server) => {
        if (server?.status === 'claimed') {
          setProfile((prev) =>
            prev ? { ...prev, elo: server.newElo, totalXp: server.newXp } : prev
          );
        } else {
          void refreshDailyMissions();
        }
      });
      return result.eloReward;
    }

    if (profile) {
      setProfile({
        ...profile,
        elo: result.newElo,
        totalXp: result.newXp,
      });
    }

    return result.eloReward;
  };

  const claimDailyChest = async (): Promise<CapsuleReward | null> => {
    if (retention.duelsToday < 3 || retention.chestClaimedToday) return null;
    setRetention((prev) => ({
      ...prev,
      chestClaimedToday: true,
      streakFreezeAvailable: true,
    }));
    if (accountId) {
      // Compte en ligne : le serveur tire la récompense et fait foi.
      const claim = await claimServerDailyChest();
      if (!claim || claim.status !== 'claimed') {
        if (claim?.status === 'not_enough_games' || !claim) {
          // Parties pas encore toutes enregistrées côté serveur : la capsule reste disponible.
          setRetention((prev) => ({ ...prev, chestClaimedToday: false }));
        }
        if (claim?.newTotalXp != null) {
          const total = claim.newTotalXp;
          setProfile((prev) => (prev ? { ...prev, totalXp: total } : prev));
        }
        return null;
      }
      if (claim.newTotalXp != null) {
        const total = claim.newTotalXp;
        setProfile((prev) => (prev ? { ...prev, totalXp: total } : prev));
      }
      return { xp: claim.xpAwarded, rarity: claim.rarity };
    }
    // Invité : même tirage, en local.
    const reward = rollCapsuleReward();
    setProfile((prev) => (prev ? { ...prev, totalXp: prev.totalXp + reward.xp } : prev));
    return reward;
  };

  const unlockPremium = async (): Promise<CheckoutResult> => {
    if (!isAuthenticated || accountId === null) {
      return { kind: 'error', message: 'Crée un compte pour activer le pass : il reste lié à ton compte.' };
    }
    // Dans l'app, SasPay ramène sur une page du site qui rouvre l'app.
    const result = await startPremiumCheckout(
      isNativeApp ? `${PUBLIC_WEB_URL}/retour-app` : window.location.href.split('?')[0]
    );
    if (result.kind === 'already') {
      setIsPremium(true);
      setDuelsSinceLastAd(0);
    }
    return result;
  };

  const markAdShown = useCallback(() => setDuelsSinceLastAd(0), []);

  // Retour de la page SasPay : le webhook peut arriver quelques secondes après.
  const pollPremiumRef = useRef<{ stop: () => void } | null>(null);
  const verifyPremiumPayment = useCallback(() => {
    pollPremiumRef.current?.stop();
    let tries = 0;
    let stopped = false;
    const check = async () => {
      if (stopped) return;
      if (await fetchServerPremium()) {
        setIsPremium(true);
        setDuelsSinceLastAd(0);
        return;
      }
      if (++tries < 10) setTimeout(check, 3000);
    };
    void check();
    pollPremiumRef.current = { stop: () => { stopped = true; } };
  }, []);

  useEffect(() => {
    if (!isAuthenticated) return;
    if (!new URLSearchParams(window.location.search).has('paiement')) return;
    verifyPremiumPayment();
    return () => pollPremiumRef.current?.stop();
  }, [isAuthenticated, verifyPremiumPayment]);

  const applyFriendGraph = useCallback((graph: FriendGraph) => {
    setFriends(graph.friends);
    setFriendRequestsReceived(graph.received);
    setFriendRequestsSent(graph.sent);
    setBlockedUsers(graph.blocked);
  }, []);

  const refreshFriends = useCallback(async () => {
    if (!accountId) return;
    const graph = await loadFriendGraph(accountId);
    if (graph) applyFriendGraph(graph);
  }, [accountId, applyFriendGraph]);

  // Compte en ligne : amis relus au chargement, au retour sur l'onglet et toutes les 45 s.
  useEffect(() => {
    if (!accountId) {
      applyFriendGraph({ friends: [], received: [], sent: [], blocked: [] });
      return;
    }
    const sync = () => {
      if (document.visibilityState !== 'visible') return;
      void touchLastSeen();
      void refreshFriends();
    };
    sync();
    const timer = setInterval(sync, 45_000);
    document.addEventListener('visibilitychange', sync);
    return () => {
      clearInterval(timer);
      document.removeEventListener('visibilitychange', sync);
    };
  }, [accountId, refreshFriends, applyFriendGraph]);

  const searchPlayersByQuery = async (query: string): Promise<FriendModel[]> =>
    searchPlayers(query, accountId);

  const searchFriendByTag = async (query: string): Promise<FriendModel | null> => {
    const results = await searchPlayers(query, accountId);
    return results[0] ?? null;
  };

  /** Ligne `friendships` liée à un élève, quelle que soit la liste où il se trouve. */
  const friendshipIdOf = (userId: string): string | undefined =>
    [...friends, ...friendRequestsReceived, ...friendRequestsSent, ...blockedUsers].find(
      (f) => f.id === userId
    )?.friendshipId;

  const addFriend = async (friend: FriendModel): Promise<FriendActionStatus> => {
    if (!accountId) return 'login_required';
    if (friend.id === accountId) return 'self';
    const status = await requestFriendship(accountId, friend.id);
    if (status === 'request_sent') {
      setFriendRequestsSent((prev) => [
        ...prev.filter((r) => r.id !== friend.id),
        { ...friend, relationshipStatus: 'pending_sent' },
      ]);
    }
    void refreshFriends();
    return status;
  };

  /** Action serveur avec mise à jour immédiate de l'écran, puis relecture. */
  const runFriendshipAction = async (
    userId: string,
    action: (friendshipId: string) => Promise<boolean>,
    optimistic: () => void
  ): Promise<boolean> => {
    const friendshipId = friendshipIdOf(userId);
    if (!accountId || !friendshipId) return false;
    optimistic();
    const ok = await action(friendshipId);
    await refreshFriends();
    return ok;
  };

  const acceptFriendRequest = (friendId: string) =>
    runFriendshipAction(friendId, acceptFriendship, () => {
      const req = friendRequestsReceived.find((r) => r.id === friendId);
      setFriendRequestsReceived((prev) => prev.filter((r) => r.id !== friendId));
      if (req) setFriends((prev) => [...prev, { ...req, relationshipStatus: 'accepted' }]);
    });

  const declineFriendRequest = (friendId: string) =>
    runFriendshipAction(friendId, deleteFriendship, () =>
      setFriendRequestsReceived((prev) => prev.filter((r) => r.id !== friendId))
    );

  const cancelFriendRequest = (friendId: string) =>
    runFriendshipAction(friendId, deleteFriendship, () =>
      setFriendRequestsSent((prev) => prev.filter((r) => r.id !== friendId))
    );

  const removeFriend = (friendId: string) =>
    runFriendshipAction(friendId, deleteFriendship, () =>
      setFriends((prev) => prev.filter((f) => f.id !== friendId))
    );

  const blockUser = async (user: FriendModel): Promise<boolean> => {
    if (!accountId) return false;
    setFriends((prev) => prev.filter((f) => f.id !== user.id));
    setFriendRequestsSent((prev) => prev.filter((r) => r.id !== user.id));
    setFriendRequestsReceived((prev) => prev.filter((r) => r.id !== user.id));
    setBlockedUsers((prev) =>
      prev.some((b) => b.id === user.id) ? prev : [...prev, { ...user, relationshipStatus: 'blocked' }]
    );
    const ok = await blockPlayer(accountId, user.id);
    await refreshFriends();
    return ok;
  };

  const unblockUser = (userId: string) =>
    runFriendshipAction(userId, deleteFriendship, () =>
      setBlockedUsers((prev) => prev.filter((b) => b.id !== userId))
    );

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
        // Les élèves venus du serveur ne comptent pas encore ce profil local.
        if (!isOnlineAccount) existing.activeStudentsCount += 1;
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
  }, [dbSchools, profile, isOnlineAccount]);

  return (
    <AppStateContext.Provider
      value={{
        isAuthenticated,
        profile,
        retention,
        isPremium,
        duelsSinceLastAd,
        markAdShown,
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
        isLoadingLeaderboard,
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
        verifyPremiumPayment,
        searchFriendByTag,
        searchPlayersByQuery,
        refreshFriends,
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
