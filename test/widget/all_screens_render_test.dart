import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/auth/logic/auth_providers.dart';
import 'package:nerdsbattle_app/auth/ui/auth_prompt_modal.dart';
import 'package:nerdsbattle_app/auth/ui/onboarding_screen.dart';
import 'package:nerdsbattle_app/auth/ui/sign_in_screen.dart';
import 'package:nerdsbattle_app/battle/logic/battle_state.dart';
import 'package:nerdsbattle_app/battle/ui/battle_combo_banner.dart';
import 'package:nerdsbattle_app/battle/ui/battle_finished_view.dart';
import 'package:nerdsbattle_app/battle/ui/battle_matching_view.dart';
import 'package:nerdsbattle_app/battle/ui/battle_option_card.dart';
import 'package:nerdsbattle_app/battle/ui/battle_progress_bar.dart';
import 'package:nerdsbattle_app/battle/ui/battle_question_card.dart';
import 'package:nerdsbattle_app/battle/ui/battle_result_drawer.dart';
import 'package:nerdsbattle_app/battle/ui/friend_room_dialog.dart';
import 'package:nerdsbattle_app/design_system/app_theme.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_markdown_blocks.dart';
import 'package:nerdsbattle_app/home/ui/home_screen.dart';
import 'package:nerdsbattle_app/leaderboard/data/leaderboard_entry.dart';
import 'package:nerdsbattle_app/leaderboard/data/school_leaderboard_entry.dart';
import 'package:nerdsbattle_app/leaderboard/logic/leaderboard_providers.dart';
import 'package:nerdsbattle_app/leaderboard/ui/leaderboard_screen.dart';
import 'package:nerdsbattle_app/monetization/data/monetization_repository.dart';
import 'package:nerdsbattle_app/monetization/logic/monetization_providers.dart';
import 'package:nerdsbattle_app/monetization/ui/kid_ad_dialog.dart';
import 'package:nerdsbattle_app/monetization/ui/premium_pass_modal.dart';
import 'package:nerdsbattle_app/profile/data/friend_model.dart';
import 'package:nerdsbattle_app/profile/data/player_profile.dart';
import 'package:nerdsbattle_app/profile/logic/profile_providers.dart';
import 'package:nerdsbattle_app/profile/ui/level_upgrade_modal.dart';
import 'package:nerdsbattle_app/profile/ui/profile_screen.dart';
import 'package:nerdsbattle_app/quiz/data/quiz_question.dart';
import 'package:nerdsbattle_app/retention/data/retention_repository.dart';
import 'package:nerdsbattle_app/retention/logic/retention_providers.dart';
import 'package:nerdsbattle_app/retention/ui/reward_chest_modal.dart';
import 'package:nerdsbattle_app/subjects/data/syllabus_repository.dart';
import 'package:nerdsbattle_app/subjects/logic/subjects_providers.dart';
import 'package:nerdsbattle_app/subjects/ui/course_detail_screen.dart';
import 'package:nerdsbattle_app/subjects/ui/courses_screen.dart';

const _sampleProfile = PlayerProfile(
  id: 'u1',
  name: 'Jean-Baptiste Kouakou',
  elo: 1620,
  levelId: 'premiere-c',
  playerTag: 'NERD-4821',
  schoolName: 'Lycée Scientifique de Yamoussoukro',
  subjects: ['maths', 'physique', 'svt'],
  wins: 14,
  losses: 6,
  winStreak: 3,
  totalXp: 1240,
  streakCount: 5,
);

const _defaultSchools = [
  SchoolLeaderboardEntry(
    id: 's1',
    name: 'Lycée Scientifique de Yamoussoukro',
    city: 'Yamoussoukro',
    points: 1820,
    activeStudentsCount: 95,
    rank: 1,
  ),
  SchoolLeaderboardEntry(
    id: 's2',
    name: 'Lycée Classique d\'Abidjan',
    city: 'Abidjan',
    points: 1640,
    activeStudentsCount: 112,
    rank: 2,
  ),
  SchoolLeaderboardEntry(
    id: 's3',
    name: 'Lycée Sainte-Marie de Cocody',
    city: 'Abidjan',
    points: 1510,
    activeStudentsCount: 84,
    rank: 3,
  ),
];

