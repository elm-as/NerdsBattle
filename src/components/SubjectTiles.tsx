import React, { useEffect, useRef } from 'react';
import type { SubjectModel } from '../data/curriculum';
import { haptic } from '../lib/haptics';
import { handleArrowKeys } from '../lib/roving';
import { SubjectArt } from './SubjectArt';

/** Choix de la matière : une étagère d'objets à faire défiler du pouce. */
export const SubjectTiles: React.FC<{
  subjects: SubjectModel[];
  activeId: string | undefined;
  onSelect: (id: string) => void;
  label: string;
}> = ({ subjects, activeId, onSelect, label }) => {
  const activeRef = useRef<HTMLButtonElement>(null);
  // La matière choisie reste visible, même si elle est au bout de l'étagère.
  useEffect(() => {
    const tile = activeRef.current;
    const shelf = tile?.parentElement;
    if (tile && shelf) shelf.scrollLeft = tile.offsetLeft - (shelf.clientWidth - tile.clientWidth) / 2;
  }, [activeId, subjects.length]);

  return (
    <div className="relative flex gap-2.5 overflow-x-auto -mx-4 px-4 sm:-mx-6 sm:px-6 lg:mx-0 lg:px-1 lg:flex-wrap py-1 nb-noscroll" role="radiogroup" aria-label={label} onKeyDown={handleArrowKeys}>
      {subjects.map((s, i) => {
        const on = s.id === activeId;
        const reachable = on || (i === 0 && !subjects.some((x) => x.id === activeId));
        return (
          <button
            key={s.id}
            ref={on ? activeRef : undefined}
            type="button"
            role="radio"
            aria-checked={on}
            tabIndex={reachable ? 0 : -1}
            onClick={() => {
              haptic('light');
              onSelect(s.id);
            }}
            className={`shrink-0 w-[104px] h-[116px] px-1.5 pt-2.5 pb-2 rounded-[22px] flex flex-col items-center justify-between cursor-pointer transition-[background-color,box-shadow,transform] active:scale-95 ${
              on ? 'bg-white ring-[3px] ring-brand' : 'bg-white'
            }`}
          >
            <SubjectArt subjectId={s.id} size={62} className={`transition-transform duration-200 ${on ? 'scale-110' : ''}`} />
            <span className={`w-full text-[13px] leading-tight text-center ${on ? 'font-bold text-brand-dark' : 'font-semibold text-muted-dark'}`}>
              {s.shortName}
            </span>
          </button>
        );
      })}
    </div>
  );
};
