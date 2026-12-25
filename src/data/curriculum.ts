import { AcademicLevelRules } from '../logic/elo';

export interface SubjectModel {
  id: string;
  name: string;
  shortName: string;
  accentHex: string;
  seriesAvailability: string[] | null;
  category: 'Sciences' | 'Lettres & Humaines' | 'Langues & Arts';
}

export interface QuizQuestion {
  id: string;
  subject: string;
  prompt: string;
  options: string[];
  correctIndex: number;
  explanation: string;
  chapterRef?: string;
  /** Cours d'où vient la question, pour proposer de le revoir. */
  courseSlug?: string;
}

/** Ligne du catalogue : ce qu'il faut pour lister un cours, sans la leçon. */
export interface CourseSummary {
  slug: string;
  rawSlug?: string;
  title: string;
  subjectId: string;
  levelId: string;
  summary: string;
  estimatedMinutes: number;
}

export interface Course extends CourseSummary {
  lesson: string;
}

export interface LeaderboardEntry {
  id: string;
  name: string;
  playerTag?: string;
  elo: number;
  levelId: string;
  schoolName: string;
  rank: number;
  winRate: number;
  leagueGroup?: string;
  avatarUrl?: string;
}

export interface SchoolLeaderboardEntry {
  id: string;
  name: string;
  points: number;
  activeStudentsCount: number;
  rank: number;
  city: string;
}

export const SUBJECTS_REGISTRY: SubjectModel[] = [
  {
    id: 'maths',
    name: 'Mathématiques',
    shortName: 'Maths',
    accentHex: '#15803D',
    seriesAvailability: ['A', 'A1', 'C', 'D'],
    category: 'Sciences',
  },
  {
    id: 'physique',
    name: 'Physique-Chimie',
    shortName: 'Physique-Chimie',
    accentHex: '#1D4ED8',
    seriesAvailability: ['A', 'C', 'D'],
    category: 'Sciences',
  },
  {
    id: 'svt',
    name: 'Sciences de la Vie et de la Terre',
    shortName: 'SVT',
    accentHex: '#047857',
    seriesAvailability: ['A', 'C', 'D'],
    category: 'Sciences',
  },
  {
    id: 'philosophie',
    name: 'Philosophie',
    shortName: 'Philosophie',
    accentHex: '#6D28D9',
    seriesAvailability: null,
    category: 'Lettres & Humaines',
  },
  {
    id: 'francais',
    name: 'Français & Littérature',
    shortName: 'Français',
    accentHex: '#B45309',
    seriesAvailability: null,
    category: 'Lettres & Humaines',
  },
  {
    id: 'histoire',
    name: 'Histoire-Géographie',
    shortName: 'Histoire-Géo',
    accentHex: '#C2410C',
    seriesAvailability: null,
    category: 'Lettres & Humaines',
  },
  {
    id: 'anglais',
    name: 'Anglais',
    shortName: 'Anglais',
    accentHex: '#BE185D',
    seriesAvailability: null,
    category: 'Langues & Arts',
  },
  {
    id: 'edhc',
    name: "Éducation aux Droits de l'Homme",
    shortName: 'EDHC',
    accentHex: '#0F766E',
    seriesAvailability: null,
    category: 'Lettres & Humaines',
  },
  {
    id: 'espagnol',
    name: 'Espagnol (LV2)',
    shortName: 'Espagnol',
    accentHex: '#EA580C',
    seriesAvailability: ['A', 'A1', 'A2'],
    category: 'Langues & Arts',
  },
  {
    id: 'allemand',
    name: 'Allemand (LV2)',
    shortName: 'Allemand',
    accentHex: '#475569',
    seriesAvailability: ['A', 'A1', 'A2'],
    category: 'Langues & Arts',
  },
  {
    id: 'education-musicale',
    name: 'Éducation Musicale',
    shortName: 'Musique',
    accentHex: '#7E22CE',
    seriesAvailability: null,
    category: 'Langues & Arts',
  },
  {
    id: 'eps',
    name: 'Éducation Physique & Sportive',
    shortName: 'EPS',
    accentHex: '#0369A1',
    seriesAvailability: null,
    category: 'Langues & Arts',
  },
];

export function findSubjectById(id: string): SubjectModel {
  const normalized = AcademicLevelRules.normalizeSubjectId(id);
  return SUBJECTS_REGISTRY.find((s) => s.id === normalized) ?? SUBJECTS_REGISTRY[0];
}

export function getSubjectsForLevel(level?: string | null): SubjectModel[] {
  if (!level || level.toLowerCase() === 'tous') return SUBJECTS_REGISTRY;
  return SUBJECTS_REGISTRY.filter((s) =>
    AcademicLevelRules.isSubjectAvailableForLevel(s.id, level, s.seriesAvailability)
  );
}
