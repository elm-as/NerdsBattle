/**
 * Authentification Supabase réelle (e-mail / mot de passe, Google, mot de passe oublié)
 * et lecture/écriture du profil élève dans `profiles`.
 *
 * Les colonnes compétitives (elo, wins, losses, win_streak, total_xp, is_premium...)
 * sont protégées par le trigger serveur `protect_sensitive_profile_columns` :
 * le client n'écrit que l'identité (pseudo, classe, établissement, matières, avatar).
 */
import type { User } from '@supabase/supabase-js';
import { APP_SCHEME, isNativeApp, openExternal, publicOrigin } from '../lib/native';
import { getSupabase } from '../lib/supabaseClient';
import { generateScalablePlayerTag } from './socialRepository';
import { safeNextPath } from '../logic/elo';
import type { PlayerProfile } from '../context/AppStateContext';

export const INITIAL_ELO = 400;

export type AuthResult =
  | { ok: true; needsEmailConfirmation?: boolean }
  | { ok: false; error: string };

/** Traduit les erreurs GoTrue en messages compréhensibles par un élève. */
export function translateAuthError(raw: unknown): string {
  const msg = String((raw as { message?: string })?.message ?? raw ?? '').toLowerCase();
  if (msg.includes('invalid login credentials')) return 'E-mail ou mot de passe incorrect.';
  if (msg.includes('email not confirmed')) {
    return 'Confirme d’abord ton adresse e-mail grâce au lien reçu.';
  }
  if (msg.includes('user already registered') || msg.includes('already been registered')) {
    return 'Un compte existe déjà avec cet e-mail. Connecte-toi.';
  }
  if (msg.includes('password should be at least') || msg.includes('weak password')) {
    return 'Mot de passe trop faible : 6 caractères minimum.';
  }
  if (msg.includes('rate limit') || msg.includes('too many requests') || msg.includes('security purposes')) {
    return 'Trop de tentatives. Réessaie dans une minute.';
  }
  if (msg.includes('invalid email') || msg.includes('unable to validate email')) {
    return 'Adresse e-mail invalide.';
  }
  if (msg.includes('failed to fetch') || msg.includes('network')) {
    return 'Connexion Internet indisponible. Vérifie ton réseau.';
  }
  if (msg.includes('provider is not enabled')) return 'La connexion Google n’est pas encore activée.';
  return 'Une erreur est survenue. Réessaie.';
}

function notConfigured(): AuthResult {
  return { ok: false, error: 'Serveur indisponible : configuration Supabase manquante.' };
}

export async function signInWithPassword(email: string, password: string): Promise<AuthResult> {
  const sb = getSupabase();
  if (!sb) return notConfigured();
  const { error } = await sb.auth.signInWithPassword({ email: email.trim(), password });
  return error ? { ok: false, error: translateAuthError(error) } : { ok: true };
}

export async function signUpWithPassword(
  name: string,
  email: string,
  password: string
): Promise<AuthResult> {
  const sb = getSupabase();
  if (!sb) return notConfigured();
  const { data, error } = await sb.auth.signUp({
    email: email.trim(),
    password,
    options: {
      data: { name: name.trim() },
      emailRedirectTo: `${publicOrigin()}/onboarding`,
    },
  });
  if (error) return { ok: false, error: translateAuthError(error) };
  // Supabase renvoie un utilisateur sans identité quand l'e-mail existe déjà (anti-énumération).
  if (data.user && Array.isArray(data.user.identities) && data.user.identities.length === 0) {
    return { ok: false, error: 'Un compte existe déjà avec cet e-mail. Connecte-toi.' };
  }
  return { ok: true, needsEmailConfirmation: !data.session };
}

export async function signInWithGoogle(nextPath = '/'): Promise<AuthResult> {
  const sb = getSupabase();
  if (!sb) return notConfigured();
  const safeNext = safeNextPath(nextPath);
  if (isNativeApp) {
    // Google refuse les connexions dans une vue intégrée : on passe par le navigateur
    // du téléphone, qui rouvre l'app sur ce lien (voir NativeBridge).
    const { data, error } = await sb.auth.signInWithOAuth({
      provider: 'google',
      options: {
        redirectTo: `${APP_SCHEME}://auth-callback?next=${encodeURIComponent(safeNext)}`,
        skipBrowserRedirect: true,
      },
    });
    if (error || !data?.url) return { ok: false, error: error ? translateAuthError(error) : 'Connexion Google indisponible.' };
    await openExternal(data.url);
    return { ok: true };
  }
  const { error } = await sb.auth.signInWithOAuth({
    provider: 'google',
    options: { redirectTo: `${window.location.origin}${safeNext}` },
  });
  return error ? { ok: false, error: translateAuthError(error) } : { ok: true };
}