List<dynamic> _baseOverrides({
  List<SchoolLeaderboardEntry> schools = _defaultSchools,
}) =>
    [
      sessionProvider.overrideWith((_) => Stream.value(null)),
      currentProfileProvider.overrideWith((_) async => _sampleProfile),
      retentionRepositoryProvider.overrideWithValue(RetentionRepository()),
      monetizationRepositoryProvider.overrideWithValue(MonetizationRepository()),
      syllabusRepositoryProvider.overrideWithValue(const SyllabusRepository()),
      pendingUpgradeRequestProvider.overrideWith((_) async => null),
      pendingFriendRequestsProvider.overrideWith(
        (_) async => const [
          FriendModel(
            id: 'f1',
            name: 'Aminata Diabaté-Traoré',
            elo: 1420,
            playerTag: 'NERD-9912',
            status: 'pending',
            friendshipId: 'fr-1',
          ),
        ],
      ),
      friendsListProvider.overrideWith(
        (_) async => const [
          FriendModel(
            id: 'f2',
            name: 'Yao N\'Guessan Junior',
            elo: 1780,
            playerTag: 'NERD-1024',
            status: 'accepted',
            friendshipId: 'fr-2',
          ),
        ],
      ),
      leaderboardProvider.overrideWith(
        (_) async => const [
          LeaderboardEntry(
            id: '1',
            name: 'Aminata Diabaté',
            elo: 1850,
            levelId: 'terminale-c',
            rank: 1,
          ),
          LeaderboardEntry(
            id: '2',
            name: 'Moussa Koné',
            elo: 1710,
            levelId: 'terminale-d',
            rank: 2,
          ),
          LeaderboardEntry(
            id: '3',
            name: 'Sarah Bamba',
            elo: 1640,
            levelId: 'premiere-c',
            rank: 3,
          ),
          LeaderboardEntry(
            id: '4',
            name: 'Koffi Yao',
            elo: 1520,
            levelId: 'seconde-c',
            rank: 4,
          ),
        ],
      ),
      schoolLeaderboardProvider.overrideWith((_) async => schools),
    ];

