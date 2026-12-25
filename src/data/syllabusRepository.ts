/**
 * Cours du programme : le catalogue d'une classe (titres et résumés), puis chaque leçon à son
 * ouverture. Les questions ne passent jamais par ici : le serveur les garde (voir quizRepository).
 */
import { useCallback, useEffect, useState } from 'react';
import { getSupabase } from '../lib/supabaseClient';
import { AcademicLevelRules } from '../logic/elo';
import { type Course, type CourseSummary, findSubjectById } from './curriculum';

const CATALOG_COLUMNS = 'id,subject_id,level_id,slug,title,summary,estimated_minutes';
const catalogs = new Map<string, CourseSummary[]>();
const pending = new Map<string, Promise<CourseSummary[] | null>>();
const lessons = new Map<string, Course>();

type Row = Record<string, unknown>;

/** En base, un cours porte le niveau sans la série : « terminale », pas « terminale-c ». */
const baseLevelOf = (levelId?: string | null) => AcademicLevelRules.resolveBaseLevel(levelId) ?? 'terminale';

/** Retours à la ligne enregistrés en toutes lettres (« \n »), sans toucher aux commandes LaTeX. */
function unescapeNewlines(text: string): string {
  return text.replace(
    /\\n(?!(?:eq|e|u|abla|otin|atural|eg|mid|parallel|less|gtr|leq|geq|subseteq|supseteq)\b)/g,
    '\n'
  );
}

export function parseCourseSummary(row: Row): CourseSummary {
  const minutes = Number(row.estimated_minutes);
  return {
    slug: String(row.id),
    rawSlug: String(row.slug ?? row.id),
    title: String(row.title ?? '').trim(),
    subjectId: AcademicLevelRules.normalizeSubjectId(String(row.subject_id ?? '')),
    levelId: baseLevelOf(String(row.level_id ?? '')),
    summary: unescapeNewlines(String(row.summary ?? '')).trim(),
    estimatedMinutes: minutes > 0 ? minutes : 10,
  };
}

// Le catalogue de la classe est gardé sur le téléphone : la liste s'affiche tout de suite, même
// avec un réseau lent, puis elle est rafraîchie.
const storageKey = (level: string) => `nerdsbattle_catalogue_${level}`;

function readStored(level: string): CourseSummary[] | null {
  try {
    const list = JSON.parse(localStorage.getItem(storageKey(level)) ?? 'null');
    return Array.isArray(list) && list.length > 0 ? list : null;
  } catch {
    return null;
  }
}

function store(level: string, list: CourseSummary[]) {
  try {
    localStorage.setItem(storageKey(level), JSON.stringify(list));
  } catch {
    // stockage plein ou refusé : la liste sera rechargée la prochaine fois
  }
}

async function requestCatalog(level: string): Promise<CourseSummary[] | null> {
  const sb = getSupabase();
  if (!sb) return null;
  const { data, error } = await sb
    .from('courses')
    .select(CATALOG_COLUMNS)
    .eq('level_id', level)
    .order('title')
    .limit(1000);
  if (error) {
    console.warn('[cours] catalogue indisponible :', error.message);
    return null;
  }
  const list = (data as Row[]).map(parseCourseSummary);
  catalogs.set(level, list);
  if (list.length > 0) store(level, list);
  return list;
}

function fetchCatalog(level: string): Promise<CourseSummary[] | null> {
  const running = pending.get(level);
  if (running) return running;
  const request = requestCatalog(level).finally(() => pending.delete(level));
  pending.set(level, request);
  return request;
}

export interface Catalog {
  courses: CourseSummary[];
  /** Rien à montrer pour l'instant : premier chargement de cette classe. */
  loading: boolean;
  /** Rien à montrer et le serveur ne répond pas. */
  failed: boolean;
  reload: () => void;
}

/** Catalogue de la classe. Chargé une fois par visite, seulement sur les écrans qui l'affichent. */
export function useCatalog(levelId?: string | null): Catalog {
  const level = baseLevelOf(levelId);
  const [state, setState] = useState<{ level: string; list: CourseSummary[] | null; failed: boolean }>(() => ({
    level,
    list: catalogs.get(level) ?? readStored(level),
    failed: false,
  }));

  const load = useCallback(() => {
    let active = true;
    const known = catalogs.get(level) ?? readStored(level);
    setState({ level, list: known, failed: false });
    if (!catalogs.has(level)) {
      void fetchCatalog(level).then((list) => {
        if (active) setState({ level, list: list ?? known, failed: list === null && known === null });
      });
    }
    return () => {
      active = false;
    };
  }, [level]);

  useEffect(() => load(), [load]);

  const list = state.level === level ? state.list : null;
  return { courses: list ?? [], loading: list === null && !state.failed, failed: state.failed, reload: load };
}

/** Leçon complète. `null` : cours introuvable ; `'network'` : serveur injoignable. */
export async function fetchCourse(slug: string, levelId?: string | null): Promise<Course | null | 'network'> {
  const known = lessons.get(slug);
  if (known) return known;
  const sb = getSupabase();
  if (!sb) return 'network';
  const read = async (column: 'id' | 'slug') => {
    const { data, error } = await sb.from('courses').select(`${CATALOG_COLUMNS},lesson`).eq(column, slug).limit(10);
    if (error) throw error;
    return data as unknown as Row[];
  };
  try {
    // Les anciens liens utilisent le nom court, partagé par plusieurs classes.
    let rows = await read('id');
    if (rows.length === 0) rows = await read('slug');
    const level = baseLevelOf(levelId);
    const row = rows.find((r) => r.level_id === level) ?? rows[0];
    if (!row) return null;
    const summary = parseCourseSummary(row);
    const course = { ...summary, lesson: unescapeNewlines(String(row.lesson ?? '')).trim() || summary.summary };
    lessons.set(slug, course);
    return course;
  } catch (e) {
    console.warn('[cours] leçon indisponible :', (e as Error).message);
    return 'network';
  }
}

/** Cours d'une classe et d'une matière, en respectant les matières de la série. */
export function filterCoursesForClassAndSubject(
  courses: CourseSummary[],
  levelId?: string | null,
  subjectId?: string | null
): CourseSummary[] {
  const baseLevel = AcademicLevelRules.resolveBaseLevel(levelId);
  const subject = subjectId && subjectId !== 'tous' ? AcademicLevelRules.normalizeSubjectId(subjectId) : null;
  return courses.filter(
    (c) =>
      (!subject || c.subjectId === subject) &&
      (!baseLevel ||
        baseLevel === 'tous' ||
        (AcademicLevelRules.resolveBaseLevel(c.levelId) === baseLevel &&
          AcademicLevelRules.isSubjectAvailableForLevel(
            c.subjectId,
            levelId || baseLevel,
            findSubjectById(c.subjectId).seriesAvailability
          )))
  );
}
