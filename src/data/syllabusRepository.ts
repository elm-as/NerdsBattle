import { AcademicLevelRules } from '../logic/elo';
import {
  CourseSummary,
  findSubjectById,
  OFFICIAL_COURSES,
  QuizQuestion,
  selectQuestionsForBattle,
} from './curriculum';

let cachedDatabaseCourses: CourseSummary[] | null = null;
let pendingFetchPromise: Promise<CourseSummary[]> | null = null;

function getSupabaseConfig(): { url: string; anonKey: string } | null {
  const env = (import.meta as unknown as { env?: Record<string, string> }).env;
  const url = env?.VITE_SUPABASE_URL?.trim();
  const anonKey = env?.VITE_SUPABASE_ANON_KEY?.trim();

  if (
    !url ||
    !anonKey ||
    url.includes('your-project.supabase.co') ||
    anonKey === 'your-anon-key'
  ) {
    return null;
  }

  return {
    url: url.replace(/\/+$/, ''),
    anonKey,
  };
}

function parseStringArray(val: unknown): string[] {
  if (Array.isArray(val)) {
    return val.map((item) => String(item ?? '').trim()).filter(Boolean);
  }
  if (typeof val === 'string' && val.trim().length > 0) {
    try {
      const parsed = JSON.parse(val);
      if (Array.isArray(parsed)) {
        return parsed.map((item) => String(item ?? '').trim()).filter(Boolean);
      }
    } catch {
      return val
        .split(/\r?\n/)
        .map((s) => s.replace(/^[-*•]\s*/, '').trim())
        .filter(Boolean);
    }
  }
  return [];
}

function parseEmbeddedQuestions(
  rawQuestions: unknown,
  subjectId: string,
  courseTitle: string,
  courseId: string
): QuizQuestion[] {
  if (!Array.isArray(rawQuestions)) return [];
  const list: QuizQuestion[] = [];

  rawQuestions.forEach((item, idx) => {
    if (!item || typeof item !== 'object') return;
    const q = item as Record<string, unknown>;
    const prompt = String(q.prompt ?? q.question ?? '').trim();
    const options = parseStringArray(q.options ?? q.choices);
    if (!prompt || options.length < 2) return;

    const rawAnswer = Number(
      q.answer ?? q.correctIndex ?? q.correct_index ?? 0
    );
    const correctIndex =
      Number.isFinite(rawAnswer) &&
      rawAnswer >= 0 &&
      rawAnswer < options.length
        ? rawAnswer
        : 0;

    const explanation = String(
      q.explanation ?? q.explication ?? 'Question issue du programme officiel.'
    ).trim();

    list.push({
      id: `${courseId}-${String(q.id ?? idx)}`,
      subject: subjectId,
      prompt,
      options,
      correctIndex,
      explanation,
      chapterRef: courseTitle,
      courseSlug: courseId,
    });
  });

  return list;
}

function unescapeDatabaseNewlines(str: string): string {
  return str.replace(
    /\\n(?!(?:eq|e|u|abla|otin|atural|eg|mid|parallel|less|gtr|leq|geq|subseteq|supseteq)\b)/g,
    '\n'
  );
}

function mapRowToCourseSummary(
  row: Record<string, unknown>,
  idx: number
): CourseSummary | null {
  const rawTitle = String(
    row.title ?? row.titre ?? row.name ?? row.nom ?? ''
  ).trim();
  const rawLesson = unescapeDatabaseNewlines(
    String(
      row.lesson ??
        row.content ??
        row.body ??
        row.markdown ??
        row.cours ??
        row.description ??
        ''
    ).trim()
  );

  if (!rawTitle && !rawLesson) return null;

  const uniqueId = String(
    row.id ??
      row.slug ??
      `${rawTitle.toLowerCase().replace(/[^a-z0-9]+/g, '-')}-${idx}`
  ).trim();
  const shortSlug = String(row.slug ?? uniqueId).trim();

  const rawSubject = String(
    row.subject_id ?? row.subjectId ?? row.subject ?? row.matiere ?? 'maths'
  );
  const subjectId = AcademicLevelRules.normalizeSubjectId(rawSubject);

  const rawLevel = String(
    row.level_id ??
      row.levelId ??
      row.level ??
      row.classe ??
      row.niveau ??
      'terminale'
  );
  const levelId = AcademicLevelRules.resolveBaseLevel(rawLevel) || 'terminale';

  const summary = unescapeDatabaseNewlines(
    String(
      row.summary ??
        row.resume ??
        row.subtitle ??
        rawLesson
          .split(/\r?\n/)
          .find((l) => l.trim() && !l.trim().startsWith('#')) ??
        rawTitle
    ).trim()
  );

  const keyPoints = parseStringArray(
    row.key_points ?? row.keyPoints ?? row.points_cles ?? row.formules
  );
  const examPitfalls = parseStringArray(
    row.exam_pitfalls ?? row.examPitfalls ?? row.pieges
  );

  const estimatedMinutes = Number(
    row.estimated_minutes ?? row.estimatedMinutes ?? row.duration ?? 10
  );

  const questions = parseEmbeddedQuestions(
    row.questions,
    subjectId,
    rawTitle || `Chapitre ${idx + 1}`,
    uniqueId
  );

  return {
    slug: uniqueId,
    rawSlug: shortSlug,
    title: rawTitle || `Chapitre ${idx + 1}`,
    subjectId,
    levelId,
    summary,
    lesson: rawLesson || summary,
    keyPoints,
    examPitfalls,
    estimatedMinutes:
      Number.isFinite(estimatedMinutes) && estimatedMinutes > 0
        ? estimatedMinutes
        : 10,
    questions,
  };
}

