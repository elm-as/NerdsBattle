import React from 'react';
import { useParams, Link, useNavigate } from 'react-router-dom';
import {
  ArrowLeft,
  CheckCircle2,
  AlertTriangle,
  Swords,
  Clock,
} from 'lucide-react';
import { findSubjectById } from '../data/curriculum';
import { useAppState } from '../context/AppStateContext';
import { AcademicLevelRules } from '../logic/elo';
import { MathText } from '../components/MathText';
import { getSubjectIcon, getSubjectTint } from '../components/SubjectCard';

export const CourseDetailPage: React.FC = () => {
  const { slug } = useParams<{ slug: string }>();
  const navigate = useNavigate();
  const { courses, isLoadingCourses, profile } = useAppState();
  const userBaseLevel = AcademicLevelRules.resolveBaseLevel(
    profile?.levelId ?? 'terminale-c'
  );

  const course =
    courses.find((c) => c.slug === slug) ??
    courses.find(
      (c) =>
        c.rawSlug === slug &&
        AcademicLevelRules.resolveBaseLevel(c.levelId) === userBaseLevel
    ) ??
    courses.find((c) => c.rawSlug === slug);

  if (!course && isLoadingCourses) {
    return (
      <div className="max-w-xl mx-auto my-12 bg-white border border-[#E6E4EE] rounded-2xl p-8 text-center space-y-3">
        <div className="w-8 h-8 mx-auto rounded-full border-2 border-[#5B3DF5] border-t-transparent animate-spin" />
        <p className="text-xs font-bold text-[#6A6680]">Chargement du cours…</p>
      </div>
    );
  }

  if (!course) {
    return (
      <div className="max-w-xl mx-auto my-12 bg-white border border-[#E6E4EE] rounded-2xl p-6 text-center space-y-3">
        <h1 className="font-display text-lg font-bold text-[#17142A]">
          Cours introuvable
        </h1>
        <Link
          to="/courses"
          className="inline-flex items-center gap-2 px-4 py-2 bg-[#17142A] text-white text-xs font-bold rounded-xl"
        >
          <ArrowLeft className="w-3.5 h-3.5" />
          <span>Retour</span>
        </Link>
      </div>
    );
  }

  const subject = findSubjectById(course.subjectId);
  const SubjectIcon = getSubjectIcon(subject.id);
  const tint = getSubjectTint(subject.id);
  const levelLabel = AcademicLevelRules.formatLevelName(course.levelId);

  return (
    <div className="w-full space-y-4">
      {/* Top Back Bar */}
      <div className="flex items-center justify-between gap-2">
        <Link
          to="/courses"
          className="min-h-[36px] px-3 py-1.5 rounded-xl bg-white border border-[#E6E4EE] hover:border-[#17142A] inline-flex items-center gap-1.5 text-xs font-display font-bold text-[#17142A] transition-colors"
        >
          <ArrowLeft className="w-4 h-4" />
          <span>Cours</span>
        </Link>

        <div className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl bg-white border border-[#E6E4EE] text-xs font-mono tabular-nums font-bold text-[#6A6680]">
          <Clock className="w-3.5 h-3.5 text-[#5B3DF5]" />
          <span>{course.estimatedMinutes} min</span>
        </div>
      </div>

      {/* Main Sheet Document */}
      <article className="bg-white border border-[#E6E4EE] rounded-2xl overflow-hidden">
        {/* Document Header */}
        <div className="p-4 sm:p-6 border-b-2 border-[#E6E4EE] bg-[#F7F6FB] space-y-2.5">
          <div className="flex items-center gap-2.5">
            <div
              className={`w-9 h-9 rounded-xl flex items-center justify-center shrink-0 ${tint.iconBg}`}
            >
              <SubjectIcon className="w-4 h-4 stroke-[2.2]" />
            </div>
            <div className="text-xs font-extrabold uppercase tracking-wider text-[#5B3DF5]">
              {subject.shortName} · {levelLabel}
            </div>
          </div>

          <h1 className="font-display text-lg sm:text-xl font-extrabold text-[#17142A] leading-snug">
            <MathText text={course.title} />
          </h1>
        </div>

        {/* Document Body (Direct Database Markdown + LaTeX Course Content) */}
        <div className="p-4 sm:p-6 space-y-6">
          <section>
            <MathText text={course.lesson} block />
          </section>

          {course.keyPoints.length > 0 && (
            <section className="p-4 bg-[#F7F6FB] border border-[#E6E4EE] rounded-2xl space-y-2.5">
              <div className="flex items-center gap-2 text-xs font-display font-extrabold uppercase tracking-wider text-[#5B3DF5]">
                <CheckCircle2 className="w-4 h-4 shrink-0" />
                <span>Formules & Clés</span>
              </div>

              <ul className="space-y-2 text-sm text-[#17142A]">
                {course.keyPoints.map((point, idx) => (
                  <li
                    key={idx}
                    className="p-3 rounded-xl bg-white border border-[#E6E4EE] flex items-start gap-2.5 leading-relaxed"
                  >
                    <span className="w-5 h-5 rounded-lg bg-[#F4F1FF] border border-[#DCD3FF] font-mono text-xs font-extrabold text-[#5B3DF5] flex items-center justify-center shrink-0 mt-0.5">
                      {idx + 1}
                    </span>
                    <div className="flex-1 min-w-0">
                      <MathText text={point} />
                    </div>
                  </li>
                ))}
              </ul>
            </section>
          )}

          {course.examPitfalls.length > 0 && (
            <section className="p-4 bg-[#FEF2F2] border-2 border-[#FECACA] rounded-2xl space-y-2">
              <div className="flex items-center gap-2 text-xs font-display font-extrabold uppercase tracking-wider text-[#B91C1C]">
                <AlertTriangle className="w-4 h-4 shrink-0" />
                <span>Pièges</span>
              </div>

              <ul className="space-y-2 text-sm text-[#7F1D1D]">
                {course.examPitfalls.map((pitfall, idx) => (
                  <li
                    key={idx}
                    className="flex items-start gap-2 leading-relaxed"
                  >
                    <span className="w-5 h-5 rounded-md bg-white/80 border border-[#FCA5A5] font-mono text-xs font-extrabold text-[#B91C1C] flex items-center justify-center shrink-0 mt-0.5">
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

          {/* Bottom Practice CTA */}
          <div className="pt-3 border-t-2 border-[#ECEBF2] flex items-center justify-end">
            <button
              type="button"
              onClick={() =>
                navigate(
                  `/battle?mode=solo&subject=${course.subjectId}&course=${encodeURIComponent(
                    course.slug
                  )}`
                )
              }
              className="min-h-[42px] px-4 py-2 bg-[#5B3DF5] hover:bg-[#4327D9] border-b-4 border-[#4327D9] active:border-b-0 active:translate-y-[3px] text-white font-display text-xs font-extrabold rounded-xl transition-all inline-flex items-center justify-center gap-2 whitespace-nowrap cursor-pointer"
            >
              <Swords className="w-4 h-4" />
              <span>Quiz</span>
            </button>
          </div>
        </div>
      </article>
    </div>
  );
};
