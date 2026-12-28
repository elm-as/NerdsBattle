import type { KeyboardEvent } from 'react';

const NEXT = ['ArrowRight', 'ArrowDown'];
const PREVIOUS = ['ArrowLeft', 'ArrowUp'];

/** Flèches du clavier dans un groupe de boutons radio ou d'onglets (à poser sur le conteneur). */
export function handleArrowKeys(e: KeyboardEvent<HTMLElement>): void {
  const step = NEXT.includes(e.key) ? 1 : PREVIOUS.includes(e.key) ? -1 : 0;
  if (step === 0) return;
  const items = [...e.currentTarget.querySelectorAll<HTMLElement>('[role="radio"], [role="tab"]')];
  const current = items.indexOf(document.activeElement as HTMLElement);
  if (current < 0) return;
  e.preventDefault();
  const target = items[(current + step + items.length) % items.length];
  target.focus();
  target.click();
}
