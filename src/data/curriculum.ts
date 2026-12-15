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

export interface CourseSummary {
  slug: string;
  rawSlug?: string;
  title: string;
  subjectId: string;
  levelId: string;
  summary: string;
  lesson: string;
  keyPoints: string[];
  examPitfalls: string[];
  estimatedMinutes: number;
  questions?: QuizQuestion[];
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

export const OFFICIAL_CURRICULUM_QUESTIONS: QuizQuestion[] = [
  // MATHÉMATIQUES
  {
    id: 'math_integ_01',
    subject: 'maths',
    chapterRef: 'Analyse · Calcul intégral',
    prompt: String.raw`Quelle est la valeur de l’intégrale $\int_1^2 3 \, dx$ ?`,
    options: ['0', '3', '6', '9'],
    correctIndex: 1,
    explanation: String.raw`Une primitive de la constante $3$ est $F(x) = 3x$. Donc $[3x]_1^2 = 6 - 3 = 3$.`,
  },
  {
    id: 'math_integ_02',
    subject: 'maths',
    chapterRef: 'Analyse · Théorème fondamental',
    prompt: String.raw`Si $F$ est une primitive de $f$ sur $[a, b]$, alors $\int_a^b f(x) \, dx =$ ?`,
    options: [
      String.raw`$F(b) - F(a)$`,
      String.raw`$F(a) - F(b)$`,
      String.raw`$F(b) + F(a)$`,
      String.raw`$F'(b) - F'(a)$`,
    ],
    correctIndex: 0,
    explanation: String.raw`D’après le théorème fondamental de l’analyse, $\int_a^b f(x)dx = F(b) - F(a)$.`,
  },
  {
    id: 'math_complex_01',
    subject: 'maths',
    chapterRef: 'Algèbre · Nombres complexes',
    prompt: String.raw`Quel est le module du nombre complexe $z = 3 + 4i$ ?`,
    options: ['5', '7', '25', String.raw`$\sqrt{7}$`],
    correctIndex: 0,
    explanation: String.raw`$|z| = \sqrt{3^2 + 4^2} = \sqrt{9 + 16} = \sqrt{25} = 5$.`,
  },
  {
    id: 'math_complex_02',
    subject: 'maths',
    chapterRef: 'Algèbre · Plan complexe',
    prompt: String.raw`Dans le plan complexe, quel est l’argument principal du nombre imaginaire pur $z = 2i$ ?`,
    options: [String.raw`$\frac{\pi}{2}$`, String.raw`$\pi$`, String.raw`$0$`, String.raw`$-\frac{\pi}{2}$`],
    correctIndex: 0,
    explanation: String.raw`Tout nombre imaginaire pur à partie imaginaire strictement positive a pour argument principal $\frac{\pi}{2} \pmod{2\pi}$.`,
  },
  {
    id: 'math_eqdiff_01',
    subject: 'maths',
    chapterRef: 'Analyse · Équations différentielles',
    prompt: String.raw`Quelle est la forme générale des solutions de l’équation différentielle $y' = 3y$ sur $\mathbb{R}$ ?`,
    options: [
      String.raw`$y(x) = K e^{3x}$`,
      String.raw`$y(x) = K e^{-3x}$`,
      String.raw`$y(x) = 3x + K$`,
      String.raw`$y(x) = \ln(3x) + K$`,
    ],
    correctIndex: 0,
    explanation: String.raw`Les solutions de l’équation différentielle linéaire homogène $y' = ay$ sont les fonctions $x \mapsto K e^{ax}$ où $K \in \mathbb{R}$.`,
  },
  {
    id: 'math_lim_01',
    subject: 'maths',
    chapterRef: 'Analyse · Croissances comparées',
    prompt: String.raw`Quelle est la limite $\lim_{x \to +\infty} \frac{\ln(x)}{x}$ ?`,
    options: [String.raw`$0$`, String.raw`$+\infty$`, String.raw`$1$`, String.raw`$e$`],
    correctIndex: 0,
    explanation: String.raw`Par théorème des croissances comparées en $+\infty$, toute puissance positive de $x$ l’emporte sur $\ln(x)$, donc $\lim_{x \to +\infty} \frac{\ln(x)}{x} = 0$.`,
  },

  // PHYSIQUE-CHIMIE
  {
    id: 'pc_mvt_01',
    subject: 'physique',
    chapterRef: 'Mécanique · Cinématique',
    prompt: String.raw`Dans un mouvement rectiligne uniforme, le vecteur accélération $\vec{a}$ est :`,
    options: [
      String.raw`Nul ($\vec{a} = \vec{0}$)`,
      'Constant et non nul',
      'Proportionnel au temps',
      'Colinéaire et égal au vecteur vitesse',
    ],
    correctIndex: 0,
    explanation: String.raw`Le vecteur vitesse $\vec{v}$ étant constant en norme, direction et sens, sa dérivée temporelle $\vec{a} = \frac{d\vec{v}}{dt}$ est égale au vecteur nul.`,
  },
  {
    id: 'pc_newton_01',
    subject: 'physique',
    chapterRef: 'Mécanique · Lois de Newton',
    prompt: String.raw`Selon la deuxième loi de Newton dans un référentiel galiléen :`,
    options: [
      String.raw`$\sum \vec{F}_{\text{ext}} = m \vec{a}_G$`,
      String.raw`$\sum \vec{F}_{\text{ext}} = \frac{1}{2} m \vec{v}^2$`,
      String.raw`$\sum \vec{F}_{\text{ext}} = \vec{0}$`,
      String.raw`$\sum \vec{F}_{\text{ext}} = m \vec{v}_G$`,
    ],
    correctIndex: 0,
    explanation: String.raw`Dans un référentiel galiléen, la somme vectorielle des forces extérieures appliquées à un système de masse constante $m$ vaut $\sum \vec{F}_{\text{ext}} = m \vec{a}_G$.`,
  },
  {
    id: 'pc_energie_01',
    subject: 'physique',
    chapterRef: 'Mécanique · Énergie mécanique',
    prompt: String.raw`Quelle est l’expression de l’énergie cinétique $E_c$ d’un solide de masse $m$ en translation à la vitesse $v$ ?`,
    options: [
      String.raw`$E_c = \frac{1}{2} m v^2$`,
      String.raw`$E_c = m g h$`,
      String.raw`$E_c = m v$`,
      String.raw`$E_c = \frac{1}{2} m^2 v$`,
    ],
    correctIndex: 0,
    explanation: String.raw`L’énergie cinétique de translation d’un solide de masse $m$ animé d’une vitesse $v$ est $E_c = \frac{1}{2} m v^2$ (en Joules).`,
  },
  {
    id: 'pc_frenet_01',
    subject: 'physique',
    chapterRef: 'Mécanique · Repère de Frenet',
    prompt: String.raw`Dans un mouvement circulaire uniforme de rayon $R$ et de vitesse $v$, que vaut la composante normale $a_n$ de l’accélération ?`,
    options: [
      String.raw`$a_n = \frac{v^2}{R}$`,
      String.raw`$a_n = 0$`,
      String.raw`$a_n = \frac{dv}{dt}$`,
      String.raw`$a_n = R \cdot v^2$`,
    ],
    correctIndex: 0,
    explanation: String.raw`Dans la base de Frenet $(\vec{\tau}, \vec{n})$, l’accélération normale centripète vaut toujours $a_n = \frac{v^2}{R}$.`,
  },
  {
    id: 'pc_ph_01',
    subject: 'physique',
    chapterRef: 'Chimie · Solutions aqueuses',
    prompt: String.raw`Quelle relation lie le $\text{pH}$ d’une solution aqueuse diluée à la concentration en ions oxonium $[\text{H}_3\text{O}^+]$ ?`,
    options: [
      String.raw`$\text{pH} = -\log[\text{H}_3\text{O}^+]$`,
      String.raw`$\text{pH} = \log[\text{H}_3\text{O}^+]$`,
      String.raw`$\text{pH} = 14 + \log[\text{H}_3\text{O}^+]$`,
      String.raw`$\text{pH} = -\ln[\text{H}_3\text{O}^+]$`,
    ],
    correctIndex: 0,
    explanation: String.raw`Par définition, $\text{pH} = -\log_{10}([\text{H}_3\text{O}^+]) \iff [\text{H}_3\text{O}^+] = 10^{-\text{pH}}\text{ mol}\cdot\text{L}^{-1}$.`,
  },

  // SVT
  {
    id: 'svt_adn_01',
    subject: 'svt',
    chapterRef: 'Biologie cellulaire · Synthèse des protéines',
    prompt:
      'Quelle molécule intermédiaire transporte l’information génétique du noyau vers les ribosomes du cytoplasme ?',
    options: [
      'L’ARN messager (ARNm)',
      'L’ADN polymérase',
      'Le réticulum endoplasmique',
      'L’ATP synthétase',
    ],
    correctIndex: 0,
    explanation:
      'L’ARNm est synthétisé dans le noyau lors de la transcription à partir du brin transcrit de l’ADN, puis exporté par les pores nucléaires vers les ribosomes.',
  },
  {
    id: 'svt_meiose_01',
    subject: 'svt',
    chapterRef: 'Génétique · Méiose et Fécondation',
    prompt:
      'Lors de quelle phase de la méiose se déroule le brassage intrachromosomique (crossing-over) ?',
    options: ['Prophase I', 'Anaphase I', 'Métaphase II', 'Télophase II'],
    correctIndex: 0,
    explanation:
      'Le crossing-over (échange réciproque de fragments de chromatides non sœurs) se produit lors de l’appariement des chromosomes homologues en prophase I.',
  },
  {
    id: 'svt_neuro_01',
    subject: 'svt',
    chapterRef: 'Neurophysiologie · Transmission synaptique',
    prompt:
      'Quel est le neurotransmetteur libéré au niveau de la plaque motrice neuromusculaire ?',
    options: ['L’acétylcholine', 'La dopamine', 'L’adrénaline', 'Le GABA'],
    correctIndex: 0,
    explanation:
      'Dans la synapse neuromusculaire excitatrice, l’arrivée du potentiel d’action présynaptique déclenche l’exocytose Ca²⁺-dépendante d’acétylcholine.',
  },
  {
    id: 'svt_immuno_01',
    subject: 'svt',
    chapterRef: 'Immunologie · Réponse adaptative',
    prompt:
      'Quelles cellules immunitaires sont les cibles principales du virus du VIH en raison de leur récepteur membranaire ?',
    options: [
      'Les lymphocytes T4 (porteurs du marqueur CD4)',
      'Les lymphocytes B sécréteurs d’anticorps',
      'Les hématies (globules rouges)',
      'Les granulocytes neutrophiles',
    ],
    correctIndex: 0,
    explanation:
      'La protéine gp120 du VIH se fixe spécifiquement sur le récepteur CD4 des lymphocytes T4, pivots de la réponse immunitaire spécifique.',
  },

  // HISTOIRE-GÉOGRAPHIE
  {
    id: 'hg_ci_01',
    subject: 'histoire',
    chapterRef: 'Histoire · Décolonisation en Afrique',
    prompt:
      'À quelle date la République de Côte d’Ivoire a-t-elle proclamé son indépendance ?',
    options: ['7 août 1960', '7 août 1958', '1er janvier 1960', '3 août 1960'],
    correctIndex: 0,
    explanation:
      'La Côte d’Ivoire accède à la souveraineté internationale le 7 août 1960 sous la direction de Félix Houphouët-Boigny.',
  },
  {
    id: 'hg_onu_01',
    subject: 'histoire',
    chapterRef: 'Relations Internationales · L’ONU',
    prompt:
      'Lors de quelle conférence fut signée la Charte fondatrice de l’Organisation des Nations Unies (ONU) en juin 1945 ?',
    options: [
      'Conférence de San Francisco',
      'Conférence de Yalta',
      'Conférence de Bretton Woods',
      'Conférence de Bandung',
    ],
    correctIndex: 0,
    explanation:
      'La Charte des Nations Unies a été signée le 26 juin 1945 par 50 États à l’issue de la Conférence de San Francisco.',
  },
  {
    id: 'hg_eco_01',
    subject: 'histoire',
    chapterRef: 'Géographie · Économie ivoirienne',
    prompt:
      'Quelle culture d’exportation place la Côte d’Ivoire au premier rang mondial de la production ?',
    options: ['Le cacao', 'Le café arabica', 'Le coton', 'La canne à sucre'],
    correctIndex: 0,
    explanation:
      'La Côte d’Ivoire fournit plus de 40 % de la production mondiale de fèves de cacao, pilier du secteur primaire national.',
  },

  // PHILOSOPHIE
  {
    id: 'philo_descartes_01',
    subject: 'philosophie',
    chapterRef: 'Le Sujet · Conscience et Inconscient',
    prompt:
      'Pour René Descartes dans les « Méditations métaphysiques », quelle est la première certitude qui résiste au doute méthodique ?',
    options: [
      'Le Cogito (« Je pense, donc je suis »)',
      'L’existence du monde sensible',
      'La fiabilité immédiate des sens',
      'L’inconscient psychique',
    ],
    correctIndex: 0,
    explanation:
      'Même si un malin génie me trompe en tout, il faut nécessairement que j’existe au moment où je doute et pense : « Cogito, ergo sum ».',
  },
  {
    id: 'philo_kant_01',
    subject: 'philosophie',
    chapterRef: 'La Morale · Le Devoir et la Liberté',
    prompt:
      'Chez Emmanuel Kant, comment qualifie-t-on le commandement moral universel et inconditionnel de la raison pratique ?',
    options: [
      'L’impératif catégorique',
      'L’impératif hypothétique',
      'Le relativisme culturel',
      'Le calcul utilitariste',
    ],
    correctIndex: 0,
    explanation:
      'L’impératif catégorique ordonne une action comme bonne en soi, universalisable sans condition d’intérêt particulier.',
  },
  {
    id: 'philo_sartre_01',
    subject: 'philosophie',
    chapterRef: 'Existentialisme · Liberté et Responsabilité',
    prompt:
      'Quelle formule résume la thèse existentialiste de Jean-Paul Sartre concernant la nature humaine ?',
    options: [
      '« L’existence précède l’essence »',
      '« L’homme est un loup pour l’homme »',
      '« Nul n’est méchant volontairement »',
      '« Le moi n’est pas maître dans sa propre maison »',
    ],
    correctIndex: 0,
    explanation:
      'Pour Sartre, l’homme surgit d’abord dans le monde (existe), puis se définit librement par ses actes et ses choix (son essence).',
  },

  // FRANÇAIS & LITTÉRATURE
  {
    id: 'fra_lumieres_01',
    subject: 'francais',
    chapterRef: 'Histoire littéraire · XVIIIe siècle',
    prompt:
      'Au XVIIIe siècle, quel mouvement intellectuel et littéraire réunit Voltaire, Diderot, Rousseau et Montesquieu ?',
    options: [
      'Le mouvement des Lumières',
      'Le Romantisme',
      'Le Classicisme',
      'Le Surréalisme',
    ],
    correctIndex: 0,
    explanation:
      'Les philosophes des Lumières défendent l’esprit critique, la tolérance et la diffusion du savoir (L’Encyclopédie) contre l’obscurantisme.',
  },
  {
    id: 'fra_kourouma_01',
    subject: 'francais',
    chapterRef: 'Roman africain · Post-indépendance',
    prompt:
      'Quel écrivain ivoirien est l’auteur du célèbre roman « Les Soleils des indépendances » (1968) ?',
    options: [
      'Ahmadou Kourouma',
      'Bernard Binlin Dadié',
      'Amadou Koné',
      'Véronique Tadjo',
    ],
    correctIndex: 0,
    explanation:
      'Publié en 1968, « Les Soleils des indépendances » d’Ahmadou Kourouma marque le renouveau esthétique et linguistique du roman africain.',
  },

  // ANGLAIS, EDHC, ESPAGNOL, ALLEMAND, MUSIQUE, EPS
  {
    id: 'ang_cond_01',
    subject: 'anglais',
    chapterRef: 'Grammar · Conditional Sentences',
    prompt:
      'Complétez : « If she had studied harder for the exam, she ___ passed. »',
    options: ['would have', 'will have', 'had', 'would'],
    correctIndex: 0,
    explanation:
      'Third conditional (irréel du passé) : If + Past Perfect (had studied), would have + past participle (passed).',
  },
  {
    id: 'ang_passive_01',
    subject: 'anglais',
    chapterRef: 'Grammar · Passive Voice',
    prompt:
      'Quelle est la forme passive correcte de : « The students solved the equation » ?',
    options: [
      'The equation was solved by the students.',
      'The equation is solved by the students.',
      'The equation has solved by the students.',
      'The equation were solved by the students.',
    ],
    correctIndex: 0,
    explanation:
      'Au prétérit passif (Past Simple Passive) : was/were + participe passé du verbe.',
  },
  {
    id: 'edhc_inst_01',
    subject: 'edhc',
    chapterRef: 'Institutions de la République',
    prompt:
      'En République de Côte d’Ivoire, quelle institution détient le pouvoir législatif (vote de la loi) ?',
    options: [
      'Le Parlement (Assemblée nationale et Sénat)',
      'Le Conseil constitutionnel',
      'La Cour de cassation',
      'Le Gouvernement',
    ],
    correctIndex: 0,
    explanation:
      'Conformément à la Constitution ivoirienne, le pouvoir législatif est exercé conjointement par l’Assemblée nationale et le Sénat.',
  },
  {
    id: 'esp_gram_01',
    subject: 'espagnol',
    chapterRef: 'Gramática · El Subjuntivo',
    prompt:
      'Complétez avec la forme correcte du subjonctif : « Es necesario que tú ___ la verdad. »',
    options: ['digas', 'dices', 'decir', 'dirás'],
    correctIndex: 0,
    explanation:
      'L’expression d’obligation impersonnelle « Es necesario que » entraîne obligatoirement l’emploi du subjonctif présent (« digas »).',
  },
  {
    id: 'all_gram_01',
    subject: 'allemand',
    chapterRef: 'Grammatik · Nebensätze',
    prompt:
      'Quelle est la place du verbe conjugué dans une proposition subordonnée introduite par « weil » en allemand ?',
    options: [
      'En toute fin de proposition',
      'En deuxième position',
      'En première position',
      'Juste après le sujet',
    ],
    correctIndex: 0,
    explanation:
      'La conjonction de subordination « weil » rejette systématiquement le verbe conjugué à la fin de la proposition subordonnée.',
  },
  {
    id: 'mus_solf_01',
    subject: 'education-musicale',
    chapterRef: 'Solfège · Rythme et Mesure',
    prompt:
      'En solfège, combien de temps vaut une blanche dans une mesure à 4/4 ?',
    options: ['2 temps', '1 temps', '4 temps', '1/2 temps'],
    correctIndex: 0,
    explanation:
      'Dans une mesure à 4/4, la ronde vaut 4 temps, la blanche vaut 2 temps et la noire vaut 1 temps.',
  },
  {
    id: 'eps_physio_01',
    subject: 'eps',
    chapterRef: 'Physiologie de l’effort',
    prompt:
      'Quel est l’objectif physiologique principal de l’échauffement cardiovasculaire et articulaire avant une épreuve ?',
    options: [
      'Élever la température corporelle et prévenir les blessures',
      'Épuiser les réserves de glycogène musculaire',
      'Diminuer la fréquence cardiaque d’effort',
      'Bloquer la thermorégulation',
    ],
    correctIndex: 0,
    explanation:
      'L’échauffement progressif active le système cardiorespiratoire, augmente la vascularisation musculaire et améliore l’élasticité tendineuse.',
  },
];

export function selectQuestionsForBattle(subjectId?: string | null, count = 5): QuizQuestion[] {
  const normalized = subjectId ? AcademicLevelRules.normalizeSubjectId(subjectId) : null;
  let pool = [...OFFICIAL_CURRICULUM_QUESTIONS];

  if (normalized && normalized !== 'tous') {
    const subjectMatches = pool.filter((q) => q.subject === normalized);
    if (subjectMatches.length >= count) {
      pool = subjectMatches;
    } else if (subjectMatches.length > 0) {
      const others = pool.filter((q) => q.subject !== normalized);
      pool = [...subjectMatches, ...others.slice(0, count - subjectMatches.length)];
    }
  }

  // Deterministic-friendly shuffle for variety while preserving valid indices
  const shuffled = [...pool];
  for (let i = shuffled.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [shuffled[i], shuffled[j]] = [shuffled[j], shuffled[i]];
  }
  return shuffled.slice(0, count);
}

export const OFFICIAL_COURSES: CourseSummary[] = [
  {
    slug: 'equations-differentielles',
    title: 'Équations différentielles linéaires du 1er ordre',
    subjectId: 'maths',
    levelId: 'terminale',
    summary: String.raw`Étude des équations $y' = ay$ et $y' + ay = b$, problème de Cauchy et modélisation des régimes transitoires ou de décroissance radioactive.`,
    lesson: String.raw`## 1. Équation homogène $y' = ay$
Soit $a \in \mathbb{R}^*$. Les solutions sur $\mathbb{R}$ de l’équation différentielle homogène $y' = ay$ sont l’ensemble des fonctions dérivables définies par :
$$y(x) = K e^{ax} \quad \text{où } K \in \mathbb{R}$$

> **Théorème fondamental :** Toute solution de $y' - ay = 0$ sur $\mathbb{R}$ est de la forme $x \mapsto K e^{ax}$. Le signe du coefficient $a$ détermine le comportement asymptotique en $+\infty$.

## 2. Équation avec second membre constant $y' + ay = b$
Lorsque $a \neq 0$, l’équation admet une solution particulière constante $y_p(x) = \frac{b}{a}$. La solution générale sur $\mathbb{R}$ s’obtient en additionnant la solution homogène et la solution particulière :
$$y(x) = K e^{-ax} + \frac{b}{a} \quad (K \in \mathbb{R})$$

| Équation différentielle | Solution particulière $y_p$ | Solution générale $y(x)$ |
|---|---|---|
| $y' = ay$ | $y_p(x) = 0$ | $K e^{ax}$ |
| $y' + ay = 0$ | $y_p(x) = 0$ | $K e^{-ax}$ |
| $y' + ay = b$ | $y_p(x) = \frac{b}{a}$ | $K e^{-ax} + \frac{b}{a}$ |

## 3. Unicité (Condition initiale de Cauchy)
Pour tout couple de réels $(x_0, y_0)$, il existe une **unique** fonction solution sur $\mathbb{R}$ vérifiant la condition initiale $y(x_0) = y_0$. En remplaçant $x$ par $x_0$, on détermine explicitement la constante :
$$K = \left(y_0 - \frac{b}{a}\right) e^{a x_0}$$`,
    keyPoints: [
      String.raw`L’équation linéaire homogène $y' = ay$ admet pour solutions : $y(x) = K e^{ax}$ avec $K \in \mathbb{R}$.`,
      String.raw`Pour $y' + ay = b$ ($a \neq 0$), la solution générale est $y(x) = K e^{-ax} + \frac{b}{a}$.`,
      String.raw`Le problème de Cauchy : une condition initiale $y(x_0) = y_0$ fixe la constante $K$ de manière unique.`,
    ],
    examPitfalls: [
      String.raw`Confusion fréquente de signe : pour $y' + ay = 0$, on réécrit $y' = -ay$, donc l’exposant est $-ax$ ($e^{-ax}$) et non $+ax$.`,
      String.raw`Oubli de quantification : toujours préciser explicitement $K \in \mathbb{R}$ dans la rédaction de la copie de Baccalauréat.`,
    ],
    estimatedMinutes: 10,
  },
  {
    slug: 'nombres-complexes-geometrie',
    title: 'Nombres complexes : forme trigonométrique et exponentielle',
    subjectId: 'maths',
    levelId: 'terminale',
    summary: String.raw`Module $|z|$, argument $\arg(z)$, formules d’Euler et de Moivre, et interprétation géométrique des transformations du plan.`,
    lesson: String.raw`## 1. Écriture algébrique, conjugué et module
Tout nombre complexe $z \in \mathbb{C}$ s’écrit de manière unique sous forme algébrique $z = a + ib$ avec $(a,b) \in \mathbb{R}^2$. Son conjugué est $\bar{z} = a - ib$ et son module vaut :
$$|z| = \sqrt{z \bar{z}} = \sqrt{a^2 + b^2}$$

## 2. Forme exponentielle et formules d’Euler
Pour tout $z \neq 0$ de module $r = |z| > 0$ et d’argument $\theta = \arg(z) \pmod{2\pi}$ :
$$z = r(\cos\theta + i\sin\theta) = r e^{i\theta}$$

> **Formules d’Euler & de Moivre :** Pour tout réel $\theta \in \mathbb{R}$ et tout entier $n \in \mathbb{Z}$ :
$$\cos\theta = \frac{e^{i\theta} + e^{-i\theta}}{2}, \quad \sin\theta = \frac{e^{i\theta} - e^{-i\theta}}{2i}, \quad (\cos\theta + i\sin\theta)^n = \cos(n\theta) + i\sin(n\theta)$$

## 3. Interprétation géométrique dans le plan complexe
Soient $A(z_A)$, $B(z_B)$, $C(z_C)$ trois points distincts du plan complexe muni d’un repère orthonormé direct $(O; \vec{u}, \vec{v})$ :
- La distance entre $A$ et $B$ est donnée par $AB = |z_B - z_A|$.
- L’angle orienté $(\vec{AB}, \vec{AC})$ est donné par $\arg\left(\frac{z_C - z_A}{z_B - z_A}\right) \pmod{2\pi}$.`,
    keyPoints: [
      String.raw`Module d’un quotient et d’un produit : $|z \cdot z'| = |z| \cdot |z'|$ et $\left|\frac{z}{z'}\right| = \frac{|z|}{|z'|}$.`,
      String.raw`Propriété fondamentale des arguments : $\arg(z \cdot z') \equiv \arg(z) + \arg(z') \pmod{2\pi}$.`,
      String.raw`Alignement et orthogonalité : $\frac{z_C - z_A}{z_B - z_A} \in \mathbb{R}^* \iff (AB) \parallel (AC)$ ; $\frac{z_C - z_A}{z_B - z_A} \in i\mathbb{R}^* \iff (AB) \perp (AC)$.`,
    ],
    examPitfalls: [
      String.raw`Dans $z = r e^{i\theta}$, le réel $r$ doit impérativement être strictement positif ($r > 0$). Si $z = -3 e^{i\theta}$, écrire $z = 3 e^{i(\theta + \pi)}$.`,
    ],
    estimatedMinutes: 14,
  },
  {
    slug: 'calcul-integral-primitives',
    title: 'Calcul intégral, primitives et calcul d’aires',
    subjectId: 'maths',
    levelId: 'terminale',
    summary: String.raw`Théorème fondamental de l’analyse, linéarité, positivité, intégration par parties (IPP) et valeur moyenne sur $[a,b]$.`,
    lesson: String.raw`## 1. Intégrale d’une fonction continue
Soit $f$ une fonction continue sur un intervalle $[a, b]$ et $F$ une primitive de $f$ sur $[a, b]$ ($F' = f$). Alors l’intégrale de $f$ entre $a$ et $b$ ne dépend pas du choix de la primitive :
$$\int_a^b f(x)\,dx = \Big[F(x)\Big]_a^b = F(b) - F(a)$$

## 2. Formule d’Intégration Par Parties (IPP)
Soient $u$ et $v$ deux fonctions de classe $\mathcal{C}^1$ sur $[a,b]$. Alors :
$$\int_a^b u(x)v'(x)\,dx = \Big[u(x)v(x)\Big]_a^b - \int_a^b u'(x)v(x)\,dx$$

> **Valeur moyenne :** La valeur moyenne de $f$ sur $[a,b]$ ($a < b$) est le réel $\mu = \frac{1}{b-a}\int_a^b f(x)\,dx$.`,
    keyPoints: [
      String.raw`Relation de Chasles : $\int_a^c f(x)\,dx + \int_c^b f(x)\,dx = \int_a^b f(x)\,dx$.`,
      String.raw`Inégalité de la moyenne : si $m \le f(x) \le M$ sur $[a,b]$, alors $m(b-a) \le \int_a^b f(x)\,dx \le M(b-a)$.`,
    ],
    examPitfalls: [
      String.raw`Attention au signe de l’aire : si $f \le 0$ sur $[a,b]$, l’aire géométrique (en u.a.) vaut $-\int_a^b f(x)\,dx$.`,
    ],
    estimatedMinutes: 12,
  },
  {
    slug: 'derivation-etude-fonctions',
    title: 'Dérivation, tangentes et variations de fonctions',
    subjectId: 'maths',
    levelId: 'premiere',
    summary: String.raw`Nombre dérivé $f'(a)$, équation de la tangente, dérivées des fonctions usuelles et théorème de Lagrange sur le signe de $f'(x)$.`,
    lesson: String.raw`## 1. Nombre dérivé et équation de la tangente
Une fonction $f$ est dérivable en $a$ si le taux d’accroissement admet une limite finie quand $h \to 0$ :
$$f'(a) = \lim_{h \to 0} \frac{f(a+h) - f(a)}{h}$$

L’équation réduite de la tangente $\mathcal{T}_a$ à la courbe $\mathcal{C}_f$ au point d’abscisse $a$ est :
$$y = f'(a)(x - a) + f(a)$$

## 2. Opérations sur les fonctions dérivables
| Fonction | Fonction dérivée | Condition |
|---|---|---|
| $u \cdot v$ | $u'v + uv'$ | sur $I$ |
| $\frac{u}{v}$ | $\frac{u'v - uv'}{v^2}$ | $v(x) \neq 0$ |
| $u^n$ | $n \cdot u' \cdot u^{n-1}$ | $n \in \mathbb{N}^*$ |`,
    keyPoints: [
      String.raw`Si $f'(x) > 0$ sur un intervalle $I$, alors $f$ est strictement croissante sur $I$.`,
      String.raw`Un extremum local sur un ouvert annule la dérivée ($f'(x_0) = 0$) avec changement de signe de $f'(x)$.`,
    ],
    examPitfalls: [
      String.raw`Ne jamais dériver un quotient en écrivant $\frac{u'}{v'}$ : utiliser impérativement $\left(\frac{u}{v}\right)' = \frac{u'v - uv'}{v^2}$.`,
    ],
    estimatedMinutes: 11,
  },
  {
    slug: 'calcul-vectoriel-seconde',
    title: 'Calcul vectoriel, colinéarité et repérage dans le plan',
    subjectId: 'maths',
    levelId: 'seconde',
    summary: String.raw`Relation de Chasles, coordonnées d’un vecteur $\vec{AB}$, déterminant $\det(\vec{u}, \vec{v})$ et critères d’alignement.`,
    lesson: String.raw`## 1. Relation de Chasles et coordonnées
Pour tous points $A(x_A, y_A)$, $B(x_B, y_B)$ et $C$ du plan :
$$\vec{AB} + \vec{BC} = \vec{AC} \quad \text{et} \quad \vec{AB}\begin{pmatrix} x_B - x_A \\ y_B - y_A \end{pmatrix}$$

## 2. Déterminant et colinéarité
Deux vecteurs $\vec{u}\begin{pmatrix} x \\ y \end{pmatrix}$ et $\vec{v}\begin{pmatrix} x' \\ y' \end{pmatrix}$ sont colinéaires si et seulement si leur déterminant est nul :
$$\det(\vec{u}, \vec{v}) = x y' - x' y = 0$$`,
    keyPoints: [
      String.raw`Milieu $I$ du segment $[AB]$ : $x_I = \frac{x_A + x_B}{2}$ et $y_I = \frac{y_A + y_B}{2}$.`,
      String.raw`Norme dans un repère orthonormé : $AB = \|\vec{AB}\| = \sqrt{(x_B - x_A)^2 + (y_B - y_A)^2}$.`,
    ],
    examPitfalls: [
      String.raw`Toujours écrire les coordonnées de $\vec{AB}$ dans le sens « extrémité moins origine » : $(x_B - x_A ; y_B - y_A)$.`,
    ],
    estimatedMinutes: 9,
  },
  {
    slug: 'thales-pythagore-trigonometrie',
    title: 'Théorèmes de Pythagore, de Thalès et trigonométrie',
    subjectId: 'maths',
    levelId: 'troisieme',
    summary: String.raw`Relations métriques dans le triangle rectangle, configuration de Thalès et rapports trigonométriques $\cos$, $\sin$, $\tan$.`,
    lesson: String.raw`## 1. Théorème de Pythagore
Dans un triangle $ABC$ rectangle en $A$, le carré de l’hypoténuse est égal à la somme des carrés des deux autres côtés :
$$BC^2 = AB^2 + AC^2$$

## 2. Théorème de Thalès
Si $(BM)$ et $(CN)$ sont sécantes en $A$ et si $(MN) \parallel (BC)$, alors :
$$\frac{AM}{AB} = \frac{AN}{AC} = \frac{MN}{BC}$$

> **Identité fondamentale :** Pour tout angle aigu $\widehat{A}$, on a toujours $\cos^2(\widehat{A}) + \sin^2(\widehat{A}) = 1$ et $\tan(\widehat{A}) = \frac{\sin(\widehat{A})}{\cos(\widehat{A})}$.`,
    keyPoints: [
      String.raw`Moyens mnémotechniques : **SOH CAH TOA** ($\sin = \frac{\text{Opposé}}{\text{Hypoténuse}}$, $\cos = \frac{\text{Adjacent}}{\text{Hypoténuse}}$, $\tan = \frac{\text{Opposé}}{\text{Adjacent}}$).`,
      String.raw`La réciproque de Thalès exige de vérifier l’égalité des rapports ET l’ordre d’alignement des points.`,
    ],
    examPitfalls: [
      String.raw`Pour prouver qu’un triangle N’EST PAS rectangle, on invoque la contraposée du théorème de Pythagore (et non la réciproque).`,
    ],
    estimatedMinutes: 10,
  },
  {
    slug: 'cinematique-dynamique',
    title: 'Cinématique et 2ème loi de Newton',
    subjectId: 'physique',
    levelId: 'terminale',
    summary: String.raw`Vecteurs position $\vec{r}(t)$, vitesse $\vec{v}(t)$ et accélération $\vec{a}(t)$. Étude dans le repère cartésien et la base de Frenet.`,
    lesson: String.raw`## 1. Vecteurs cinématiques
Dans un référentiel d’étude muni d’un repère d’espace $(O; \vec{i}, \vec{j}, \vec{k})$ et d’une horloge :
$$\vec{v}(t) = \frac{d\vec{OM}}{dt} \quad \text{et} \quad \vec{a}(t) = \frac{d\vec{v}}{dt} = \frac{d^2\vec{OM}}{dt^2}$$

## 2. Repère de Frenet $(\vec{\tau}, \vec{n})$
Pour une trajectoire curviligne de rayon de courbure $R$, le vecteur accélération se décompose en une composante tangentielle et une composante normale centripète :
$$\vec{a} = a_t \vec{\tau} + a_n \vec{n} = \frac{dv}{dt}\vec{\tau} + \frac{v^2}{R}\vec{n}$$

## 3. Deuxième loi de Newton (Théorème du centre d’inertie)
> **Énoncé :** Dans un référentiel galiléen, la somme vectorielle des forces extérieures appliquées à un système de masse constante $m$ est égale au produit de sa masse par le vecteur accélération de son centre d’inertie $G$ :
$$\sum \vec{F}_{\text{ext}} = m \vec{a}_G$$`,
    keyPoints: [
      String.raw`Vecteur vitesse : $\vec{v}(t) = \frac{d\vec{r}}{dt}$, toujours tangent à la trajectoire et orienté dans le sens du mouvement.`,
      String.raw`Base de Frenet : $\vec{a} = \frac{dv}{dt}\vec{\tau} + \frac{v^2}{R}\vec{n}$.`,
      String.raw`Deuxième loi de Newton : $\sum \vec{F}_{\text{ext}} = m \vec{a}_G$ dans un référentiel galiléen.`,
    ],
    examPitfalls: [
      String.raw`Dans un mouvement circulaire uniforme ($v = \text{cte}$), l’accélération n’est PAS nulle : elle est purement normale et centripète ($a_n = \frac{v^2}{R}$).`,
      String.raw`Toujours définir le système étudié, le référentiel supposé galiléen et le bilan des forces avant d’écrire $\sum \vec{F}_{\text{ext}} = m \vec{a}_G$.`,
    ],
    estimatedMinutes: 12,
  },
  {
    slug: 'acides-bases-ph-solutions',
    title: 'Acides et bases en solution aqueuse : pH et constante Ka',
    subjectId: 'physique',
    levelId: 'terminale',
    summary: String.raw`Définition de Brønsted, autoprotolyse de l’eau $K_e$, constante d’acidité $K_a$, $\text{pK}_a$ et diagrammes de prédominance.`,
    lesson: String.raw`## 1. pH et produit ionique de l’eau
Pour toute solution aqueuse diluée, le potentiel hydrogène est défini par :
$$\text{pH} = -\log_{10}\left([\text{H}_3\text{O}^+]\right) \iff [\text{H}_3\text{O}^+] = 10^{-\text{pH}}\text{ mol}\cdot\text{L}^{-1}$$

À $25^\circ\text{C}$, le produit ionique de l’eau vaut $K_e = [\text{H}_3\text{O}^+]\cdot[\text{HO}^-] = 10^{-14}$ ($\text{pK}_e = 14$).

## 2. Constante d’acidité $K_a$ et relation d’Henderson-Hasselbalch
Pour un couple acide/base $\text{AH}/\text{A}^-$, la constante d’équilibre de la réaction avec l’eau est :
$$K_a = \frac{[\text{A}^-]_{\text{éq}}\cdot[\text{H}_3\text{O}^+]_{\text{éq}}}{[\text{AH}]_{\text{éq}}} \quad \text{et} \quad \text{pH} = \text{pK}_a + \log_{10}\left(\frac{[\text{A}^-]}{[\text{AH}]}\right)$$`,
    keyPoints: [
      String.raw`Si $\text{pH} < \text{pK}_a$, la forme acide $\text{AH}$ prédomine ; si $\text{pH} > \text{pK}_a$, la forme basique $\text{A}^-$ prédomine.`,
      String.raw`À la demi-équivalence d’un titrage d’un acide faible par une base forte, on a exactement $\text{pH} = \text{pK}_a$.`,
    ],
    examPitfalls: [
      String.raw`Ne pas oublier de convertir les volumes en Litres ($\text{L}$) lors du calcul des quantités de matière $n = C \cdot V$.`,
    ],
    estimatedMinutes: 13,
  },
  {
    slug: 'travail-energie-cinetique',
    title: 'Travail d’une force et théorème de l’énergie cinétique',
    subjectId: 'physique',
    levelId: 'premiere',
    summary: String.raw`Travail d’une force constante $W_{AB}(\vec{F})$, énergie cinétique $E_c = \frac{1}{2}mv^2$, énergie potentielle de pesanteur et conservation.`,
    lesson: String.raw`## 1. Travail d’une force constante sur un déplacement rectiligne
Le travail d’une force constante $\vec{F}$ lors d’un déplacement rectiligne de $A$ vers $B$ est le produit scalaire :
$$W_{AB}(\vec{F}) = \vec{F}\cdot\vec{AB} = F \cdot AB \cdot \cos(\alpha)$$

## 2. Théorème de l’Énergie Cinétique (TEC)
Dans un référentiel galiléen, la variation de l’énergie cinétique d’un solide de masse $m$ entre deux instants est égale à la somme algébrique des travaux des forces extérieures :
$$\Delta E_c = \frac{1}{2}mv_B^2 - \frac{1}{2}mv_A^2 = \sum W_{AB}(\vec{F}_{\text{ext}})$$`,
    keyPoints: [
      String.raw`Travail du poids : $W_{AB}(\vec{P}) = mg(z_A - z_B)$, indépendant du chemin suivi (force conservative).`,
      String.raw`Une force perpendiculaire à la trajectoire ($\alpha = 90^\circ$) effectue un travail nul ($W = 0\text{ J}$).`,
    ],
    examPitfalls: [
      String.raw`Toujours convertir la masse $m$ en kilogrammes ($\text{kg}$) et la vitesse $v$ en $\text{m}\cdot\text{s}^{-1}$ (diviser les $\text{km}\cdot\text{h}^{-1}$ par $3{,}6$).`,
    ],
    estimatedMinutes: 11,
  },
  {
    slug: 'genetique-brassages',
    title: 'Brassages génétiques au cours de la méiose',
    subjectId: 'svt',
    levelId: 'terminale',
    summary: String.raw`Passage de la diploïdie $(2n)$ à l’haploïdie $(n)$, crossing-over en prophase I, migration aléatoire en anaphase I et test-cross.`,
    lesson: String.raw`## 1. La méiose : passage de la phase diploïde $(2n)$ à la phase haploïde $(n)$
Précédée d’une seule réplication semi-conservative d’ADN en interphase, la méiose comporte deux divisions successives produisant 4 cellules haploïdes :
1. **Division réductionnelle (Méiose I) :** séparation des chromosomes homologues ($2n \to n$ chromosomes à 2 chromatides).
2. **Division équationnelle (Méiose II) :** séparation des chromatides sœurs ($n$ chromosomes à 1 chromatide).

## 2. Les deux mécanismes de brassage allélique
| Type de brassage | Phase clé | Mécanisme cellulaire | Conséquence génétique |
|---|---|---|---|
| **Intrachromosomique** | Prophase I | Crossing-over au niveau des chiasmas | Chromatidiennes recombinées |
| **Interchromosomique** | Anaphase I | Migration aléatoire des homologues | $2^n$ combinaisons de gamètes |

> **Croisement-test (Test-Cross) :** Le croisement d’un individu hétérozygote F1 avec un homozygote double récessif révèle directement les proportions des gamètes produits par F1.`,
    keyPoints: [
      'Brassage intrachromosomique : échange de fragments de chromatides (crossing-over) en prophase I.',
      'Brassage interchromosomique : ségrégation aléatoire des paires d’homologues en anaphase I.',
      'Croisement-test (test-cross) : révèle directement les proportions des gamètes produits par l’individu hétérozygote.',
    ],
    examPitfalls: [
      'Ne pas confondre les proportions d’un test-cross : 4 phénotypes équiprobables (25 % chacun) indiquent des gènes indépendants, tandis que 2 phénotypes parentaux majoritaires (> 50 %) et 2 recombinés minoritaires indiquent des gènes liés.',
    ],
    estimatedMinutes: 11,
  },
  {
    slug: 'neurophysiologie-synapse',
    title: 'Potentiel d’action et transmission synaptique',
    subjectId: 'svt',
    levelId: 'terminale',
    summary: String.raw`Potentiel de repos $(-70\text{ mV})$, dépolarisation par flux de $\text{Na}^+$, repolarisation $\text{K}^+$ et exocytose d’acétylcholine.`,
    lesson: String.raw`## 1. Du potentiel de repos au potentiel d’action
Au repos, la membrane plasmique du neurone présente une d.d.p. transmembranaire de $-70\text{ mV}$ entretenue par la pompe $\text{Na}^+/\text{K}^+$ ATPase. Lorsqu’une stimulation dépasse le seuil d’excitabilité ($-50\text{ mV}$), un **potentiel d’action** obéissant à la loi du *tout ou rien* est généré :
- **Dépolarisation (+30 mV) :** ouverture des canaux voltage-dépendants à $\text{Na}^+$ (entrée massive de $\text{Na}^+$).
- **Repolarisation et hyperpolarisation :** fermeture des canaux $\text{Na}^+$ et ouverture des canaux à $\text{K}^+$ (sortie de $\text{K}^+$).

## 2. Fonctionnement d’une synapse chimique
> **Séquence synaptique :** Arrivée du PA présynaptique $\to$ entrée d’ions $\text{Ca}^{2+}$ $\to$ exocytose des vésicules de neurotransmetteur (ex. acétylcholine) dans la fente synaptique $\to$ fixation sur les récepteurs-canaux postsynaptiques.`,
    keyPoints: [
      String.raw`Le message nerveux est codé en **fréquence de potentiels d’action** le long de l’axone, et en **concentration de neurotransmetteur** dans la fente synaptique.`,
      String.raw`Synapse excitatrice (PPSE, entrée de $\text{Na}^+$) vs synapse inhibitrice (PPSI, entrée de $\text{Cl}^-$ par le GABA).`,
    ],
    examPitfalls: [
      'L’amplitude d’un potentiel d’action sur une fibre isolée ne varie jamais avec l’intensité de stimulation : seule la fréquence des PA augmente.',
    ],
    estimatedMinutes: 12,
  },
  {
    slug: 'decolonisation-cote-divoire',
    title: 'Accession à l’indépendance de la Côte d’Ivoire (1944–1960)',
    subjectId: 'histoire',
    levelId: 'terminale',
    summary:
      'Du Syndicat Agricole Africain (1944) et de la conférence de Brazzaville à la proclamation de l’indépendance le 7 août 1960.',
    lesson: `## 1. L’éveil syndical et politique (1944–1950)
En juillet 1944, Félix Houphouët-Boigny fonde à Abidjan le **Syndicat Agricole Africain (SAA)** pour défendre les planteurs ivoiriens face aux discriminations coloniales. En avril 1946, la loi Houphouët-Boigny abolit le travail forcé et le **PDCI-RDA** devient le fer de lance de l’émancipation politique.

## 2. Repères chronologiques majeurs (1944–1960)
| Date historique | Événement majeur | Portée politique |
|---|---|---|
| **Janvier 1944** | Conférence de Brazzaville | Promesse de réformes administratives sans autonomie |
| **11 avril 1946** | Loi Houphouët-Boigny | Abolition définitive du travail forcé dans les colonies |
| **Octobre 1950** | Désapparentement du RDA | Passage de la lutte frontale à la négociation avec Paris |
| **23 juin 1956** | Loi-cadre Gaston Defferre | Autonomie interne et suffrage universel direct |
| **7 août 1960** | Indépendance nationale | Souveraineté internationale de la République de Côte d’Ivoire |`,
    keyPoints: [
      '1944 : Création du Syndicat Agricole Africain (SAA) à Abidjan.',
      '11 avril 1946 : Adoption de la loi Houphouët-Boigny abolissant le travail forcé dans les colonies.',
      '7 août 1960 : Proclamation solennelle de l’indépendance de la République de Côte d’Ivoire.',
    ],
    examPitfalls: [
      'Bien distinguer les deux étapes dans une dissertation : la lutte anticoloniale frontale (1946–1950) et la coopération politique après le désapparentement d’octobre 1950.',
    ],
    estimatedMinutes: 12,
  },
  {
    slug: 'conscience-inconscient',
    title: 'La Conscience et l’Inconscient psychique',
    subjectId: 'philosophie',
    levelId: 'terminale',
    summary:
      'De la souveraineté du sujet pensant chez Descartes (le Cogito) à l’hypothèse clinique de l’inconscient chez Sigmund Freud.',
    lesson: `## 1. Le sujet souverain et la conscience réflexive (Descartes)
Par le doute méthodique, René Descartes établit dans les *Méditations métaphysiques* que la pensée consciente est l’essence même de l’esprit : *« Je pense, donc je suis »* (*Cogito, ergo sum*). Le sujet pensant se saisit immédiatement avec certitude.

## 2. L’hypothèse clinique et dynamique de l’inconscient (Freud)
Avec la seconde topique (**Ça, Moi, Surmoi**), Sigmund Freud démontre que les actes manqués, les rêves et les symptômes névrotiques témoignent d’un psychisme inconscient actif régi par le mécanisme du **refoulement** :
> **Thèse de Freud :** *« Les données de la conscience sont extrêmement lacunaires [...] Le moi n’est pas maître dans sa propre maison. »*

## 3. La critique éthique (Alain et Sartre)
Pour **Alain** et **Jean-Paul Sartre**, invoquer un inconscient psychique souverain risque de servir d’alibi déterministe pour fuir sa responsabilité morale (ce que Sartre nomme la **mauvaise foi**).`,
    keyPoints: [
      'Descartes : la conscience de soi est la première vérité indubitable résistant au doute hyperbolique.',
      'Freud : l’inconscient n’est pas une simple absence de conscience, mais une instance dynamique active.',
      'Alain et Sartre : critique éthique de l’inconscient freudien au nom de la liberté et de la responsabilité morale (« mauvaise foi »).',
    ],
    examPitfalls: [
      'Ne jamais confondre « l’inconscience » au sens moral (agir sans réfléchir aux conséquences) et « l’inconscient » au sens psychanalytique (nom masculin désignant une structure psychique).',
    ],
    estimatedMinutes: 14,
  },
  {
    slug: 'dissertation-methodologie-litteraire',
    title: 'Le roman africain post-indépendance : esthétique et engagement',
    subjectId: 'francais',
    levelId: 'terminale',
    summary:
      'Analyse du désenchantement politique et du renouvellement de l’écriture romanesque chez Ahmadou Kourouma et ses contemporains.',
    lesson: `## 1. Le tournant esthétique de 1968
Avec *Les Soleils des indépendances* (1968), **Ahmadou Kourouma** rompt avec l’académisme classique en pliant la syntaxe française aux rythmes, proverbes et images de la langue malinké.

> **Procédés d’écriture :** Hybridation linguistique, oralité conteuse, néologismes sémantiques et ironie tragique.

## 2. La satire du pouvoir post-colonial
Le personnage de **Fama Doumbouya**, dernier prince légitime du Horodougou réduit à la mendicité à la capitale, incarne le tragique d’une aristocratie traditionnelle déchue face aux partis uniques et aux désillusions nées au lendemain des indépendances.`,
    keyPoints: [
      'Thématique : critique des dérives autoritaires et désillusion des peuples après 1960.',
      'Stylistique : hybridation linguistique, oralité, ironie tragique et réalisme merveilleux.',
    ],
    examPitfalls: [
      'En commentaire composé ou dissertation, ne jamais dissocier le relevé des procédés grammaticaux de leur portée critique et symbolique.',
    ],
    estimatedMinutes: 11,
  },
  {
    slug: 'english-conditionals-passive',
    title: 'Conditional Sentences (If-Clauses) & Passive Voice',
    subjectId: 'anglais',
    levelId: 'terminale',
    summary:
      'Maîtrise complète des 4 types de propositions conditionnelles (Zero, First, Second, Third Conditional) et de la voix passive aux examens.',
    lesson: `## 1. Les 4 structures conditionnelles (If-Clauses)
| Type | Subordonnée (If-clause) | Principale (Main clause) | Valeur d’emploi |
|---|---|---|---|
| **Type 0** | If + Present Simple | Present Simple | Vérité générale / scientifique |
| **Type 1** | If + Present Simple | **will** + Base verbale | Condition réalisable dans le futur |
| **Type 2** | If + Past Simple (were) | **would** + Base verbale | Irréel du présent (hypothétique) |
| **Type 3** | If + Past Perfect (` + '`had + V-ed`' + `) | **would have** + Participe passé | Irréel du passé (regret) |

## 2. La Voix Passive (Passive Voice)
> **Règle d’or :** Auxiliaire **BE** conjugué au temps de la phrase active + **Participe passé** du verbe lexical (+ *by* + agent).
- *Active :* The students solved the equation.
- *Passive :* The equation **was solved** by the students.`,
    keyPoints: [
      'Jamais de « will » ou « would » directement après la conjonction « If » dans une subordonnée conditionnelle.',
      'Au Second Conditional, on privilégie « If I were you » dans le registre soutenu.',
    ],
    examPitfalls: [
      'Ne pas confondre le Type 2 (would + BV) et le Type 3 (would have + Participe passé) lors des exercices de reformulation.',
    ],
    estimatedMinutes: 10,
  },
  {
    slug: 'edhc-institutions-republique',
    title: 'Les Institutions de la République et la Séparation des Pouvoirs',
    subjectId: 'edhc',
    levelId: 'troisieme',
    summary:
      'Organisation constitutionnelle du pouvoir exécutif, du pouvoir législatif bicaméral et des juridictions suprêmes.',
    lesson: `## 1. Le principe de séparation des pouvoirs
Inspirée de *De l’esprit des lois* de Montesquieu, la Constitution organise l’équilibre entre trois pouvoirs distincts afin de garantir l’État de droit et les libertés publiques :
- **Le Pouvoir Exécutif :** incarné par le Président de la République (Chef de l’État), le Vice-Président et le Gouvernement dirigé par le Premier Ministre.
- **Le Pouvoir Législatif :** exercé par le Parlement bicaméral composé de l’**Assemblée nationale** et du **Sénat** (vote la loi et consent l’impôt).
- **Le Pouvoir Judiciaire :** indépendant, garant des droits fondamentaux des citoyens.`,
    keyPoints: [
      'Le Parlement vote la loi, consent l’impôt et contrôle l’action du Gouvernement.',
      'Le Conseil constitutionnel est juge de la constitutionnalité des lois et de la régularité des élections nationales.',
    ],
    examPitfalls: [
      'Ne pas confondre le rôle du Conseil constitutionnel (contrôle de constitutionnalité) et celui de la Cour de cassation (juridiction suprême de l’ordre judiciaire).',
    ],
    estimatedMinutes: 9,
  },
  {
    slug: 'espagnol-subjuntivo-usos',
    title: 'El Subjuntivo Presente : formation et emplois essentiels',
    subjectId: 'espagnol',
    levelId: 'terminale',
    summary:
      'Conjugaison régulière et irrégulière du subjonctif présent et règles d’emploi après « para que », « es necesario que » et les verbes de volonté.',
    lesson: `## 1. Formation du Subjonctif Présent
On inverse la voyelle thématique à partir du radical de la 1re personne du singulier du présent de l’indicatif :
- Verbes en **-AR** (*hablar*) $\to$ terminaisons en **-e, -es, -e, -emos, -éis, -en**.
- Verbes en **-ER / -IR** (*comer, vivir*) $\to$ terminaisons en **-a, -as, -a, -amos, -áis, -an**.

## 2. Déclencheurs obligatoires du subjonctif
> **Règle syntaxique :** On emploie obligatoirement le subjonctif après **para que** (finalité), **es necesario que** (obligation impersonnelle), **quiero que / pido que** (volonté ou prière) et **cuando** à valeur future.`,
    keyPoints: [
      'Principaux irréguliers au subjonctif : ser (sea), estar (esté), ir (vaya), haber (haya), saber (sepa), decir (diga).',
      'Après « cuando » exprimant une action future, l’espagnol utilise le subjonctif présent (ex. *Cuando llegues, llámame*).',
    ],
    examPitfalls: [
      'Ne jamais utiliser le futur de l’indicatif juste après « cuando » en espagnol (contrairement au français).',
    ],
    estimatedMinutes: 9,
  },
  {
    slug: 'allemand-nebensaetze-wortstellung',
    title: 'La place du verbe en allemand : Hauptsatz et Nebensatz',
    subjectId: 'allemand',
    levelId: 'quatrieme',
    summary:
      'Règle V2 dans la proposition principale et rejet du verbe conjugué en fin de subordonnée après « weil », « dass », « obwohl » et « wenn ».',
    lesson: `## 1. Proposition principale (Hauptsatz) : Règle V2
Dans toute proposition indépendante ou principale déclarative, le verbe conjugué occupe impérativement la **deuxième position syntaxique** (V2), même si la phrase commence par un complément circonstanciel.

## 2. Proposition subordonnée (Nebensatz) : Verbe à la fin
Introduite par une conjonction de subordination (**weil**, **dass**, **obwohl**, **wenn**, **damit**), la subordonnée rejette le verbe conjugué en **toute fin de proposition** :
- *Exemple :* Ich lerne heute Mathematik, **weil** ich morgen eine Prüfung **habe**.`,
    keyPoints: [
      'Conjonctions de subordination (verbe à la fin) : weil (parce que), dass (que), obwohl (bien que), wenn (si / quand).',
      'Conjonctions de coordination (position 0, pas de changement d’ordre) : und, aber, oder, denn, sondern.',
    ],
    examPitfalls: [
      'Ne pas confondre « weil » (subordonnant $\to$ verbe à la fin) et « denn » (coordonnant $\to$ verbe en position 2).',
    ],
    estimatedMinutes: 9,
  },
  {
    slug: 'maths-quatrieme-calcul-litteral',
    title: 'Calcul littéral : développement, factorisation et identités remarquables',
    subjectId: 'maths',
    levelId: 'quatrieme',
    summary: String.raw`Distributivité simple et double, réduction d’expressions algébriques et résolution d’équations du premier degré.`,
    lesson: String.raw`## 1. Distributivité et développement
Pour tous nombres relatifs $k, a, b, c, d$ :
$$k(a + b) = ka + kb \quad \text{et} \quad (a + b)(c + d) = ac + ad + bc + bd$$`,
    keyPoints: [
      String.raw`Supprimer une parenthèse précédée d’un signe $-$ oblige à inverser les signes de tous les termes intérieurs.`,
    ],
    examPitfalls: [
      String.raw`Attention aux signes lors du produit de deux nombres négatifs : $(-a)\times(-b) = +ab$.`,
    ],
    estimatedMinutes: 9,
  },
  {
    slug: 'maths-cinquieme-fractions-operations',
    title: 'Nombres en écriture fractionnaire : comparaison et opérations',
    subjectId: 'maths',
    levelId: 'cinquieme',
    summary: String.raw`Égalité de quotients, réduction au même dénominateur, addition, soustraction et multiplication de fractions.`,
    lesson: String.raw`## 1. Addition et soustraction de fractions
Pour additionner deux fractions de même dénominateur $b \neq 0$ :
$$\frac{a}{b} + \frac{c}{b} = \frac{a + c}{b}$$`,
    keyPoints: [
      String.raw`On ne change pas la valeur d’une fraction en multipliant (ou divisant) son numérateur et son dénominateur par un même nombre non nul.`,
    ],
    examPitfalls: [
      String.raw`Ne jamais additionner les dénominateurs entre eux : réduire d’abord au même dénominateur.`,
    ],
    estimatedMinutes: 8,
  },
  {
    slug: 'maths-sixieme-nombres-decimaux-geometrie',
    title: 'Nombres décimaux, droites parallèles et perpendiculaires',
    subjectId: 'maths',
    levelId: 'sixieme',
    summary: String.raw`Numération décimale, ordre de grandeur et propriétés fondamentales des droites parallèles et perpendiculaires dans le plan.`,
    lesson: String.raw`## 1. Propriétés des droites dans le plan
> **Théorème :** Si deux droites sont perpendiculaires à une même troisième droite, alors elles sont parallèles entre elles :
$$(d_1) \perp (\Delta) \text{ et } (d_2) \perp (\Delta) \implies (d_1) \parallel (d_2)$$`,
    keyPoints: [
      String.raw`Deux droites perpendiculaires à une même troisième sont parallèles entre elles.`,
    ],
    examPitfalls: [
      String.raw`Pour comparer deux nombres décimaux ayant la même partie entière, comparer chiffre par chiffre de gauche à droite après la virgule.`,
    ],
    estimatedMinutes: 8,
  },
  {
    slug: 'musique-solfege-rythme',
    title: 'Théorie musicale : mesures, figures de notes et intervalles',
    subjectId: 'education-musicale',
    levelId: 'cinquieme',
    summary:
      'Figures de notes et de silences, chiffrage des mesures simples (2/4, 3/4, 4/4) et composées (6/8), et qualification des intervalles.',
    lesson: `## 1. Valeurs relatives des figures de notes (en mesure 4/4)
| Figure de note | Silence équivalent | Durée en mesure 4/4 |
|---|---|---|
| **Ronde** | Pause | $4$ temps |
| **Blanche** | Demi-pause | $2$ temps |
| **Noire** | Soupir | $1$ temps |
| **Croche** | Demi-soupir | $\frac{1}{2}$ temps |

> **Le point d’augmentation :** Placé à droite d’une note, le point augmente sa durée de la moitié de sa valeur initiale (une blanche pointée vaut $2 + 1 = 3$ temps).`,
    keyPoints: [
      'Mesure binaire simple (2/4, 3/4, 4/4) : chaque temps est divisible en deux croches (unité de temps = la noire).',
      'Mesure ternaire composée (6/8, 9/8, 12/8) : chaque temps est divisible en trois croches (unité de temps = la noire pointée).',
    ],
    examPitfalls: [
      'Ne pas confondre la pause (suspendue sous la 4e ligne) et la demi-pause (posée sur la 3e ligne de la portée).',
    ],
    estimatedMinutes: 8,
  },
  {
    slug: 'eps-physiologie-effort',
    title: 'Physiologie de l’effort et filières énergétiques musculaires',
    subjectId: 'eps',
    levelId: 'sixieme',
    summary:
      'Synthèse de l’ATP, filières anaérobie alactique, anaérobie lactique et aérobie, et rôle préventif de l’échauffement.',
    lesson: `## 1. Les 3 filières énergétiques de resynthèse de l’ATP
La contraction musculaire utilise l’hydrolyse de l’**ATP** (Adénosine Triphosphate). Selon la durée et l’intensité de l’effort, trois voies métaboliques prennent le relais :
1. **Filière anaérobie alactique (0 à 15 s) :** utilise la créatine phosphate ($\text{CP}$) pour les efforts explosifs (sprint 100 m, saut).
2. **Filière anaérobie lactique (15 s à 2 min) :** glycolyse anaérobie produisant de l’acide lactique (400 m, 800 m).
3. **Filière aérobie (> 2 min) :** oxydation complète du glucose et des lipides en présence de dioxygène $\text{O}_2$ (endurance, demi-fond).`,
    keyPoints: [
      'L’échauffement élève la température centrale et musculaire, augmente le débit sanguin et prévient les lésions musculo-tendineuses.',
      'La VMA (Vitesse Maximale Aérobie) correspond à la vitesse de course atteignant la consommation maximale d’oxygène ($\dot{V}\text{O}_2\max$).',
    ],
    examPitfalls: [
      'Les trois filières ne fonctionnent pas en bloc isolé : elles démarrent simultanément mais atteignent leur puissance maximale à des temps différents.',
    ],
    estimatedMinutes: 8,
  },
];

export function getCoursesForClassAndSubject(
  levelId?: string | null,
  subjectId?: string | null
): CourseSummary[] {
  const baseLevel = AcademicLevelRules.resolveBaseLevel(levelId);
  const normSub =
    subjectId && subjectId !== 'tous'
      ? AcademicLevelRules.normalizeSubjectId(subjectId)
      : null;

  const bySubject = normSub
    ? OFFICIAL_COURSES.filter((c) => c.subjectId === normSub)
    : OFFICIAL_COURSES;

  if (!baseLevel || baseLevel === 'tous') {
    return bySubject;
  }

  // Strict per-level isolation: never return courses from another level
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


