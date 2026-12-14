import test from 'node:test';
import assert from 'node:assert/strict';
import {
  EloCalculator,
  EloTier,
  BattleOutcome,
  AcademicLevelRules,
  resolveRouteRedirect,
} from './elo';
import {
  dispatchFriendRequest,
  generateScalablePlayerTag,
  isSelfUser,
  resolveCompetitiveLeagueGroup,
  respondToIncomingFriendRequest,
  searchUsersByUsername,
} from '../data/socialRepository';
import { parseMathGraphJson } from '../components/MathGraphCard';
import {
  convertPlainMathToLatex,
  isStandaloneMathCalculation,
  wrapBareLatexOutsideMath,
} from '../components/MathText';
import {
  AntiCheatViolationType,
  createViolationRecord,
  detectRoboticCadence,
  evaluateMatchIntegrity,
  inspectAnswerTelemetry,
  scrambleQuestionForArena,
} from './antiCheat';
import {
  PSEUDO_COOLDOWN_MS,
  validatePseudoChange,
} from '../components/StudentAvatar';
import { buildDashboardSeries } from './progressSeries';
import {
  generateDailyMissionsForStudent,
  advanceDailyMissionsAfterBattle,
  claimDailyMissionReward,
  parseServerDailyMission,
} from '../data/dailyMissionsRepository';
import { filterCoursesForClassAndSubject } from '../data/syllabusRepository';
import { getCoursesForClassAndSubject, OFFICIAL_COURSES } from '../data/curriculum';
import { BattleMode } from './elo';

test('EloCalculator resolves tiers and Roman divisions accurately', () => {
  assert.equal(EloCalculator.resolveTier(400), EloTier.bronze);
  assert.equal(EloCalculator.formatFullRank(400), 'Bronze II');
  assert.equal(EloCalculator.resolveTier(1250), EloTier.silver);
  assert.equal(EloCalculator.formatFullRank(1250), 'Argent III');
  assert.equal(EloCalculator.resolveTier(1650), EloTier.gold);
  assert.equal(EloCalculator.formatFullRank(1650), 'Or II');
  assert.equal(EloCalculator.resolveTier(1950), EloTier.platinum);
  assert.equal(EloCalculator.resolveTier(2250), EloTier.diamond);
  assert.equal(EloCalculator.resolveTier(2500), EloTier.legend);
  assert.equal(EloCalculator.formatFullRank(2500), 'Légende');
});

test('EloCalculator calculates progressive Elo deltas with K-factor scarcity', () => {
  // Bronze equal match victory -> +20 (K=40 * 0.5)
  const bronzeWin = EloCalculator.calculateDelta({
    playerElo: 800,
    opponentElo: 800,
    outcome: BattleOutcome.victory,
  });
  assert.equal(bronzeWin, 20);

  // Legend equal match victory -> +5 (K=10 * 0.5)
  const legendWin = EloCalculator.calculateDelta({
    playerElo: 2500,
    opponentElo: 2500,
    outcome: BattleOutcome.victory,
  });
  assert.equal(legendWin, 5);

  // Defeat always deducts at least minLossDelta (-2)
  const defeatVsHigher = EloCalculator.calculateDelta({
    playerElo: 1200,
    opponentElo: 1600,
    outcome: BattleOutcome.defeat,
  });
  assert.ok(defeatVsHigher <= -EloCalculator.minLossDelta);
});