export async function sendPasswordReset(email: string): Promise<AuthResult> {
  const sb = getSupabase();
  if (!sb) return notConfigured();
  const { error } = await sb.auth.resetPasswordForEmail(email.trim(), {
    redirectTo: `${publicOrigin()}/sign-in?mode=reset`,
  });
  return error ? { ok: false, error: translateAuthError(error) } : { ok: true };
}

export async function updatePassword(password: string): Promise<AuthResult> {
  const sb = getSupabase();
  if (!sb) return notConfigured();
  const { error } = await sb.auth.updateUser({ password });
  return error ? { ok: false, error: translateAuthError(error) } : { ok: true };
}

export async function signOutEverywhere(): Promise<void> {
  await getSupabase()?.auth.signOut();
}

// ---------------------------------------------------------------------------
// Profil
// ---------------------------------------------------------------------------

function displayNameFor(user: User): string {
  const meta = (user.user_metadata ?? {}) as Record<string, unknown>;
  const fromMeta = String(meta.name ?? meta.full_name ?? '').trim();
  if (fromMeta) return fromMeta.slice(0, 40);
  const local = (user.email ?? 'Élève').split('@')[0].replace(/[._-]+/g, ' ').trim();
  return (local.charAt(0).toUpperCase() + local.slice(1)).slice(0, 40) || 'Élève';
}

/** Ligne `profiles` → profil de l'app. Profil complet = classe + au moins une matière. */
export function mapProfileRow(row: Record<string, unknown>, user: User): PlayerProfile {
  const num = (v: unknown, fallback: number) => (Number.isFinite(Number(v)) && v !== null ? Number(v) : fallback);
  const subjects = Array.isArray(row.subjects)
    ? (row.subjects as unknown[]).map(String).filter(Boolean)
    : [];
  const levelId = typeof row.level_id === 'string' ? row.level_id : '';
  return {
    id: user.id,
    name: String(row.name ?? '').trim() || displayNameFor(user),
    email: user.email ?? '',
    elo: num(row.elo, INITIAL_ELO),
    levelId: levelId || 'terminale-c',
    playerTag: String(row.player_tag ?? '').trim() || generateScalablePlayerTag(),
    schoolName: String(row.school_name ?? '').trim() || 'Non renseigné',
    subjects: subjects.length ? subjects : ['maths'],
    wins: num(row.wins, 0),
    losses: num(row.losses, 0),
    winStreak: num(row.win_streak, 0),
    totalXp: num(row.total_xp, 0),
    avatarUrl: typeof row.avatar_url === 'string' && row.avatar_url ? row.avatar_url : undefined,
    isProfileCompleted: Boolean(levelId) && subjects.length > 0,
    streakGoal: readGoal(row.retention_data),
    isPremium: row.is_premium === true,
    lastChestDay: readText((row.retention_data as Record<string, unknown> | null)?.lastChestDate),
  };
}

function readText(value: unknown): string | undefined {
  return typeof value === 'string' && value ? value : undefined;
}

function readGoal(retention: unknown): 3 | 5 | 7 | undefined {
  const goal = Number((retention as Record<string, unknown> | null)?.streakGoal);
  return goal === 3 || goal === 5 || goal === 7 ? goal : undefined;
}

export type CheckoutResult =
  | { kind: 'redirect'; url: string }
  | { kind: 'already' }
  | { kind: 'error'; message: string };

/** Démarre le paiement SasPay du pass sans publicité (fonction premium-checkout). */
export async function startPremiumCheckout(returnUrl: string): Promise<CheckoutResult> {
  const sb = getSupabase();
  if (!sb) return { kind: 'error', message: 'Paiement indisponible hors connexion.' };
  const { data, error } = await sb.functions.invoke('premium-checkout', { body: { returnUrl } });
  if (error) {
    let message = 'Le paiement n’a pas pu démarrer. Réessaie dans un instant.';
    try {
      const body = await (error as { context?: Response }).context?.json();
      if (body?.error) message = String(body.error);
    } catch { /* message par défaut */ }
    return { kind: 'error', message };
  }
  if (data?.alreadyPremium) return { kind: 'already' };
  if (typeof data?.checkoutUrl === 'string') return { kind: 'redirect', url: data.checkoutUrl };
  return { kind: 'error', message: 'Réponse inattendue du paiement.' };
}

