import 'course_summary.dart';

/// Dépôt de cours et fiches de révision pour le collège et lycée.
class SyllabusRepository {
  const SyllabusRepository();

  List<CourseSummary> fetchCoursesForSubject(String subjectId) {
    return _allCourses.where((c) => c.subjectId == subjectId).toList();
  }

  CourseSummary? findCourseBySlug(String slug) {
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
      levelId: 'terminale-c',
      summary: 'Étude des équations y\' = ay et y\' + ay = b et modélisation de phénomènes d\'accroissement ou de décroissance exponentielle.',
      keyPoints: [
        'L\'équation y\' = ay a pour solutions y(x) = K * e^(ax) où K est une constante réelle.',
        'La solution générale de y\' + ay = b est la somme de la solution générale de l\'équation homogène et d\'une solution constante particulière y_p = b/a.',
        'Le problème de Cauchy permet de déterminer la constante unique grâce à la condition initiale y(x0) = y0.',
      ],
      estimatedMinutes: 12,
    ),
    CourseSummary(
      slug: 'cinematique-dynamique',
      title: 'Cinématique du point matériel',
      subjectId: 'physique',
      levelId: 'terminale-c',
      summary: 'Vecteurs position, vitesse et accélération. Mouvements rectilignes uniformes et uniformément variés.',
      keyPoints: [
        'Le vecteur vitesse est la dérivée temporelle du vecteur position : v = dr/dt.',
        'Le vecteur accélération est la dérivée du vecteur vitesse : a = dv/dt = d²r/dt².',
        'La 2ème loi de Newton relie la somme des forces extérieures à la masse et l\'accélération : Σ F_ext = m * a.',
      ],
      estimatedMinutes: 15,
    ),
    CourseSummary(
      slug: 'genetique-brassages',
      title: 'Brassages génétiques et méiose',
      subjectId: 'svt',
      levelId: 'terminale-d',
      summary: 'La méiose et la fécondation participent au maintien du caryotype et à la diversification des génomes.',
      keyPoints: [
        'Le brassage intrachromosomique s\'opère en prophase I par enjambement (crossing-over).',
        'Le brassage interchromosomique s\'effectue en anaphase I par répartition aléatoire des chromosomes homologues.',
        'La fécondation amplifie la diversité en combinant deux gamètes uniques de manière aléatoire.',
      ],
      estimatedMinutes: 10,
    ),
    CourseSummary(
      slug: 'conscience-inconscient',
      title: 'La Conscience et l\'Inconscient',
      subjectId: 'philosophie',
      levelId: 'terminale-a1',
      summary: 'De la certitude du Cogito cartésien à la remise en cause freudienne du sujet maître de lui-même.',
      keyPoints: [
        'Descartes pose le Cogito (« Je pense, donc je suis ») comme premier principe indubitable de la philosophie.',
        'Freud introduit la théorie de l\'inconscient : « Le moi n\'est pas maître dans sa propre maison ».',
        'Sartre conteste l\'inconscient freudien qu\'il qualifie de mauvaise foi : l\'homme est libre et responsable.',
      ],
      estimatedMinutes: 14,
    ),
  ];
}
