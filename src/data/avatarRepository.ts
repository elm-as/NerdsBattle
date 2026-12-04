/**
 * Photos de profil : envoyées dans le bucket Supabase `avatars`, dans le dossier de l'élève
 * (`<id>/photo-<horodatage>.jpg`). Le profil ne garde que l'adresse publique de l'image.
 */
import { getSupabase } from '../lib/supabaseClient';

export function dataUrlToBlob(dataUrl: string): Blob | null {
  const match = /^data:([^;,]+);base64,(.*)$/.exec(dataUrl);
  if (!match) return null;
  const binary = atob(match[2]);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return new Blob([bytes], { type: match[1] });
}

/** Renvoie l'adresse publique de la photo, ou `null` si l'envoi a échoué. */
export async function uploadProfilePhoto(userId: string, dataUrl: string): Promise<string | null> {
  const sb = getSupabase();
  const blob = dataUrlToBlob(dataUrl);
  if (!sb || !blob) return null;
  const bucket = sb.storage.from('avatars');
  const path = `${userId}/photo-${Date.now()}.jpg`;
  const { error } = await bucket.upload(path, blob, { contentType: 'image/jpeg', cacheControl: '31536000' });
  if (error) {
    console.warn('[photo] envoi impossible :', error.message);
    return null;
  }
  // Les anciennes photos de l'élève ne servent plus.
  const { data: old } = await bucket.list(userId, { limit: 50 });
  const stale = (old ?? []).map((o) => `${userId}/${o.name}`).filter((p) => p !== path);
  if (stale.length) void bucket.remove(stale);
  return bucket.getPublicUrl(path).data.publicUrl;
}