void _setSmallPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(320, 568);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  testWidgets('Sweep complet des écrans à 320x568 sans overflow ni crash',
      (tester) async {
    _setSmallPhoneViewport(tester);

    final screens = <({String name, Widget widget})>[
      (name: 'HomeScreen', widget: const HomeScreen()),
      (name: 'CoursesScreen', widget: const CoursesScreen()),
      (
        name: 'CourseDetailScreen',
        widget: const CourseDetailScreen(slug: 'equations-differentielles'),
      ),
      (name: 'LeaderboardScreen (Élèves)', widget: const LeaderboardScreen()),
      (name: 'ProfileScreen (Stats)', widget: const ProfileScreen(initialTabIndex: 0)),
      (name: 'ProfileScreen (Amis)', widget: const ProfileScreen(initialTabIndex: 1)),
      (name: 'SignInScreen', widget: const SignInScreen()),
      (name: 'OnboardingScreen', widget: const OnboardingScreen()),
    ];

    final failures = <String>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      final firstLine = details.toString().split('\n').take(4).join(' | ');
      failures.add(firstLine);
    };

    try {
      for (final entry in screens) {
        final before = failures.length;
        await tester.pumpWidget(
          ProviderScope(
            overrides: _baseOverrides().cast(),
            child: MaterialApp(theme: buildAppTheme(), home: entry.widget),
          ),
        );
        await tester.pumpAndSettle();
        if (failures.length > before) {
          debugPrint('SCREEN_FAIL [${entry.name}]: ${failures.sublist(before)}');
        }
      }

      // Tester aussi l'onglet TOP LYCÉES (avec 3 lycées et avec < 3 lycées)
      final beforeSchools = failures.length;
      await tester.pumpWidget(
        ProviderScope(
          overrides: _baseOverrides().cast(),
          child: MaterialApp(theme: buildAppTheme(), home: const LeaderboardScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('TOP LYCÉES'));
      await tester.pumpAndSettle();
      if (failures.length > beforeSchools) {
        debugPrint('SCREEN_FAIL [SchoolLeaderboardView]: ${failures.sublist(beforeSchools)}');
      }

      // Tester les modales et tiroirs à 320x568
      final modals = <({String name, Widget widget})>[
        (name: 'PremiumPassModal', widget: const Scaffold(body: PremiumPassModal())),
        (name: 'RewardChestModal', widget: const Scaffold(body: RewardChestModal())),
        (
          name: 'BattleMatchingView (classé)',
          widget: Scaffold(
            body: BattleMatchingView(
              state: const BattleState(
                status: BattleStatus.matching,
                mode: BattleMode.ranked,
                questions: [],
                currentIndex: 0,
                playerScore: 0,
                opponentScore: 0,
                opponentName: 'Recherche en cours…',
                opponentElo: 1500,
                playerElo: 1620,
              ),
              onCancel: () {},
            ),
          ),
        ),
        (
          name: 'BattleMatchingView (solo)',
          widget: Scaffold(
            body: BattleMatchingView(
              state: const BattleState(
                status: BattleStatus.matching,
                mode: BattleMode.solo,
                questions: [],
                currentIndex: 0,
                playerScore: 0,
                opponentScore: 0,
                opponentName: 'Entraînement',
                opponentElo: 1000,
              ),
              onCancel: () {},
            ),
          ),
        ),
        (
          name: 'BattleFinishedView (objectif du jour)',
          widget: Scaffold(
            body: BattleFinishedView(
              state: const BattleState(
                status: BattleStatus.finished,
                mode: BattleMode.solo,
                questions: [],
                currentIndex: 0,
                playerScore: 0,
                opponentScore: 0,
                opponentName: 'Entraînement',
                opponentElo: 1000,
              ),
              duelsToday: 2,
              streakDays: 12,
              onPlayAgain: () {},
            ),
          ),
        ),
        (
          name: 'FriendRoomDialog',
          widget: const Scaffold(body: FriendRoomDialog(friendName: 'Aminata Diabaté')),
        ),
        (name: 'KidAdDialog', widget: const Scaffold(body: KidAdDialog())),
        (name: 'AuthPromptModal', widget: const Scaffold(body: AuthPromptModal())),
        (
          name: 'LevelUpgradeModal',
          widget: const Scaffold(body: LevelUpgradeModal(profile: _sampleProfile)),
        ),
        (
          name: 'BattleResultDrawer + BattleQuestionCard + OptionCard',
          widget: Scaffold(
            body: Column(
              children: [
                BattleProgressBar(
                  currentIndex: 2,
                  totalQuestions: 5,
                  secondsLeft: 3,
                  onClose: () {},
                ),
                const BattleDuelHeader(
                  state: BattleState(
                    status: BattleStatus.active,
                    questions: [],
                    currentIndex: 2,
                    opponentName: 'Jean-Baptiste Kouakou',
                    opponentElo: 1580,
                    playerScore: 3,
                    opponentScore: 2,
                    currentStreak: 3,
                    bestStreak: 3,
                    isRealtime: true,
                  ),
                ),
                const BattleComboBanner(streak: 3),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    children: [
                      const BattleQuestionCard(
                        question: QuizQuestion(
                          id: 'q1',
                          prompt: r'Résoudre $\begin{cases} 2x + 3y = 7 \\ x - y = 1 \end{cases}$ dans $\mathbb{R}^2$.',
                          options: [r'$(2, 1)$', r'$(1, 2)$', r'$(3, 0)$', r'$(0, 3)$'],
                          correctIndex: 0,
                          explanation: 'Explication détaillée',
                          subject: 'mathematiques',
                        ),
                      ),
                      const SizedBox(height: 12),
                      BattleOptionCard(
                        index: 0,
                        text: r'$\int_0^1 e^{2x}\,dx = \frac{e^2 - 1}{2}$',
                        isSelected: true,
                        isAnswered: true,
                        isCorrect: true,
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
                BattleResultDrawer(
                  isCorrect: true,
                  currentStreak: 3,
                  correctAnswerText: r'$(2, 1)$ dans $\mathbb{R} \times \mathbb{R}$',
                  explanation:
                      r'Par substitution, $x = y + 1$, donc $2(y+1) + 3y = 7 \Rightarrow 5y = 5 \Rightarrow y = 1$ puis $x = 2$. '
                      r'Vérification : $2 \times 2 + 3 \times 1 = 7$ et $2 - 1 = 1$. Cette méthode reste valable pour tout système de Cramer de déterminant non nul.',
                  onContinue: () {},
                ),
              ],
            ),
          ),
        ),
        (
          name: 'BattleFinishedView',
          widget: Scaffold(
            body: BattleFinishedView(
              state: const BattleState(
                status: BattleStatus.finished,
                mode: BattleMode.ranked,
                currentIndex: 0,
                opponentName: 'Aminata Diabaté',
                opponentElo: 1590,
                playerScore: 4,
                opponentScore: 3,
                playerElo: 1690,
                bestStreak: 3,
                questions: [
                  QuizQuestion(
                    id: 'q1',
                    prompt: r'Dérivée de $f(x) = e^{2x}$ ?',
                    options: [r'$2e^{2x}$', r'$e^{2x}$'],
                    correctIndex: 0,
                    explanation: r"On utilise $(e^u)' = u' e^u$.",
                    subject: 'maths',
                  ),
                ],
                mistakes: [
                  BattleMistake(
                    question: QuizQuestion(
                      id: 'q1',
                      prompt: r'Dérivée de $f(x) = e^{2x}$ ?',
                      options: [r'$2e^{2x}$', r'$e^{2x}$'],
                      correctIndex: 0,
                      explanation: r"On utilise $(e^u)' = u' e^u$.",
                      subject: 'maths',
                    ),
                    selectedOptionIndex: 1,
                  ),
                ],
              ),
              onPlayAgain: () {},
            ),
          ),
        ),
      ];

      for (final modal in modals) {
        final before = failures.length;
        await tester.pumpWidget(
          ProviderScope(
            overrides: _baseOverrides().cast(),
            child: MaterialApp(theme: buildAppTheme(), home: modal.widget),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        if (modal.name == 'BattleFinishedView') {
          final mistakesFinder = find.textContaining('Revoir mes erreurs');
          await tester.ensureVisible(mistakesFinder);
          await tester.pumpAndSettle();
          await tester.tap(mistakesFinder);
          await tester.pumpAndSettle();
        }
        if (failures.length > before) {
          debugPrint('MODAL_FAIL [${modal.name}]: ${failures.sublist(before)}');
        }
      }

      // Démonter KidAdDialog pour nettoyer son Timer périodique
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    } finally {
      FlutterError.onError = prevOnError;
    }

    debugPrint('TOTAL_RENDER_FAILURES=${failures.length}');
    expect(failures, isEmpty);
  });

  testWidgets('SchoolLeaderboardView affiche la liste même avec moins de 3 lycées',
      (tester) async {
    _setSmallPhoneViewport(tester);

    final overrides = _baseOverrides(schools: _defaultSchools.take(2).toList());

    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides.cast(),
        child: MaterialApp(theme: buildAppTheme(), home: const LeaderboardScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('TOP LYCÉES'));
    await tester.pumpAndSettle();

    expect(find.text('Lycée Scientifique de Yamoussoukro'), findsOneWidget);
    expect(find.text('Lycée Classique d\'Abidjan'), findsOneWidget);
  });

  testWidgets('CoursesScreen et CourseDetailScreen rendent tous les cours embarqués à 320px et 412px sans overflow',
      (tester) async {
    const courseSlugs = [
      'equations-differentielles',
      'cinematique-dynamique',
      'genetique-brassages',
      'decolonisation-cote-divoire',
      'conscience-inconscient',
      'dissertation-methodologie-litteraire',
    ];
    const viewports = [Size(320, 568), Size(412, 915)];

    final failures = <String>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      failures.add(details.toString().split('\n').take(3).join(' | '));
    };

    try {
      for (final size in viewports) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: _baseOverrides().cast(),
            child: MaterialApp(theme: buildAppTheme(), home: const CoursesScreen()),
          ),
        );
        await tester.pumpAndSettle();

        for (final slug in courseSlugs) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: _baseOverrides().cast(),
              child: MaterialApp(
                theme: buildAppTheme(),
                home: CourseDetailScreen(slug: slug),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.descendant(of: find.byType(TeXFormulaView), matching: find.byType(Text)),
            findsNothing,
            reason: 'Fallback TeX détecté sur $slug (${size.width}x${size.height})',
          );
        }
      }
    } finally {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      FlutterError.onError = prevOnError;
    }

    expect(failures, isEmpty);
  });
}
