import { EloCalculator } from '../logic/elo';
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

/** Points par établissement, additionnés par le serveur sur tous les élèves. */
async function fetchTopSchools(cfg: { url: string; anonKey: string }): Promise<SchoolLeaderboardEntry[]> {
  const res = await fetch(`${cfg.url}/rest/v1/rpc/get_top_schools`, {
    method: 'POST',
    headers: { apikey: cfg.anonKey, Authorization: `Bearer ${cfg.anonKey}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ p_limit: 51 }),
  }).catch(() => null);
  const rows: unknown = res?.ok ? await res.json() : null;
  if (!Array.isArray(rows)) return [];
  return (rows as Record<string, unknown>[])
    .filter((r) => String(r.school_name) !== 'Non renseigné')
    .map((r, i) => ({
      id: `school-${i + 1}`,
      name: String(r.school_name),
      points: Number(r.total_points ?? 0),
      activeStudentsCount: Number(r.active_students ?? 0),
      rank: i + 1,
      city: String(r.city ?? ''),
    }));
}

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
    const [res, schools] = await Promise.all([
      fetch(
      `${cfg.url}/rest/v1/profiles?select=id,name,player_tag,avatar_url,avatar_seed,level_id,school_name,elo,wins,losses,win_streak,is_banned&is_banned=eq.false&order=elo.desc&limit=100`,
      {
        headers: {
          apikey: cfg.anonKey,
          Authorization: `Bearer ${cfg.anonKey}`,
          Accept: 'application/json',
        },
      }
      ),
      fetchTopSchools(cfg),
    ]);

    if (!res.ok) {
      return { players: [], schools: [], profiles: [] };
    }

    const rows = await res.json();
    if (!Array.isArray(rows)) {
      return { players: [], schools: [], profiles: [] };
    }

    const players: LeaderboardEntry[] = [];
    const profiles: FriendModel[] = [];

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

      players.push({
        id,
        name,
        playerTag,
        elo,
        levelId,
        schoolName: schoolName || 'Non renseigné',
        rank: idx + 1,
        winRate,
        avatarUrl: r.avatar_url ? String(r.avatar_url) : undefined,
      });

      profiles.push({
        id,
        name,
        playerTag,
        elo,
        levelId,
        schoolName: schoolName || 'Non renseigné',
        avatarUrl: r.avatar_url ? String(r.avatar_url) : undefined,
        isOnline: false,
      });

    });

    cachedProfiles = profiles;

    return { players, schools, profiles };
  } catch {
    return { players: [], schools: [], profiles: [] };
  }
}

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

  // Fusionne les candidats et les profils Supabase en cache, sans doublons
  const map = new Map<string, FriendModel>();
  for (const item of [
    ...candidates,
    ...(cachedProfiles ?? []),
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
