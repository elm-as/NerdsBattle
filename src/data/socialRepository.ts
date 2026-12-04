import { AcademicLevelRules, EloCalculator } from '../logic/elo';
import { LeaderboardEntry, SchoolLeaderboardEntry } from './curriculum';
import { FriendModel } from '../context/AppStateContext';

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

/**
 * Generates an unambiguous 6-character alphanumeric tag (e.g. NERD-7K9M2X)
 * supporting > 1 billion unique users instead of the legacy 4-digit (10,000 user) limit.
 */
export function generateScalablePlayerTag(): string {
  const alphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
  let code = '';
  for (let i = 0; i < 6; i++) {
    code += alphabet.charAt(Math.floor(Math.random() * alphabet.length));
  }
  return `NERD-${code}`;
}

/**
 * Resolves a player's competitive League Group label (e.g., "Ligue Or #1")
 * distinct from their individual Rank ("Or") and individual Elo score ("1720 Elo").
 */
export function resolveCompetitiveLeagueGroup(
  elo: number,
  groupIndex = 1
): {
  rankName: string;
  divisionRoman: string;
  leagueGroupName: string;
  leagueCapacity: number;
} {
  const fullRank = EloCalculator.formatFullRank(elo);
  const rankName = fullRank.split(' ')[0] || 'Bronze';
  const divisionRoman = EloCalculator.resolveDivision(elo);
  return {
    rankName,
    divisionRoman,
    leagueGroupName: `Ligue ${rankName} #${groupIndex}`,
    leagueCapacity: 30,
  };
}

let cachedProfiles: FriendModel[] | null = null;

export async function fetchSupabaseProfilesAndLeaderboard(): Promise<{
  players: LeaderboardEntry[];
  schools: SchoolLeaderboardEntry[];
  profiles: FriendModel[];
}> {
  const cfg = getSupabaseConfig();
  if (!cfg) {
    return { players: [], schools: [], profiles: [] };
  }

  try {
    const res = await fetch(
      `${cfg.url}/rest/v1/profiles?select=id,name,player_tag,avatar_url,avatar_seed,level_id,school_name,city,elo,wins,losses,win_streak,is_banned&is_banned=eq.false&order=elo.desc&limit=100`,
      {
        headers: {
          apikey: cfg.anonKey,
          Authorization: `Bearer ${cfg.anonKey}`,
          Accept: 'application/json',
        },
      }
    );

    if (!res.ok) {
      return { players: [], schools: [], profiles: [] };
    }

    const rows = await res.json();
    if (!Array.isArray(rows)) {
      return { players: [], schools: [], profiles: [] };
    }

    const players: LeaderboardEntry[] = [];
    const profiles: FriendModel[] = [];
    const schoolMap = new Map<
      string,
      { name: string; points: number; count: number; city: string }
    >();

    rows.forEach((raw, idx) => {
      if (!raw || typeof raw !== 'object') return;
      const r = raw as Record<string, unknown>;
      const id = String(r.id ?? `p-${idx}`);
      const name = String(r.name ?? 'Élève').trim();
      const playerTag = String(r.player_tag ?? `NERD-000${idx + 1}`).trim();
      const elo = Number(r.elo ?? EloCalculator.initialElo);
      const wins = Number(r.wins ?? 0);
      const losses = Number(r.losses ?? 0);
      const total = wins + losses;
      const winRate = total > 0 ? Math.round((wins / total) * 100) : 0;
      const levelId = String(r.level_id ?? 'terminale-c');
      const schoolName = String(r.school_name ?? '').trim();
      const city = String(r.city ?? 'Abidjan').trim();

      players.push({
        id,
        name,
        playerTag,
        elo,
        levelId,
        schoolName: schoolName || 'Non renseigné',
        rank: idx + 1,
        winRate,
      });

      profiles.push({
        id,
        name,
        playerTag,
        elo,
        levelId,
        schoolName: schoolName || 'Non renseigné',
        avatarUrl: r.avatar_url ? String(r.avatar_url) : undefined,
        isOnline: idx < 4,
      });

      if (schoolName && schoolName !== 'Non renseigné') {
        const existing = schoolMap.get(schoolName);
        const pts = wins * 3 + losses;
        if (existing) {
          existing.points += pts;
          existing.count += 1;
        } else {
          schoolMap.set(schoolName, {
            name: schoolName,
            points: pts,
            count: 1,
            city,
          });
        }
      }
    });

    cachedProfiles = profiles;

    const schools: SchoolLeaderboardEntry[] = Array.from(schoolMap.values())
      .sort((a, b) => b.points - a.points)
      .map((s, i) => ({
        id: `school-${i + 1}`,
        name: s.name,
        points: s.points,
        activeStudentsCount: s.count,
        rank: i + 1,
        city: s.city,
      }));

    return { players, schools, profiles };
  } catch {
    return { players: [], schools: [], profiles: [] };
  }
}

