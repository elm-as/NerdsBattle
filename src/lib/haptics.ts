import { isNativeApp } from './native';
/**
 * Retour haptique dosé : léger pour les gestes fréquents,
 * moyen pour une validation, fort pour un moment rare.
 * Sans effet sur les appareils qui ne vibrent pas.
 */
const PATTERNS = {
  light: 8,
  medium: 18,
  strong: [20, 40, 30],
} as const;

export function haptic(level: keyof typeof PATTERNS = 'light'): void {
  // Dans l'app native : vrai moteur haptique du téléphone.
  if (isNativeApp) {
    void import('@capacitor/haptics').then(({ Haptics, ImpactStyle, NotificationType }) => {
      if (level === 'strong') void Haptics.notification({ type: NotificationType.Success });
      else void Haptics.impact({ style: level === 'medium' ? ImpactStyle.Medium : ImpactStyle.Light });
    });
    return;
  }
  // Le navigateur refuse la vibration tant que l'élève n'a pas touché la page.
  const activation = (navigator as Navigator & { userActivation?: { hasBeenActive: boolean } }).userActivation;
  if (activation && !activation.hasBeenActive) return;
  try {
    navigator.vibrate?.(PATTERNS[level] as number | number[]);
  } catch {
    // certains navigateurs refusent la vibration sans geste de l'utilisateur
  }
}
