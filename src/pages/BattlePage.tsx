import React, { useState, useEffect, useRef, useCallback } from 'react';
import { useSearchParams, useNavigate } from 'react-router-dom';
import {
  Clock,
  CheckCircle2,
  XCircle,
  ArrowRight,
  RotateCcw,
  Home,
  Flag,
  ShieldCheck,
  ShieldAlert,
  Lock,
  Loader2,
  Wifi,
} from 'lucide-react';
import { useAppState } from '../context/AppStateContext';
import {
  findSubjectById,
  QuizQuestion,
} from '../data/curriculum';
import { selectDatabaseQuestions } from '../data/syllabusRepository';
import {
  createOrJoinRankedRoom,
  DuelChannel,
  type OnlineOpponent,
  fetchOwnElo,
  fetchRoomGuest,
  finishMatchWhenReady,
  forfeitMatch,
  submitAnswer,
} from '../data/onlineDuelRepository';
import {
  BattleMode,
  BattleOutcome,
  BattleStatus,
  EloCalculator,
} from '../logic/elo';
import {
  AntiCheatViolation,
  AntiCheatViolationType,
  AnswerTelemetrySample,
  ANTI_CHEAT_THRESHOLDS,
  createViolationRecord,
  inspectAnswerTelemetry,
  MatchIntegrityReport,
  scrambleQuestionForArena,
} from '../logic/antiCheat';
import { MathText } from '../components/MathText';
import {
  AnswerFeedback,
  AnswerReview,
  DuelScoreboard,
  QuestionTimer,
} from '../components/BattleScreens';
import { StudentAvatar } from '../components/StudentAvatar';
import {
  RankCrest,
  RankUpCelebrationModal,
} from '../components/RankCrest';

