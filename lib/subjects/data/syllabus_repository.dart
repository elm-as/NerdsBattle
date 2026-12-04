import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'course_summary.dart';
import 'subjects_registry.dart';

/// Dépôt de cours et fiches mémos connecté à la table Supabase `courses`.
class SyllabusRepository {
  const SyllabusRepository([this._client]);

  static const _publicCourseColumns =
      'id, slug, subject_id, level_id, title, summary, lesson, estimated_minutes, tags';

  final SupabaseClient? _client;

  SupabaseClient? get _resolvedClient {
    if (_client != null) return _client;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Résout un identifiant de niveau complet (ex: `terminale-c`) vers sa classe de base (`terminale`).
  static String? resolveBaseLevel(String? levelId) {
    if (levelId == null) return null;
    final clean = levelId.trim().toLowerCase();
    if (clean.isEmpty || clean == 'tous') return null;
    return clean.split('-').first.trim();
  }

  /// Déduplique côté client les chapitres quasi-identiques (ex. `ℝ x ℝ` vs
  /// `\mathbb{R} \times \mathbb{R}`, ou singulier/pluriel sans accents) en
  /// conservant la fiche au contenu le plus riche, puis trie par ordre A→Z.
  static List<CourseSummary> deduplicateCourses(List<CourseSummary> courses) {
    if (courses.length <= 1) return List<CourseSummary>.from(courses);

    final byCanonicalKey = <String, CourseSummary>{};
    for (final course in courses) {
      final key = _canonicalCourseKey(course.title);
      final existing = byCanonicalKey[key];
      if (existing == null) {
        byCanonicalKey[key] = course;
      } else {
        byCanonicalKey[key] = _selectPreferredCourse(existing, course);
      }
    }

    final result = byCanonicalKey.values.toList();
    result.sort((a, b) => _sortKey(a.title).compareTo(_sortKey(b.title)));
    return result;
  }

  static CourseSummary _selectPreferredCourse(CourseSummary current, CourseSummary candidate) {
    final lengthDiff = candidate.lesson.length.compareTo(current.lesson.length);
    if (lengthDiff != 0) {
      return lengthDiff > 0 ? candidate : current;
    }

    final accentDiff = _countAccents(candidate.title).compareTo(_countAccents(current.title));
    if (accentDiff != 0) {
      return accentDiff > 0 ? candidate : current;
    }

    final slashDiff = _countBackslashes(current.title).compareTo(_countBackslashes(candidate.title));
    if (slashDiff != 0) {
      return slashDiff > 0 ? candidate : current;
    }

    return current;
  }

  static int _countAccents(String text) =>
      RegExp(r'[àâäéèêëîïôöùûüçœæÀÂÄÉÈÊËÎÏÔÖÙÛÜÇŒÆ]').allMatches(text).length;

  static int _countBackslashes(String text) => '\\'.allMatches(text).length;

  static String _foldMathAndAccents(String raw) {
    var out = raw
        .replaceAll(r'\mathbb{R}', ' r ')
        .replaceAll(r'\mathbb{r}', ' r ')
        .replaceAll(r'\mathbb{N}', ' n ')
        .replaceAll(r'\mathbb{n}', ' n ')
        .replaceAll(r'\mathbb{Z}', ' z ')
        .replaceAll(r'\mathbb{z}', ' z ')
        .replaceAll(r'\mathbb{Q}', ' q ')
        .replaceAll(r'\mathbb{q}', ' q ')
        .replaceAll(r'\mathbb{C}', ' c ')
        .replaceAll(r'\mathbb{c}', ' c ')
        .replaceAll(r'\times', ' x ')
        .replaceAll('ℝ', ' r ')
        .replaceAll('ℕ', ' n ')
        .replaceAll('ℤ', ' z ')
        .replaceAll('ℚ', ' q ')
        .replaceAll('ℂ', ' c ')
        .replaceAll('×', ' x ')
        .toLowerCase();

    const accentMap = {
      'à': 'a', 'â': 'a', 'ä': 'a',
      'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
      'î': 'i', 'ï': 'i',
      'ô': 'o', 'ö': 'o',
      'ù': 'u', 'û': 'u', 'ü': 'u',
      'ç': 'c',
      'œ': 'oe',
      'æ': 'ae',
    };
    final buf = StringBuffer();
    for (var i = 0; i < out.length; i++) {
      final ch = out[i];
      buf.write(accentMap[ch] ?? ch);
    }
    return buf
        .toString()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
  }

  static String _canonicalCourseKey(String title) {
    final normalized = _foldMathAndAccents(title);
    if (normalized.isEmpty) return '';
    return normalized
        .split(' ')
        .map((w) => (w.length >= 5 && w.endsWith('s')) ? w.substring(0, w.length - 1) : w)
        .join(' ');
  }

  static String _sortKey(String title) => _foldMathAndAccents(title);

  /// Récupère la liste des chapitres d'une matière depuis la table Supabase `courses`,
  /// strictement filtrée selon le niveau et la série de l'élève.
  Future<List<CourseSummary>> fetchCoursesForSubject(
    String subjectId, {
    String? levelId,
  }) async {
    final normalizedSubject = SubjectsRegistry.normalizeId(subjectId);
    if (levelId != null &&
        levelId.isNotEmpty &&
        levelId != 'tous' &&
        !SubjectsRegistry.isAvailableForLevel(normalizedSubject, levelId)) {
      return const [];
    }

    final baseLevel = resolveBaseLevel(levelId);
    final client = _resolvedClient;
    if (client != null) {
      try {
        var query = client
            .from('courses')
            .select(_publicCourseColumns)
            .eq('subject_id', normalizedSubject);
        if (baseLevel != null) {
          query = query.eq('level_id', baseLevel);
        }
        final rows = await query.order('title', ascending: true).limit(60);
        if (rows.isNotEmpty) {
          final parsed = rows
              .map<CourseSummary>((r) => CourseSummary.fromJson(r))
              .toList();
          return deduplicateCourses(parsed);
        }
      } catch (error) {
        debugPrint('[SyllabusRepository] Fallback fetchCoursesForSubject: $error');
      }
    }

    final exactMatches = _allCourses
        .where((c) =>
            c.subjectId == normalizedSubject &&
            (baseLevel == null || c.levelId == baseLevel))
        .toList();
    if (exactMatches.isNotEmpty || baseLevel == null) {
      return exactMatches;
    }

    return _allCourses
        .where((c) => c.subjectId == normalizedSubject)
        .map(
          (c) => CourseSummary(
            slug: c.slug,
            title: c.title,
            subjectId: c.subjectId,
            levelId: baseLevel,
            summary: c.summary,
            lesson: c.lesson,
            keyPoints: c.keyPoints,
            examPitfalls: c.examPitfalls,
            estimatedMinutes: c.estimatedMinutes,
          ),
        )
        .toList();
  }

  /// Recherche un cours par son slug ou son identifiant unique.
  Future<CourseSummary?> findCourseBySlug(String slug) async {
    final client = _resolvedClient;
    if (client != null) {
      try {
        final row = await client
            .from('courses')
            .select(_publicCourseColumns)
            .or('slug.eq.$slug,id.eq.$slug')
            .limit(1)
            .maybeSingle();

        if (row != null) {
          return CourseSummary.fromJson(row);
        }
      } catch (error) {
        debugPrint('[SyllabusRepository] Fallback findCourseBySlug($slug): $error');
      }
    }

    try {
      return _allCourses.firstWhere((c) => c.slug == slug);
    } catch (_) {
      return null;
    }
  }

  static const _allCourses = <CourseSummary>[
    CourseSummary(
      slug: 'equations-differentielles',
      title: 'Équations différentielles',
      subjectId: 'maths',
      levelId: 'terminale',
      summary:
          r'Étude des équations $y’ = ay$ et $y’ + ay = b$ et modélisation des régimes transitoires et de décroissance exponentielle.',
      lesson: r'## Équation différentielle linéaire du 1er ordre'
          '\n'
          r'L’équation $y’ = ay$ admet pour solutions l’ensemble des fonctions $x \mapsto K e^{ax}$ avec $K \in \mathbb{R}$.'
          '\n\n'
          r'## Condition initiale'
          '\n'
          r'Pour tout couple $(x_0, y_0)$, il existe une unique solution vérifiant $y(x_0) = y_0$.',
      keyPoints: [
        r'L’équation linéaire homogène $y’ = ay$ admet pour solutions : $y(x) = K e^{ax}$ avec $K \in \mathbb{R}$.',
        r'Pour $y’ + ay = b$ ($a \neq 0$), la solution générale est $y(x) = K e^{-ax} + \frac{b}{a}$.',
        r'Le problème de Cauchy : une condition initiale $y(x_0) = y_0$ détermine une constante $K$ unique.',
      ],
      examPitfalls: [
        r'Confusion fréquente : pour $y’ + ay = 0$, la solution est en $e^{-ax}$ et non $e^{ax}$. Bien isoler $y’ = -ay$.',
        r'Oubli de la constante : toujours préciser l’ensemble d’appartenance ($K \in \mathbb{R}$).',
      ],
      estimatedMinutes: 10,
    ),
    CourseSummary(
      slug: 'cinematique-dynamique',
      title: 'Cinématique et 2ème loi de Newton',
      subjectId: 'physique',
      levelId: 'terminale',
      summary:
          r'Vecteurs position $\vec{r}(t)$, vitesse $\vec{v}(t)$ et accélération $\vec{a}(t)$. Repères cartésien et de Frenet.',
      lesson: r'## Vecteurs cinématiques'
          '\n'
          r'Position $\vec{r}(t)$, vitesse $\vec{v}(t) = \frac{d\vec{r}}{dt}$, accélération $\vec{a}(t) = \frac{d\vec{v}}{dt}$.'
          '\n\n'
          r'## Repère de Frenet'
          '\n'
          r'Accélération tangentielle $a_t = \frac{dv}{dt}$ et accélération normale $a_n = \frac{v^2}{R}$.',
      keyPoints: [
        r'Vecteur vitesse : $\vec{v}(t) = \frac{d\vec{r}}{dt}$.',
        r'Vecteur accélération : $\vec{a}(t) = \frac{d\vec{v}}{dt} = \frac{d^2\vec{r}}{dt^2}$.',
        r'Repère de Frenet : $\vec{a} = \frac{dv}{dt}\vec{\tau} + \frac{v^2}{R}\vec{n}$.',
        r'2ème loi de Newton : $\sum \vec{F}_{ext} = m \vec{a}_G$ dans un référentiel galiléen.',
      ],
      examPitfalls: [
        r'Dans un mouvement circulaire uniforme, l’accélération n’est pas nulle : elle est purement normale ($a_n = \frac{v^2}{R}$).',
        r'Toujours expliciter le système et le référentiel galiléen avant d’appliquer la 2ème loi de Newton.',
      ],
      estimatedMinutes: 12,
    ),
    CourseSummary(
      slug: 'genetique-brassages',
      title: 'Brassages génétiques et méiose',
      subjectId: 'svt',
      levelId: 'terminale',
      summary:
          'La méiose et la fécondation participent au maintien du caryotype et à la création de combinaisons alléliques nouvelles.',
      lesson:
          '## Méiose\nDeux divisions successives précédées d’une seule réplication d’ADN.\n\n## Brassages\nIntrachromosomique en prophase I (crossing-over) et interchromosomique en anaphase I.',
      keyPoints: [
        'Brassage intrachromosomique : échange de fragments de chromatides (crossing-over) en prophase I de méiose.',
        'Brassage interchromosomique : séparation aléatoire des chromosomes homologues en anaphase I.',
        'La fécondation amplifie la diversité en associant au hasard deux gamètes génétiquement uniques.',
      ],
      examPitfalls: [
        'Un crossing-over ne produit des recombinés que si les gènes sont liés et si l’individu est hétérozygote.',
        'Ne pas confondre les proportions : 25/25/25/25 (gènes indépendants) et majoritaires/minoritaires (gènes liés).',
      ],
      estimatedMinutes: 10,
    ),
    CourseSummary(
      slug: 'decolonisation-cote-divoire',
      title: 'Accession à l’indépendance de la Côte d’Ivoire',
      subjectId: 'histoire',
      levelId: 'terminale',
      summary:
          'Du Syndicat Agricole Africain (1944) à la proclamation de la souveraineté nationale le 7 août 1960.',
      lesson:
          '## L’éveil politique (1944-1950)\nCréation du SAA puis du PDCI-RDA en 1946 sous l’impulsion de Félix Houphouët-Boigny.\n\n## La marche pacifique vers l’indépendance\nLoi-cadre Defferre (1956), Communauté franco-africaine (1958) et indépendance proclamée le 7 août 1960.',
      keyPoints: [
        '1944 : Fondation du Syndicat Agricole Africain (SAA) pour défendre les planteurs africains.',
        '1946 : Abolition du travail forcé (Loi Houphouët-Boigny) et création du PDCI-RDA.',
        '7 août 1960 : Proclamation officielle de l’indépendance de la République de Côte d’Ivoire.',
      ],
      examPitfalls: [
        'Bien distinguer la période de lutte anticoloniale (1946-1950) de la phase de collaboration (désapparentement de 1950).',
      ],
      estimatedMinutes: 12,
    ),
    CourseSummary(
      slug: 'conscience-inconscient',
      title: 'La Conscience et l’Inconscient',
      subjectId: 'philosophie',
      levelId: 'terminale',
      summary:
          'De la certitude du Cogito cartésien à la blessure narcissique introduite par l’inconscient freudien.',
      lesson:
          '## Le sujet cartésien\n« Je pense, donc je suis » : certitude première de l’existence du sujet pensant.\n\n## La révolution psychanalytique\nFreud théorise l’inconscient : le refoulé détermine les conduites à l’insu du conscient.',
      keyPoints: [
        'Descartes pose le Cogito (« Je pense, donc je suis ») comme première certitude résistante au doute méthodique.',
        'Freud introduit la 1ère et 2ème topique : « Le moi n’est pas maître dans sa propre maison ».',
        'Sartre conteste l’inconscient qu’il accuse d’être le refuge de la mauvaise foi pour fuir la responsabilité.',
      ],
      examPitfalls: [
        'Ne jamais confondre l’inconscient au sens psychologique (instance refoulée) et l’inconscience au sens moral (imprudence).',
      ],
      estimatedMinutes: 14,
    ),
    CourseSummary(
      slug: 'dissertation-methodologie-litteraire',
      title: 'Le roman africain post-indépendance',
      subjectId: 'francais',
      levelId: 'terminale',
      summary:
          'Esthétique du désenchantement et renouvellement de l’écriture chez Ahmadou Kourouma et ses contemporains.',
      lesson:
          '## Le tournant esthétique des années 1968\nAvec « Les Soleils des indépendances », Ahmadou Kourouma plie la langue française à la syntaxe et aux proverbes malinkés.',
      keyPoints: [
        'Thématique centrale : désillusion face aux régimes issus des indépendances africaines.',
        'hybridation linguistique : africanisation du rythme et de l’imagerie romanesque.',
      ],
      examPitfalls: [
        'Toujours relier les procédés stylistiques (ironie, images proverbiales) au sens politique de l’œuvre.',
      ],
      estimatedMinutes: 11,
    ),
  ];
}
