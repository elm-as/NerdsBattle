import { useEffect, useRef, type RefObject } from 'react';

const FOCUSABLE = 'a[href], button:not(:disabled), input:not(:disabled):not([type="hidden"]), select, textarea, [tabindex]:not([tabindex="-1"])';

/** Fenêtres ouvertes, de la plus ancienne à la plus récente : seule la dernière répond au clavier. */
const openDialogs: HTMLElement[] = [];

function lockPage() {
  const root = document.documentElement;
  const scrollbar = window.innerWidth - root.clientWidth;
  root.style.overflow = 'hidden';
  document.body.style.paddingRight = scrollbar > 0 ? `${scrollbar}px` : '';
}

function unlockPage() {
  document.documentElement.style.overflow = '';
  document.body.style.paddingRight = '';
}

/**
 * Comportement commun à toutes les fenêtres : Échap ferme, Tab reste dedans, la page derrière
 * ne défile plus, et le focus revient au bouton d'origine à la fermeture.
 */
export function useDialog<T extends HTMLElement>(isOpen: boolean, onClose: () => void): RefObject<T | null> {
  const ref = useRef<T>(null);
  const closeRef = useRef(onClose);
  closeRef.current = onClose;

  useEffect(() => {
    const panel = ref.current;
    if (!isOpen || !panel) return;
    const opener = document.activeElement as HTMLElement | null;
    openDialogs.push(panel);
    if (openDialogs.length === 1) lockPage();
    // Un champ avec `autoFocus` garde le focus ; sinon la fenêtre elle-même, pour le lecteur d'écran.
    if (!panel.contains(opener)) panel.focus({ preventScroll: true });

    const onKey = (e: KeyboardEvent) => {
      if (openDialogs[openDialogs.length - 1] !== panel) return;
      if (e.key === 'Escape') {
        e.stopPropagation();
        closeRef.current();
        return;
      }
      if (e.key !== 'Tab') return;
      const items = [...panel.querySelectorAll<HTMLElement>(FOCUSABLE)].filter((el) => el.offsetParent !== null);
      if (items.length === 0) {
        e.preventDefault();
        return;
      }
      const first = items[0];
      const last = items[items.length - 1];
      const active = document.activeElement;
      if (!panel.contains(active) || (e.shiftKey && (active === first || active === panel))) {
        e.preventDefault();
        (e.shiftKey ? last : first).focus();
      } else if (!e.shiftKey && active === last) {
        e.preventDefault();
        first.focus();
      }
    };
    document.addEventListener('keydown', onKey);
    return () => {
      document.removeEventListener('keydown', onKey);
      openDialogs.splice(openDialogs.indexOf(panel), 1);
      if (openDialogs.length === 0) unlockPage();
      if (opener?.isConnected && !panel.contains(opener)) opener.focus({ preventScroll: true });
    };
  }, [isOpen]);

  return ref;
}