test('AcademicLevelRules enforces official Francophone & Ivorian syllabus rules', () => {
  // Philosophy only in Première and Terminale
  assert.equal(
    AcademicLevelRules.isSubjectAvailableForLevel('philosophie', 'troisieme', null),
    false
  );
  assert.equal(
    AcademicLevelRules.isSubjectAvailableForLevel('philosophie', 'terminale-c', null),
    true
  );

  // LV2 (Espagnol/Allemand) unavailable in 6e and 5e, and restricted to A/A1/A2 in Lycée
  assert.equal(
    AcademicLevelRules.isSubjectAvailableForLevel('espagnol', 'sixieme', ['A', 'A1', 'A2']),
    false
  );
  assert.equal(
    AcademicLevelRules.isSubjectAvailableForLevel('espagnol', 'quatrieme', ['A', 'A1', 'A2']),
    true
  );
  assert.equal(
    AcademicLevelRules.isSubjectAvailableForLevel('espagnol', 'terminale-c', ['A', 'A1', 'A2']),
    false
  );
  assert.equal(
    AcademicLevelRules.isSubjectAvailableForLevel('espagnol', 'terminale-a2', ['A', 'A1', 'A2']),
    true
  );

  // Class progression
  assert.equal(AcademicLevelRules.resolveNextAcademicLevel('sixieme'), 'cinquieme');
  assert.equal(AcademicLevelRules.resolveNextAcademicLevel('premiere-d'), 'terminale');
  assert.equal(AcademicLevelRules.resolveNextAcademicLevel('terminale-c'), null);
  assert.equal(AcademicLevelRules.formatLevelName('terminale-c'), 'Terminale C');
});

test('resolveRouteRedirect normalizes aliases and protects ranked/profile routes', () => {
  assert.equal(
    resolveRouteRedirect({
      isAuthenticated: false,
      isProfileCompleted: false,
      pathname: '/login',
    }),
    '/sign-in?mode=signin'
  );

  assert.equal(
    resolveRouteRedirect({
      isAuthenticated: false,
      isProfileCompleted: false,
      pathname: '/course/equations-differentielles',
    }),
    '/courses/equations-differentielles'
  );

  // Guest can play solo, but ranked redirects to sign-in
  assert.equal(
    resolveRouteRedirect({
      isAuthenticated: false,
      isProfileCompleted: false,
      pathname: '/battle',
      search: '?mode=solo&subject=maths',
    }),
    null
  );
  assert.equal(
    resolveRouteRedirect({
      isAuthenticated: false,
      isProfileCompleted: false,
      pathname: '/battle',
      search: '?mode=ranked&subject=maths',
    }),
    '/sign-in?next=%2Fbattle%3Fmode%3Dranked%26subject%3Dmaths'
  );
});

test('EloCalculator formats Elo change indicators for recent duels accurately', () => {
  assert.deepEqual(
    EloCalculator.formatEloDeltaIndicator(18, 'ranked' as any),
    { text: '+18 Elo', direction: 'up' }
  );
  assert.deepEqual(
    EloCalculator.formatEloDeltaIndicator(-12, 'ranked' as any),
    { text: '-12 Elo', direction: 'down' }
  );
  assert.deepEqual(
    EloCalculator.formatEloDeltaIndicator(0, 'solo' as any),
    { text: '0 Elo', direction: 'neutral' }
  );
});

test('EloCalculator builds 7-day weekly learning streak tracker state accurately', () => {
  // Wednesday (todayDayOfWeek = 3 -> todayIdx = 2) with 2 streak days and 1 duel today
  const days = EloCalculator.buildWeeklyStreakDays({
    streakDays: 2,
    duelsToday: 1,
    todayDayOfWeek: 3,
  });
  assert.equal(days.length, 7);
  assert.equal(days[0].status, 'upcoming'); // Monday
  assert.equal(days[1].status, 'completed'); // Tuesday
  assert.equal(days[2].status, 'completed'); // Wednesday (today)
  assert.equal(days[2].isToday, true);
});

test('generateScalablePlayerTag and resolveCompetitiveLeagueGroup separate Elo, Rank, and League', () => {
  const tag = generateScalablePlayerTag();
  assert.match(tag, /^NERD-[2-9A-Z]{6}$/);

  const leagueInfo = resolveCompetitiveLeagueGroup(1720, 2);
  assert.equal(leagueInfo.rankName, 'Or');
  assert.equal(leagueInfo.divisionRoman, 'I');
  assert.equal(leagueInfo.leagueGroupName, 'Ligue Or #2');
  assert.equal(leagueInfo.leagueCapacity, 30);
});

