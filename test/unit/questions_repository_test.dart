import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/quiz/data/questions_repository.dart';

void main() {
  group('QuestionsRepository', () {
    test('retourne le nombre exact de questions demandé en fallback local', () async {
      const repo = QuestionsRepository();
      final questions = await repo.fetchBattleQuestions(count: 3);

      expect(questions.length, 3);
      for (final q in questions) {
        expect(q.prompt.isNotEmpty, isTrue);
        expect(q.options.isNotEmpty, isTrue);
        expect(q.correctIndex >= 0, isTrue);
      }
    });

    test('filtre les questions par matière si demandée', () async {
      const repo = QuestionsRepository();
      final mathsQuestions = await repo.fetchBattleQuestions(
        subject: 'maths',
        count: 2,
      );

      expect(mathsQuestions.length, 2);
      expect(mathsQuestions.every((q) => q.subject == 'maths'), isTrue);
    });
  });
}
