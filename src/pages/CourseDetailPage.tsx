import 'katex/dist/katex.min.css';
import React, { useEffect, useState } from 'react';
import { useParams, Link, useNavigate } from 'react-router-dom';
import { ArrowLeft, Clock, RotateCcw, Swords } from 'lucide-react';
import { findSubjectById, type Course } from '../data/curriculum';
import { fetchCourse } from '../data/syllabusRepository';
import { useAppState } from '../context/AppStateContext';
import { AcademicLevelRules } from '../logic/elo';
import { MathText } from '../components/MathText';
import { Delaty } from '../components/Delaty';
import { SubjectArt } from '../components/SubjectArt';
import { haptic } from '../lib/haptics';

/** Avancement de lecture, de 0 à 1, d'après le défilement de la page. */
function useReadingProgress(): number {
  const [ratio, setRatio] = useState(0);
  useEffect(() => {
    const onScroll = () => {
      const max = document.documentElement.scrollHeight - window.innerHeight;
      setRatio(max > 0 ? Math.min(1, window.scrollY / max) : 0);
    };
    onScroll();
    window.addEventListener('scroll', onScroll, { passive: true });
    // La hauteur change quand le cours et les formules finissent de s'afficher.
    const observer = new ResizeObserver(onScroll);
    observer.observe(document.body);
    return () => {
      window.removeEventListener('scroll', onScroll);
      observer.disconnect();
    };
  }, []);
  return ratio;
}

export const CourseDetailPage: React.FC = () => {
  const { slug } = useParams<{ slug: string }>();
  const navigate = useNavigate();
  const { profile } = useAppState();
  const progress = useReadingProgress();
  const levelId = profile?.levelId;
  const [state, setState] = useState<Course | null | 'network' | 'loading'>('loading');
  const [attempt, setAttempt] = useState(0);

  // La leçon n'est téléchargée qu'ici, à l'ouverture du cours.
  useEffect(() => {
    let active = true;
    setState('loading');
    void fetchCourse(slug ?? '', levelId).then((res) => active && setState(res));
    return () => {
      active = false;
    };
  }, [slug, levelId, attempt]);

  const title = state && typeof state === 'object' ? state.title : null;
  useEffect(() => {
    if (title) document.title = `${title.replace(/\$/g, '')} · NerdsBattle`;
  }, [title]);

  if (state === 'loading') {
    return (
      <div className="space-y-3" aria-label="Chargement du cours">
        <div className="h-10 w-24 rounded-full bg-white animate-pulse" />
        <div className="h-32 rounded-[28px] bg-white animate-pulse" />
        <div className="h-64 rounded-[28px] bg-white animate-pulse" />
      </div>
    );
  }

  if (state === 'network') {
    return (
      <div className="nb-card p-6 mt-8 flex flex-col items-center text-center gap-3">
        <Delaty size={130} pose="cherche" />
        <h1 className="font-display font-extrabold text-2xl">Ce cours n’arrive pas</h1>
        <p className="text-sm text-muted max-w-xs">Vérifie ton réseau, puis réessaie.</p>
        <button type="button" onClick={() => setAttempt((n) => n + 1)} className="nb-btn nb-btn-primary w-full">
          <RotateCcw className="w-4 h-4" /> Réessayer
        </button>
      </div>
    );
  }

  const course = state;
  if (!course) {
    return (
      <div className="nb-card p-6 mt-8 flex flex-col items-center text-center gap-3">
        <Delaty size={130} pose="cherche" />
        <h1 className="font-display font-extrabold text-2xl">Cours introuvable</h1>
        <p className="text-sm text-muted max-w-xs">
          Ce lien ne mène plus à un cours. Il a peut-être été renommé.
        </p>
        <Link to="/courses" className="nb-btn nb-btn-primary w-full">
          Voir tous les cours
        </Link>
      </div>
    );
  }

  const subject = findSubjectById(course.subjectId);
  const startQuiz = () => {
    haptic('medium');
    navigate(`/battle?mode=solo&subject=${course.subjectId}&course=${encodeURIComponent(course.slug)}`);
  };

  return (
    <div className="space-y-4">
      <div
        className="fixed top-0 left-0 h-1 bg-brand z-40 transition-[width] duration-150"
        style={{ width: `${progress * 100}%` }}
        aria-hidden="true"
      />

      <div className="flex items-center justify-between">
        <Link
          to="/courses"
          className="h-11 pl-3 pr-4 rounded-full bg-white inline-flex items-center gap-1.5 text-sm font-semibold"
        >
          <ArrowLeft className="w-4 h-4" /> Cours
        </Link>
        <span className="inline-flex items-center gap-1.5 text-sm text-muted">
          <Clock className="w-4 h-4" /> {course.estimatedMinutes} min
        </span>
      </div>

      <header className="flex max-[260px]:flex-col items-center gap-3 rounded-[28px] bg-brand-soft p-5">
        <div className="flex-1 min-w-0 max-w-full space-y-1.5">
          <div className="text-sm font-semibold text-brand-dark">
            {subject.shortName} · {AcademicLevelRules.formatLevelName(course.levelId)}
          </div>
          <h1 className="font-display font-extrabold text-[25px] leading-tight text-balance break-words">
            <MathText text={course.title} />
          </h1>
        </div>
        <SubjectArt subjectId={course.subjectId} size={84} className="shrink-0 -mr-1" />
      </header>

      <div className="grid grid-cols-1 gap-4 items-start xl:grid-cols-[minmax(0,1fr)_300px]">
      <article className="nb-card min-w-0 p-5 sm:p-7 leading-relaxed text-[16px] break-words">
        <MathText text={course.lesson} block />
      </article>

      <div className="rounded-[28px] bg-lemon p-5 space-y-4 xl:sticky xl:top-8">
        <div className="flex items-center gap-3">
          <div className="flex-1 space-y-1">
            <div className="font-display font-extrabold text-[22px] leading-tight">Tu as fini ta lecture ?</div>
            <p className="text-sm">5 questions sur ce chapitre, sans risque pour ton Elo.</p>
          </div>
          <Delaty size={104} pose="lit" className="shrink-0 -my-2 max-[260px]:hidden" />
        </div>
        <button type="button" onClick={startQuiz} className="nb-btn nb-btn-ink w-full">
          <Swords className="w-5 h-5" /> Me tester
        </button>
      </div>
      </div>
    </div>
  );
};