test('parseMathGraphJson parses barycentre points and unquoted arithmetic expressions', () => {
  const barycentreRaw = `{
    "type": "points",
    "title": "Barycentre de 3 points pondérés",
    "xRange": [0, 10],
    "yRange": [0, 10],
    "points": [
      { "x": 2, "y": 3, "label": "A(2,3)", "coefficient": 2 },
      { "x": 4.5, "y": (99+130+92+108+232+150)/6, "label": "G", "color": "red" }
    ]
  }`;
  const parsed = parseMathGraphJson(barycentreRaw);
  assert.ok(parsed);
  assert.equal(parsed?.type, 'points');
  assert.equal(parsed?.title, 'Barycentre de 3 points pondérés');
  assert.equal(parsed?.points?.length, 2);
});

test('MathText converts plain/Unicode calculations and fractions into clean LaTeX', () => {
  assert.equal(isStandaloneMathCalculation('y²=3(x²-10x+21)=3[(x-5)²-4]'), true);
  assert.equal(isStandaloneMathCalculation('3(x-5)²-y²=12'), true);
  assert.equal(isStandaloneMathCalculation('0=3x²-30x+63-y²'), true);
  assert.equal(isStandaloneMathCalculation("C'est une hyperbole."), false);

  const ellipseLatex = convertPlainMathToLatex('x²/a²+y²/b²=1');
  assert.equal(ellipseLatex, '\\frac{x^2}{a^2}+\\frac{y^2}{b^2}=1');

  const tangentLatex = convertPlainMathToLatex('xx₀/a²+yy₀/b²=1');
  assert.equal(tangentLatex, '\\frac{xx_0}{a^2}+\\frac{yy_0}{b^2}=1');

  const inlineWrapped = wrapBareLatexOutsideMath(
    'Ellipse x²/a²+y²/b²=1 : xx₀/a²+yy₀/b²=1'
  );
  assert.ok(inlineWrapped.includes('$\\frac{x^2}{a^2}+\\frac{y^2}{b^2}=1$'));
  assert.ok(inlineWrapped.includes('$\\frac{xx_0}{a^2}+\\frac{yy_0}{b^2}=1$'));
});

test('EloCalculator.detectRankPromotion detects both division and tier promotions accurately', () => {
  const tierPromo = EloCalculator.detectRankPromotion(1490, 1515);
  assert.equal(tierPromo.promoted, true);
  assert.equal(tierPromo.tierChanged, true);
  assert.equal(tierPromo.previousTier, EloTier.silver);
  assert.equal(tierPromo.newTier, EloTier.gold);
  assert.equal(tierPromo.newRankLabel, 'Or III');

  const divPromo = EloCalculator.detectRankPromotion(395, 415);
  assert.equal(divPromo.promoted, true);
  assert.equal(divPromo.tierChanged, false);
  assert.equal(divPromo.divisionChanged, true);
  assert.equal(divPromo.previousRankLabel, 'Bronze III');
  assert.equal(divPromo.newRankLabel, 'Bronze II');

  const noPromo = EloCalculator.detectRankPromotion(410, 425);
  assert.equal(noPromo.promoted, false);
});

