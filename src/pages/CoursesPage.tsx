import 'katex/dist/katex.min.css';
import React, { useMemo, useState } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import { ChevronDown, Clock, RotateCcw, Search, Swords, X } from 'lucide-react';
import { useAppState } from '../context/AppStateContext';
import { getSubjectsForLevel } from '../data/curriculum';
import { AcademicLevelRules } from '../logic/elo';
import { MathText } from '../components/MathText';
import { Delaty } from '../components/Delaty';
import { SubjectTiles } from '../components/SubjectTiles';
import { filterCoursesForClassAndSubject, useCatalog } from '../data/syllabusRepository';
import { haptic } from '../lib/haptics';

const CLASSES = [
  'terminale-c', 'terminale-d', 'terminale-a',
  'premiere-c', 'premiere-d', 'premiere-a',
  'seconde-c', 'seconde-a',
  'troisieme', 'quatrieme', 'cinquieme', 'sixieme',
];

/** Retire accents et majuscules pour une recherche tolérante. */
function normalize(text: string): string {
  return text.normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase();
}

export const CoursesPage: React.FC = () => {
  const navigate = useNavigate();
  const [params, setParams] = useSearchParams();
  const { profile } = useAppState();

  const myLevel = profile?.levelId ?? 'terminale-c';
  const levelId = params.get('level') ?? myLevel;
  const isMyClass = levelId === myLevel;

  const catalog = useCatalog(levelId);
  const subjects = useMemo(
    () => getSubjectsForLevel(levelId).filter((s) => filterCoursesForClassAndSubject(catalog.courses, levelId, s.id).length > 0),
    [levelId, catalog.courses]
  );
  const [subjectId, setSubjectId] = useState<string | null>(null);
  const activeSubject = subjects.find((s) => s.id === subjectId) ?? subjects[0] ?? null;
  const [query, setQuery] = useState('');

  const courses = useMemo(() => {
    const q = normalize(query.trim());
    if (q) {
      // La recherche porte sur toutes les matières de la classe.
      return subjects.flatMap((s) =>
        filterCoursesForClassAndSubject(catalog.courses, levelId, s.id)
          .filter((c) => normalize(`${c.title} ${c.summary}`).includes(q))
          .map((c) => ({ course: c, subject: s.shortName }))
      );
    }
    if (!activeSubject) return [];
    return filterCoursesForClassAndSubject(catalog.courses, levelId, activeSubject.id).map((c) => ({
      course: c,
      subject: activeSubject.shortName,
    }));
  }, [query, subjects, activeSubject, levelId, catalog.courses]);

  const changeLevel = (next: string) => {
    haptic('light');
    setSubjectId(null);
    if (next === myLevel) params.delete('level');
    else params.set('level', next);
    params.delete('view');
    setParams(params, { replace: true });
  };

  return (
    <div className="space-y-4">
      <div className="flex items-center justify-between gap-3">
        <h1 className="font-display font-extrabold text-3xl">Cours</h1>
        <label className="relative min-w-0">
          <span className="sr-only">Classe</span>
          <select
            value={levelId}
            onChange={(e) => changeLevel(e.target.value)}
            className="appearance-none w-full truncate h-11 pl-4 pr-9 rounded-full bg-white text-sm font-semibold cursor-pointer outline-none focus:ring-2 focus:ring-brand"
          >
            {[myLevel, ...CLASSES.filter((c) => c !== myLevel)].map((c) => (
              <option key={c} value={c}>
                {AcademicLevelRules.formatLevelName(c)}
                {c === myLevel ? ' (ma classe)' : ''}
              </option>
            ))}
          </select>
          <ChevronDown className="w-4 h-4 absolute right-3 top-3.5 pointer-events-none text-muted" />
        </label>
      </div>

      {!isMyClass && (
        <div className="rounded-2xl bg-brand-soft text-brand-dark px-4 py-3 text-sm flex items-center justify-between gap-3">
          <span>Tu consultes les cours de {AcademicLevelRules.formatLevelName(levelId)}.</span>
          <button type="button" onClick={() => changeLevel(myLevel)} className="font-bold cursor-pointer shrink-0">
            Ma classe
          </button>
        </div>
      )}

      <label className="h-12 rounded-2xl bg-white flex items-center gap-2.5 px-4 focus-within:ring-2 focus-within:ring-brand">
        <Search className="w-[18px] h-[18px] text-muted shrink-0" />
        <input
          value={query}
          onChange={(e) => setQuery(e.target.value)}
          placeholder="Chercher un chapitre"
          aria-label="Chercher un chapitre"
          className="flex-1 min-w-0 h-full bg-transparent outline-none text-[15px]"
        />
        {query && (
          <button type="button" onClick={() => setQuery('')} aria-label="Effacer la recherche" className="w-8 h-8 -mr-2 flex items-center justify-center cursor-pointer">
            <X className="w-4 h-4 text-muted" />
          </button>
        )}
      </label>

      {!query && subjects.length > 0 && (
        <SubjectTiles subjects={subjects} activeId={activeSubject?.id} onSelect={setSubjectId} label="Matière" />
      )}
      {/* Même hauteur que les matières : la liste ne saute pas quand elles arrivent. */}
      {catalog.loading && (
        <div aria-hidden className="flex gap-2.5 py-1 overflow-hidden">
          {[0, 1, 2].map((i) => (
            <div key={i} className="shrink-0 w-[104px] h-[116px] rounded-[22px] bg-white animate-pulse" />
          ))}
        </div>
      )}

      {catalog.failed ? (
        <div className="nb-card p-6 flex flex-col items-center text-center gap-3">
          <Delaty size={120} pose="cherche" />
          <p className="font-display font-extrabold text-xl">Les cours n’arrivent pas</p>
          <p className="text-sm text-muted max-w-xs">Vérifie ton réseau, puis réessaie.</p>
          <button type="button" onClick={catalog.reload} className="nb-btn nb-btn-primary w-full">
            <RotateCcw className="w-4 h-4" /> Réessayer
          </button>
        </div>
      ) : catalog.loading ? (
        <ul className="grid grid-cols-1 gap-2 lg:grid-cols-2" aria-label="Chargement des cours">
          {[0, 1, 2].map((i) => (
            <li key={i} className="h-[84px] rounded-[20px] bg-white animate-pulse" />
          ))}
        </ul>
      ) : courses.length === 0 ? (
        <div className="nb-card p-6 flex flex-col items-center text-center gap-2">
          <Delaty size={120} pose="cherche" />
          <p className="font-bold">{query ? 'Aucun chapitre trouvé' : 'Pas encore de cours ici'}</p>
          <p className="text-sm text-muted max-w-xs">
            {query
              ? `Rien pour « ${query} ». Essaie un mot plus court, comme « suite » ou « dérivée ».`
              : 'Les cours de cette classe arrivent bientôt. Choisis une autre classe en haut.'}
          </p>
        </div>
      ) : (
        <ul className="grid grid-cols-1 gap-2 lg:grid-cols-2">
          {!query && activeSubject && (
            <li className="lg:col-span-2 px-1 pt-1 text-sm text-muted">
              {activeSubject.name} · {courses.length} chapitre{courses.length > 1 ? 's' : ''}
            </li>
          )}
          {courses.map(({ course, subject }, i) => (
            <li key={course.slug} className="nb-card flex max-[260px]:flex-col max-[260px]:items-stretch max-[260px]:p-2 items-center gap-3 pr-2">
              <Link
                to={`/courses/${course.slug}`}
                className="flex-1 min-w-0 flex items-center gap-3.5 py-3.5 pl-4"
              >
                <span className="w-7 font-mono text-sm text-muted shrink-0">{String(i + 1).padStart(2, '0')}</span>
                <span className="min-w-0 space-y-1">
                  <span className="block font-semibold leading-snug [overflow-wrap:anywhere]">
                    <MathText text={course.title} />
                  </span>
                  <span className="flex items-center gap-1.5 text-xs text-muted">
                    {query && <span>{subject} ·</span>}
                    <Clock className="w-3.5 h-3.5" /> {course.estimatedMinutes} min
                  </span>
                </span>
              </Link>
              <button
                type="button"
                onClick={() => {
                  haptic('medium');
                  navigate(`/battle?mode=solo&subject=${course.subjectId}&course=${encodeURIComponent(course.slug)}`);
                }}
                aria-label={`Quiz sur ${course.title}`}
                className="h-11 px-3.5 rounded-[14px] bg-brand-soft text-brand font-bold text-sm inline-flex items-center gap-1.5 cursor-pointer shrink-0"
              >
                <Swords className="w-4 h-4" /> Quiz
              </button>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
};
