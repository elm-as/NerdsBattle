import React, { useState, useMemo, useEffect } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import {
  ArrowLeft,
  ArrowRight,
  GraduationCap,
  Layers,
  Swords,
  Clock,
  Check,
  Sparkles,
} from 'lucide-react';
import { useAppState } from '../context/AppStateContext';
import {
  findSubjectById,
  getSubjectsForLevel,
} from '../data/curriculum';
import { AcademicLevelRules } from '../logic/elo';
import { MathText } from '../components/MathText';
import {
  SubjectCard,
  getSubjectIcon,
  getSubjectTint,
} from '../components/SubjectCard';
import { LevelUpgradeModal } from '../components/Modals';

interface ClassOption {
  id: string;
  levelName: string;
  seriesLabel: string;
  cycle: 'Lycée' | 'Collège';
}

const WIZARD_CLASSES: ClassOption[] = [
  { id: 'terminale-c', levelName: 'Terminale C', seriesLabel: 'Série C', cycle: 'Lycée' },
  { id: 'terminale-d', levelName: 'Terminale D', seriesLabel: 'Série D', cycle: 'Lycée' },
  { id: 'terminale-a', levelName: 'Terminale A', seriesLabel: 'Série A', cycle: 'Lycée' },
  { id: 'premiere-c', levelName: 'Première C', seriesLabel: 'Série C', cycle: 'Lycée' },
  { id: 'premiere-d', levelName: 'Première D', seriesLabel: 'Série D', cycle: 'Lycée' },
  { id: 'premiere-a', levelName: 'Première A', seriesLabel: 'Série A', cycle: 'Lycée' },
  { id: 'seconde-c', levelName: 'Seconde C', seriesLabel: 'Série C', cycle: 'Lycée' },
  { id: 'seconde-a', levelName: 'Seconde A', seriesLabel: 'Série A', cycle: 'Lycée' },
  { id: 'troisieme', levelName: '3ème', seriesLabel: 'BEPC', cycle: 'Collège' },
  { id: 'quatrieme', levelName: '4ème', seriesLabel: 'Collège', cycle: 'Collège' },
  { id: 'cinquieme', levelName: '5ème', seriesLabel: 'Collège', cycle: 'Collège' },
  { id: 'sixieme', levelName: '6ème', seriesLabel: 'Collège', cycle: 'Collège' },
];

function extractLevelAndSeries(levelId?: string | null): {
  niveau: string;
  serie: string;
} {
  const base = AcademicLevelRules.resolveBaseLevel(levelId) || 'terminale';
  const serieCode = AcademicLevelRules.extractSeries(levelId || 'terminale-c');
  const formattedBase = AcademicLevelRules.formatLevelName(base);

  if (serieCode) {
    return {
      niveau: formattedBase,
      serie: `Série ${serieCode}`,
    };
  }
  return {
    niveau: formattedBase,
    serie: ['troisieme', 'quatrieme', 'cinquieme', 'sixieme'].includes(base)
      ? 'Collège'
      : 'Général',
  };
}

