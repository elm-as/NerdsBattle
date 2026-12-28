import React from 'react';
import { createPortal } from 'react-dom';
import { X } from 'lucide-react';
import { useDialog } from './useDialog';

/**
 * Tiroir commun : collé en bas sur téléphone, centré dès 640 px.
 * Jamais plus haut que l'écran : le titre reste en place et le contenu défile.
 */
export const BottomSheet: React.FC<{
  isOpen: boolean;
  onClose: () => void;
  title: string;
  dark?: boolean;
  children: React.ReactNode;
}> = ({ isOpen, onClose, title, dark = false, children }) => {
  const panelRef = useDialog<HTMLElement>(isOpen, onClose);
  if (!isOpen) return null;
  return createPortal(
    <div className="fixed inset-0 z-50 flex items-end sm:items-center justify-center pt-[calc(var(--safe-top)+12px)] sm:pb-3">
      <div aria-hidden onClick={onClose} className="absolute inset-0 bg-ink/50 nb-fade" />
      <section
        ref={panelRef}
        role="dialog"
        aria-modal="true"
        aria-label={title}
        tabIndex={-1}
        className={`relative w-full max-w-[480px] max-h-full flex flex-col overflow-hidden rounded-t-[32px] sm:rounded-[32px] outline-none nb-sheet ${
          dark ? 'bg-ink text-white' : 'bg-white text-ink'
        }`}
      >
        <header className="shrink-0 px-5 pt-3 pb-3">
          <span aria-hidden className={`block sm:hidden mx-auto w-10 h-1.5 rounded-full mb-3 ${dark ? 'bg-white/20' : 'bg-line'}`} />
          <div className="flex items-center justify-between gap-3 sm:pt-2">
            <h2 className="font-display font-extrabold text-2xl leading-tight min-w-0 break-words">{title}</h2>
            <button
              type="button"
              onClick={onClose}
              aria-label="Fermer"
              className={`w-11 h-11 rounded-full flex items-center justify-center shrink-0 cursor-pointer ${
                dark ? 'bg-white/10' : 'bg-paper'
              }`}
            >
              <X className="w-4 h-4" strokeWidth={2.4} />
            </button>
          </div>
        </header>
        <div className="min-h-0 overflow-y-auto overscroll-contain px-5 pt-1 pb-[calc(var(--safe-bottom)+28px)]">{children}</div>
      </section>
    </div>,
    document.body
  );
};
