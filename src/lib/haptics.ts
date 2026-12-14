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
  // Le navigateur refuse la vibration tant que l'élève n'a pas touché la page.
  const activation = (navigator as Navigator & { userActivation?: { hasBeenActive: boolean } }).userActivation;
  if (activation && !activation.hasBeenActive) return;
  try {
    navigator.vibrate?.(PATTERNS[level] as number | number[]);
  } catch {
    // certains navigateurs refusent la vibration sans geste de l'utilisateur
  }
}
