import { Capacitor } from '@capacitor/core';

/** Vrai dans l'app Android ou iOS, faux dans le navigateur. */
export const isNativeApp = Capacitor.isNativePlatform();

/** Schéma qui rouvre l'app depuis le navigateur du téléphone. */
export const APP_SCHEME = 'com.nerdsbattle.app';

/** Adresse publique du site : les liens envoyés par e-mail et SasPay y ramènent. */
export const PUBLIC_WEB_URL = (
  ((import.meta as unknown as { env?: Record<string, string | undefined> }).env?.VITE_PUBLIC_URL) ||
  'https://nerdsbattle.netlify.app'
).replace(/\/$/, '');

/** Origine à donner aux liens qui sortent de l'app (e-mails, paiement). */
export function publicOrigin(): string {
  return isNativeApp ? PUBLIC_WEB_URL : window.location.origin;
}

/** Ouvre une page externe : onglet du navigateur dans l'app, navigation normale sur le web. */
export async function openExternal(url: string): Promise<void> {
  if (!isNativeApp) {
    window.location.assign(url);
    return;
  }
  const { Browser } = await import('@capacitor/browser');
  await Browser.open({ url, presentationStyle: 'popover' });
}

export async function closeExternal(): Promise<void> {
  if (!isNativeApp) return;
  try {
    const { Browser } = await import('@capacitor/browser');
    await Browser.close();
  } catch {
    // déjà fermé
  }
}