/** Relit le statut premium du compte (après le retour de SasPay). */
export async function fetchServerPremium(): Promise<boolean> {
  const sb = getSupabase();
  if (!sb) return false;
  // Le serveur revérifie auprès de SasPay l'état réel du paiement, webhook reçu ou non.
  const { data, error } = await sb.functions.invoke('premium-checkout', { body: { verify: true } });
  if (error) return false;
  return data?.isPremium === true || data?.alreadyPremium === true;
}

/** Enregistre l'objectif de série sur le compte (3, 5 ou 7 jours). */
export async function saveServerStreakGoal(goal: 3 | 5 | 7): Promise<boolean> {
  const sb = getSupabase();
  if (!sb) return false;
  const { error } = await sb.rpc('set_streak_goal', { p_goal: goal });
  if (error) console.warn('[série] objectif non enregistré :', error.message);
  return !error;
}

/**
 * Lit le profil du compte connecté ; le crée s'il n'existe pas encore
 * (compte Google, ou base sans trigger de création). Seuls des champs non protégés sont insérés.
 * `null` : serveur injoignable. Ne jamais le remplacer par un profil vide, l'élève croirait
 * avoir perdu son Elo.
 */
export async function loadOrCreateProfile(user: User): Promise<PlayerProfile | null> {
  const sb = getSupabase();
  if (!sb) return null;

  const read = async () => {
    // Le profil complet n'est lisible que par get_my_profile (migration 010).
    const rpc = await sb.rpc('get_my_profile');
    if (!rpc.error) return (rpc.data ?? null) as Record<string, unknown> | null;
    const { data, error } = await sb.from('profiles').select('*').eq('id', user.id).maybeSingle();
    if (error) throw error;
    return data as Record<string, unknown> | null;
  };

  try {
    let row = await read();
    if (!row) {
      const { error } = await sb
        .from('profiles')
        .upsert(
          { id: user.id, name: displayNameFor(user), player_tag: generateScalablePlayerTag() },
          { onConflict: 'id', ignoreDuplicates: true }
        );
      if (error) console.warn('[auth] création du profil impossible :', error.message);
      row = await read();
    }
    return row ? mapProfileRow(row, user) : null;
  } catch (error) {
    console.warn('[auth] lecture du profil impossible :', (error as Error).message);
    return null;
  }
}

export type ProfilePatch = Partial<{
  name: string;
  level_id: string;
  school_name: string;
  subjects: string[];
  avatar_url: string | null;
}>;

/** Met à jour les champs d'identité du profil (jamais les statistiques). */
export async function updateOwnProfile(userId: string, patch: ProfilePatch): Promise<boolean> {
  const sb = getSupabase();
  if (!sb) return false;
  const { error } = await sb
    .from('profiles')
    .update({ ...patch, updated_at: new Date().toISOString() })
    .eq('id', userId);
  if (error) {
    console.warn('[auth] mise à jour du profil refusée :', error.message);
    return false;
  }
  return true;
}

/**
 * Supprime définitivement le compte : photo de profil, puis toutes les données
 * (la base efface en cascade amis, duels, historique, commandes), puis la session.
 */
export async function deleteOwnAccount(userId: string): Promise<AuthResult> {
  const sb = getSupabase();
  if (!sb) return notConfigured();
  try {
    const bucket = sb.storage.from('avatars');
    const { data: files } = await bucket.list(userId);
    if (files && files.length > 0) await bucket.remove(files.map((f) => `${userId}/${f.name}`));
  } catch {
    // pas de photo, ou stockage indisponible : la suppression du compte continue
  }
  const { error } = await sb.rpc('delete_user_account');
  if (error) return { ok: false, error: 'La suppression a échoué. Réessaie dans un instant.' };
  await sb.auth.signOut({ scope: 'local' }).catch(() => {});
  return { ok: true };
}
