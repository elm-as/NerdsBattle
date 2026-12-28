import React, { createContext, useCallback, useContext, useState, useEffect, useRef } from 'react';
import { isAuthRetryableFetchError, type Session } from '@supabase/supabase-js';
import {
  BattleMode,
  BattleOutcome,
  EloCalculator,
  AcademicLevelRules,
} from '../logic/elo';
import {
  LeaderboardEntry,
  SchoolLeaderboardEntry,
} from '../data/curriculum';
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
import { clearStreakGoal, readStreakGoal, saveStreakGoal } from '../logic/streakGoal';
import {
  dayKey,
  emptyRetention,
  mergeServerHistory,
  recordPlayedGame,
  restoreRetention,
  rolloverRetention,
  type RetentionState,
} from '../logic/retention';
import { isNativeApp, PUBLIC_WEB_URL } from '../lib/native';
import { getSupabase } from '../lib/supabaseClient';
import {
  CapsuleReward,
  claimServerDailyChest,
  fetchPlayedDates,
  rollCapsuleReward,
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
  isProfileCompleted: boolean;
  /** Objectif de série choisi (jours par semaine), enregistré sur le compte. */
  streakGoal?: 3 | 5 | 7;
  /** Pass sans publicité payé (lu depuis le serveur). */
  isPremium?: boolean;
  /** Dernier jour où la capsule a été ouverte sur ce compte. */
  lastChestDay?: string;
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
  topPlayers: LeaderboardEntry[];
  topSchools: SchoolLeaderboardEntry[];
  isLoadingLeaderboard: boolean;
  /** Demande le classement au serveur (au plus une fois par minute). */
  loadLeaderboard: () => void;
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
    /** XP déjà créditée par le serveur pour un entraînement. */
    serverXp?: number | null;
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
  isProfileCompleted: true,
};