export const BattlePage: React.FC = () => {
  const [searchParams] = useSearchParams();
  const navigate = useNavigate();
  const {
    profile,
    courses,
    topPlayers,
    recordBattleResult,
    accountId,
    isOnlineAccount,
    refreshProfile,
  } = useAppState();

  const modeParam = searchParams.get('mode') || 'ranked';
  const subjectParam = searchParams.get('subject') || 'maths';
  const courseParam = searchParams.get('course');
  const roomParam = searchParams.get('room');
  const friendParam = searchParams.get('friend');
  const autostart = searchParams.get('autostart') === '1';

  const mode: BattleMode =
    modeParam === 'solo'
      ? BattleMode.solo
      : modeParam === 'friend'
      ? BattleMode.friend
      : BattleMode.ranked;

  const subject = findSubjectById(subjectParam);
  const playerElo = profile?.elo ?? EloCalculator.initialElo;
  const playerName = profile?.name ?? 'Élève';
  const playerLevelId = profile?.levelId ?? 'terminale-c';

  const [matchSeed, setMatchSeed] = useState<string>(() => `seed-${Date.now()}`);
  const [status, setStatus] = useState<BattleStatus>(
    autostart ? BattleStatus.active : BattleStatus.matching
  );
  const [questions, setQuestions] = useState<QuizQuestion[]>(() => {
    const raw = selectDatabaseQuestions({
      courses,
      subjectId: subject.id,
      levelId: playerLevelId,
      courseSlug: courseParam,
      count: 5,
    });
    return raw.map((q) => scrambleQuestionForArena(q, `seed-init-${subject.id}`));
  });
  const [currentIndex, setCurrentIndex] = useState(0);
  const [playerScore, setPlayerScore] = useState(0);
  const [opponentScore, setOpponentScore] = useState(0);
  const [opponentName, setOpponentName] = useState('Adversaire Classé');
  const [opponentSchool, setOpponentSchool] = useState('');
  const [opponentElo, setOpponentElo] = useState(playerElo);
  const [selectedAnswer, setSelectedAnswer] = useState<number | null>(null);
  const [opponentAnsweredCurrent, setOpponentAnsweredCurrent] = useState(false);
  const [secondsLeft, setSecondsLeft] = useState(15);
  const [answerHistory, setAnswerHistory] = useState<
    Array<{ question: QuizQuestion; chosenIndex: number; correct: boolean }>
  >([]);
  const [violations, setViolations] = useState<AntiCheatViolation[]>([]);
  const [telemetry, setTelemetry] = useState<AnswerTelemetrySample[]>([]);
  const [latestAlert, setLatestAlert] = useState<string | null>(null);
  const [showShieldModal, setShowShieldModal] = useState(false);

  const [finalResult, setFinalResult] = useState<{
    eloDelta: number;
    xpGained: number;
    outcome: BattleOutcome;
    previousElo: number;
    newElo: number;
    integrityReport: MatchIntegrityReport;
  } | null>(null);
  const [showRankUpModal, setShowRankUpModal] = useState(false);
  const [showQuitConfirm, setShowQuitConfirm] = useState(false);

  // Duel classé en ligne : le serveur est l'arbitre.
  // searching : recherche d'une salle ; online : duel réel ; offline : bot / solo / ami
  const [onlinePhase, setOnlinePhase] = useState<'offline' | 'searching' | 'online'>('offline');
  const [matchNotice, setMatchNotice] = useState<string | null>(null);
  const [verdictPending, setVerdictPending] = useState(false);
  const [awaitingOpponent, setAwaitingOpponent] = useState(false);
  const onlineRoomRef = useRef<{ roomId: string; role: 'host' | 'guest'; settled: boolean } | null>(null);
  const channelRef = useRef<DuelChannel | null>(null);
  const opponentAnswersRef = useRef<Map<number, boolean>>(new Map());
  const opponentFinishedRef = useRef(false);
  const matchStartedAtRef = useRef(0);
  const currentIndexRef = useRef(0);
  const playerScoreRef = useRef(0);
  const opponentScoreRef = useRef(0);
  const isOnlineAccountRef = useRef(isOnlineAccount);
  isOnlineAccountRef.current = isOnlineAccount;
  const isOnlineMatch = onlinePhase === 'online';
  currentIndexRef.current = currentIndex;
  playerScoreRef.current = playerScore;
  opponentScoreRef.current = opponentScore;


  const hasRecordedRef = useRef(false);
  const playerEloRef = useRef(playerElo);
  playerEloRef.current = playerElo;
  const coursesRef = useRef(courses);
  coursesRef.current = courses;
  const levelRef = useRef(playerLevelId);
  levelRef.current = playerLevelId;
  const topPlayersRef = useRef(topPlayers);
  topPlayersRef.current = topPlayers;
  const profileRef = useRef(profile);
  profileRef.current = profile;

  const questionStartPerfRef = useRef<number>(performance.now());
  const questionStartWallRef = useRef<number>(Date.now());
  const lastViolationAtRef = useRef<number>(0);
  const violationsRef = useRef<AntiCheatViolation[]>([]);
  violationsRef.current = violations;
  const telemetryRef = useRef<AnswerTelemetrySample[]>([]);
  telemetryRef.current = telemetry;

  const resetQuestionClocks = useCallback(() => {
    questionStartPerfRef.current = performance.now();
    questionStartWallRef.current = Date.now();
  }, []);

  const finalizeMatchRecord = useCallback(
    (params: {
      finalPlayerScore: number;
      finalOppScore: number;
      allViolations: AntiCheatViolation[];
      allTelemetry: AnswerTelemetrySample[];
      serverElo?: { eloDelta: number; newElo: number };
    }) => {
      if (hasRecordedRef.current) return;
      hasRecordedRef.current = true;
      const prevElo = playerEloRef.current;
      const summary = recordBattleResult({
        subjectId: subject.id,
        mode,
        opponentName,
        opponentElo,
        opponentSchool,
        playerScore: params.finalPlayerScore,
        opponentScore: params.finalOppScore,
        totalQuestions: questions.length,
        violations: params.allViolations,
        telemetry: params.allTelemetry,
        serverElo: params.serverElo,
      });
      const nextElo = params.serverElo
        ? params.serverElo.newElo
        : mode === BattleMode.solo
        ? prevElo
        : Math.max(EloCalculator.minElo, prevElo + summary.eloDelta);

      setFinalResult({
        ...summary,
        previousElo: prevElo,
        newElo: nextElo,
      });
      setStatus(BattleStatus.finished);

      const promotion = EloCalculator.detectRankPromotion(prevElo, nextElo);
      if (promotion.promoted && summary.integrityReport.status !== 'disqualified') {
        setShowRankUpModal(true);
      }
    },
    [
      recordBattleResult,
      subject.id,
      mode,
      opponentName,
      opponentElo,
      opponentSchool,
      questions.length,
    ]
  );

  /** Quitte le canal ; `forfeit` déclare forfait côté serveur si le duel n'est pas réglé. */
  const leaveOnlineRoom = useCallback(
    (forfeit: boolean) => {
      const room = onlineRoomRef.current;
      channelRef.current?.leave(forfeit);
      channelRef.current = null;
      if (room && forfeit && !room.settled) {
        room.settled = true;
        void forfeitMatch(room.roomId).then(() => refreshProfile());
      }
    },
    [refreshProfile]
  );

  const registerAntiCheatViolation = useCallback(
    (type: AntiCheatViolationType) => {
      if (status !== BattleStatus.active) return;
      const now = Date.now();
      // Debounce rapid duplicate focus/clipboard events within 900ms
      if (now - lastViolationAtRef.current < 900) return;
      lastViolationAtRef.current = now;

      const violation = createViolationRecord(type, currentIndex, now);
      const updated = [...violationsRef.current, violation];
      violationsRef.current = updated;
      setViolations(updated);
      setLatestAlert(violation.label);

      const totalStrikes = updated.reduce((sum, v) => sum + v.strikeWeight, 0);
      if (
        mode !== BattleMode.solo &&
        totalStrikes >= ANTI_CHEAT_THRESHOLDS.maxStrikesBeforeDisqualification
      ) {
        if (onlineRoomRef.current) leaveOnlineRoom(true);
        finalizeMatchRecord({
          finalPlayerScore: 0,
          finalOppScore: Math.max(opponentScore, questions.length),
          allViolations: updated,
          allTelemetry: telemetryRef.current,
        });
      }
    },
    [status, currentIndex, mode, finalizeMatchRecord, opponentScore, questions.length, leaveOnlineRoom]
  );

  /** Adversaire simulé du mode classé (invité, ou repli quand personne n'est en ligne). */
  const assignRankedBotOpponent = useCallback(() => {
    const baseElo = playerEloRef.current;
    const gap = Math.floor(Math.random() * 120) - 60;
    const oppElo = Math.max(EloCalculator.minElo, baseElo + gap);
    const oppRank = EloCalculator.formatFullRank(oppElo);
    const currentProfile = profileRef.current;
    const otherPlayers = topPlayersRef.current.filter(
      (p) =>
        p.id !== currentProfile?.id &&
        p.name.toLowerCase() !== (currentProfile?.name || '').toLowerCase() &&
        !/^(salon|adversaire)\s+/i.test(p.name)
    );
    if (otherPlayers.length > 0) {
      const picked = otherPlayers[Math.floor(Math.random() * otherPlayers.length)];
      setOpponentName(picked.name);
      setOpponentSchool(picked.schoolName || `Ligue ${oppRank}`);
      setOpponentElo(picked.elo || oppElo);
    } else {
      setOpponentName('Adversaire Classé');
      setOpponentSchool(`Ligue ${oppRank}`);
      setOpponentElo(oppElo);
    }
  }, []);

  const initMatch = useCallback(() => {
    hasRecordedRef.current = false;
    channelRef.current?.leave(false);
    channelRef.current = null;
    onlineRoomRef.current = null;
    const newSeed = `seed-${Date.now()}-${Math.random().toString(36).slice(2, 6)}`;
    setMatchSeed(newSeed);
    const baseElo = playerEloRef.current;
    const rawQuestions = selectDatabaseQuestions({
      courses: coursesRef.current,
      subjectId: subject.id,
      levelId: levelRef.current,
      courseSlug: courseParam,
      count: 5,
    });
    const scrambled = rawQuestions.map((q) => scrambleQuestionForArena(q, newSeed));

    setQuestions(scrambled);
    setCurrentIndex(0);
    setPlayerScore(0);
    setOpponentScore(0);
    setSelectedAnswer(null);
    setOpponentAnsweredCurrent(false);
    setSecondsLeft(15);
    setAnswerHistory([]);
    setViolations([]);
    violationsRef.current = [];
    setTelemetry([]);
    telemetryRef.current = [];
    setLatestAlert(null);
    setFinalResult(null);
    setShowRankUpModal(false);
    resetQuestionClocks();
    opponentAnswersRef.current = new Map();
    opponentFinishedRef.current = false;
    setAwaitingOpponent(false);
    setVerdictPending(false);
    setMatchNotice(null);
    setOnlinePhase('offline');

    if (mode === BattleMode.solo) {
      setOpponentName('Entraînement Solo');
      setOpponentSchool('Programme Officiel');
      setOpponentElo(baseElo);
      setStatus(BattleStatus.active);
      return;
    }

    // Compte réel en mode classé : vrai adversaire via le serveur (repli bot si personne).
    if (mode === BattleMode.ranked && isOnlineAccountRef.current && !autostart) {
      setOpponentName('Recherche…');
      setOpponentSchool('');
      setOpponentElo(baseElo);
      setOnlinePhase('searching');
      setStatus(BattleStatus.matching);
      return;
    }

    if (mode === BattleMode.friend) {
      const gap = Math.floor(Math.random() * 120) - 60;
      setOpponentName(friendParam?.trim() || 'Camarade invité');
      setOpponentSchool(roomParam ? `Salon ${roomParam}` : 'Salon privé');
      setOpponentElo(Math.max(EloCalculator.minElo, baseElo + gap));
    } else {
      assignRankedBotOpponent();
    }

    if (autostart) {
      setStatus(BattleStatus.active);
    } else {
      setStatus(BattleStatus.matching);
    }
  }, [
    subject.id,
    mode,
    roomParam,
    friendParam,
    autostart,
    courseParam,
    resetQuestionClocks,
    assignRankedBotOpponent,
  ]);

  useEffect(() => {
    initMatch();
  }, [initMatch]);

  // Refresh question pool when real Supabase courses finish loading before Q1 is answered
  useEffect(() => {
    if (
      courses.length > 50 &&
      currentIndex === 0 &&
      selectedAnswer === null &&
      onlinePhase === 'offline'
    ) {
      const raw = selectDatabaseQuestions({
        courses,
        subjectId: subject.id,
        levelId: playerLevelId,
        courseSlug: courseParam,
        count: 5,
      });
      setQuestions(raw.map((q) => scrambleQuestionForArena(q, matchSeed)));
    }
  }, [courses, subject.id, playerLevelId, courseParam, currentIndex, selectedAnswer, matchSeed, onlinePhase]);

  // Matchmaking transition
  useEffect(() => {
    if (status !== BattleStatus.matching || onlinePhase !== 'offline') return;
    const delay = mode === BattleMode.solo ? 250 : 750;
    const timer = setTimeout(() => {
      resetQuestionClocks();
      setStatus(BattleStatus.active);
    }, delay);
    return () => clearTimeout(timer);
  }, [status, mode, resetQuestionClocks, onlinePhase]);

  // Anti-Cheat Guard 1: Tab Switching, Window Blur & DevTools Keyboard Shortcuts
  useEffect(() => {
    if (status !== BattleStatus.active) return;

    const handleVisibilityChange = () => {
      if (document.hidden && selectedAnswer === null) {
        registerAntiCheatViolation(AntiCheatViolationType.tabSwitch);
      }
    };

    const handleKeyDownGuard = (e: KeyboardEvent) => {
      const key = e.key.toUpperCase();
      const isDevToolsShortcut =
        e.key === 'F12' ||
        ((e.ctrlKey || e.metaKey) && e.shiftKey && ['I', 'J', 'C'].includes(key)) ||
        ((e.ctrlKey || e.metaKey) && key === 'U');

      if (isDevToolsShortcut) {
        e.preventDefault();
        registerAntiCheatViolation(AntiCheatViolationType.devtoolsInspect);
      }
    };

    document.addEventListener('visibilitychange', handleVisibilityChange);
    window.addEventListener('keydown', handleKeyDownGuard);
    return () => {
      document.removeEventListener('visibilitychange', handleVisibilityChange);
      window.removeEventListener('keydown', handleKeyDownGuard);
    };
  }, [status, selectedAnswer, registerAntiCheatViolation]);

  // Simulated opponent move during active question
  useEffect(() => {
    if (
      status !== BattleStatus.active ||
      mode === BattleMode.solo ||
      isOnlineMatch ||
      opponentAnsweredCurrent
    ) {
      return;
    }
    const delayMs = 1800 + Math.floor(Math.random() * 2200);
    const timer = setTimeout(() => {
      const currentQ = questions[currentIndex];
      if (!currentQ) return;
      const botCorrect = Math.random() < 0.65;
      setOpponentAnsweredCurrent(true);
      if (botCorrect) {
        setOpponentScore((s) => s + 1);
      }
    }, delayMs);
    return () => clearTimeout(timer);
  }, [status, mode, currentIndex, opponentAnsweredCurrent, questions, isOnlineMatch]);

  const currentQuestion = questions[currentIndex] ?? null;
  const isCurrentAnswered = selectedAnswer !== null;

  /** Applique une réponse validée (localement, ou par le serveur en duel en ligne). */
  const commitAnswer = useCallback(
    (params: {
      optionIndex: number;
      isCorrect: boolean;
      question: QuizQuestion;
      sample: AnswerTelemetrySample;
    }) => {
      const { optionIndex, isCorrect, question, sample } = params;
      const nextTelemetry = [...telemetryRef.current, sample];
      telemetryRef.current = nextTelemetry;
      setTelemetry(nextTelemetry);

      // Contrôle comportemental en direct (vitesse, horloge, événements synthétiques)
      const answerViolations = inspectAnswerTelemetry(sample);
      if (answerViolations.length > 0) {
        const mergedViolations = [...violationsRef.current, ...answerViolations];
        violationsRef.current = mergedViolations;
        setViolations(mergedViolations);
        setLatestAlert(answerViolations[0].label);

        const totalStrikes = mergedViolations.reduce((sum, v) => sum + v.strikeWeight, 0);
        if (
          mode !== BattleMode.solo &&
          totalStrikes >= ANTI_CHEAT_THRESHOLDS.maxStrikesBeforeDisqualification
        ) {
          if (onlineRoomRef.current) leaveOnlineRoom(true);
          finalizeMatchRecord({
            finalPlayerScore: 0,
            finalOppScore: Math.max(opponentScoreRef.current, questions.length),
            allViolations: mergedViolations,
            allTelemetry: nextTelemetry,
          });
          return;
        }
      }

      setSelectedAnswer(optionIndex);
      if (isCorrect) setPlayerScore((prev) => prev + 1);
      setAnswerHistory((prev) => [...prev, { question, chosenIndex: optionIndex, correct: isCorrect }]);
    },
    [mode, finalizeMatchRecord, questions.length, leaveOnlineRoom]
  );

  const handleSelectAnswer = useCallback(
    (optionIndex: number, isTrustedEvent: boolean = true) => {
      if (
        status !== BattleStatus.active ||
        isCurrentAnswered ||
        verdictPending ||
        awaitingOpponent ||
        !currentQuestion
      ) {
        return;
      }

      const responseTimeMs = Math.max(1, Math.round(performance.now() - questionStartPerfRef.current));
      const wallClockDeltaMs = Math.max(1, Date.now() - questionStartWallRef.current);
      const questionIndex = currentIndex;
      const makeSample = (correct: boolean): AnswerTelemetrySample => ({
        questionId: currentQuestion.id,
        questionIndex,
        chosenIndex: optionIndex,
        correct,
        responseTimeMs,
        wallClockDeltaMs,
        isTrustedEvent,
      });

      const room = onlineRoomRef.current;
      if (isOnlineMatch && room) {
        // En ligne : la bonne réponse n'est connue que du serveur, qui valide et horodate.
        setVerdictPending(true);
        void submitAnswer(room.roomId, questionIndex, optionIndex).then((verdict) => {
          setVerdictPending(false);
          if (onlineRoomRef.current?.roomId !== room.roomId) return; // duel quitté entre-temps
          const isCorrect = verdict?.isCorrect ?? false;
          const revealed: QuizQuestion = {
            ...currentQuestion,
            correctIndex: verdict ? verdict.correctIndex : -1,
            explanation: verdict
              ? verdict.explanation
              : 'Correction indisponible : la connexion au serveur a été perdue.',
          };
          setQuestions((prev) => prev.map((q, i) => (i === questionIndex ? revealed : q)));
          channelRef.current?.announceAnswer(questionIndex, isCorrect);
          commitAnswer({ optionIndex, isCorrect, question: revealed, sample: makeSample(isCorrect) });
        });
        return;
      }

      const isCorrect = optionIndex === currentQuestion.correctIndex;
      commitAnswer({ optionIndex, isCorrect, question: currentQuestion, sample: makeSample(isCorrect) });
    },
    [
      status,
      isCurrentAnswered,
      verdictPending,
      awaitingOpponent,
      currentQuestion,
      currentIndex,
      isOnlineMatch,
      commitAnswer,
    ]
  );

  // Compte à rebours de 15 secondes par question (en pause pendant la validation serveur)
  useEffect(() => {
    if (status !== BattleStatus.active || isCurrentAnswered || verdictPending || awaitingOpponent) return;
    if (secondsLeft <= 0) {
      handleSelectAnswer(-1, true);
      return;
    }
    const timer = setTimeout(() => {
      setSecondsLeft((s) => s - 1);
    }, 1000);
    return () => clearTimeout(timer);
  }, [status, isCurrentAnswered, verdictPending, awaitingOpponent, secondsLeft, handleSelectAnswer]);

  /** Fin d'un duel en ligne : scores et Elo font foi côté serveur. */
  const settleOnlineMatch = useCallback(async () => {
    const room = onlineRoomRef.current;
    if (!room || room.settled) return;
    room.settled = true;
    const prevElo = playerEloRef.current;
    // Le serveur (migration 002) attend que l'adversaire ait fini ou que le temps soit écoulé.
    const settlement = await finishMatchWhenReady(room.roomId, 160_000);
    const newElo = accountId ? await fetchOwnElo(accountId) : null;
    const mine = settlement
      ? room.role === 'host'
        ? settlement.hostScore
        : settlement.guestScore
      : playerScoreRef.current;
    const theirs = settlement
      ? room.role === 'host'
        ? settlement.guestScore
        : settlement.hostScore
      : opponentScoreRef.current;
    channelRef.current?.leave(false);
    channelRef.current = null;
    setPlayerScore(mine);
    setOpponentScore(theirs);
    setAwaitingOpponent(false);
    finalizeMatchRecord({
      finalPlayerScore: mine,
      finalOppScore: theirs,
      allViolations: violationsRef.current,
      allTelemetry: telemetryRef.current,
      serverElo: newElo !== null ? { eloDelta: newElo - prevElo, newElo } : undefined,
    });
    void refreshProfile();
  }, [accountId, finalizeMatchRecord, refreshProfile]);
  const settleRef = useRef(settleOnlineMatch);
  settleRef.current = settleOnlineMatch;
  const awaitingRef = useRef(awaitingOpponent);
  awaitingRef.current = awaitingOpponent;

  // Fin de partie en ligne : on attend que l'adversaire termine, au plus le temps maximal
  // qu'il lui faut encore (15 s de réponse et 10 s de lecture par question).
  useEffect(() => {
    if (!awaitingOpponent) return;
    const worstCaseEnd = matchStartedAtRef.current + questions.length * 25_000;
    const waitMs = Math.min(150_000, Math.max(25_000, worstCaseEnd - Date.now()));
    const timer = setTimeout(() => void settleRef.current(), waitMs);
    return () => clearTimeout(timer);
  }, [awaitingOpponent, questions.length]);

  // Recherche d'un vrai adversaire (compte en ligne, mode classé)
  useEffect(() => {
    if (onlinePhase !== 'searching') return;
    let cancelled = false;
    let started = false;
    let hostWaitTimer: ReturnType<typeof setTimeout> | null = null;
    let hostPollTimer: ReturnType<typeof setInterval> | null = null;

    const fallbackToBot = (notice: string) => {
      assignRankedBotOpponent();
      setOpponentSchool('Entraînement hors classement');
      setMatchNotice(notice);
      setOnlinePhase('offline'); // la transition habituelle lance le duel contre le bot
    };

    // Court délai annulé par le nettoyage : évite une salle en double avec React StrictMode.
    const startTimer = setTimeout(async () => {
      const room = await createOrJoinRankedRoom(subject.id, levelRef.current);
      if (cancelled) {
        if (room) void forfeitMatch(room.roomId);
        return;
      }
      if (!room || room.questions.length === 0) {
        if (room) void forfeitMatch(room.roomId);
        fallbackToBot(
          room
            ? 'Pas encore de questions en ligne pour cette matière : duel d’entraînement contre un bot.'
            : 'Serveur de duel indisponible : duel d’entraînement contre un bot.'
        );
        return;
      }

      onlineRoomRef.current = { roomId: room.roomId, role: room.role, settled: false };
      opponentAnswersRef.current = new Map();
      opponentFinishedRef.current = false;
      setQuestions(room.questions);

      const startAgainst = (opp: OnlineOpponent) => {
        if (started) return;
        started = true;
        if (hostWaitTimer) clearTimeout(hostWaitTimer);
        if (hostPollTimer) clearInterval(hostPollTimer);
        setOpponentName(opp.name);
        setOpponentElo(opp.elo);
        setOpponentSchool(`Ligue ${EloCalculator.formatFullRank(opp.elo)}`);
        setMatchNotice(null);
        matchStartedAtRef.current = Date.now();
        setOnlinePhase('online');
        resetQuestionClocks();
        setStatus(BattleStatus.active);
      };

      const me = profileRef.current;
      const channel = new DuelChannel(
        room.roomId,
        room.role,
        { id: accountId ?? me?.id ?? 'eleve', name: me?.name ?? 'Élève', elo: playerEloRef.current },
        {
          onOpponentPresent: (opp) => {
            if (room.role === 'host' && onlineRoomRef.current?.roomId === room.roomId) startAgainst(opp);
          },
          onOpponentAnswer: (questionIndex, correct) => {
            if (questionIndex < 0 || opponentAnswersRef.current.has(questionIndex)) return;
            opponentAnswersRef.current.set(questionIndex, correct);
            if (correct) setOpponentScore((s) => s + 1);
            if (questionIndex === currentIndexRef.current) setOpponentAnsweredCurrent(true);
          },
          onOpponentFinished: () => {
            opponentFinishedRef.current = true;
            if (awaitingRef.current) void settleRef.current();
          },
          onOpponentLeft: () => {
            opponentFinishedRef.current = true;
            setLatestAlert('Ton adversaire a quitté le duel.');
            void settleRef.current();
          },
        }
      );
      channelRef.current = channel;
      channel.join();

      if (room.role === 'guest' && room.opponent) {
        startAgainst(room.opponent);
        return;
      }

      setMatchNotice('Salle ouverte : en attente d’un élève de ton niveau…');
      // Secours au temps réel : relecture de la salle toutes les 2 s.
      hostPollTimer = setInterval(() => {
        void fetchRoomGuest(room.roomId).then((guest) => {
          if (guest && !cancelled && onlineRoomRef.current?.roomId === room.roomId) startAgainst(guest);
        });
      }, 2000);
      hostWaitTimer = setTimeout(async () => {
        if (started || onlineRoomRef.current?.roomId !== room.roomId) return;
        if (hostPollTimer) clearInterval(hostPollTimer);
        // Dernière vérification avant d'abandonner la salle : un invité a pu la rejoindre.
        const lateGuest = await fetchRoomGuest(room.roomId);
        if (lateGuest && onlineRoomRef.current?.roomId === room.roomId) {
          startAgainst(lateGuest);
          return;
        }
        if (started || onlineRoomRef.current?.roomId !== room.roomId) return;
        channel.leave(false);
        channelRef.current = null;
        onlineRoomRef.current = null;
        void forfeitMatch(room.roomId); // annule la salle restée en attente
        fallbackToBot('Aucun élève disponible pour le moment : duel d’entraînement contre un bot (hors classement).');
      }, 15000);
    }, 60);

    return () => {
      cancelled = true;
      clearTimeout(startTimer);
      if (!started) {
        if (hostWaitTimer) clearTimeout(hostWaitTimer);
        if (hostPollTimer) clearInterval(hostPollTimer);
      }
    };
  }, [onlinePhase, subject.id, accountId, assignRankedBotOpponent, resetQuestionClocks]);

  // Quitter la page pendant un duel en ligne non terminé = forfait (salle en attente : annulée).
  useEffect(
    () => () => {
      const room = onlineRoomRef.current;
      const unfinished = Boolean(room && !room.settled);
      channelRef.current?.leave(unfinished);
      channelRef.current = null;
      if (room && unfinished) {
        room.settled = true;
        void forfeitMatch(room.roomId);
      }
    },
    []
  );

  const handleAdvanceQuestion = useCallback(() => {
    if (status !== BattleStatus.active || awaitingOpponent) return;

    let finalOppScore = opponentScore;
    if (mode !== BattleMode.solo && !isOnlineMatch && !opponentAnsweredCurrent) {
      const botCorrect = Math.random() < 0.62;
      if (botCorrect) {
        finalOppScore += 1;
        setOpponentScore(finalOppScore);
      }
    }

    const nextIdx = currentIndex + 1;
    if (nextIdx >= questions.length) {
      if (isOnlineMatch) {
        channelRef.current?.announceFinished();
        setAwaitingOpponent(true);
        if (opponentFinishedRef.current) void settleRef.current();
        return;
      }
      finalizeMatchRecord({
        finalPlayerScore: playerScore,
        finalOppScore,
        allViolations: violationsRef.current,
        allTelemetry: telemetryRef.current,
      });
      return;
    }

    setCurrentIndex(nextIdx);
    setSelectedAnswer(null);
    setOpponentAnsweredCurrent(isOnlineMatch ? opponentAnswersRef.current.has(nextIdx) : false);
    setSecondsLeft(15);
    resetQuestionClocks();
  }, [
    status,
    awaitingOpponent,
    opponentScore,
    mode,
    isOnlineMatch,
    opponentAnsweredCurrent,
    currentIndex,
    questions.length,
    finalizeMatchRecord,
    playerScore,
    resetQuestionClocks,
  ]);

  // Keyboard shortcuts (1-4 or A-D to answer, Enter to advance)
  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if (status !== BattleStatus.active) return;
      if (!isCurrentAnswered) {
        if (['1', 'a', 'A'].includes(e.key)) handleSelectAnswer(0, e.isTrusted);
        if (['2', 'b', 'B'].includes(e.key)) handleSelectAnswer(1, e.isTrusted);
        if (['3', 'c', 'C'].includes(e.key)) handleSelectAnswer(2, e.isTrusted);
        if (['4', 'd', 'D'].includes(e.key)) handleSelectAnswer(3, e.isTrusted);
      } else if (e.key === 'Enter' || e.key === ' ') {
        e.preventDefault();
        handleAdvanceQuestion();
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [status, isCurrentAnswered, handleSelectAnswer, handleAdvanceQuestion]);

  const totalStrikes = violations.reduce((sum, v) => sum + v.strikeWeight, 0);
  const liveIntegrityPercent = Math.max(0, 100 - totalStrikes * 28);

  if (status === BattleStatus.matching) {
    return (
      <div className="max-w-xl mx-auto my-12 bg-white border-2 border-[#E4E2DC] rounded-2xl p-6 text-center space-y-4 shadow-[0_3px_0_0_#E4E2DC]">
        <div className="w-10 h-10 mx-auto rounded-full border-2 border-[#15803D] border-t-transparent animate-spin" />
        <div className="space-y-1">
          <div className="text-xs font-bold uppercase text-[#15803D]">
            {subject.shortName} · NerdsShield Actif
          </div>
          <h1 className="font-display text-lg font-extrabold text-[#181C20]">
            {onlinePhase === 'searching' ? 'Recherche d’un adversaire en ligne…' : 'Recherche d’adversaire…'}
          </h1>
          <p className="text-xs text-[#64748B] font-mono tabular-nums">
            ~{playerElo} Elo · 5 questions
            {onlinePhase === 'searching' ? ' · validées par le serveur' : ' brouillées'}
          </p>
          {matchNotice && (
            <p className="text-xs font-semibold text-[#475569] pt-1">{matchNotice}</p>
          )}
        </div>
        <button
          type="button"
          onClick={() => navigate('/')}
          className="px-4 py-1.5 text-xs font-bold text-[#64748B] hover:text-[#181C20] transition-colors cursor-pointer"
        >
          Annuler
        </button>
      </div>
    );
  }

  if (status === BattleStatus.finished) {
    const outcome =
      finalResult?.outcome ??
      (playerScore > opponentScore
        ? BattleOutcome.victory
        : playerScore < opponentScore
        ? BattleOutcome.defeat
        : BattleOutcome.draw);
    const eloDelta = finalResult?.eloDelta ?? 0;
    const xpGained =
      finalResult?.xpGained ?? EloCalculator.calculateXpGained(playerScore, outcome);
    const prevElo =
      finalResult?.previousElo ?? Math.max(EloCalculator.minElo, playerElo - eloDelta);
    const newElo = finalResult?.newElo ?? playerElo;
    const integrityReport = finalResult?.integrityReport;

    const outcomeTitle =
      integrityReport?.status === 'disqualified'
        ? 'Disqualifié (Anti-Triche)'
        : outcome === BattleOutcome.victory
        ? 'Victoire'
        : outcome === BattleOutcome.defeat
        ? 'Défaite'
        : 'Égalité';

    const outcomeBadgeColor =
      integrityReport?.status === 'disqualified'
        ? 'text-[#F87171]'
        : outcome === BattleOutcome.victory
        ? 'text-[#34D399]'
        : outcome === BattleOutcome.defeat
        ? 'text-[#F87171]'
        : 'text-[#FBBF24]';

    const precisionPercent = Math.round(
      (playerScore / Math.max(1, questions.length)) * 100
    );
    const schoolPointsLabel =
      mode === BattleMode.solo || integrityReport?.status === 'disqualified'
        ? '0 pt'
        : outcome === BattleOutcome.victory
        ? '+3 pts'
        : '+1 pt';

    const isDisqualified = integrityReport?.status === 'disqualified';
    const heroAccent = isDisqualified || outcome === BattleOutcome.defeat
      ? 'from-[#3F1D1D] to-[#181C20]'
      : outcome === BattleOutcome.victory
      ? 'from-[#14532D] to-[#181C20]'
      : 'from-[#422006] to-[#181C20]';
    const heroLine =
      mode === BattleMode.solo
        ? `${playerScore} bonne${playerScore > 1 ? 's' : ''} réponse${playerScore > 1 ? 's' : ''} sur ${questions.length}`
        : isDisqualified
        ? 'Trop d’alertes anti-triche : le duel est perdu.'
        : outcome === BattleOutcome.victory
        ? `Tu as battu ${opponentName}.`
        : outcome === BattleOutcome.defeat
        ? `${opponentName} l’emporte cette fois.`
        : `Égalité parfaite avec ${opponentName}.`;

    const playedOnline = isOnlineMatch || Boolean(onlineRoomRef.current);
    // Compte en ligne sans vrai adversaire : entraînement, sans Elo ni mission.
    const isTrainingForAccount = isOnlineAccount && mode !== BattleMode.solo && !playedOnline;
    const matchKindLabel =
      mode === BattleMode.solo
        ? 'Entraînement solo'
        : playedOnline
        ? 'Duel classé en ligne'
        : isTrainingForAccount
        ? mode === BattleMode.friend
          ? 'Duel entre amis · sans Elo'
          : 'Contre un bot · sans Elo'
        : 'Duel classé';

    return (
      <div className="max-w-xl mx-auto space-y-3.5 pb-4">
        <section
          aria-label="Résultat du duel"
          className={`rounded-2xl overflow-hidden bg-gradient-to-b ${heroAccent} text-white border-2 border-[#181C20] shadow-[0_3px_0_0_#0B0D0F]`}
        >
          <div className="px-4 pt-4 pb-3.5 text-center space-y-3">
            <div className="text-[10px] font-bold uppercase tracking-[0.14em] text-white/60">
              {subject.shortName} · {matchKindLabel}
            </div>
            <h1 className={`font-display text-3xl font-extrabold leading-none ${outcomeBadgeColor}`}>
              {isDisqualified ? 'Disqualifié' : mode === BattleMode.solo ? 'Terminé' : outcomeTitle}
            </h1>
            <p className="text-sm text-white/80">{heroLine}</p>

            {mode !== BattleMode.solo && (
              <div className="flex items-center justify-center gap-4 pt-1">
                <div className="flex flex-col items-center gap-1 min-w-0 w-24">
                  <StudentAvatar name={playerName} avatarUrl={profile?.avatarUrl} size={44} />
                  <span className="text-xs font-bold truncate max-w-full">Toi</span>
                </div>
                <div className="font-mono text-4xl font-extrabold tabular-nums leading-none">
                  {playerScore}
                  <span className="text-white/40 mx-2">:</span>
                  {opponentScore}
                </div>
                <div className="flex flex-col items-center gap-1 min-w-0 w-24">
                  <RankCrest elo={opponentElo} size={44} />
                  <span className="text-xs font-bold truncate max-w-full">{opponentName}</span>
                </div>
              </div>
            )}
          </div>

          <button
            type="button"
            onClick={() => setShowRankUpModal(true)}
            aria-label="Voir l’évolution de ton rang"
            className="w-full px-4 py-2.5 bg-black/25 hover:bg-black/35 border-t border-white/10 flex items-center justify-center gap-2.5 transition-colors cursor-pointer"
          >
            <RankCrest elo={newElo} size={28} />
            <span className="text-xs font-semibold text-white/80">{EloCalculator.formatFullRank(newElo)}</span>
            <span className="font-mono text-sm font-extrabold tabular-nums">{newElo} Elo</span>
            {mode !== BattleMode.solo && (
              <span
                className={`px-1.5 py-0.5 rounded-md font-mono text-xs font-extrabold tabular-nums ${
                  eloDelta > 0
                    ? 'bg-[#16A34A]/25 text-[#4ADE80]'
                    : eloDelta < 0
                    ? 'bg-[#DC2626]/25 text-[#FCA5A5]'
                    : 'bg-white/10 text-white/70'
                }`}
              >
                {eloDelta > 0 ? `+${eloDelta}` : eloDelta}
              </span>
            )}
          </button>
        </section>

        <section className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-3.5 sm:p-4 shadow-[0_3px_0_0_#E4E2DC] space-y-3.5">
          <RankUpCelebrationModal
            isOpen={showRankUpModal}
            onClose={() => setShowRankUpModal(false)}
            previousElo={prevElo}
            newElo={newElo}
          />

          {/* Compact 3-Column Match Metrics (Zero Multi-Line Wrapping) */}
          <div className="grid grid-cols-3 gap-2 font-mono tabular-nums">
            <div className="px-2.5 py-2.5 bg-[#FAF9F5] border border-[#E4E2DC] rounded-xl flex flex-col items-center justify-center text-center min-w-0">
              <div className="text-sm sm:text-base font-extrabold text-[#181C20] whitespace-nowrap">
                {precisionPercent}%
              </div>
              <div className="text-[11px] font-sans font-semibold text-[#64748B] truncate w-full mt-0.5">
                Précision
              </div>
            </div>
            <div className="px-2.5 py-2.5 bg-[#FAF9F5] border border-[#E4E2DC] rounded-xl flex flex-col items-center justify-center text-center min-w-0">
              <div className="text-sm sm:text-base font-extrabold text-[#15803D] whitespace-nowrap">
                +{xpGained} XP
              </div>
              <div className="text-[11px] font-sans font-semibold text-[#64748B] truncate w-full mt-0.5">
                Gain XP
              </div>
            </div>
            <div className="px-2.5 py-2.5 bg-[#FAF9F5] border border-[#E4E2DC] rounded-xl flex flex-col items-center justify-center text-center min-w-0">
              <div className="text-sm sm:text-base font-extrabold text-[#B45309] whitespace-nowrap">
                {schoolPointsLabel}
              </div>
              <div className="text-[11px] font-sans font-semibold text-[#64748B] truncate w-full mt-0.5">
                Pour ton lycée
              </div>
            </div>
          </div>

          {/* Compact Single-Line NerdsShield Certification Pill */}
          {integrityReport && (
            <div
              data-testid="anticheat-report-card"
              className={`rounded-xl border px-3 py-2 space-y-1.5 ${
                integrityReport.status === 'verified'
                  ? 'bg-[#F0FDF4] border-[#BBF7D0]'
                  : integrityReport.status === 'warned'
                  ? 'bg-[#FFFBEB] border-[#FDE68A]'
                  : 'bg-[#FEF2F2] border-[#FECACA]'
              }`}
            >
              <div className="flex items-center justify-between gap-2">
                <div className="flex items-center gap-1.5 min-w-0 flex-1 overflow-hidden">
                  {integrityReport.status === 'verified' ? (
                    <ShieldCheck className="w-3.5 h-3.5 text-[#15803D] shrink-0" />
                  ) : (
                    <ShieldAlert className="w-3.5 h-3.5 text-[#DC2626] shrink-0" />
                  )}
                  <span className="font-display font-bold text-xs text-[#181C20] truncate">
                    {integrityReport.status === 'verified'
                      ? `Match certifié (${integrityReport.integrityScore}%)`
                      : `Alerte Anti-Triche (${integrityReport.integrityScore}%)`}
                  </span>
                </div>
                {integrityReport.averageResponseMs > 0 && (
                  <span className="font-mono tabular-nums text-[11px] font-bold text-[#475569] shrink-0 whitespace-nowrap">
                    {(integrityReport.averageResponseMs / 1000).toFixed(1)}s / rép.
                  </span>
                )}
              </div>

              {integrityReport.violations.length > 0 && (
                <ul className="text-[11px] text-[#991B1B] space-y-1 pt-1 border-t border-black/10">
                  {integrityReport.violations.map((v) => (
                    <li key={v.id} className="flex items-center justify-between gap-2">
                      <span className="truncate">• {v.label}</span>
                      <span className="font-mono font-bold shrink-0">
                        Q{v.questionIndex + 1}
                      </span>
                    </li>
                  ))}
                </ul>
              )}
            </div>
          )}

          {/* Primary Action Buttons */}
          <div className="grid grid-cols-2 gap-2.5 pt-0.5">
            <button
              type="button"
              onClick={initMatch}
              className="h-10 px-3 bg-[#15803D] hover:bg-[#166534] border-b-3 border-[#0F5328] active:border-b-0 active:translate-y-[2px] text-white text-xs font-display font-bold rounded-xl transition-all flex items-center justify-center gap-1.5 cursor-pointer"
            >
              <RotateCcw className="w-3.5 h-3.5 shrink-0" />
              <span className="truncate">
                {mode === BattleMode.solo ? 'Rejouer Solo' : 'Rejouer'}
              </span>
            </button>
            <button
              type="button"
              data-testid="battle-return-home"
              onClick={() => navigate('/')}
              className="h-10 px-3 bg-[#FAF9F5] hover:bg-[#EDEAE2] text-[#181C20] border-2 border-[#D8D5CE] text-xs font-display font-bold rounded-xl transition-colors flex items-center justify-center gap-1.5 cursor-pointer"
            >
              <Home className="w-3.5 h-3.5 shrink-0" />
              <span className="truncate">Arène</span>
            </button>
          </div>

          <AnswerReview answers={answerHistory} />
        </section>
      </div>
    );
  }

  // Active Battle View
  if (!currentQuestion) return null;

  const isCorrect =
    isCurrentAnswered && selectedAnswer === currentQuestion.correctIndex;

  return (
    <div
      className="max-w-3xl mx-auto space-y-4 select-none"
      onCopy={(e) => {
        e.preventDefault();
        registerAntiCheatViolation(AntiCheatViolationType.clipboardAttempt);
      }}
      onCut={(e) => {
        e.preventDefault();
        registerAntiCheatViolation(AntiCheatViolationType.clipboardAttempt);
      }}
      onContextMenu={(e) => {
        e.preventDefault();
        registerAntiCheatViolation(AntiCheatViolationType.clipboardAttempt);
      }}
    >
      {matchNotice && !isOnlineMatch && (
        <div
          role="status"
          className="px-4 py-2.5 rounded-2xl bg-[#FFFBEB] border-2 border-[#FDE68A] text-xs font-semibold text-[#92400E]"
        >
          {matchNotice}
        </div>
      )}

      <DuelScoreboard
        isSolo={mode === BattleMode.solo}
        isOnline={isOnlineMatch}
        player={{ name: playerName, elo: playerElo, score: playerScore, avatarUrl: profile?.avatarUrl }}
        opponent={{
          name: opponentName,
          elo: opponentElo,
          score: opponentScore,
          status: awaitingOpponent
            ? 'Termine ses questions…'
            : opponentAnsweredCurrent
            ? 'A déjà répondu'
            : 'Réfléchit…',
        }}
        answers={answerHistory}
        currentIndex={currentIndex}
        total={questions.length}
        onQuit={() => setShowQuitConfirm(true)}
      />

      {/* Live Anti-Cheat Alert Banner (Only visible if an infraction occurred) */}
      {latestAlert && (
        <div
          role="alert"
          className="px-4 py-2.5 rounded-xl bg-[#FEF2F2] border-2 border-[#FCA5A5] text-[#991B1B] text-xs font-semibold flex items-center justify-between gap-2"
        >
          <div className="flex items-center gap-2 min-w-0">
            <ShieldAlert className="w-4 h-4 text-[#DC2626] shrink-0" />
            <span className="truncate">
              NerdsShield ({totalStrikes}/{ANTI_CHEAT_THRESHOLDS.maxStrikesBeforeDisqualification}) : {latestAlert}
            </span>
          </div>
          <span className="font-mono font-bold shrink-0">
            {totalStrikes === 1 ? '-50% Elo' : totalStrikes >= 2 ? '0 Elo' : ''}
          </span>
        </div>
      )}

      {/* Main Academic Question Board */}
      <section
        aria-label="Question officielle du duel"
        className="bg-white border-2 border-[#E4E2DC] rounded-2xl shadow-[0_3px_0_0_#E4E2DC] overflow-hidden"
      >
        <div className="px-4 sm:px-6 pt-3.5 pb-3 space-y-3 border-b border-[#F0EEE8]">
          <div className="flex items-center justify-between gap-3">
            <div className="flex items-center gap-2 min-w-0 text-xs">
              <span className="px-2 py-0.5 rounded-md bg-[#F0EEE8] font-bold text-[#181C20] shrink-0">
                {subject.shortName}
              </span>
              <span className="text-[#64748B] truncate">
                {currentQuestion.chapterRef || 'Programme officiel'}
              </span>
            </div>
            <div className="flex items-center gap-2 shrink-0">
              <button
                type="button"
                data-testid="nerds-shield-badge"
                onClick={() => setShowShieldModal(true)}
                title="Voir les protections anti-triche"
                aria-label={`Protection anti-triche : ${liveIntegrityPercent} %`}
                className={`w-7 h-7 rounded-lg border inline-flex items-center justify-center cursor-pointer transition-colors ${
                  totalStrikes === 0
                    ? 'bg-[#F0FDF4] border-[#BBF7D0] text-[#15803D]'
                    : 'bg-[#FEF2F2] border-[#FECACA] text-[#DC2626]'
                }`}
              >
                {totalStrikes === 0 ? <ShieldCheck className="w-3.5 h-3.5" /> : <ShieldAlert className="w-3.5 h-3.5" />}
              </button>
              <span className="font-mono text-xs font-bold text-[#181C20] tabular-nums">
                Question {currentIndex + 1}/{questions.length}
              </span>
            </div>
          </div>
          <QuestionTimer
            secondsLeft={secondsLeft}
            total={15}
            frozen={isCurrentAnswered || verdictPending || awaitingOpponent}
          />
        </div>

        {/* Question Prompt & Scrambled Options */}
        <div className="p-4 sm:p-6 space-y-4">
          <div className="text-base sm:text-lg font-semibold text-[#181C20] leading-relaxed">
            <MathText text={currentQuestion.prompt} />
          </div>

          <div className="space-y-2.5">
            {currentQuestion.options.map((optionText, idx) => {
              const letter = String.fromCharCode(65 + idx);
              const isSelected = selectedAnswer === idx;
              const isRightOption = currentQuestion.correctIndex === idx;

              let cardClasses =
                'bg-[#FAF9F5] border-[#D8D5CE] text-[#181C20] hover:border-[#181C20] hover:bg-white';
              if (isCurrentAnswered) {
                if (isRightOption) {
                  cardClasses =
                    'bg-[#ECFDF5] border-[#15803D] text-[#14532D] font-semibold';
                } else if (isSelected) {
                  cardClasses =
                    'bg-[#FEF2F2] border-[#DC2626] text-[#7F1D1D]';
                } else {
                  cardClasses =
                    'bg-[#FAF9F5] border-[#E4E2DC] text-[#94A3B8] opacity-75';
                }
              }

              return (
                <button
                  key={`${currentQuestion.id}-${idx}`}
                  type="button"
                  data-testid={`battle-option-${idx}`}
                  disabled={isCurrentAnswered || verdictPending}
                  aria-busy={verdictPending && selectedAnswer === null ? true : undefined}
                  onClick={(e) => handleSelectAnswer(idx, e.nativeEvent.isTrusted)}
                  className={`w-full min-h-[48px] flex items-center gap-3.5 p-3.5 rounded-xl border-2 text-left text-sm sm:text-base transition-colors cursor-pointer disabled:cursor-default ${cardClasses}`}
                >
                  <span className="w-7 h-7 rounded-lg bg-white border border-[#D8D5CE] font-mono text-xs font-bold text-[#475569] flex items-center justify-center shrink-0">
                    {letter}
                  </span>
                  <span className="flex-1">
                    <MathText text={optionText} />
                  </span>
                  {isCurrentAnswered && isRightOption && (
                    <CheckCircle2 className="w-5 h-5 text-[#15803D] shrink-0" />
                  )}
                  {isCurrentAnswered && isSelected && !isRightOption && (
                    <XCircle className="w-5 h-5 text-[#DC2626] shrink-0" />
                  )}
                </button>
              );
            })}
          </div>
        </div>

        {verdictPending && (
          <div className="px-4 sm:px-6 py-3 border-t border-[#E4E2DC] bg-[#FAF9F5] flex items-center gap-2 text-xs font-semibold text-[#475569]">
            <Loader2 className="w-4 h-4 animate-spin text-[#15803D]" aria-hidden />
            Vérification de ta réponse par le serveur…
          </div>
        )}

        {isCurrentAnswered && (
          <AnswerFeedback
            question={currentQuestion}
            chosenIndex={selectedAnswer}
            isCorrect={isCorrect}
            action={
              <button
                type="button"
                data-testid="battle-next-button"
                onClick={handleAdvanceQuestion}
                disabled={awaitingOpponent}
                className="w-full sm:w-auto min-h-[46px] px-6 py-2.5 bg-[#181C20] hover:bg-[#2C333A] text-white text-sm font-display font-bold rounded-xl transition-colors inline-flex items-center justify-center gap-2 whitespace-nowrap cursor-pointer disabled:cursor-wait disabled:opacity-80"
              >
                {awaitingOpponent ? (
                  <>
                    <Loader2 className="w-4 h-4 animate-spin" aria-hidden />
                    <span>En attente de {opponentName}…</span>
                  </>
                ) : (
                  <>
                    <span>
                      {currentIndex + 1 >= questions.length ? 'Voir le résultat' : 'Question suivante'}
                    </span>
                    <ArrowRight className="w-4 h-4" />
                  </>
                )}
              </button>
            }
          />
        )}
      </section>

      {/* Clean Tactile NerdsShield Modal */}
      {showShieldModal && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/55 backdrop-blur-[2px] p-4"
          role="dialog"
          aria-modal="true"
          aria-label="Protections Anti-Triche NerdsShield"
          onClick={(e) => {
            if (e.target === e.currentTarget) setShowShieldModal(false);
          }}
        >
          <div className="w-full max-w-sm bg-white border-2 border-[#E4E2DC] rounded-3xl shadow-[0_8px_0_0_#D8D5CE] overflow-hidden">
            <div className="px-4 py-3.5 bg-[#FAF9F5] border-b border-[#E4E2DC] flex items-center justify-between gap-2">
              <div className="flex items-center gap-2 min-w-0 flex-1 overflow-hidden">
                <div className="w-8 h-8 rounded-xl bg-[#DCFCE7] text-[#15803D] flex items-center justify-center shrink-0">
                  <ShieldCheck className="w-4 h-4" />
                </div>
                <div className="min-w-0 flex-1 overflow-hidden">
                  <h2 className="font-display font-extrabold text-sm text-[#111418] truncate leading-tight">
                    NerdsShield
                  </h2>
                  <p className="text-[11px] text-[#64748B] truncate leading-tight mt-0.5">
                    Protection anti-triche active
                  </p>
                </div>
              </div>
              <span className="px-2 py-1 rounded-lg bg-[#F0FDF4] border border-[#BBF7D0] font-mono text-[11px] font-extrabold text-[#15803D] shrink-0 whitespace-nowrap">
                {liveIntegrityPercent}%
              </span>
            </div>

            <div className="p-4 space-y-2.5">
              <div className="space-y-1.5">
                <div className="p-2.5 rounded-2xl bg-[#FAF9F5] border border-[#E4E2DC] flex items-center gap-2.5">
                  <Lock className="w-4 h-4 text-[#15803D] shrink-0" />
                  <div className="min-w-0 flex-1 overflow-hidden">
                    <div className="font-display font-bold text-xs text-[#111418] truncate">
                      Focus d’onglet verrouillé
                    </div>
                    <div className="text-[11px] text-[#64748B] truncate">
                      Sortie d’écran détectée en direct
                    </div>
                  </div>
                </div>
                <div className="p-2.5 rounded-2xl bg-[#FAF9F5] border border-[#E4E2DC] flex items-center gap-2.5">
                  <Lock className="w-4 h-4 text-[#15803D] shrink-0" />
                  <div className="min-w-0 flex-1 overflow-hidden">
                    <div className="font-display font-bold text-xs text-[#111418] truncate">
                      Anti-copie & options mélangées
                    </div>
                    <div className="text-[11px] text-[#64748B] truncate">
                      Ordre des réponses unique par joueur
                    </div>
                  </div>
                </div>
                <div className="p-2.5 rounded-2xl bg-[#FAF9F5] border border-[#E4E2DC] flex items-center gap-2.5">
                  <Lock className="w-4 h-4 text-[#15803D] shrink-0" />
                  <div className="min-w-0 flex-1 overflow-hidden">
                    <div className="font-display font-bold text-xs text-[#111418] truncate">
                      Cadence & anti-boosting
                    </div>
                    <div className="text-[11px] text-[#64748B] truncate">
                      Contrôle de vitesse et d’équité Elo
                    </div>
                  </div>
                </div>
              </div>

              <div className="flex items-center justify-between text-[11px] font-mono font-bold text-[#64748B] px-1">
                <span>
                  Alertes : {totalStrikes}/{ANTI_CHEAT_THRESHOLDS.maxStrikesBeforeDisqualification}
                </span>
                <span>Max 3 alertes</span>
              </div>

              <button
                type="button"
                onClick={() => setShowShieldModal(false)}
                className="w-full h-10 bg-[#181C20] hover:bg-[#2C333B] text-white font-display font-bold text-xs rounded-xl cursor-pointer transition-colors"
              >
                Fermer
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Quit Confirmation Dialog */}
      {showQuitConfirm && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4"
          role="dialog"
          aria-modal="true"
        >
          <div className="w-full max-w-sm bg-white border border-[#E4E2DC] rounded-xl p-6 space-y-4">
            <h2 className="text-base font-bold text-[#181C20]">
              Quitter la partie en cours ?
            </h2>
            <p className="text-sm text-[#475569]">
              {mode === BattleMode.solo
                ? 'Ton entraînement en cours sera interrompu (sans perte de points Elo).'
                : isOnlineMatch
                ? 'Abandonner un duel en ligne compte comme une défaite par forfait : ton adversaire gagne et tu perds des points Elo.'
                : 'Tout abandon en duel classé compte comme un forfait.'}
            </p>
            <div className="flex items-center justify-end gap-3 pt-2">
              <button
                type="button"
                onClick={() => setShowQuitConfirm(false)}
                className="px-4 py-2 text-xs font-semibold text-[#15803D] hover:underline"
              >
                Rester en jeu
              </button>
              <button
                type="button"
                onClick={() => {
                  if (onlineRoomRef.current) leaveOnlineRoom(true);
                  navigate('/');
                }}
                className="px-4 py-2 bg-[#DC2626] hover:bg-[#B91C1C] text-white text-xs font-semibold rounded-lg"
              >
                Abandonner
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
