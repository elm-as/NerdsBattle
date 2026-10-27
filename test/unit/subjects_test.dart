import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/subjects/data/subject_model.dart';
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
  });

  group('SyllabusRepository', () {
    const repository = SyllabusRepository();

    test('retourne les cours pour une matière donnée', () {
      final courses = repository.fetchCoursesForSubject('maths');
      expect(courses.isNotEmpty, isTrue);
      expect(courses.first.slug, 'equations-differentielles');
    });

    test('trouve un cours par son slug', () {
      final course = repository.findCourseBySlug('equations-differentielles');
      expect(course, isNotNull);
      expect(course!.title, 'Équations différentielles');
      expect(course.keyPoints.length, 3);
    });
  });
}