test('NerdsShield Anti-Cheat scrambles options deterministically and enforces strike escalation & anti-boosting', () => {
  const sampleQuestion = {
    id: 'q-1',
    subject: 'maths',
    subjectId: 'maths',
    levelId: 'terminale-c',
    prompt: 'Quelle est la dérivée de x² ?',
    options: ['2x', 'x', '2', 'x³'],
    correctIndex: 0,
    explanation: 'La dérivée de x^n est nx^(n-1).',
  };

  const scrambled = scrambleQuestionForArena(sampleQuestion, 'match-seed-42');
  assert.equal(scrambled.options[scrambled.correctIndex], '2x');
  assert.equal(scrambled.options.length, 4);

  // Superhuman speed (< 320ms) and synthetic click detection
  const fastViolations = inspectAnswerTelemetry({
    questionId: 'q-1',
    questionIndex: 0,
    chosenIndex: 1,
    correct: true,
    responseTimeMs: 120,
    wallClockDeltaMs: 120,
    isTrustedEvent: false,
  });
  assert.equal(fastViolations.length, 2);

  // Robotic cadence detection (4 answers at ~600ms with < 25ms stdDev)
  const robotic = detectRoboticCadence([
    { questionId: '1', questionIndex: 0, chosenIndex: 0, correct: true, responseTimeMs: 600, wallClockDeltaMs: 600, isTrustedEvent: true },
    { questionId: '2', questionIndex: 1, chosenIndex: 0, correct: true, responseTimeMs: 605, wallClockDeltaMs: 605, isTrustedEvent: true },
    { questionId: '3', questionIndex: 2, chosenIndex: 0, correct: true, responseTimeMs: 598, wallClockDeltaMs: 598, isTrustedEvent: true },
    { questionId: '4', questionIndex: 3, chosenIndex: 0, correct: true, responseTimeMs: 602, wallClockDeltaMs: 602, isTrustedEvent: true },
  ]);
  assert.equal(robotic, true);

  // 1 Strike -> -50% Elo gain
  const warnedReport = evaluateMatchIntegrity({
    playerId: 'p1',
    mode: 'ranked' as any,
    rawOutcome: BattleOutcome.victory,
    rawEloDelta: 20,
    violations: [createViolationRecord(AntiCheatViolationType.tabSwitch, 1)],
    telemetry: [],
    opponentName: 'Rival A',
    recentOpponentNames: [],
  });
  assert.equal(warnedReport.status, 'warned');
  assert.equal(warnedReport.adjustedEloDelta, 10);
  assert.match(warnedReport.auditSignature, /^NB-SHIELD-[0-9A-F]{8}$/);

  // 3 Strikes -> Disqualification & Forfait (-16 Elo)
  const disqualifiedReport = evaluateMatchIntegrity({
    playerId: 'p1',
    mode: 'ranked' as any,
    rawOutcome: BattleOutcome.victory,
    rawEloDelta: 20,
    violations: [
      createViolationRecord(AntiCheatViolationType.tabSwitch, 0),
      createViolationRecord(AntiCheatViolationType.clipboardAttempt, 1),
      createViolationRecord(AntiCheatViolationType.devtoolsInspect, 2),
    ],
    telemetry: [],
    opponentName: 'Rival A',
    recentOpponentNames: [],
  });
  assert.equal(disqualifiedReport.status, 'disqualified');
  assert.equal(disqualifiedReport.enforcedOutcome, BattleOutcome.defeat);
  assert.equal(disqualifiedReport.adjustedEloDelta, -16);

  // Anti-boosting repeat opponent dampener (facing same opponent 3rd time -> 0 Elo)
  const boostedReport = evaluateMatchIntegrity({
    playerId: 'p1',
    mode: 'friend' as any,
    rawOutcome: BattleOutcome.victory,
    rawEloDelta: 20,
    violations: [],
    telemetry: [],
    opponentName: 'Salon KOFFI',
    recentOpponentNames: ['Salon KOFFI', 'Salon KOFFI'],
  });
  assert.equal(boostedReport.adjustedEloDelta, 0);
  assert.equal(boostedReport.repeatOpponentMultiplier, 0);
});

test('validatePseudoChange enforces 30-day cooldown lock, reserved keywords, and uniqueness', () => {
  const now = 1_700_000_000_000;

  // Valid new pseudo when unlocked
  const validRes = validatePseudoChange({
    newName: '  Koffi_Maths  ',
    currentName: 'Hiro',
    lockedUntilMs: null,
    existingNames: ['Elmas Taka', 'Dayana'],
    nowMs: now,
  });
  assert.equal(validRes.valid, true);
  assert.equal(validRes.sanitizedName, 'Koffi_Maths');

  // Blocked when within 30-day lock window
  const lockedRes = validatePseudoChange({
    newName: 'NouveauPseudo',
    currentName: 'Koffi_Maths',
    lockedUntilMs: now + PSEUDO_COOLDOWN_MS,
    existingNames: [],
    nowMs: now,
  });
  assert.equal(lockedRes.valid, false);
  assert.equal(lockedRes.remainingCooldownDays, 30);

  // Blocked if reserved/impersonation word or already taken
  const reservedRes = validatePseudoChange({
    newName: 'AdminOfficiel',
    currentName: 'Hiro',
    existingNames: [],
    nowMs: now,
  });
  assert.equal(reservedRes.valid, false);

  const duplicateRes = validatePseudoChange({
    newName: 'elmas taka',
    currentName: 'Hiro',
    existingNames: ['Elmas Taka'],
    nowMs: now,
  });
  assert.equal(duplicateRes.valid, false);
});

