/**
 * Amis réels : table `friendships` de Supabase.
 *
 * Une ligne relie deux élèves : `user_id` envoie la demande, `friend_id` la reçoit.
 * Les règles RLS (migration 001) imposent que seul le destinataire accepte ou refuse,
 * que l'on ne s'envoie pas de demande à soi-même, et qu'une demande naisse « pending ».
 * La colonne `blocked_by` (migration 002) dit qui a bloqué ; sans elle, un blocage
 * est considéré comme venant de l'élève connecté.
 */
import { getSupabase } from '../lib/supabaseClient';
import { AcademicLevelRules } from '../logic/elo';
import type { FriendModel } from '../context/AppStateContext';

export interface FriendGraph {
  friends: FriendModel[];
  received: FriendModel[];
  sent: FriendModel[];
  blocked: FriendModel[];
}

export type FriendActionStatus =
  | 'added'
  | 'request_sent'
  | 'already_sent'
  | 'already_friend'
  | 'self'
  | 'blocked'
  | 'login_required'
  | 'error';

export const EMPTY_FRIEND_GRAPH: FriendGraph = { friends: [], received: [], sent: [], blocked: [] };

const PROFILE_FIELDS = 'id, name, elo, player_tag, school_name, level_id, avatar_url, last_seen_at';
const PROFILE_FIELDS_FALLBACK = 'id, name, elo, player_tag, school_name, level_id, avatar_url';

/** Un élève vu dans les 5 dernières minutes est affiché « en ligne ». */
const ONLINE_WINDOW_MS = 5 * 60 * 1000;

export function mapFriendProfile(
  raw: unknown,
  extra: Partial<FriendModel> = {}
): FriendModel | null {
  if (!raw || typeof raw !== 'object') return null;
  const p = raw as Record<string, unknown>;
  if (!p.id) return null;
  const lastSeen = p.last_seen_at ? Date.parse(String(p.last_seen_at)) : NaN;
  return {
    id: String(p.id),
    name: String(p.name ?? 'Élève').trim() || 'Élève',
    playerTag: String(p.player_tag ?? '').trim(),
    elo: Number.isFinite(Number(p.elo)) ? Number(p.elo) : 400,
    levelId: AcademicLevelRules.formatLevelName(String(p.level_id ?? '')),
    schoolName: String(p.school_name ?? '').trim() || 'Établissement non renseigné',
    avatarUrl: p.avatar_url ? String(p.avatar_url) : undefined,
    isOnline: Number.isFinite(lastSeen) ? Date.now() - lastSeen < ONLINE_WINDOW_MS : false,
    ...extra,
  };
}

/** Classe les lignes `friendships` du point de vue de `userId`. Fonction pure, testée. */
export function buildFriendGraph(rows: unknown[], userId: string): FriendGraph {
  const graph: FriendGraph = { friends: [], received: [], sent: [], blocked: [] };
  const seen = new Set<string>();
  for (const raw of rows) {
    if (!raw || typeof raw !== 'object') continue;
    const row = raw as Record<string, unknown>;
    const iAmSender = row.user_id === userId;
    if (!iAmSender && row.friend_id !== userId) continue;
    const other = iAmSender ? row.friend_profile : row.user_profile;
    const friendshipId = String(row.id ?? '');
    const status = String(row.status ?? '');
    const model = mapFriendProfile(other, { friendshipId });
    if (!model || model.id === userId || seen.has(model.id)) continue;

    if (status === 'accepted') {
      graph.friends.push({ ...model, relationshipStatus: 'accepted' });
    } else if (status === 'pending') {
      if (iAmSender) graph.sent.push({ ...model, relationshipStatus: 'pending_sent' });
      else graph.received.push({ ...model, relationshipStatus: 'pending_received' });
    } else if (status === 'blocked') {
      // Bloqué par l'autre : on ne montre rien (l'élève bloqué ne le sait pas).
      const blockedBy = row.blocked_by ? String(row.blocked_by) : userId;
      if (blockedBy === userId) graph.blocked.push({ ...model, relationshipStatus: 'blocked' });
    } else {
      continue; // declined : la ligne est supprimée, on l'ignore si elle traîne
    }
    seen.add(model.id);
  }
  const byName = (a: FriendModel, b: FriendModel) => a.name.localeCompare(b.name, 'fr');
  graph.friends.sort((a, b) => Number(b.isOnline) - Number(a.isOnline) || byName(a, b));
  return graph;
}

async function selectFriendshipRows(userId: string): Promise<unknown[] | null> {
  const sb = getSupabase();
  if (!sb) return null;
  for (const fields of [PROFILE_FIELDS, PROFILE_FIELDS_FALLBACK]) {
    const { data, error } = await sb
      .from('friendships')
      .select(`*, user_profile:user_id(${fields}), friend_profile:friend_id(${fields})`)
      .or(`user_id.eq.${userId},friend_id.eq.${userId}`);
    if (!error) return data ?? [];
    // `last_seen_at` n'existe qu'avec la migration 002 : on réessaie sans.
    if (!/last_seen_at/.test(error.message)) {
      console.warn('[amis] lecture impossible :', error.message);
      return null;
    }
  }
  return null;
}

export async function loadFriendGraph(userId: string): Promise<FriendGraph | null> {
  const rows = await selectFriendshipRows(userId);
  return rows ? buildFriendGraph(rows, userId) : null;
}