export const CoursesPage: React.FC = () => {
  const navigate = useNavigate();
  const [searchParams, setSearchParams] = useSearchParams();
  const { profile, getCoursesByClassAndSubject } = useAppState();
  const [upgradeModalOpen, setUpgradeModalOpen] = useState(false);

  const userLevelId = profile?.levelId ?? 'terminale-c';
  const { niveau, serie } = extractLevelAndSeries(userLevelId);

  const [viewMode, setViewMode] = useState<'my-class' | 'wizard'>(() =>
    searchParams.get('view') === 'other' ? 'wizard' : 'my-class'
  );
  const [mySelectedSubjectId, setMySelectedSubjectId] = useState<string | null>(
    null
  );

  // Wizard state (Step 1: Class -> Step 2: Subject -> Step 3: Courses list)
  const [wizardStep, setWizardStep] = useState<1 | 2 | 3>(1);
  const [wizardClassId, setWizardClassId] = useState<string>('premiere-c');
  const [wizardSubjectId, setWizardSubjectId] = useState<string | null>(null);

  useEffect(() => {
    if (searchParams.get('view') === 'other') {
      setViewMode('wizard');
      setWizardStep(1);
      setWizardSubjectId(null);
    }
  }, [searchParams]);

  useEffect(() => {
    setMySelectedSubjectId(null);
  }, [userLevelId]);

  const mySubjects = useMemo(() => {
    const raw = getSubjectsForLevel(userLevelId);
    return raw.filter(
      (s) => getCoursesByClassAndSubject(userLevelId, s.id).length > 0
    );
  }, [userLevelId, getCoursesByClassAndSubject]);

  const wizardSubjects = useMemo(() => {
    const raw = getSubjectsForLevel(wizardClassId);
    return raw.filter(
      (s) => getCoursesByClassAndSubject(wizardClassId, s.id).length > 0
    );
  }, [wizardClassId, getCoursesByClassAndSubject]);

  const otherClassesList = useMemo(() => {
    return WIZARD_CLASSES.filter(
      (cls) => cls.id.toLowerCase() !== userLevelId.trim().toLowerCase()
    );
  }, [userLevelId]);

  const activeSubjectId =
    viewMode === 'my-class' ? mySelectedSubjectId : wizardSubjectId;
  const activeLevelId =
    viewMode === 'my-class' ? userLevelId : wizardClassId;

  const displayedCourses = useMemo(() => {
    if (!activeSubjectId) return [];
    return getCoursesByClassAndSubject(activeLevelId, activeSubjectId);
  }, [activeLevelId, activeSubjectId, getCoursesByClassAndSubject]);

  const scrollToTop = () => {
    if (typeof window !== 'undefined') {
      window.scrollTo({ top: 0, behavior: 'instant' as ScrollBehavior });
    }
  };

  const handleOpenWizard = () => {
    setViewMode('wizard');
    setWizardStep(1);
    setWizardSubjectId(null);
    scrollToTop();
  };

  const handleExitWizard = () => {
    setViewMode('my-class');
    setMySelectedSubjectId(null);
    if (searchParams.get('view') === 'other') {
      setSearchParams({}, { replace: true });
    }
    scrollToTop();
  };

  const renderCourseList = (
    subjectId: string,
    levelId: string,
    onBack?: () => void,
    backLabel?: string
  ) => {
    const subject = findSubjectById(subjectId);
    const SubjectIcon = getSubjectIcon(subject.id);
    const tint = getSubjectTint(subject.id);
    const classLabel = AcademicLevelRules.formatLevelName(levelId);

    return (
      <div className="space-y-4">
        {/* Subject Banner */}
        <div className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-4 shadow-[0_3px_0_0_#E4E2DC] space-y-2.5">
          {onBack && backLabel && (
            <button
              type="button"
              onClick={onBack}
              className="inline-flex items-center gap-1.5 text-xs font-bold text-[#525866] hover:text-[#111418] transition-colors cursor-pointer"
            >
              <ArrowLeft className="w-4 h-4" />
              <span>{backLabel}</span>
            </button>
          )}

          <div className="flex items-center justify-between gap-3">
            <div className="flex items-center gap-3 min-w-0">
              <div
                className={`w-11 h-11 rounded-2xl flex items-center justify-center shrink-0 ${tint.iconBg}`}
              >
                <SubjectIcon className="w-5 h-5 stroke-[2.2]" />
              </div>
              <div className="min-w-0">
                <div className="text-xs font-bold uppercase tracking-wider text-[#15803D]">
                  {classLabel}
                </div>
                <h2 className="font-display font-extrabold text-base sm:text-lg text-[#111418] truncate">
                  {subject.shortName}
                </h2>
              </div>
            </div>

            <span className="font-mono tabular-nums text-xs font-bold text-[#525866] bg-[#FAF9F5] border border-[#E4E2DC] px-2.5 py-1 rounded-xl shrink-0">
              {displayedCourses.length} cours
            </span>
          </div>
        </div>

        {/* Courses List */}
        <div className="space-y-3">
          {displayedCourses.map((course, idx) => (
            <article
              key={course.slug}
              className="bg-white border-2 border-[#E4E2DC] hover:border-[#181C20] rounded-2xl p-4 shadow-[0_3px_0_0_#E4E2DC] transition-all space-y-2.5"
            >
              <div className="flex items-center justify-between gap-2 text-xs text-[#64748B]">
                <span className="font-mono font-bold text-[#15803D] bg-[#F0FDF4] border border-[#BBF7D0] px-2 py-0.5 rounded-lg">
                  Chap. 0{idx + 1}
                </span>
                <span className="inline-flex items-center gap-1 font-mono tabular-nums">
                  <Clock className="w-3.5 h-3.5" />
                  {course.estimatedMinutes} min
                </span>
              </div>

              <h3 className="font-display text-sm sm:text-base font-extrabold text-[#111418] leading-snug">
                <Link
                  to={`/courses/${course.slug}`}
                  className="hover:text-[#15803D] transition-colors"
                >
                  <MathText text={course.title} />
                </Link>
              </h3>

              <div className="text-xs text-[#475569] leading-relaxed line-clamp-2">
                <MathText text={course.summary} />
              </div>

              <div className="pt-2.5 border-t border-[#EFECE6] flex items-center justify-between gap-2">
                <Link
                  to={`/courses/${course.slug}`}
                  className="min-h-[38px] px-3.5 py-1.5 rounded-xl bg-[#181C20] hover:bg-[#2C333B] text-white font-display font-bold text-xs inline-flex items-center gap-1.5 transition-colors"
                >
                  <span>Lire</span>
                  <ArrowRight className="w-3.5 h-3.5" />
                </Link>

                <button
                  type="button"
                  onClick={() =>
                    navigate(
                      `/battle?mode=solo&subject=${course.subjectId}&course=${encodeURIComponent(
                        course.slug
                      )}`
                    )
                  }
                  className="min-h-[38px] px-3 py-1.5 rounded-xl bg-[#FAF9F5] hover:bg-[#F3F2EE] border border-[#D8D5CE] text-[#111418] font-display font-bold text-xs inline-flex items-center gap-1.5 transition-colors cursor-pointer"
                >
                  <Swords className="w-3.5 h-3.5 text-[#15803D]" />
                  <span>Quiz</span>
                </button>
              </div>
            </article>
          ))}
        </div>

        {/* Always show "Autres classes" button at the bottom of a subject's course list when in my-class mode */}
        {viewMode === 'my-class' && (
          <div className="pt-1">
            <button
              type="button"
              onClick={handleOpenWizard}
              className="w-full min-h-[48px] p-3.5 rounded-2xl bg-[#181C20] hover:bg-[#23282E] text-white border-b-4 border-[#0B0D0F] active:border-b-0 active:translate-y-[3px] flex items-center justify-between gap-3 transition-all cursor-pointer"
            >
              <div className="flex items-center gap-2.5 text-left">
                <div className="w-8 h-8 rounded-xl bg-white/10 flex items-center justify-center text-[#10B981] shrink-0">
                  <Layers className="w-4 h-4" />
                </div>
                <span className="font-display font-extrabold text-xs sm:text-sm text-white">
                  Autres classes
                </span>
              </div>
              <ArrowRight className="w-4 h-4 text-[#10B981] shrink-0" />
            </button>
          </div>
        )}
      </div>
    );
  };

  return (
    <div className="w-full space-y-5">
      {viewMode === 'my-class' ? (
        mySelectedSubjectId ? (
          renderCourseList(
            mySelectedSubjectId,
            userLevelId,
            () => {
              setMySelectedSubjectId(null);
              scrollToTop();
            },
            'Matières'
          )
        ) : (
          <>
            {/* 1. Top Card: Student's Current Niveau & Série + Quick "Autres classes" Button */}
            <section
              className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-3.5 shadow-[0_3px_0_0_#E4E2DC] flex items-center justify-between gap-2.5"
              aria-label="Ton niveau et ta série"
              data-testid="courses-top-level-banner"
            >
              <div className="flex items-center gap-2.5 min-w-0">
                <div className="w-10 h-10 rounded-2xl bg-[#F0FDF4] border-2 border-[#BBF7D0] text-[#15803D] flex items-center justify-center shrink-0">
                  <GraduationCap className="w-5 h-5" />
                </div>
                <div className="min-w-0">
                  <div className="flex items-center gap-1.5 flex-wrap">
                    <h1 className="font-display font-extrabold text-base text-[#111418] leading-tight whitespace-nowrap">
                      {niveau}
                    </h1>
                    <span className="inline-flex items-center px-2 py-0.5 rounded-lg bg-[#15803D] text-white font-display font-bold text-[11px] shrink-0 whitespace-nowrap">
                      {serie}
                    </span>
                  </div>
                </div>
              </div>

              <button
                type="button"
                data-testid="courses-top-other-classes-btn"
                onClick={handleOpenWizard}
                className="min-h-[38px] px-3 py-1.5 rounded-xl bg-[#181C20] hover:bg-[#23282E] text-white text-xs font-display font-bold shrink-0 inline-flex items-center gap-1.5 transition-colors cursor-pointer whitespace-nowrap"
              >
                <Layers className="w-3.5 h-3.5 text-[#10B981] shrink-0" />
                <span>Autres classes</span>
              </button>
            </section>

            {/* 2. My Class Subject Cards (2 per row with Icons) */}
            <section className="space-y-2.5" aria-label="Matières de ta série">
              <div className="flex items-center justify-between px-0.5">
                <h2 className="font-display font-extrabold text-base text-[#111418]">
                  Matières ({AcademicLevelRules.formatLevelName(userLevelId)})
                </h2>
                <span className="font-mono tabular-nums text-xs font-bold text-[#525866] bg-white border border-[#E4E2DC] px-2.5 py-0.5 rounded-xl">
                  {mySubjects.length}
                </span>
              </div>

              <div className="grid grid-cols-2 gap-3">
                {mySubjects.map((subj) => {
                  const count = getCoursesByClassAndSubject(
                    userLevelId,
                    subj.id
                  ).length;
                  return (
                    <SubjectCard
                      key={subj.id}
                      subject={subj}
                      badgeText={`${count} cours`}
                      onClick={() => {
                        setMySelectedSubjectId(subj.id);
                        scrollToTop();
                      }}
                      testId={`course-subject-card-${subj.id}`}
                    />
                  );
                })}
              </div>
            </section>

            {/* 3. Bottom Button: "Autres classes" -> Triggers 3-Step Wizard */}
            <section className="pt-1">
              <button
                type="button"
                data-testid="other-classes-wizard-btn"
                onClick={handleOpenWizard}
                className="w-full min-h-[52px] p-3.5 rounded-2xl bg-[#181C20] hover:bg-[#23282E] text-white border-b-4 border-[#0B0D0F] active:border-b-0 active:translate-y-[3px] flex items-center justify-between gap-3 transition-all cursor-pointer"
              >
                <div className="flex items-center gap-3 text-left">
                  <div className="w-9 h-9 rounded-xl bg-white/10 flex items-center justify-center text-[#10B981] shrink-0">
                    <Layers className="w-4 h-4" />
                  </div>
                  <div>
                    <div className="font-display font-extrabold text-sm text-white leading-tight">
                      Autres classes
                    </div>
                    <div className="text-[11px] text-[#94A3B8] leading-tight mt-0.5">
                      Explorer les cours de 6ème à Terminale
                    </div>
                  </div>
                </div>
                <ArrowRight className="w-4 h-4 text-[#10B981] shrink-0" />
              </button>
            </section>
          </>
        )
      ) : (
        /* 3. "Autres classes" Step-by-Step Wizard Flow */
        <section
          className="space-y-4"
          aria-label="Explorateur d'autres classes"
          data-testid="other-classes-wizard"
        >
          {/* Wizard Stepper Header Card */}
          <div className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-3.5 shadow-[0_3px_0_0_#E4E2DC] space-y-3">
            <div className="flex items-center justify-between gap-2">
              <button
                type="button"
                onClick={() => {
                  if (wizardStep === 1) {
                    handleExitWizard();
                  } else if (wizardStep === 2) {
                    setWizardStep(1);
                    scrollToTop();
                  } else {
                    setWizardStep(2);
                    scrollToTop();
                  }
                }}
                className="inline-flex items-center gap-1.5 text-xs font-bold text-[#525866] hover:text-[#111418] transition-colors cursor-pointer whitespace-nowrap shrink-0"
              >
                <ArrowLeft className="w-4 h-4 shrink-0" />
                <span>{wizardStep === 1 ? 'Ma classe' : 'Retour'}</span>
              </button>

              <span className="inline-flex items-center gap-1 text-[11px] font-bold uppercase tracking-wider text-[#15803D] whitespace-nowrap shrink-0">
                <Sparkles className="w-3.5 h-3.5 shrink-0" />
                <span>Autres classes · {wizardStep}/3</span>
              </span>
            </div>

            {/* 3-Step Visual Progress Pills */}
            <div className="grid grid-cols-3 gap-2">
              {[
                { step: 1, label: '1. Classe' },
                { step: 2, label: '2. Matière' },
                { step: 3, label: '3. Cours' },
              ].map((item) => {
                const isCurrent = wizardStep === item.step;
                const isDone = wizardStep > item.step;
                return (
                  <div
                    key={item.step}
                    className={`py-1.5 px-2 rounded-xl border text-center text-xs font-display font-bold flex items-center justify-center gap-1 ${
                      isCurrent
                        ? 'bg-[#181C20] border-[#181C20] text-white'
                        : isDone
                        ? 'bg-[#F0FDF4] border-[#BBF7D0] text-[#15803D]'
                        : 'bg-[#FAF9F5] border-[#E4E2DC] text-[#94A3B8]'
                    }`}
                  >
                    {isDone && <Check className="w-3 h-3 stroke-[3]" />}
                    <span>{item.label}</span>
                  </div>
                );
              })}
            </div>
          </div>

          {/* WIZARD STEP 1: Choose Class */}
          {wizardStep === 1 && (
            <div className="space-y-2.5">
              <h2 className="font-display font-extrabold text-base text-[#111418] px-0.5">
                Choisis une autre classe
              </h2>

              <div className="grid grid-cols-2 gap-3">
                {otherClassesList.map((cls) => {
                  const validSubjects = getSubjectsForLevel(cls.id).filter(
                    (s) => getCoursesByClassAndSubject(cls.id, s.id).length > 0
                  );
                  return (
                    <button
                      key={cls.id}
                      type="button"
                      data-testid={`wizard-class-${cls.id}`}
                      onClick={() => {
                        setWizardClassId(cls.id);
                        setWizardSubjectId(null);
                        setWizardStep(2);
                        scrollToTop();
                      }}
                      className="text-left bg-white hover:border-[#181C20] border-2 border-[#E4E2DC] rounded-2xl p-3.5 shadow-[0_3px_0_0_#E4E2DC] transition-all cursor-pointer active:translate-y-[1px] flex flex-col justify-between gap-2"
                    >
                      <div className="flex items-center justify-between gap-2">
                        <span
                          className={`px-2 py-0.5 rounded-lg text-[10px] font-bold uppercase tracking-wider ${
                            cls.cycle === 'Lycée'
                              ? 'bg-[#F0FDF4] text-[#15803D] border border-[#BBF7D0]'
                              : 'bg-[#EFF6FF] text-[#1D4ED8] border border-[#BFDBFE]'
                          }`}
                        >
                          {cls.cycle}
                        </span>
                        <span className="font-mono text-[11px] font-bold text-[#64748B]">
                          {validSubjects.length} mat.
                        </span>
                      </div>

                      <div>
                        <div className="font-display font-extrabold text-sm sm:text-base text-[#111418]">
                          {cls.levelName}
                        </div>
                        <div className="text-[11px] text-[#64748B]">
                          {cls.seriesLabel}
                        </div>
                      </div>
                    </button>
                  );
                })}
              </div>
            </div>
          )}

          {/* WIZARD STEP 2: Choose Subject for Selected Class */}
          {wizardStep === 2 && (
            <div className="space-y-2.5">
              <h2 className="font-display font-extrabold text-base text-[#111418] px-0.5">
                Matières · {AcademicLevelRules.formatLevelName(wizardClassId)}
              </h2>

              <div className="grid grid-cols-2 gap-3">
                {wizardSubjects.map((subj) => {
                  const count = getCoursesByClassAndSubject(
                    wizardClassId,
                    subj.id
                  ).length;
                  return (
                    <SubjectCard
                      key={subj.id}
                      subject={subj}
                      badgeText={`${count} cours`}
                      onClick={() => {
                        setWizardSubjectId(subj.id);
                        setWizardStep(3);
                        scrollToTop();
                      }}
                      testId={`wizard-subject-${subj.id}`}
                    />
                  );
                })}
              </div>
            </div>
          )}

          {/* WIZARD STEP 3: List of Courses for Chosen Class + Subject */}
          {wizardStep === 3 &&
            wizardSubjectId &&
            renderCourseList(wizardSubjectId, wizardClassId)}
        </section>
      )}

      <LevelUpgradeModal
        isOpen={upgradeModalOpen}
        onClose={() => setUpgradeModalOpen(false)}
      />
    </div>
  );
};