test('buildDashboardSeries computes Elo evolution points and 7-day streak bars for Recharts', () => {
  const series = buildDashboardSeries({
    currentElo: 438,
    totalXp: 240,
    recentDuels: [
      {
        id: 'd2',
        dateLabel: '14:10',
        subjectId: 'maths',
        mode: 'ranked' as any,
        opponentName: 'Dayana',
        opponentElo: 420,
        playerScore: 4,
        opponentScore: 2,
        totalQuestions: 5,
        outcome: BattleOutcome.victory,
        eloDelta: 18,
      },
      {
        id: 'd1',
        dateLabel: '14:00',
        subjectId: 'physique',
        mode: 'ranked' as any,
        opponentName: 'Hiro Dev',
        opponentElo: 400,
        playerScore: 5,
        opponentScore: 3,
        totalQuestions: 5,
        outcome: BattleOutcome.victory,
        eloDelta: 20,
      },
    ],
    retention: {
      streakDays: 3,
      duelsToday: 2,
      chestClaimedToday: false,
      streakFreezeAvailable: false,
    },
    todayDayOfWeek: 4,
  });

  assert.equal(series.hasRealRankedMatches, true);
  assert.equal(series.eloSeries.length, 3);
  assert.equal(series.eloSeries[0].elo, 400);
  assert.equal(series.eloSeries[2].elo, 438);
  assert.equal(series.netEloChange, 38);
  assert.equal(series.streakSeries.length, 7);

  const emptySeries = buildDashboardSeries({
    currentElo: 400,
    totalXp: 0,
    recentDuels: [],
    retention: {
      streakDays: 0,
      duelsToday: 0,
      chestClaimedToday: false,
      streakFreezeAvailable: false,
    },
    todayDayOfWeek: 4,
  });
  assert.equal(emptySeries.hasRealRankedMatches, false);
  assert.equal(emptySeries.netEloChange, 0);
  assert.equal(emptySeries.eloSeries.length, 1);
  assert.equal(emptySeries.eloSeries[0].elo, 400);
});

test('dispatchFriendRequest sends pending request instead of auto-accepting and respondToIncomingFriendRequest accepts/declines cleanly', () => {
  const elmas = {
    id: 'user-elmas',
    name: 'Elmas RT',
    playerTag: 'NERD-9901',
    elo: 1720,
    levelId: 'Terminale C',
    schoolName: 'Lycée Classique',
  };

  // 1. Sending a request adds to sentRequests (pending_sent), NOT friends
  const sentRes = dispatchFriendRequest({
    currentUserId: 'me-1',
    currentUserTag: 'NERD-1001',
    target: elmas,
    friends: [],
    sentRequests: [],
    receivedRequests: [],
    blockedUsers: [],
  });
  assert.equal(sentRes.status, 'request_sent');
  assert.equal(sentRes.nextFriends.length, 0);
  assert.equal(sentRes.nextSentRequests.length, 1);
  assert.equal(sentRes.nextSentRequests[0].relationshipStatus, 'pending_sent');

  // 2. Duplicate request returns already_sent
  const dupRes = dispatchFriendRequest({
    currentUserId: 'me-1',
    currentUserTag: 'NERD-1001',
    target: elmas,
    friends: sentRes.nextFriends,
    sentRequests: sentRes.nextSentRequests,
    receivedRequests: [],
    blockedUsers: [],
  });
  assert.equal(dupRes.status, 'already_sent');
  assert.equal(dupRes.nextSentRequests.length, 1);

  // 3. Accepting an incoming request moves player into friends
  const incomingKoffi = {
    id: 'req-koffi-4410',
    name: 'Koffi M.',
    playerTag: 'NERD-4410',
    elo: 1580,
    levelId: 'Terminale C',
    schoolName: 'Lycée Scientifique',
  };
  const accepted = respondToIncomingFriendRequest({
    requestId: 'req-koffi-4410',
    action: 'accept',
    friends: [],
    receivedRequests: [incomingKoffi],
  });
  assert.equal(accepted.nextReceivedRequests.length, 0);
  assert.equal(accepted.nextFriends.length, 1);
  assert.equal(accepted.nextFriends[0].name, 'Koffi M.');

  // 4. Declining an incoming request removes it without adding to friends
  const declined = respondToIncomingFriendRequest({
    requestId: 'req-koffi-4410',
    action: 'decline',
    friends: [],
    receivedRequests: [incomingKoffi],
  });
  assert.equal(declined.nextReceivedRequests.length, 0);
  assert.equal(declined.nextFriends.length, 0);
});

