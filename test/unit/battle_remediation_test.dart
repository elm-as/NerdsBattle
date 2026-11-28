import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/battle/data/battle_history_repository.dart';
import 'package:nerdsbattle_app/battle/data/matchmaking_repository.dart';
import 'package:nerdsbattle_app/battle/data/realtime_battle_service.dart';
import 'package:nerdsbattle_app/battle/logic/battle_providers.dart';
import 'package:nerdsbattle_app/battle/logic/battle_scoring.dart';
import 'package:nerdsbattle_app/battle/logic/battle_state.dart';
import 'package:nerdsbattle_app/quiz/data/questions_repository.dart';
import 'package:nerdsbattle_app/quiz/data/quiz_question.dart';

class _FakeQuestionsRepository extends QuestionsRepository {
  _FakeQuestionsRepository(this._questions) : super(null);

  final List<QuizQuestion> _questions;

  @override
  Future<List<QuizQuestion>> fetchBattleQuestions({
    String? subject,
    String? levelId,
    String? courseSlug,
    int count = 5,
  }) async =>
      _questions;
}

class _FakeMatchmakingRepository extends MatchmakingRepository {
  _FakeMatchmakingRepository(this._roomSession) : super(null);

  final RankedRoomSession? _roomSession;
  String? forfeitedRoomId;
  final List<(String roomId, int qIndex, int selectedIndex)> submittedAnswers =
      [];

  @override
  String? get currentUserId => 'user-test-1';

  @override
  Future<PlayerMatchSnapshot> fetchPlayerSnapshot() async =>
      const PlayerMatchSnapshot(
        userId: 'user-test-1',
        name: 'Koffi',
        elo: 1120,
        levelId: 'terminale',
      );

  @override
  Future<RankedRoomSession?> createOrJoinRankedRoom({
    String? subject,
    String? levelId,
  }) async =>
      _roomSession;

  @override
  Future<void> submitBattleAnswer({
    required String roomId,
    required int questionIndex,
    required int selectedIndex,
  }) async {
    submittedAnswers.add((roomId, questionIndex, selectedIndex));
  }

  @override
  Future<void> forfeitBattleMatch(String roomId) async {
    forfeitedRoomId = roomId;
  }
}

class _FakeRealtimeBattleService extends RealtimeBattleService {
  _FakeRealtimeBattleService() : super(null);

  final StreamController<RealtimeBattleEvent> _fakeController =
      StreamController<RealtimeBattleEvent>.broadcast();

  @override
  Stream<RealtimeBattleEvent> get events => _fakeController.stream;

  void emit(RealtimeBattleEvent event) => _fakeController.add(event);

  @override
  Future<bool> joinChannel({
    required String channelId,
    required String playerName,
    required int playerElo,
  }) async =>
      true;

  @override
  Future<void> sendAnswer({
    required int questionIndex,
    required int answerIndex,
  }) async {}

  @override
  Future<void> leaveChannel() async {}

  @override
  void dispose() {
    _fakeController.close();
  }
}

class _FakeBattleHistoryRepository extends BattleHistoryRepository {
  _FakeBattleHistoryRepository() : super(null);
}

List<QuizQuestion> _sampleQuestions() => const [
      QuizQuestion(
        id: 'q1',
        prompt: 'Combien font 2 + 2 ?',
        options: ['3', '4', '5', '6'],
        correctIndex: 1,
        explanation: '2 + 2 = 4',
        subject: 'maths',
      ),
      QuizQuestion(
        id: 'q2',
        prompt: 'Dérivée de x² ?',
        options: ['x', '2x', 'x²', '2'],
        correctIndex: 1,
        explanation: 'La dérivée de x^n est n*x^(n-1).',
        subject: 'maths',
      ),
      QuizQuestion(
        id: 'q3',
        prompt: 'ln(e) vaut ?',
        options: ['0', '1', 'e', '-1'],
        correctIndex: 1,
        explanation: 'ln est la bijection réciproque de exp.',
        subject: 'maths',
      ),
    ];

