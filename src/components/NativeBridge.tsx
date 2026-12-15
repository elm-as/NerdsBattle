import { useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAppState } from '../context/AppStateContext';
import { getSupabase } from '../lib/supabaseClient';
import { closeExternal, isNativeApp } from '../lib/native';
import { initAds } from '../lib/ads';

/**
 * Lien entre l'app native et le navigateur du téléphone :
 * retour de Google, retour de SasPay et bouton retour d'Android.
 * Ne fait rien sur le web.
 */
export function NativeBridge() {
  const navigate = useNavigate();
  const { verifyPremiumPayment } = useAppState();

  useEffect(() => {
    if (!isNativeApp) return;
    void initAds();
    let removed = false;
    const cleanups: Array<() => void> = [];

    void (async () => {
      const { App } = await import('@capacitor/app');

      const urlHandle = await App.addListener('appUrlOpen', async ({ url }) => {
        const link = new URL(url);
        const host = link.host || link.pathname.replace(/^\/+/, '').split('/')[0];

        if (host === 'auth-callback') {
          await closeExternal();
          const code = link.searchParams.get('code');
          const next = link.searchParams.get('next') || '/';
          const sb = getSupabase();
          if (code && sb) {
            const { error } = await sb.auth.exchangeCodeForSession(code);
            if (error) console.warn('[app] connexion Google refusée :', error.message);
          }
          navigate(next.startsWith('/') ? next : '/', { replace: true });
          return;
        }

        if (host === 'paiement') {
          await closeExternal();
          const order = link.searchParams.get('paiement') ?? '1';
          navigate(`/profile?paiement=${encodeURIComponent(order)}`, { replace: true });
          verifyPremiumPayment();
        }
      });
      cleanups.push(() => void urlHandle.remove());

      // Fermer l'onglet de paiement sans revenir par le lien : on revérifie quand même.
      const { Browser } = await import('@capacitor/browser');
      const browserHandle = await Browser.addListener('browserFinished', () => {
        if (window.location.pathname.startsWith('/profile')) verifyPremiumPayment();
      });
      cleanups.push(() => void browserHandle.remove());

      const backHandle = await App.addListener('backButton', ({ canGoBack }) => {
        if (canGoBack && window.location.pathname !== '/') window.history.back();
        else void App.minimizeApp();
      });
      cleanups.push(() => void backHandle.remove());

      try {
        const { StatusBar, Style } = await import('@capacitor/status-bar');
        await StatusBar.setStyle({ style: Style.Light });
        await StatusBar.setBackgroundColor({ color: '#F3F2F8' });
      } catch {
        // barre d'état non réglable sur cet appareil
      }

      if (removed) cleanups.forEach((c) => c());
    })();

    return () => {
      removed = true;
      cleanups.forEach((c) => c());
    };
  }, [navigate, verifyPremiumPayment]);

  return null;
}