test('searchUsersByUsername filters by username and prevents self-friending', () => {
  // 1. Searching by username returns matching student
  const searchElmas = searchUsersByUsername({
    query: 'Elmas',
    currentUserId: 'me-1',
    currentUserTag: 'NERD-7K9M2X',
    currentUserName: 'Élève',
    candidates: [
      { id: 'u-elmas', name: 'Elmas RT', playerTag: 'NERD-9901', elo: 900, levelId: 'Terminale C', schoolName: 'Lycée' },
      { id: 'u-awa', name: 'Awa K.', playerTag: 'NERD-1234', elo: 500, levelId: 'Terminale D', schoolName: 'Lycée' },
    ],
  });
  assert.equal(searchElmas.isSelfQueryMatch, false);
  assert.ok(!searchElmas.results.some((r) => r.name === 'Awa K.'));
  assert.ok(searchElmas.results.some((r) => r.name === 'Elmas RT'));

  // 2. Searching own username flags isSelfQueryMatch and never includes self in results
  const selfSearch = searchUsersByUsername({
    query: 'Élève',
    currentUserId: 'me-1',
    currentUserTag: 'NERD-7K9M2X',
    currentUserName: 'Élève',
    candidates: [
      {
        id: 'me-1',
        name: 'Élève',
        playerTag: 'NERD-7K9M2X',
        elo: 400,
        levelId: 'Terminale C',
        schoolName: 'Lycée',
      },
    ],
  });
  assert.equal(selfSearch.isSelfQueryMatch, true);
  assert.equal(selfSearch.results.length, 0);

  // 3. isSelfUser catches matching username, tag, or id
  assert.equal(
    isSelfUser({
      currentUserName: 'Hiro',
      candidate: { name: 'hiro', playerTag: 'NERD-9999' },
    }),
    true
  );
});

test('Daily missions system assigns class-specific academic challenges and rewards Elo upon completion', () => {
  const missions = generateDailyMissionsForStudent({
    userId: 'student-1',
    levelId: 'terminale-c',
    dateKey: '2026-11-05',
  });

  assert.equal(missions.length, 3);
  // Collège-only subjects like EDHC must never be assigned to a Terminale C student
  assert.equal(
    AcademicLevelRules.isSubjectAvailableForLevel('edhc', 'terminale-c', null),
    false
  );
  assert.equal(
    AcademicLevelRules.isSubjectAvailableForLevel('edhc', 'quatrieme', null),
    true
  );
  assert.ok(missions.every((m) => m.subjectId !== 'edhc'));

  const winMission = missions[0];
  const afterBattle = advanceDailyMissionsAfterBattle({
    missions,
    subjectId: winMission.subjectId,
    mode: BattleMode.ranked,
    outcome: BattleOutcome.victory,
    precisionPercent: 100,
  });

  const updatedWinMission = afterBattle.find((m) => m.id === winMission.id)!;
  assert.equal(updatedWinMission.currentProgress, 1);
  assert.equal(updatedWinMission.isCompleted, true);

  // Claim Elo reward
  const claimRes = claimDailyMissionReward({
    missions: afterBattle,
    missionId: winMission.id,
    currentElo: 422,
    currentXp: 100,
  });
  assert.equal(claimRes.status, 'claimed');
  assert.equal(claimRes.eloReward, 12);
  assert.equal(claimRes.newElo, 434);
  assert.equal(claimRes.newXp, 140);

  // Prevent double-claiming
  const doubleClaim = claimDailyMissionReward({
    missions: claimRes.updatedMissions,
    missionId: winMission.id,
    currentElo: claimRes.newElo,
    currentXp: claimRes.newXp,
  });
  assert.equal(doubleClaim.status, 'already_claimed');
  assert.equal(doubleClaim.newElo, 434);
});

