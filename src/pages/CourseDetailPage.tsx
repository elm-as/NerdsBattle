import React, { useEffect, useState } from 'react';
import { useParams, Link, useNavigate } from 'react-router-dom';
import { ArrowLeft, Clock, Swords } from 'lucide-react';
import { findSubjectById } from '../data/curriculum';
import { useAppState } from '../context/AppStateContext';
import { AcademicLevelRules } from '../logic/elo';
import { MathText } from '../components/MathText';
import { Delaty } from '../components/Delaty';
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
  const { courses, isLoadingCourses, profile } = useAppState();
  const progress = useReadingProgress();
  const userBaseLevel = AcademicLevelRules.resolveBaseLevel(profile?.levelId ?? 'terminale-c');

  const course =
    courses.find((c) => c.slug === slug) ??
    courses.find(
      (c) => c.rawSlug === slug && AcademicLevelRules.resolveBaseLevel(c.levelId) === userBaseLevel
    ) ??
    courses.find((c) => c.rawSlug === slug);

  if (!course && isLoadingCourses) {
    return (
      <div className="space-y-3" aria-label="Chargement du cours">
        <div className="h-8 w-24 rounded-full bg-white animate-pulse" />
        <div className="h-40 rounded-[28px] bg-white animate-pulse" />
        <div className="h-64 rounded-[28px] bg-white animate-pulse" />
      </div>
    );
  }

  if (!course) {
    return (
      <div className="nb-card p-6 mt-8 flex flex-col items-center text-center gap-3">
        <Delaty size={120} />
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
          className="h-10 pl-3 pr-4 rounded-full bg-white inline-flex items-center gap-1.5 text-sm font-semibold"
        >
          <ArrowLeft className="w-4 h-4" /> Cours
        </Link>
        <span className="inline-flex items-center gap-1.5 text-sm text-muted">
          <Clock className="w-4 h-4" /> {course.estimatedMinutes} min
        </span>
      </div>

      <header className="space-y-2 px-1">
        <div className="text-sm font-semibold text-brand">
          {subject.shortName} · {AcademicLevelRules.formatLevelName(course.levelId)}
        </div>
        <h1 className="font-display font-extrabold text-[28px] leading-tight">
          <MathText text={course.title} />
        </h1>
      </header>

      <article className="nb-card p-5 sm:p-7 leading-relaxed text-[16px]">
        <MathText text={course.lesson} block />
      </article>

      {course.keyPoints.length > 0 && (
        <section className="rounded-[28px] bg-brand-soft p-5 space-y-3" aria-label="À retenir">
          <h2 className="font-display font-extrabold text-xl text-brand-dark">À retenir</h2>
          <ol className="space-y-2.5">
            {course.keyPoints.map((point, i) => (
              <li key={i} className="flex gap-3">
                <span className="w-6 h-6 rounded-full bg-brand text-white text-xs font-bold flex items-center justify-center shrink-0 mt-0.5">
                  {i + 1}
                </span>
                <div className="flex-1 min-w-0">
                  <MathText text={point} />
                </div>
              </li>
            ))}
          </ol>
        </section>
      )}

      {course.examPitfalls.length > 0 && (
        <section className="rounded-[28px] bg-coral-soft p-5 space-y-3" aria-label="Pièges">
          <h2 className="font-display font-extrabold text-xl text-coral-ink">Pièges du jour J</h2>
          <ul className="space-y-2.5 text-coral-ink">
            {course.examPitfalls.map((pitfall, i) => (
              <li key={i} className="flex gap-3">
                <span className="w-6 h-6 rounded-full bg-coral text-white text-xs font-bold flex items-center justify-center shrink-0 mt-0.5">
                  !
                </span>
                <div className="flex-1 min-w-0">
                  <MathText text={pitfall} />
                </div>
              </li>
            ))}
          </ul>
        </section>
      )}

      <div className="rounded-[28px] bg-ink text-white p-5 space-y-3">
        <div className="font-display font-extrabold text-xl">Tu as fini ta lecture ?</div>
        <p className="text-sm text-ink-muted">5 questions sur ce chapitre, sans risque pour ton Elo.</p>
        <button type="button" onClick={startQuiz} className="nb-btn nb-btn-lemon w-full">
          <Swords className="w-5 h-5" /> Me tester
        </button>
      </div>
    </div>
  );
};
