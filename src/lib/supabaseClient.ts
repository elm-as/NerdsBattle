import { createClient, type SupabaseClient } from '@supabase/supabase-js';

let client: SupabaseClient | null | undefined;

function readEnv(): Record<string, string | undefined> {
  return ((import.meta as unknown as { env?: Record<string, string | undefined> }).env ?? {});
}

/** Client Supabase unique (session persistée, PKCE pour Google) ; `null` sans configuration. */
export function getSupabase(): SupabaseClient | null {
  if (client !== undefined) return client;
  const env = readEnv();
  const url = env.VITE_SUPABASE_URL?.trim();
  const anonKey = env.VITE_SUPABASE_ANON_KEY?.trim();
  client =
    url && anonKey
      ? createClient(url, anonKey, {
          auth: {
            persistSession: true,
            autoRefreshToken: true,
            detectSessionInUrl: true,
            flowType: 'pkce',
          },
        })
      : null;
  return client;
}

/** Vrai tant que l'URL contient un retour OAuth / lien e-mail pas encore échangé. */
export function hasPendingAuthRedirect(): boolean {
  if (typeof window === 'undefined') return false;
  return /[?&]code=/.test(window.location.search) || /access_token=|error_description=/.test(window.location.hash);
}