test('filterCoursesForClassAndSubject enforces strict per-level course isolation across all classes', () => {
  const allLevels = [
    'sixieme',
    'cinquieme',
    'quatrieme',
    'troisieme',
    'seconde-a',
    'seconde-c',
    'premiere-a',
    'premiere-c',
    'premiere-d',
    'terminale-a',
    'terminale-c',
    'terminale-d',
  ];

  for (const level of allLevels) {
    const expectedBase = AcademicLevelRules.resolveBaseLevel(level);
    const filtered = filterCoursesForClassAndSubject(OFFICIAL_COURSES, level);
    assert.ok(
      filtered.length > 0,
      `Level ${level} should have at least 1 own course`
    );
    for (const course of filtered) {
      assert.equal(
        AcademicLevelRules.resolveBaseLevel(course.levelId),
        expectedBase,
        `Course ${course.slug} (${course.levelId}) leaked into ${level}`
      );
    }

    const fromCurriculum = getCoursesForClassAndSubject(level);
    for (const course of fromCurriculum) {
      assert.equal(
        AcademicLevelRules.resolveBaseLevel(course.levelId),
        expectedBase,
        `Curriculum course ${course.slug} (${course.levelId}) leaked into ${level}`
      );
    }
  }

  // Requesting a subject that has no courses for 6ème (e.g., philosophie) or 4ème (e.g., svt in OFFICIAL_COURSES)
  // must return [] and NEVER leak Terminale courses
  assert.equal(
    filterCoursesForClassAndSubject(OFFICIAL_COURSES, 'sixieme', 'philosophie').length,
    0
  );
  assert.equal(
    filterCoursesForClassAndSubject(OFFICIAL_COURSES, 'quatrieme', 'svt').length,
    0
  );
  assert.equal(
    filterCoursesForClassAndSubject(OFFICIAL_COURSES, 'terminale-c', 'edhc').length,
    0
  );
  assert.equal(
    filterCoursesForClassAndSubject(OFFICIAL_COURSES, 'terminale-c', 'espagnol').length,
    0
  );
});

test('missions du jour : lecture des lignes renvoyées par le serveur', () => {
  const mission = parseServerDailyMission(
    {
      id: 'b1c2',
      mission_key: 'daily_ranked_marathon',
      mission_date: '2026-12-04',
      subject_id: 'histoire_geo',
      level_id: 'terminale-c',
      challenge_type: 'play_ranked_duels',
      target_count: 2,
      current_progress: 1,
      elo_reward: 18,
      xp_reward: 60,
      is_completed: false,
      is_claimed: false,
    },
    'terminale-c'
  );
  assert.ok(mission);
  assert.equal(mission.subjectId, 'histoire');
  assert.equal(mission.title, '2 duels classés');
  assert.equal(mission.currentProgress, 1);
  assert.equal(mission.targetCount, 2);

  // Un type de défi inconnu est ignoré plutôt qu'affiché de travers.
  assert.equal(
    parseServerDailyMission({ id: 'x', mission_key: 'x', challenge_type: 'autre' }, 'terminale-c'),
    null
  );
});

test('MathText met en forme les formules écrites sans $ (congruences, indices, composées)', () => {
  assert.equal(wrapBareLatexOutsideMath('a^k≡b^k [n] pour k∈N'), '$a^k \\equiv b^k\\ [n]$ pour $k \\in \\mathbb{N}$');
  assert.equal(wrapBareLatexOutsideMath('Surprise : z_M = 1+i/2 constant !'), 'Surprise : $z_M = 1+\\frac{i}{2}$ constant !');
  assert.equal(wrapBareLatexOutsideMath('En fait, M = h ∘ r(P) avec h'), 'En fait, $M = h \\circ r(P)$ avec h');
  assert.equal(wrapBareLatexOutsideMath('banana - la banane'), 'banana - la banane');
  assert.equal(wrapBareLatexOutsideMath('Vitesse : 6-8 km/s'), 'Vitesse : 6-8 km/s');
});