export async function searchSupabaseProfile(
  query: string
): Promise<FriendModel | null> {
  const clean = query.trim().replace(/^#/, '');
  if (!clean) return null;
  const upper = clean.toUpperCase();

  // 1. Check cached profiles from Supabase first for instant match
  if (cachedProfiles && cachedProfiles.length > 0) {
    const exactTag = cachedProfiles.find(
      (p) => p.playerTag.toUpperCase() === upper
    );
    if (exactTag) return exactTag;

    const byName = cachedProfiles.find(
      (p) =>
        p.name.toUpperCase().includes(upper) ||
        p.playerTag.toUpperCase().includes(upper)
    );
    if (byName) return byName;
  }

  // 2. Live query to Supabase profiles table
  const cfg = getSupabaseConfig();
  if (!cfg) return null;

  try {
    const encoded = encodeURIComponent(`*${clean}*`);
    const res = await fetch(
      `${cfg.url}/rest/v1/profiles?or=(player_tag.ilike.${encoded},name.ilike.${encoded})&is_banned=eq.false&limit=5`,
      {
        headers: {
          apikey: cfg.anonKey,
          Authorization: `Bearer ${cfg.anonKey}`,
          Accept: 'application/json',
        },
      }
    );

    if (!res.ok) return null;
    const rows = await res.json();
    if (!Array.isArray(rows) || rows.length === 0) return null;

    const r = rows[0] as Record<string, unknown>;
    return {
      id: String(r.id ?? `user-${Date.now()}`),
      name: String(r.name ?? 'Élève').trim(),
      playerTag: String(r.player_tag ?? upper).trim(),
      elo: Number(r.elo ?? EloCalculator.initialElo),
      levelId: AcademicLevelRules.formatLevelName(
        String(r.level_id ?? 'terminale-c')
      ),
      schoolName: String(r.school_name ?? 'Non renseigné').trim(),
      avatarUrl: r.avatar_url ? String(r.avatar_url) : undefined,
      isOnline: true,
    };
  } catch {
    // Fallback to national directory if offline
  }

  const directoryMatch = NATIONAL_DIRECTORY_PROFILES.find(
    (p) =>
      p.playerTag.toUpperCase() === upper ||
      p.name.toUpperCase().includes(upper)
  );
  return directoryMatch ?? null;
}

export const NATIONAL_DIRECTORY_PROFILES: FriendModel[] = [
  {
    id: 'dir-elmas-9901',
    name: 'Elmas RT',
    playerTag: 'NERD-9901',
    elo: 1720,
    levelId: 'Terminale C',
    schoolName: "Lycée Classique d'Abidjan",
    isOnline: true,
  },
  {
    id: 'dir-dayana-3301',
    name: 'Dayana K.',
    playerTag: 'NERD-3301',
    elo: 1640,
    levelId: 'Terminale C',
    schoolName: 'Lycée Sainte-Marie',
    isOnline: true,
  },
  {
    id: 'req-koffi-4410',
    name: 'Koffi M.',
    playerTag: 'NERD-4410',
    elo: 1580,
    levelId: 'Terminale C',
    schoolName: 'Lycée Scientifique',
    isOnline: true,
  },
  {
    id: 'req-aicha-8820',
    name: 'Aïcha B.',
    playerTag: 'NERD-8820',
    elo: 1840,
    levelId: 'Terminale C',
    schoolName: 'Lycée Sainte-Marie',
    isOnline: false,
  },
  {
    id: 'dir-sekou-5120',
    name: 'Sékou Touré',
    playerTag: 'NERD-5120',
    elo: 1490,
    levelId: 'Terminale D',
    schoolName: 'Lycée Moderne de Cocody',
    isOnline: true,
  },
  {
    id: 'dir-yasmine-6044',
    name: 'Yasmine Diallo',
    playerTag: 'NERD-6044',
    elo: 1920,
    levelId: 'Terminale C',
    schoolName: 'EMP Bingerville',
    isOnline: false,
  },
  {
    id: 'dir-ines-7712',
    name: 'Inès Kouassi',
    playerTag: 'NERD-7712',
    elo: 1350,
    levelId: 'Première C',
    schoolName: 'Lycée Mamie Adjoua',
    isOnline: true,
  },
];

export const DEFAULT_INCOMING_FRIEND_REQUESTS: FriendModel[] = [
  {
    id: 'req-koffi-4410',
    name: 'Koffi M.',
    playerTag: 'NERD-4410',
    elo: 1580,
    levelId: 'Terminale C',
    schoolName: 'Lycée Scientifique',
    isOnline: true,
    relationshipStatus: 'pending_received',
  },
  {
    id: 'req-aicha-8820',
    name: 'Aïcha B.',
    playerTag: 'NERD-8820',
    elo: 1840,
    levelId: 'Terminale C',
    schoolName: 'Lycée Sainte-Marie',
    isOnline: false,
    relationshipStatus: 'pending_received',
  },
];

export function isSelfUser(params: {
  currentUserId?: string;
  currentUserTag?: string;
  currentUserName?: string;
  candidate: { id?: string; playerTag?: string; name?: string };
}): boolean {
  const { currentUserId, currentUserTag, currentUserName, candidate } = params;
  if (currentUserId && candidate.id && candidate.id === currentUserId) {
    return true;
  }
  if (
    currentUserTag &&
    candidate.playerTag &&
    candidate.playerTag.trim().replace(/^#/, '').toUpperCase() ===
      currentUserTag.trim().replace(/^#/, '').toUpperCase()
  ) {
    return true;
  }
  if (
    currentUserName &&
    candidate.name &&
    candidate.name.trim().toLowerCase() ===
      currentUserName.trim().toLowerCase()
  ) {
    return true;
  }
  return false;
}

export function isQueryMatchingSelf(params: {
  query: string;
  currentUserName?: string;
  currentUserTag?: string;
}): boolean {
  const clean = params.query.trim().replace(/^#/, '').toLowerCase();
  if (!clean || clean.length < 2) return false;
  const nameLower = params.currentUserName?.trim().toLowerCase() ?? '';
  const tagLower =
    params.currentUserTag?.trim().replace(/^#/, '').toLowerCase() ?? '';
  return (
    (Boolean(nameLower) && clean === nameLower) ||
    (Boolean(tagLower) && clean === tagLower)
  );
}

export function searchUsersByUsername(params: {
  query: string;
  currentUserId?: string;
  currentUserTag?: string;
  currentUserName?: string;
  candidates?: FriendModel[];
  blockedUsers?: FriendModel[];
}): {
  results: FriendModel[];
  isSelfQueryMatch: boolean;
} {
  const {
    query,
    currentUserId,
    currentUserTag,
    currentUserName,
    candidates = [],
    blockedUsers = [],
  } = params;

  const isSelfQueryMatch = isQueryMatchingSelf({
    query,
    currentUserName,
    currentUserTag,
  });

  // Merge custom candidates + cached Supabase profiles + national directory without duplicates
  const map = new Map<string, FriendModel>();
  for (const item of [
    ...candidates,
    ...(cachedProfiles ?? []),
    ...NATIONAL_DIRECTORY_PROFILES,
  ]) {
    if (!item || !item.playerTag) continue;
    // Never include current user or blocked users in candidate list
    if (
      isSelfUser({
        currentUserId,
        currentUserTag,
        currentUserName,
        candidate: item,
      })
    ) {
      continue;
    }
    const isBlocked = blockedUsers.some(
      (b) =>
        b.id === item.id ||
        b.playerTag.toUpperCase() === item.playerTag.toUpperCase()
    );
    if (isBlocked) continue;

    const key = item.playerTag.toUpperCase();
    if (!map.has(key)) {
      map.set(key, item);
    }
  }

  const all = Array.from(map.values());
  const clean = query.trim().replace(/^#/, '').toLowerCase();

  if (!clean) {
    return {
      results: all.slice(0, 6),
      isSelfQueryMatch: false,
    };
  }

  const filtered = all.filter(
    (u) =>
      u.name.toLowerCase().includes(clean) ||
      u.playerTag.toLowerCase().includes(clean) ||
      u.schoolName.toLowerCase().includes(clean)
  );

  return {
    results: filtered.slice(0, 8),
    isSelfQueryMatch,
  };
}

export type FriendRequestDispatchStatus =
  | 'request_sent'
  | 'already_sent'
  | 'accepted_mutual'
  | 'already_friend'
  | 'self'
  | 'blocked';

export function dispatchFriendRequest(params: {
  currentUserId?: string;
  currentUserTag?: string;
  currentUserName?: string;
  target: FriendModel;
  friends: FriendModel[];
  sentRequests: FriendModel[];
  receivedRequests: FriendModel[];
  blockedUsers: FriendModel[];
}): {
  status: FriendRequestDispatchStatus;
  nextFriends: FriendModel[];
  nextSentRequests: FriendModel[];
  nextReceivedRequests: FriendModel[];
} {
  const {
    currentUserId,
    currentUserTag,
    currentUserName,
    target,
    friends,
    sentRequests,
    receivedRequests,
    blockedUsers,
  } = params;

  const targetTagUpper = target.playerTag.toUpperCase();
  const matchesTarget = (item: FriendModel) =>
    item.id === target.id || item.playerTag.toUpperCase() === targetTagUpper;

  // 1. Self request check (ID, Tag, or Username)
  if (
    isSelfUser({
      currentUserId,
      currentUserTag,
      currentUserName,
      candidate: target,
    })
  ) {
    return {
      status: 'self',
      nextFriends: friends,
      nextSentRequests: sentRequests,
      nextReceivedRequests: receivedRequests,
    };
  }

  // 2. Blocked check
  if (blockedUsers.some(matchesTarget)) {
    return {
      status: 'blocked',
      nextFriends: friends,
      nextSentRequests: sentRequests,
      nextReceivedRequests: receivedRequests,
    };
  }

  // 3. Already friend check
  if (friends.some(matchesTarget)) {
    return {
      status: 'already_friend',
      nextFriends: friends,
      nextSentRequests: sentRequests,
      nextReceivedRequests: receivedRequests,
    };
  }

  // 4. Already sent pending request check
  if (sentRequests.some(matchesTarget)) {
    return {
      status: 'already_sent',
      nextFriends: friends,
      nextSentRequests: sentRequests,
      nextReceivedRequests: receivedRequests,
    };
  }

  // 5. Mutual request: target had already sent us an incoming request
  const incomingMatch = receivedRequests.find(matchesTarget);
  if (incomingMatch) {
    return {
      status: 'accepted_mutual',
      nextFriends: [
        ...friends,
        { ...target, relationshipStatus: 'accepted' },
      ],
      nextSentRequests: sentRequests,
      nextReceivedRequests: receivedRequests.filter(
        (r) => !matchesTarget(r)
      ),
    };
  }

  // 6. Standard flow: send a pending friend request (requires recipient approval)
  return {
    status: 'request_sent',
    nextFriends: friends,
    nextSentRequests: [
      { ...target, relationshipStatus: 'pending_sent' },
      ...sentRequests,
    ],
    nextReceivedRequests: receivedRequests,
  };
}

export function respondToIncomingFriendRequest(params: {
  requestId: string;
  action: 'accept' | 'decline';
  friends: FriendModel[];
  receivedRequests: FriendModel[];
}): {
  nextFriends: FriendModel[];
  nextReceivedRequests: FriendModel[];
} {
  const { requestId, action, friends, receivedRequests } = params;
  const req = receivedRequests.find((r) => r.id === requestId);
  const nextReceivedRequests = receivedRequests.filter(
    (r) => r.id !== requestId
  );

  if (!req || action === 'decline') {
    return {
      nextFriends: friends,
      nextReceivedRequests,
    };
  }

  const alreadyFriend = friends.some(
    (f) =>
      f.id === req.id ||
      f.playerTag.toUpperCase() === req.playerTag.toUpperCase()
  );

  return {
    nextFriends: alreadyFriend
      ? friends
      : [{ ...req, relationshipStatus: 'accepted' }, ...friends],
    nextReceivedRequests,
  };
}