export function getInitialCachedCourses(): CourseSummary[] {
  return cachedDatabaseCourses ?? OFFICIAL_COURSES;
}

export async function fetchDatabaseCourses(): Promise<CourseSummary[]> {
  if (cachedDatabaseCourses && cachedDatabaseCourses.length > 0) {
    return cachedDatabaseCourses;
  }
  if (pendingFetchPromise) {
    return pendingFetchPromise;
  }

  const cfg = getSupabaseConfig();
  if (!cfg) {
    return OFFICIAL_COURSES;
  }

  pendingFetchPromise = (async () => {
    try {
      const response = await fetch(
        `${cfg.url}/rest/v1/courses?select=*&order=title.asc&limit=2000`,
        {
          headers: {
            apikey: cfg.anonKey,
            Authorization: `Bearer ${cfg.anonKey}`,
            Accept: 'application/json',
          },
        }
      );

      if (response.ok) {
        const rows = await response.json();
        if (Array.isArray(rows) && rows.length > 0) {
          const mapped = rows
            .map((r, i) =>
              r && typeof r === 'object'
                ? mapRowToCourseSummary(r as Record<string, unknown>, i)
                : null
            )
            .filter((c): c is CourseSummary => c !== null);

          if (mapped.length > 0) {
            cachedDatabaseCourses = mapped;
            return mapped;
          }
        }
      }
    } catch {
      // Fallback to official curriculum
    } finally {
      pendingFetchPromise = null;
    }
    return OFFICIAL_COURSES;
  })();

  return pendingFetchPromise;
}

export function filterCoursesForClassAndSubject(
  courses: CourseSummary[],
  levelId?: string | null,
  subjectId?: string | null
): CourseSummary[] {
  const source = courses.length > 0 ? courses : OFFICIAL_COURSES;
  const baseLevel = AcademicLevelRules.resolveBaseLevel(levelId);
  const normSub =
    subjectId && subjectId !== 'tous'
      ? AcademicLevelRules.normalizeSubjectId(subjectId)
      : null;

  const bySubject = normSub
    ? source.filter((c) => c.subjectId === normSub)
    : source;

  if (!baseLevel || baseLevel === 'tous') {
    return bySubject;
  }

  // Strict per-level isolation: every level ONLY ever gets courses belonging to that exact level
  // and valid for that level/series. Never leak or rewrite courses from another class.
  return bySubject.filter((c) => {
    if (AcademicLevelRules.resolveBaseLevel(c.levelId) !== baseLevel) {
      return false;
    }
    const subj = findSubjectById(c.subjectId);
    return AcademicLevelRules.isSubjectAvailableForLevel(
      c.subjectId,
      levelId || baseLevel,
      subj.seriesAvailability
    );
  });
}

export function selectDatabaseQuestions(params: {
  courses: CourseSummary[];
  subjectId: string;
  levelId?: string | null;
  courseSlug?: string | null;
  count?: number;
}): QuizQuestion[] {
  const { courses, subjectId, levelId, courseSlug, count = 5 } = params;

  // 1. If a specific courseSlug is requested, prioritize its embedded questions
  if (courseSlug) {
    const targetCourse = courses.find(
      (c) => c.slug === courseSlug || c.rawSlug === courseSlug
    );
    if (targetCourse?.questions && targetCourse.questions.length > 0) {
      const shuffled = [...targetCourse.questions].sort(
        () => Math.random() - 0.5
      );
      return shuffled.slice(0, count);
    }
  }

  // 2. Gather embedded questions from all courses for this class + subject
  const matchingCourses = filterCoursesForClassAndSubject(
    courses,
    levelId,
    subjectId
  );
  const pool: QuizQuestion[] = [];
  for (const c of matchingCourses) {
    if (c.questions && c.questions.length > 0) {
      pool.push(...c.questions);
    }
  }

  if (pool.length >= count) {
    const shuffled = [...pool].sort(() => Math.random() - 0.5);
    return shuffled.slice(0, count);
  }

  // 3. Fallback to official curriculum questions
  return selectQuestionsForBattle(subjectId, count);
}
