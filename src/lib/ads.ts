// Publicité plein écran, uniquement dans l'app Android et jamais pour le pass.
// Règles volontairement sobres : entre deux duels seulement, au plus une pub
// tous les 3 duels, et jamais moins de 5 minutes après la précédente.
import { isNativeApp, PUBLIC_WEB_URL } from './native';

/** Bloc interstitiel « Entre deux duels » de NerdsBattle (public). */
const NERDSBATTLE_INTERSTITIAL_ID = 'ca-app-pub-1716735593184433/9783009608';
/** Identifiant de test officiel de Google, utilisé pendant le développement. */
const TEST_INTERSTITIAL_ID = 'ca-app-pub-3940256099942544/1033173712';
const env = (import.meta as unknown as { env?: Record<string, string | boolean> }).env;
// Pubs de test en développement ou si VITE_ADMOB_TEST=1 : on ne clique jamais sur ses propres vraies pubs.
const USE_TEST_ADS = env?.DEV === true || env?.VITE_ADMOB_TEST === '1';
const INTERSTITIAL_ID = USE_TEST_ADS ? TEST_INTERSTITIAL_ID : NERDSBATTLE_INTERSTITIAL_ID;
const IS_TESTING = INTERSTITIAL_ID === TEST_INTERSTITIAL_ID;

export const DUELS_BETWEEN_ADS = 3;
const MIN_GAP_MS = 5 * 60 * 1000;
const LAST_AD_KEY = 'nb-last-ad-at';

let ready: Promise<boolean> | null = null;
let loaded = false;

/** Initialise AdMob une seule fois (consentement compris) et précharge une pub. */
export function initAds(): Promise<boolean> {
  if (!isNativeApp) return Promise.resolve(false);
  if (ready) return ready;
  ready = (async () => {
    try {
      const { AdMob, MaxAdContentRating, AdmobConsentStatus } = await import('@capacitor-community/admob');
      await AdMob.initialize({
        initializeForTesting: IS_TESTING,
        // Public scolaire, dont des élèves de moins de 13 ans : règles « Familles » de Google.
        // Pubs adaptées aux enfants, non personnalisées, contenu tous publics seulement.
        tagForChildDirectedTreatment: true,
        tagForUnderAgeOfConsent: true,
        maxAdContentRating: MaxAdContentRating.General,
      });
      try {
        const consent = await AdMob.requestConsentInfo({ tagForUnderAgeOfConsent: true });
        if (consent.isConsentFormAvailable && consent.status === AdmobConsentStatus.REQUIRED) {
          await AdMob.showConsentForm();
        }
      } catch {
        /* Le formulaire de consentement n'est demandé que dans certains pays. */
      }
      void preload();
      return true;
    } catch (error) {
      console.warn('[ads] AdMob indisponible :', (error as Error).message);
      return false;
    }
  })();
  return ready;
}

// Échecs de chargement d'affilée qui ressemblent à un bloqueur (réseau ou erreur interne).
// « Aucune pub disponible » (code 3) n'est pas un blocage : il ne compte pas.
let blockLikeFailures = 0;
const BLOCK_LIKE_CODES = new Set(['0', '2']);

async function preload(): Promise<boolean> {
  if (loaded) return true;
  try {
    const { AdMob } = await import('@capacitor-community/admob');
    await AdMob.prepareInterstitial({ adId: INTERSTITIAL_ID, isTesting: IS_TESTING });
    loaded = true;
    blockLikeFailures = 0;
  } catch (error) {
    loaded = false;
    const code = String((error as { code?: unknown })?.code ?? '');
    const message = String((error as Error)?.message ?? '').toLowerCase();
    const looksBlocked = BLOCK_LIKE_CODES.has(code) || /network|internal|unable to resolve|dns/.test(message);
    blockLikeFailures = looksBlocked ? blockLikeFailures + 1 : 0;
  }
  return loaded;
}

/** Internet fonctionne-t-il ? Sert à ne pas accuser de blocage quelqu'un qui est hors ligne. */
async function internetWorks(): Promise<boolean> {
  if (globalThis.navigator?.onLine === false) return false;
  try {
    const ctrl = new AbortController();
    const timer = setTimeout(() => ctrl.abort(), 5000);
    await fetch(`${PUBLIC_WEB_URL}/favicon.svg?ping=${Date.now()}`, { method: 'HEAD', cache: 'no-store', signal: ctrl.signal });
    clearTimeout(timer);
    return true;
  } catch {
    return false;
  }
}

/** Vrai quand les pubs semblent bloquées (bloqueur ou DNS filtrant) alors qu'internet marche. */
export async function adsLookBlocked(): Promise<boolean> {
  if (!isNativeApp || loaded || blockLikeFailures < 2) return false;
  return internetWorks();
}

/** Bouton « Recharger » : réessaie de charger une pub. Rend vrai si elle est prête. */
export async function retryAds(): Promise<boolean> {
  if (!(await initAds())) return false;
  loaded = false;
  return preload();
}

/** Vrai si une pub peut passer maintenant d'après les règles de fréquence. */
export function adIsDue(duelsSinceLastAd: number, isPremium: boolean, now = Date.now()): boolean {
  if (!isNativeApp || isPremium) return false;
  if (duelsSinceLastAd < DUELS_BETWEEN_ADS) return false;
  const last = Number(globalThis.localStorage?.getItem(LAST_AD_KEY) ?? 0);
  return !Number.isFinite(last) || now - last >= MIN_GAP_MS;
}

/**
 * Montre la pub si elle est prête. Rend vrai si une pub a été affichée, et ne
 * rend la main qu'une fois la pub fermée. Ne bloque jamais plus de 60 s.
 */
export async function showInterstitialIfReady(): Promise<boolean> {
  if (!(await initAds())) return false;
  if (!loaded && !(await preload())) return false;
  const { AdMob, InterstitialAdPluginEvents } = await import('@capacitor-community/admob');
  return new Promise<boolean>((resolve) => {
    const handles: Array<{ remove: () => Promise<void> }> = [];
    let done = false;
    const finish = (shown: boolean) => {
      if (done) return;
      done = true;
      handles.forEach((h) => void h.remove());
      loaded = false;
      if (shown) globalThis.localStorage?.setItem(LAST_AD_KEY, String(Date.now()));
      void preload();
      resolve(shown);
    };
    void (async () => {
      handles.push(await AdMob.addListener(InterstitialAdPluginEvents.Dismissed, () => finish(true)));
      handles.push(await AdMob.addListener(InterstitialAdPluginEvents.FailedToShow, () => finish(false)));
      setTimeout(() => finish(true), 60_000);
      try {
        await AdMob.showInterstitial();
      } catch {
        finish(false);
      }
    })();
  });
}