/** Recherche par tag exact d'abord, puis par début de pseudo ou de tag. */
export async function searchPlayers(query: string, excludeUserId: string | null): Promise<FriendModel[]> {
  const sb = getSupabase();
  const clean = query.trim().replace(/^#/, '').replace(/[%_,()*]/g, '');
  if (!sb || clean.length < 2) return [];
  let req = sb
    .from('profiles')
    .select(PROFILE_FIELDS_FALLBACK)
    .or(`player_tag.ilike.${clean},player_tag.ilike.%${clean}%,name.ilike.%${clean}%`)
    .eq('is_banned', false)
    .limit(8);
  if (excludeUserId) req = req.neq('id', excludeUserId);
  const { data, error } = await req;
  if (error || !data) return [];
  const upper = clean.toUpperCase();
  return data
    .map((r) => mapFriendProfile(r))
    .filter((m): m is FriendModel => m !== null)
    .sort((a, b) => Number(b.playerTag.toUpperCase() === upper) - Number(a.playerTag.toUpperCase() === upper));
}

async function findFriendship(me: string, other: string) {
  const sb = getSupabase();
  if (!sb) return null;
  const { data } = await sb
    .from('friendships')
    .select('*')
    .or(`and(user_id.eq.${me},friend_id.eq.${other}),and(user_id.eq.${other},friend_id.eq.${me})`)
    .limit(1)
    .maybeSingle();
  return (data as Record<string, unknown> | null) ?? null;
}

export async function requestFriendship(me: string, targetId: string): Promise<FriendActionStatus> {
  const sb = getSupabase();
  if (!sb) return 'login_required';
  if (me === targetId) return 'self';
  try {
    const existing = await findFriendship(me, targetId);
    if (existing) {
      const status = String(existing.status);
      if (status === 'accepted') return 'already_friend';
      if (status === 'blocked') return 'blocked';
      if (status === 'pending') {
        if (existing.user_id === me) return 'already_sent';
        // L'autre élève m'a déjà demandé : j'accepte sa demande.
        const { error } = await sb.from('friendships').update({ status: 'accepted' }).eq('id', existing.id);
        return error ? 'error' : 'added';
      }
      await sb.from('friendships').delete().eq('id', existing.id); // ancienne demande refusée
    }
    const { error } = await sb.from('friendships').insert({ user_id: me, friend_id: targetId, status: 'pending' });
    return error ? 'error' : 'request_sent';
  } catch {
    return 'error';
  }
}

export async function acceptFriendship(friendshipId: string): Promise<boolean> {
  const sb = getSupabase();
  if (!sb) return false;
  const { error } = await sb.from('friendships').update({ status: 'accepted' }).eq('id', friendshipId);
  return !error;
}

/** Refuser, annuler une demande, retirer un ami ou débloquer : la ligne disparaît. */
export async function deleteFriendship(friendshipId: string): Promise<boolean> {
  const sb = getSupabase();
  if (!sb) return false;
  const { error } = await sb.from('friendships').delete().eq('id', friendshipId);
  return !error;
}

export async function blockPlayer(me: string, targetId: string): Promise<boolean> {
  const sb = getSupabase();
  if (!sb || me === targetId) return false;
  let existing = await findFriendship(me, targetId);
  if (!existing) {
    // Les règles n'autorisent qu'une création « pending », puis l'envoyeur peut bloquer.
    const { data, error } = await sb
      .from('friendships')
      .insert({ user_id: me, friend_id: targetId, status: 'pending' })
      .select('*')
      .single();
    if (error || !data) return false;
    existing = data as Record<string, unknown>;
  }
  const { error } = await sb.from('friendships').update({ status: 'blocked' }).eq('id', existing.id);
  return !error;
}

/** Signale que l'élève est actif (pastille « en ligne » chez ses amis). Migration 002. */
export async function touchLastSeen(): Promise<void> {
  const sb = getSupabase();
  if (!sb) return;
  const { error } = await sb.rpc('touch_last_seen');
  if (error && !/touch_last_seen/.test(error.message)) console.warn('[amis] présence :', error.message);
}

/** Message affiché à l'élève après une demande d'ami. */
export function describeFriendAction(
  status: FriendActionStatus,
  name: string
): { type: 'success' | 'warning' | 'error'; message: string } {
  switch (status) {
    case 'request_sent':
      return { type: 'success', message: `Demande envoyée à ${name}. Elle apparaîtra dans ses demandes reçues.` };
    case 'added':
      return { type: 'success', message: `${name} t’avait déjà envoyé une demande : vous êtes maintenant amis.` };
    case 'already_sent':
      return { type: 'warning', message: `Ta demande à ${name} attend encore sa réponse.` };
    case 'already_friend':
      return { type: 'warning', message: `${name} fait déjà partie de tes amis.` };
    case 'self':
      return { type: 'error', message: 'Tu ne peux pas t’ajouter toi-même.' };
    case 'blocked':
      return { type: 'error', message: 'Impossible d’ajouter cet élève.' };
    case 'login_required':
      return { type: 'warning', message: 'Crée un compte ou connecte-toi pour ajouter des amis.' };
    default:
      return { type: 'error', message: 'La demande n’a pas pu être envoyée. Vérifie ta connexion et réessaie.' };
  }
}