void main() {
  group('Remediation BattleScoring (UI-02 / UI-05)', () {
    test('enregistre les réponses adverses désordonnées sans perte ni doublon', () {
      final questions = _sampleQuestions();
      var state = BattleState(
        status: BattleStatus.active,
        questions: questions,
        currentIndex: 0,
        playerScore: 0,
        opponentScore: 0,
        opponentName: 'Rival',
        opponentElo: 1100,
      );

      // L'adversaire a déjà répondu à Q2 (index 2) avant Q0.
      state = applyOpponentAnswer(state: state, questionIndex: 2, answerIndex: 1);
      expect(state.opponentScore, 1);
      expect(state.opponentAnswers, {2: 1});
      expect(state.opponentAnswer, isNull);

      // Doublon sur le même index ignoré.
      state = applyOpponentAnswer(state: state, questionIndex: 2, answerIndex: 0);
      expect(state.opponentScore, 1);
      expect(state.opponentAnswers, {2: 1});

      // Réponse sur l'index courant (0) met à jour opponentAnswer visible.
      state = applyOpponentAnswer(state: state, questionIndex: 0, answerIndex: 1);
      expect(state.opponentScore, 2);
      expect(state.opponentAnswer, 1);
    });

    test('enregistre les erreurs du joueur dans BattleState.mistakes', () {
      final questions = _sampleQuestions();
      final state = BattleState(
        status: BattleStatus.active,
        questions: questions,
        currentIndex: 0,
        playerScore: 0,
        opponentScore: 0,
        opponentName: 'Rival',
        opponentElo: 1100,
      );

      final wrongState = applyPlayerAnswer(state: state, optionIndex: 0);
      expect(wrongState.playerScore, 0);
      expect(wrongState.mistakes, hasLength(1));
      expect(wrongState.mistakes.first.question.id, 'q1');
      expect(wrongState.mistakes.first.selectedOptionIndex, 0);
    });

    test('incrémente currentStreak et bestStreak puis réinitialise sur erreur ou timeout', () {
      final questions = _sampleQuestions();
      var state = BattleState(
        status: BattleStatus.active,
        questions: questions,
        currentIndex: 0,
        playerScore: 0,
        opponentScore: 0,
        opponentName: 'Rival',
        opponentElo: 1100,
      );

      state = applyPlayerAnswer(state: state, optionIndex: 1);
      expect(state.currentStreak, 1);
      expect(state.bestStreak, 1);

      state = state.copyWith(currentIndex: 1, clearAnswers: true);
      state = applyPlayerAnswer(state: state, optionIndex: 1);
      expect(state.currentStreak, 2);
      expect(state.bestStreak, 2);

      state = state.copyWith(currentIndex: 2, clearAnswers: true);
      state = applyQuestionTimeout(state);
      expect(state.currentStreak, 0);
      expect(state.bestStreak, 2);
    });
  });

  group('Remediation BattleNotifier DI & Realtime (SEC-04 / SEC-07 / UI-02)', () {
    test('matchmaking injecté démarre le duel, valide côté serveur et déclare forfait si abandon', () async {
      final questions = _sampleQuestions();
      final fakeMatchmaking = _FakeMatchmakingRepository(
        RankedRoomSession(
          roomId: 'room-uuid-42',
          role: 'guest',
          questions: questions,
          opponentName: 'Amina',
          opponentElo: 1150,
        ),
      );
      final fakeRealtime = _FakeRealtimeBattleService();

      final container = ProviderContainer(
        overrides: [
          questionsRepositoryProvider
              .overrideWithValue(_FakeQuestionsRepository(questions)),
          matchmakingRepositoryProvider.overrideWithValue(fakeMatchmaking),
          realtimeBattleServiceProvider.overrideWithValue(fakeRealtime),
          battleHistoryRepositoryProvider
              .overrideWithValue(_FakeBattleHistoryRepository()),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(battleNotifierProvider.notifier);
      await notifier.startMatchmaking(mode: BattleMode.ranked, subject: 'maths');

      var current = container.read(battleNotifierProvider);
      expect(current.status, BattleStatus.active);
      expect(current.roomId, 'room-uuid-42');
      expect(current.opponentName, 'Amina');
      expect(current.isRealtime, isTrue);

      // Simule un événement Realtime désordonné puis une mauvaise réponse joueur.
      fakeRealtime.emit(
        const OpponentAnsweredEvent(questionIndex: 2, answerIndex: 1),
      );
      await Future<void>.delayed(Duration.zero);

      notifier.answerQuestion(0);
      current = container.read(battleNotifierProvider);
      expect(current.opponentAnswers[2], 1);
      expect(current.mistakes, hasLength(1));
      expect(fakeMatchmaking.submittedAnswers, [('room-uuid-42', 0, 0)]);

      // L'abandon d'un duel classé actif doit déclencher forfeitBattleMatch.
      notifier.abortBattle();
      expect(fakeMatchmaking.forfeitedRoomId, 'room-uuid-42');
    });
  });
}
