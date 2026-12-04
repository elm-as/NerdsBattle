import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/design_system/logic/math_tex_sanitizer.dart';
import 'package:nerdsbattle_app/subjects/data/course_summary.dart';
import 'package:nerdsbattle_app/subjects/data/subjects_registry.dart';
import 'package:nerdsbattle_app/subjects/data/syllabus_repository.dart';

void main() {
  group('SubjectsRegistry', () {
    test('contient les matières obligatoires', () {
      expect(SubjectsRegistry.all.isNotEmpty, isTrue);
      final maths = SubjectsRegistry.findById('maths');
      expect(maths.id, 'maths');
      expect(maths.shortName, 'Maths');
    });

    test('filtre les matières selon la série scolaire', () {
      final maths = SubjectsRegistry.findById('maths');
      expect(maths.isAvailableForSeries('C'), isTrue);
      expect(maths.isAvailableForSeries('D'), isTrue);
    });

    test('respecte les règles officielles de niveau : LV2 dès la 4e, Philo dès la 1ère', () {
      // LV2 (Espagnol et Allemand) interdites en 6e et 5e, autorisées en 4e+
      expect(SubjectsRegistry.isAvailableForLevel('espagnol', 'sixieme'), isFalse);
      expect(SubjectsRegistry.isAvailableForLevel('allemand', 'sixieme'), isFalse);
      expect(SubjectsRegistry.isAvailableForLevel('espagnol', 'cinquieme'), isFalse);
      expect(SubjectsRegistry.isAvailableForLevel('espagnol', 'quatrieme'), isTrue);
      expect(SubjectsRegistry.isAvailableForLevel('allemand', 'quatrieme'), isTrue);
      expect(SubjectsRegistry.isAvailableForLevel('espagnol', 'troisieme'), isTrue);
      expect(SubjectsRegistry.isAvailableForLevel('espagnol', 'seconde'), isTrue);
      expect(SubjectsRegistry.isAvailableForLevel('espagnol', 'terminale'), isTrue);

      // Philosophie interdite avant la 1ère, autorisée en 1ère et Terminale
      expect(SubjectsRegistry.isAvailableForLevel('philosophie', 'sixieme'), isFalse);
      expect(SubjectsRegistry.isAvailableForLevel('philosophie', 'troisieme'), isFalse);
      expect(SubjectsRegistry.isAvailableForLevel('philosophie', 'seconde'), isFalse);
      expect(SubjectsRegistry.isAvailableForLevel('philosophie', 'premiere'), isTrue);
      expect(SubjectsRegistry.isAvailableForLevel('philosophie', 'terminale'), isTrue);
      expect(SubjectsRegistry.isAvailableForLevel('philosophie', 'terminale-d'), isTrue);

      // Matières du tronc commun disponibles partout
      expect(SubjectsRegistry.isAvailableForLevel('maths', 'sixieme'), isTrue);
      expect(SubjectsRegistry.isAvailableForLevel('francais', 'sixieme'), isTrue);
    });
  });

  group('SyllabusRepository', () {
    const repository = SyllabusRepository();

    test('retourne les cours pour une matière donnée', () async {
      final courses = await repository.fetchCoursesForSubject('maths');
      expect(courses.isNotEmpty, isTrue);
      expect(courses.first.slug, 'equations-differentielles');
    });

    test('trouve un cours par son slug', () async {
      final course = await repository.findCourseBySlug('equations-differentielles');
      expect(course, isNotNull);
      expect(course!.title, 'Équations différentielles');
      expect(course.keyPoints.length, 3);
    });

    test('filtre strictement les cours selon la classe et la série de l\'élève (ex: Terminale C)', () async {
      final tC = await repository.fetchCoursesForSubject('maths', levelId: 'terminale-c');
      expect(tC.isNotEmpty, isTrue);
      expect(tC.every((c) => c.levelId == 'terminale'), isTrue);

      // En Terminale C, Espagnol (LV2) n'est pas au programme : 0 cours retourné
      final espagnolTC = await repository.fetchCoursesForSubject('espagnol', levelId: 'terminale-c');
      expect(espagnolTC, isEmpty);

      // En 6ème, Philosophie n'est pas au programme : 0 cours retourné
      final philo6e = await repository.fetchCoursesForSubject('philosophie', levelId: 'sixieme');
      expect(philo6e, isEmpty);
    });

    test('expose les 6 cours embarqués complets et assainissables de manière idempotente', () async {
      const slugs = [
        'equations-differentielles',
        'cinematique-dynamique',
        'genetique-brassages',
        'decolonisation-cote-divoire',
        'conscience-inconscient',
        'dissertation-methodologie-litteraire',
      ];

      for (final slug in slugs) {
        final course = await repository.findCourseBySlug(slug);
        expect(course, isNotNull, reason: 'Cours manquant: $slug');
        expect(course!.title.trim(), isNotEmpty);
        expect(course.summary.trim(), isNotEmpty);
        expect(course.lesson.trim(), isNotEmpty);
        expect(course.keyPoints, isNotEmpty);
        expect(course.examPitfalls, isNotEmpty);

        final sanitizedLesson = MathTexSanitizer.sanitizeMarkdownDocument(course.lesson);
        expect(
          MathTexSanitizer.sanitizeMarkdownDocument(sanitizedLesson),
          sanitizedLesson,
          reason: 'sanitizeMarkdownDocument non idempotent sur $slug',
        );
      }
    });
  });

  group('CourseSummary.fromJson', () {
    test(r'déséchappe les payloads Supabase (\n, \", \x27, <br/>, \\vec) et protège mathgraph', () {
      const rawLesson =
          r'## 1. Vecteur d\x27accélération\n'
          r'Dans le repère \"Frenet\", on écrit $\\vec{a} = \\frac{d\\vec{v}}{dt}$.<br/>'
          r'Puis on étudie le graphe :\n'
          r'```mathgraph\n'
          r'{"title": "Décroissance \"radioactive\"", "xRange": [0, 5], "functions": [{"name": "f(x)", "expression": "C_0 e^{-\\lambda x}"}]}\n'
          r'```\n'
          r'- Retenir la relation $\\vec{a}_G$ en galiléen.\n'
          r'- Vérifier $x \\neq 0$ avant division.';

      final summary = CourseSummary.fromJson({
        'slug': 'mvt-test',
        'title': 'Mouvement',
        'subject_id': 'physique',
        'level_id': 'terminale',
        'summary': r'Étude d\x27un solide avec $\\vec{v}(t)$.\nDeuxième ligne.',
        'lesson': rawLesson,
        'questions': [
          {'explanation': 'Ne pas oublier le référentiel galiléen.'},
          {'explanation': 'Question issue du programme officiel.'},
        ],
        'estimated_minutes': 15,
      });

      expect(summary.summary, contains("d'un solide"));
      expect(summary.summary, contains(r'$\vec{v}(t)$'));
      expect(summary.summary, contains('\nDeuxième ligne.'));

      expect(summary.lesson, contains("## 1. Vecteur d'accélération\n"));
      expect(summary.lesson, contains('repère "Frenet"'));
      expect(summary.lesson, contains(r'$\vec{a} = \frac{d\vec{v}}{dt}$.'));
      expect(summary.lesson, isNot(contains('<br/>')));
      // Le bloc mathgraph doit rester intact (sans perte de \\lambda ni de \")
      expect(summary.lesson, contains(r'"C_0 e^{-\\lambda x}"'));
      expect(summary.lesson, contains(r'\"radioactive\"'));

      expect(summary.keyPoints, [
        r'Retenir la relation $\vec{a}_G$ en galiléen.',
        r'Vérifier $x \neq 0$ avant division.',
      ]);
      expect(summary.examPitfalls, ['Ne pas oublier le référentiel galiléen.']);
      expect(summary.estimatedMinutes, 15);
    });

    test('extrait keyPoints depuis les listes numérotées 1. / 1) quand aucune puce n\'est présente', () {
      const orderedLesson = '''
## Méthode de résolution
```
- Ceci est dans un bloc code et doit être ignoré
```
| Col | Val |
|---|---|
| - Ignoré | Tableau |

1. Isoler la dérivée première \$y' = ay\$
2) Appliquer la condition initiale \$y(x_0) = y_0\$
''';

      final summary = CourseSummary.fromJson({
        'slug': 'ordered-test',
        'title': 'Méthode',
        'lesson': orderedLesson,
      });

      expect(summary.keyPoints, [
        r"Isoler la dérivée première $y' = ay$",
        r'Appliquer la condition initiale $y(x_0) = y_0$',
      ]);
    });

    test('bascule sur les paragraphes de prose pour summary et keyPoints sans listes', () {
      const proseLesson = r'''
## Introduction
La fonction exponentielle est strictement positive sur $\mathbb{R}$ et vérifie $(e^x)' = e^x$.

Pour tout réel $a$, la limite en $+\infty$ de $e^{ax}$ dépend du signe de $a$.

$$\lim_{x \to +\infty} e^x = +\infty$$
''';

      final summary = CourseSummary.fromJson({
        'slug': 'prose-test',
        'title': 'Exponentielle',
        'lesson': proseLesson,
      });

      expect(
        summary.summary,
        r"La fonction exponentielle est strictement positive sur $\mathbb{R}$ et vérifie $(e^x)' = e^x$.",
      );
      expect(summary.keyPoints, [
        r"La fonction exponentielle est strictement positive sur $\mathbb{R}$ et vérifie $(e^x)' = e^x$.",
        r'Pour tout réel $a$, la limite en $+\infty$ de $e^{ax}$ dépend du signe de $a$.',
      ]);
    });
  });

  group('SyllabusRepository.deduplicateCourses', () {
    test('déduplique les titres quasi-identiques en conservant la leçon la plus complète et trie A→Z', () {
      final input = [
        CourseSummary(
          slug: 'systemes-lineaires-dans-x',
          title: 'Systèmes linéaires dans ℝ x ℝ',
          subjectId: 'maths',
          levelId: 'terminale',
          summary: 'Résumé court',
          lesson: 'a' * 2839,
          keyPoints: const [],
          examPitfalls: const [],
          estimatedMinutes: 10,
        ),
        CourseSummary(
          slug: 'systemes-lineaires-dans-mathbb-r-times-mathbb-r',
          title: r'Systèmes linéaires dans \mathbb{R} \times \mathbb{R}',
          subjectId: 'maths',
          levelId: 'terminale',
          summary: 'Résumé long',
          lesson: 'a' * 3477,
          keyPoints: const [],
          examPitfalls: const [],
          estimatedMinutes: 10,
        ),
        CourseSummary(
          slug: 'statistique-a-deux-variables',
          title: 'Statistique a deux variables',
          subjectId: 'maths',
          levelId: 'terminale',
          summary: 'Résumé court',
          lesson: 'a' * 4992,
          keyPoints: const [],
          examPitfalls: const [],
          estimatedMinutes: 10,
        ),
        CourseSummary(
          slug: 'statistiques-a-deux-variables',
          title: 'Statistiques à deux variables',
          subjectId: 'maths',
          levelId: 'terminale',
          summary: 'Résumé complet',
          lesson: 'a' * 6111,
          keyPoints: const [],
          examPitfalls: const [],
          estimatedMinutes: 10,
        ),
        const CourseSummary(
          slug: 'suites-numeriques',
          title: 'Suites numériques',
          subjectId: 'maths',
          levelId: 'terminale',
          summary: 'Résumé',
          lesson: 'Contenu suites numériques',
          keyPoints: [],
          examPitfalls: [],
          estimatedMinutes: 10,
        ),
        const CourseSummary(
          slug: 'suites-et-recurrence',
          title: 'Suites et récurrence',
          subjectId: 'maths',
          levelId: 'terminale',
          summary: 'Résumé',
          lesson: 'Contenu suites et récurrence',
          keyPoints: [],
          examPitfalls: [],
          estimatedMinutes: 10,
        ),
      ];

      final deduped = SyllabusRepository.deduplicateCourses(input);

      expect(deduped.length, 4);
      expect(deduped.map((c) => c.slug).toList(), [
        'statistiques-a-deux-variables',
        'suites-et-recurrence',
        'suites-numeriques',
        'systemes-lineaires-dans-mathbb-r-times-mathbb-r',
      ]);
    });
  });
}
