import 'package:flutter_test/flutter_test.dart';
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
  });
}