/** Nouvel invité : il choisit sa classe avant de jouer. */
const newGuestProfile = (): PlayerProfile => ({
  ...INITIAL_STUDENT_PROFILE,
  playerTag: generateScalablePlayerTag(),
  isProfileCompleted: false,
});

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
    saved?.profile !== undefined ? saved.profile : newGuestProfile()
  );
  const profileRef = useRef(profile);
  profileRef.current = profile;
  const [retention, setRetention] = useState<RetentionState>(() =>
    restoreRetention(
      saved?.retention,
      Array.isArray(saved?.recentDuels) ? saved.recentDuels.map((d: DuelHistoryRecord) => String(d?.id)) : [],
      dayKey()
    )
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
  const [dbPlayers, setDbPlayers] = useState<LeaderboardEntry[]>([]);
  const [isLoadingLeaderboard, setIsLoadingLeaderboard] = useState<boolean>(true);
  const [dbSchools, setDbSchools] = useState<SchoolLeaderboardEntry[]>([]);
  const [accountId, setAccountId] = useState<string | null>(null);
  const [authReady, setAuthReady] = useState<boolean>(() => getSupabase() === null);

  /** Oublie tout ce qui appartient à l'élève : un téléphone est souvent partagé. */
  const forgetStudent = useCallback(() => {
    setAccountId(null);
    setIsAuthenticated(false);
    setProfile(null);
    setRetention(emptyRetention(dayKey()));
    setRecentDuels([]);
    setIsPremium(false);
    setSelectedSubjectId('maths');
    clearStreakGoal();
  }, []);

  // Minuit, ou retour dans l'app le lendemain : la journée repart à zéro.
  useEffect(() => {
    const roll = () => setRetention((prev) => rolloverRetention(prev, dayKey()));
    const timer = setInterval(roll, 60_000);
    document.addEventListener('visibilitychange', roll);
    return () => {
      clearInterval(timer);
      document.removeEventListener('visibilitychange', roll);
    };
  }, []);

  /** Compte : jours joués relus sur le serveur, donc les mêmes sur tous les téléphones. */
  const syncRetention = useCallback(async (userId: string, lastChestDay?: string) => {
    const playedAt = await fetchPlayedDates(userId);
    if (!playedAt || profileRef.current?.id !== userId) return;
    setRetention((prev) => mergeServerHistory(prev, { playedAt, lastChestDay }, dayKey()));
  }, []);

  // Session Supabase : restauration au démarrage puis suivi des connexions / déconnexions.
  useEffect(() => {
    const sb = getSupabase();
    if (!sb) return;
    let active = true;
    /** Compte dont le profil a bien été lu sur le serveur. */
    let loadedUserId: string | null = null;
    let pending: Session | null = null;
    let retryTimer: ReturnType<typeof setTimeout> | undefined;

    // Un profil de compte (UUID) sans session valide : l'élève doit se reconnecter.
    const dropOrphanAccountProfile = () => {
      loadedUserId = null;
      pending = null;
      clearTimeout(retryTimer);
      if (profileRef.current && UUID_PATTERN.test(profileRef.current.id)) forgetStudent();
    };

    /** Serveur injoignable : on garde le dernier profil connu de ce compte. */
    const keepCachedProfile = (userId?: string) => {
      const cached = profileRef.current;
      if (!cached || !UUID_PATTERN.test(cached.id) || (userId && cached.id !== userId)) return;
      setAccountId(cached.id);
      setIsAuthenticated(true);
      setAuthReady(true);
    };

    const applySession = async (session: Session | null, attempt = 0) => {
      clearTimeout(retryTimer);
      pending = null;
      if (!session?.user) {
        if (active) {
          dropOrphanAccountProfile();
          setAuthReady(true);
        }
        return;
      }
      const loaded = await loadOrCreateProfile(session.user);
      if (!active) return;
      if (!loaded) {
        if (loadedUserId === session.user.id) return;
        keepCachedProfile(session.user.id);
        pending = session;
        retryTimer = setTimeout(() => void applySession(session, attempt + 1), Math.min(60_000, 2000 * 2 ** attempt));
        return;
      }
      loadedUserId = session.user.id;
      let serverProfile = loaded;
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
      const previous = profileRef.current;
      // Un autre compte était resté sur ce téléphone : rien de lui ne passe au nouveau.
      if (previous && UUID_PATTERN.test(previous.id) && previous.id !== serverProfile.id) {
        setRetention(emptyRetention(dayKey()));
        setRecentDuels([]);
      }
      setAccountId(session.user.id);
      setIsAuthenticated(true);
      setProfile((prev) => ({
        ...serverProfile,
        // Préférences purement locales conservées pour le même compte.
        ...(prev && prev.id === serverProfile.id
          ? {
              trustScore: prev.trustScore,
              pseudoLockedUntil: prev.pseudoLockedUntil,
              avatarUrl: serverProfile.avatarUrl ?? prev.avatarUrl,
            }
          : {}),
      }));
      setAuthReady(true);
      const { id, lastChestDay } = serverProfile;
      setTimeout(() => void syncRetention(id, lastChestDay), 0);
    };

    sb.auth.getSession().then(({ data, error }) => {
      if (!active) return;
      // Jeton expiré et réseau coupé : la session existe toujours, elle sera rafraîchie plus tard.
      if (!data.session && error && isAuthRetryableFetchError(error)) keepCachedProfile();
      else void applySession(data.session);
    });
    const onOnline = () => pending && void applySession(pending);
    window.addEventListener('online', onOnline);
    const { data: sub } = sb.auth.onAuthStateChange((event, session) => {
      if (event === 'SIGNED_OUT') {
        dropOrphanAccountProfile();
        return;
      }
      const refreshedLate = event === 'TOKEN_REFRESHED' && session?.user.id !== loadedUserId;
      if (event === 'SIGNED_IN' || event === 'USER_UPDATED' || refreshedLate) {
        // Hors du callback : appeler Supabase ici bloquerait le verrou d'auth.
        setTimeout(() => applySession(session), 0);
      }
    });
    return () => {
      active = false;
      clearTimeout(retryTimer);
      window.removeEventListener('online', onOnline);
      sub.subscription.unsubscribe();
    };
  }, [forgetStudent, syncRetention]);

  const refreshProfile = React.useCallback(async () => {
    const sb = getSupabase();
    if (!sb) return;
    const { data } = await sb.auth.getUser();
    if (!data.user) return;
    const serverProfile = await loadOrCreateProfile(data.user);
    if (!serverProfile) return; // hors ligne : on garde ce qui est affiché
    void syncRetention(serverProfile.id, serverProfile.lastChestDay);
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
  }, [syncRetention]);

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

  const leaderboardAskedAt = useRef(0);
  const loadLeaderboard = useCallback(() => {
    if (Date.now() - leaderboardAskedAt.current < 60_000) return;
    leaderboardAskedAt.current = Date.now();
    void fetchSupabaseProfilesAndLeaderboard().then(({ players, schools }) => {
      if (players.length > 0) setDbPlayers(players);
      else leaderboardAskedAt.current = 0; // réseau coupé : on pourra redemander tout de suite
      if (schools.length > 0) setDbSchools(schools);
      setIsLoadingLeaderboard(false);
    });
  }, []);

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
    setProfile((prev) => prev ?? newGuestProfile());
  };

  const signOut = async () => {
    if (accountId) {
      try {
        await signOutEverywhere();
      } catch {
        // Session déjà expirée : on nettoie quand même l'état local.
      }
    }
    forgetStudent();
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
    /** XP déjà créditée par le serveur pour un entraînement. */
    serverXp?: number | null;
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
      serverXp,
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

    // Compte en ligne : le serveur est seul juge de l'Elo, l'app n'accuse personne à sa place.
    const recentOpponentNames = accountId
      ? []
      : recentDuels.filter((d) => d.mode !== BattleMode.solo).map((d) => d.opponentName);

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
        : serverXp ?? EloCalculator.calculateXpGained(playerScore, mode === BattleMode.solo ? BattleOutcome.draw : outcome);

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

    setRetention((prev) => recordPlayedGame(prev, dayKey()));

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
      // Missions et XP viennent du serveur, qui a corrigé la partie.
      if (serverElo) void refreshDailyMissions();
      void refreshProfile();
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
    if (accountId) {
      // Compte en ligne : le serveur tire la récompense et fait foi.
      const claim = await claimServerDailyChest();
      if (!claim || claim.status !== 'claimed') {
        // Réseau coupé ou parties pas encore enregistrées : la capsule reste disponible.
        if (claim?.status === 'already_claimed') setRetention((prev) => ({ ...prev, chestClaimedToday: true }));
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
      setRetention((prev) => ({ ...prev, chestClaimedToday: true, streakFreezeAvailable: true }));
      return { xp: claim.xpAwarded, rarity: claim.rarity };
    }
    // Invité : même tirage, en local.
    const reward = rollCapsuleReward();
    setRetention((prev) => ({ ...prev, chestClaimedToday: true, streakFreezeAvailable: true }));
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
        // Compte en ligne : le serveur a déjà compté ses points. Invité : on ajoute les siens.
        if (!isOnlineAccount) {
          existing.points += pts;
          existing.activeStudentsCount += 1;
        }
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
        topPlayers,
        topSchools,
        isLoadingLeaderboard,
        loadLeaderboard,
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
