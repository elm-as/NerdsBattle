import 'katex/dist/katex.min.css';
import { BottomSheet } from '../components/BottomSheet';
import { Delaty } from '../components/Delaty';
import React, { useState, useEffect, useRef, useCallback } from 'react';
import { useSearchParams, useNavigate } from 'react-router-dom';
import {
  ArrowRight,
  RotateCcw,
  Home,
  ShieldCheck,
  ShieldAlert,
  Loader2,
} from 'lucide-react';
import { useAppState } from '../context/AppStateContext';
import {
  findSubjectById,
  QuizQuestion,
} from '../data/curriculum';
import { answerQuiz, startQuiz, type QuizError } from '../data/quizRepository';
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
  AcademicLevelRules,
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
} from '../logic/antiCheat';
import { MathText } from '../components/MathText';
import {
  AnswerFeedback,
  AnswerOptions,
  AnswerReview,
  DuelScoreboard,
  ResultHero,
  QuestionTimer,
} from '../components/BattleScreens';
import { SubjectArt } from '../components/SubjectArt';
import { CapsuleGem } from '../components/CapsuleGem';
import { haptic } from '../lib/haptics';
import { adIsDue, adsLookBlocked, showInterstitialIfReady } from '../lib/ads';
import { AdBlockSheet } from '../components/AdBlockSheet';
import {
  RankUpCelebrationModal,
} from '../components/RankCrest';

const LOAD_ERRORS: Partial<Record<QuizError, { title: string; text: string }>> & Record<'network', { title: string; text: string }> = {
  network: { title: 'Pas de réseau', text: 'Les questions viennent du serveur. Vérifie ta connexion, puis réessaie.' },
  no_questions: { title: 'Pas encore de questions', text: 'Ce chapitre n’a pas encore de quiz. Essaie une autre matière.' },
  too_many: { title: 'Petite pause', text: 'Beaucoup de parties en peu de temps. Réessaie dans quelques minutes.' },
};

export const BattlePage: React.FC = () => {
  const [searchParams] = useSearchParams();
  const navigate = useNavigate();
  const {
    profile,
    recordBattleResult,
    accountId,
    isOnlineAccount,
    refreshProfile,
    retention,
    isPremium,
    duelsSinceLastAd,
    markAdShown,
  } = useAppState();

  const modeParam = searchParams.get('mode') || 'ranked';
  const subjectParam = searchParams.get('subject') || 'maths';
  const courseParam = searchParams.get('course');

  const mode: BattleMode =
    modeParam === 'solo' ? BattleMode.solo : BattleMode.ranked;

  const subject = findSubjectById(subjectParam);
  const playerElo = profile?.elo ?? EloCalculator.initialElo;
  const playerName = profile?.name ?? 'Élève';
  const playerLevelId = profile?.levelId ?? 'terminale-c';

  const [status, setStatus] = useState<BattleStatus>(BattleStatus.matching);
  const [questions, setQuestions] = useState<QuizQuestion[]>([]);
  /** Entraînement et duel contre Delaty : partie tirée et corrigée par le serveur. */
  const quizSessionRef = useRef<string | null>(null);
  const quizRequestRef = useRef(0);
  const quizXpRef = useRef<number | null>(null);
  const [loadError, setLoadError] = useState<QuizError | null>(null);
  /** Réponse choisie mais pas arrivée au serveur : à renvoyer telle quelle. */
  const [unsent, setUnsent] = useState<{ optionIndex: number; sample: AnswerTelemetrySample } | null>(null);
  const [currentIndex, setCurrentIndex] = useState(0);
  const [playerScore, setPlayerScore] = useState(0);
  const [opponentScore, setOpponentScore] = useState(0);
  const [opponentName, setOpponentName] = useState('Delaty');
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
  // searching : recherche d'une salle ; online : duel réel ; offline : bot / solo
  const [onlinePhase, setOnlinePhase] = useState<'offline' | 'searching' | 'online'>('offline');
  const [matchNotice, setMatchNotice] = useState<string | null>(null);
  const [verdictPending, setVerdictPending] = useState(false);
  const [awaitingOpponent, setAwaitingOpponent] = useState(false);
  const onlineRoomRef = useRef<{ roomId: string; role: 'host' | 'guest'; settled: boolean } | null>(null);
  const channelRef = useRef<DuelChannel | null>(null);
  const opponentAnswersRef = useRef<Map<number, boolean>>(new Map());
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
  const levelRef = useRef(playerLevelId);
  levelRef.current = playerLevelId;
  const profileRef = useRef(profile);
  profileRef.current = profile;

  const questionStartPerfRef = useRef<number>(performance.now());
  const questionStartWallRef = useRef<number>(Date.now());
  const lastViolationAtRef = useRef<number>(0);
  const violationsRef = useRef<AntiCheatViolation[]>([]);
  violationsRef.current = violations;
  const telemetryRef = useRef<AnswerTelemetrySample[]>([]);
  telemetryRef.current = telemetry;

  /** Écran quitté ou verrouillé pendant la question en cours. */
  const wasHiddenRef = useRef(false);

  const resetQuestionClocks = useCallback(() => {
    wasHiddenRef.current = document.hidden;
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
      setShowQuitConfirm(false);
      setShowShieldModal(false);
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
        serverXp: quizXpRef.current,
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
    // Adversaire automatique : toujours Delaty, jamais le nom d'un vrai élève.
    setOpponentName('Delaty');
    setOpponentSchool(`Ligue ${oppRank}`);
    setOpponentElo(oppElo);
  }, []);

  /** Demande une partie au serveur, puis lance le chrono quand les questions sont là. */
  const loadQuiz = useCallback(async () => {
    const request = ++quizRequestRef.current;
    setLoadError(null);
    const [res] = await Promise.all([
      startQuiz({ subjectId: subject.id, levelId: levelRef.current, courseId: courseParam }),
      new Promise((r) => setTimeout(r, 600)),
    ]);
    if (request !== quizRequestRef.current) return;
    if (!res.ok || res.data.questions.length === 0) {
      setLoadError(res.ok ? 'no_questions' : res.error);
      return;
    }
    quizSessionRef.current = res.data.sessionId;
    setQuestions(res.data.questions);
    resetQuestionClocks();
    setStatus(BattleStatus.active);
  }, [subject.id, courseParam, resetQuestionClocks]);

  const initMatch = useCallback(() => {
    hasRecordedRef.current = false;
    quizRequestRef.current += 1;
    quizSessionRef.current = null;
    quizXpRef.current = null;
    setLoadError(null);
    setUnsent(null);
    channelRef.current?.leave(false);
    channelRef.current = null;
    onlineRoomRef.current = null;
    const baseElo = playerEloRef.current;
    setQuestions([]);
    setStatus(BattleStatus.matching);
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
    setAwaitingOpponent(false);
    setVerdictPending(false);
    setMatchNotice(null);
    setOnlinePhase('offline');

    if (mode === BattleMode.solo) {
      setOpponentName('Entraînement Solo');
      setOpponentSchool('Programme Officiel');
      setOpponentElo(baseElo);
      void loadQuiz();
      return;
    }

    // Compte réel en mode classé : vrai adversaire via le serveur (repli bot si personne).
    if (mode === BattleMode.ranked && isOnlineAccountRef.current) {
      setOpponentName('Recherche…');
      setOpponentSchool('');
      setOpponentElo(baseElo);
      setOnlinePhase('searching');
      return;
    }

    assignRankedBotOpponent();

    void loadQuiz();
  }, [mode, resetQuestionClocks, assignRankedBotOpponent, loadQuiz]);

  // Pub éventuelle seulement quand l'élève quitte le résultat, jamais pendant une question.
  const [isShowingAd, setIsShowingAd] = useState(false);
  const [adBlockNext, setAdBlockNext] = useState<(() => void) | null>(null);
  const afterResult = useCallback(
    async (then: () => void) => {
      if (isShowingAd) return;
      if (adIsDue(duelsSinceLastAd, isPremium)) {
        setIsShowingAd(true);
        const shown = await showInterstitialIfReady();
        if (shown) markAdShown();
        else if (await adsLookBlocked()) {
          setIsShowingAd(false);
          setAdBlockNext(() => then);
          return;
        }
        setIsShowingAd(false);
      }
      then();
    },
    [isShowingAd, duelsSinceLastAd, isPremium, markAdShown]
  );
  const closeAdBlock = (next?: () => void) => {
    const then = adBlockNext;
    setAdBlockNext(null);
    (next ?? then ?? (() => {}))();
  };

  useEffect(() => {
    initMatch();
    return () => {
      quizRequestRef.current += 1; // écran quitté : la réponse du serveur ne sert plus
    };
  }, [initMatch]);

  // Anti-Cheat Guard 1: Tab Switching, Window Blur & DevTools Keyboard Shortcuts
  useEffect(() => {
    if (status !== BattleStatus.active) return;

    const handleVisibilityChange = () => {
      if (document.hidden) wasHiddenRef.current = true;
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
      const answerViolations = inspectAnswerTelemetry(sample, wasHiddenRef.current);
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

  /** Entraînement et duel contre Delaty : le serveur corrige, puis on révèle. */
  const sendQuizAnswer = useCallback(
    (optionIndex: number, sample: AnswerTelemetrySample) => {
      const session = quizSessionRef.current;
      const question = questions[currentIndex];
      if (!session || !question) return;
      setVerdictPending(true);
      setUnsent(null);
      void answerQuiz(session, currentIndex, optionIndex).then((res) => {
        if (quizSessionRef.current !== session) return; // partie quittée entre-temps
        setVerdictPending(false);
        if (!res.ok) {
          setUnsent({ optionIndex, sample });
          return;
        }
        const { isCorrect, selectedIndex, correctIndex, explanation, xpGained } = res.data;
        quizXpRef.current = xpGained;
        const revealed = { ...question, correctIndex, explanation };
        setQuestions((prev) => prev.map((q, i) => (i === currentIndex ? revealed : q)));
        haptic(isCorrect ? 'medium' : 'light');
        commitAnswer({
          optionIndex: selectedIndex,
          isCorrect,
          question: revealed,
          sample: { ...sample, chosenIndex: selectedIndex, correct: isCorrect },
        });
      });
    },
    [questions, currentIndex, commitAnswer]
  );

  /** Duel en ligne : la bonne réponse n'est connue que du serveur, qui valide et horodate. */
  const sendOnlineAnswer = useCallback(
    (optionIndex: number, sample: AnswerTelemetrySample) => {
      const room = onlineRoomRef.current;
      const question = questions[currentIndex];
      if (!room || !question) return;
      const questionIndex = currentIndex;
      setVerdictPending(true);
      setUnsent(null);
      void submitAnswer(room.roomId, questionIndex, optionIndex).then((verdict) => {
        if (onlineRoomRef.current?.roomId !== room.roomId || room.settled) return; // duel quitté ou fini entre-temps
        setVerdictPending(false);
        if (verdict === 'network') {
          setUnsent({ optionIndex, sample });
          return;
        }
        // Déjà enregistrée : la première tentative était arrivée, le score le confirme.
        const myScore = verdict && (room.role === 'host' ? verdict.hostScore : verdict.guestScore);
        const isCorrect = verdict?.duplicate
          ? Number(myScore) > playerScoreRef.current
          : verdict?.isCorrect ?? false;
        const revealed: QuizQuestion = {
          ...question,
          correctIndex: verdict?.duplicate && isCorrect ? optionIndex : verdict ? verdict.correctIndex : -1,
          explanation: verdict
            ? verdict.explanation
            : 'Correction indisponible : le serveur n’a pas accepté cette réponse.',
        };
        setQuestions((prev) => prev.map((q, i) => (i === questionIndex ? revealed : q)));
        channelRef.current?.announceAnswer(questionIndex, isCorrect);
        commitAnswer({ optionIndex, isCorrect, question: revealed, sample: { ...sample, correct: isCorrect } });
      });
    },
    [questions, currentIndex, commitAnswer]
  );
  const sendAnswer = isOnlineMatch ? sendOnlineAnswer : sendQuizAnswer;

  const handleSelectAnswer = useCallback(
    (optionIndex: number, isTrustedEvent: boolean = true) => {
      if (
        status !== BattleStatus.active ||
        isCurrentAnswered ||
        verdictPending ||
        unsent ||
        awaitingOpponent ||
        !currentQuestion ||
        optionIndex >= currentQuestion.options.length
      ) {
        return;
      }
      haptic('light');

      const responseTimeMs = Math.max(1, Math.round(performance.now() - questionStartPerfRef.current));
      const wallClockDeltaMs = Math.max(1, Date.now() - questionStartWallRef.current);
      sendAnswer(optionIndex, {
        questionId: currentQuestion.id,
        questionIndex: currentIndex,
        chosenIndex: optionIndex,
        correct: false,
        responseTimeMs,
        wallClockDeltaMs,
        isTrustedEvent,
      });
    },
    [
      status,
      isCurrentAnswered,
      verdictPending,
      unsent,
      sendAnswer,
      awaitingOpponent,
      currentQuestion,
      currentIndex,
    ]
  );

  // Compte à rebours de 15 secondes par question (en pause pendant la validation serveur)
  useEffect(() => {
    if (status !== BattleStatus.active || isCurrentAnswered || verdictPending || unsent || awaitingOpponent) return;
    if (secondsLeft <= 0) {
      handleSelectAnswer(-1, true);
      return;
    }
    const timer = setTimeout(() => {
      setSecondsLeft((s) => s - 1);
    }, 1000);
    return () => clearTimeout(timer);
  }, [status, isCurrentAnswered, verdictPending, unsent, awaitingOpponent, secondsLeft, handleSelectAnswer]);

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
      setOnlinePhase('offline');
      void loadQuiz();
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
            ? 'Pas encore de duel classé dans cette matière. Delaty joue avec toi, sans Elo.'
            : 'Les duels classés ne répondent pas. Delaty joue avec toi, sans Elo.'
        );
        return;
      }

      onlineRoomRef.current = { roomId: room.roomId, role: room.role, settled: false };
      opponentAnswersRef.current = new Map();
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
          onOpponentLeft: () => {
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

      setMatchNotice('On attend un élève de ta classe…');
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
        fallbackToBot('Personne de ta classe n’est libre. Delaty joue avec toi, sans Elo.');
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
  }, [onlinePhase, subject.id, accountId, assignRankedBotOpponent, resetQuestionClocks, loadQuiz]);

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
        // Le serveur dit quand l'adversaire a fini : pas besoin du temps réel pour conclure.
        void settleRef.current();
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
      if (status !== BattleStatus.active || showQuitConfirm || showShieldModal) return;
      if (e.ctrlKey || e.metaKey || e.altKey || e.repeat) return;
      if (!isCurrentAnswered) {
        const key = e.key.toLowerCase();
        const choice = Math.max('1234'.indexOf(key), 'abcd'.indexOf(key));
        if (key.length === 1 && choice >= 0) handleSelectAnswer(choice, e.isTrusted);
      } else if (e.key === 'Enter' || e.key === ' ') {
        // Un bouton a le focus : la touche l'actionne déjà.
        if ((e.target as HTMLElement | null)?.closest?.('button:not(:disabled), a')) return;
        e.preventDefault();
        handleAdvanceQuestion();
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [status, isCurrentAnswered, showQuitConfirm, showShieldModal, handleSelectAnswer, handleAdvanceQuestion]);

  /** Sans compte, l'app calcule l'Elo. Avec un compte, seul le serveur le fait. */
  const clientScoresElo = mode !== BattleMode.solo && !isOnlineAccount;
  const totalStrikes = violations.reduce((sum, v) => sum + v.strikeWeight, 0);
  const liveIntegrityPercent = Math.max(0, 100 - totalStrikes * 28);

  if (status === BattleStatus.matching && loadError) {
    const copy = LOAD_ERRORS[loadError] ?? LOAD_ERRORS.network;
    return (
      <div className="min-h-[80vh] flex flex-col items-center justify-center text-center px-6 gap-5">
        <Delaty size={170} pose="cherche" />
        <div className="space-y-2">
          <h1 className="font-display font-extrabold text-3xl leading-tight">{copy.title}</h1>
          <p className="text-muted max-w-xs mx-auto">{copy.text}</p>
        </div>
        <div className="w-full max-w-xs space-y-2.5">
          <button type="button" onClick={() => void loadQuiz()} className="nb-btn nb-btn-primary w-full">
            <RotateCcw className="w-4 h-4" /> Réessayer
          </button>
          <button type="button" onClick={() => navigate('/')} className="nb-btn nb-btn-ghost w-full">Accueil</button>
        </div>
      </div>
    );
  }

  if (status === BattleStatus.matching) {
    const searching = onlinePhase === 'searching';
    return (
      <div className="min-h-[80vh] flex flex-col items-center justify-center text-center px-6 gap-8">
        <div className="relative w-56 h-56 flex items-center justify-center">
          {searching && <span className="absolute inset-0 rounded-full bg-lemon animate-ping opacity-40" />}
          <span className="absolute inset-5 rounded-full bg-lemon" />
          <div className="relative nb-float"><Delaty size={184} pose={searching ? 'cherche' : mode === BattleMode.solo ? 'lit' : 'defie'} /></div>
        </div>
        <div className="space-y-3">
          <span className="inline-flex items-center gap-2 pl-2 pr-4 h-11 rounded-full bg-white font-bold">
            <SubjectArt subjectId={subject.id} size={32} /> {subject.shortName}
          </span>
          <h1 className="font-display text-3xl font-extrabold leading-tight text-balance">
            {searching
              ? 'Delaty te cherche un adversaire'
              : mode === BattleMode.solo
              ? 'Delaty prépare tes questions'
              : 'Delaty relève le défi'}
          </h1>
          {searching && (
            <p className="text-sm text-muted">
              {AcademicLevelRules.formatLevelName(playerLevelId)}, au plus près de {playerElo} Elo
            </p>
          )}
          {matchNotice && <p role="status" className="text-sm font-semibold text-ink max-w-xs mx-auto">{matchNotice}</p>}
        </div>
        <button type="button" onClick={() => navigate('/')} className="nb-btn nb-btn-ghost px-8">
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
    const heroLine =
      mode === BattleMode.solo
        ? `${playerScore} bonne${playerScore > 1 ? 's' : ''} réponse${playerScore > 1 ? 's' : ''} sur ${questions.length}.`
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
        ? 'Contre Delaty, sans Elo'
        : 'Duel classé';

    const capsuleReady = retention.duelsToday >= 3 && !retention.chestClaimedToday;
    const resultKind =
      mode === BattleMode.solo
        ? playerScore >= 4 ? 'win' : 'solo'
        : isDisqualified || outcome === BattleOutcome.defeat
        ? 'loss'
        : outcome === BattleOutcome.victory
        ? 'win'
        : 'draw';
    const bigTitle = isDisqualified
      ? 'Disqualifié'
      : mode === BattleMode.solo
      ? `${playerScore}/${questions.length}`
      : outcome === BattleOutcome.victory
      ? 'Gagné'
      : outcome === BattleOutcome.defeat
      ? 'Perdu'
      : 'Égalité';
    const avgSeconds = integrityReport && integrityReport.averageResponseMs > 0
      ? (integrityReport.averageResponseMs / 1000).toFixed(1).replace('.', ',')
      : null;

    return (
      <div className="max-w-xl mx-auto space-y-4 pb-4 nb-rise">
        <ResultHero
          kind={resultKind}
          label="Résultat du duel"
          eyebrow={`${mode === BattleMode.solo ? matchKindLabel : `Contre ${opponentName}`} · ${subject.shortName}`}
          title={bigTitle}
        >
          {mode !== BattleMode.solo && (
            <div className="font-mono text-xl">{playerScore} à {opponentScore}</div>
          )}
          {eloDelta !== 0 && (
            <button
              type="button"
              onClick={() => setShowRankUpModal(true)}
              aria-label="Voir l’évolution de ton rang"
              className="inline-flex items-center gap-2 h-11 px-5 rounded-full bg-white text-ink font-mono text-lg cursor-pointer active:scale-95 transition-transform"
            >
              {prevElo} → <b className={eloDelta < 0 ? 'text-coral-ink' : 'text-brand'}>{newElo}</b>
            </button>
          )}
          <p className="text-base opacity-90 max-w-xs mx-auto leading-relaxed">
            {heroLine}
            {avgSeconds && !isDisqualified && ` ${avgSeconds} s par réponse en moyenne.`}
          </p>
          {isTrainingForAccount && <p className="text-sm opacity-75">{matchKindLabel}</p>}
        </ResultHero>

        <RankUpCelebrationModal
          isOpen={showRankUpModal}
          onClose={() => setShowRankUpModal(false)}
          previousElo={prevElo}
          newElo={newElo}
        />

        {capsuleReady && (
          <button
            type="button"
            onClick={() => navigate('/?capsule=1')}
            className="w-full p-4 rounded-3xl bg-ink text-white flex items-center gap-3.5 text-left cursor-pointer active:scale-[0.98] transition-transform"
          >
            <CapsuleGem size={36} />
            <span className="flex-1">
              <span className="block font-bold">Journée bouclée</span>
              <span className="block text-sm text-ink-muted">Ta capsule du jour est prête</span>
            </span>
            <span className="font-bold text-lemon">Ouvrir</span>
          </button>
        )}

        {integrityReport && integrityReport.status !== 'verified' && (
          <div data-testid="anticheat-report-card" className="rounded-3xl bg-coral/15 text-coral-ink p-4 space-y-1 text-sm">
            <div className="flex items-center gap-2 font-bold">
              <ShieldAlert className="w-4 h-4" /> Alertes anti-triche ({integrityReport.integrityScore} %)
            </div>
            <ul className="space-y-0.5">
              {integrityReport.violations.map((v) => (
                <li key={v.id}>Question {v.questionIndex + 1} : {v.label}</li>
              ))}
            </ul>
          </div>
        )}

        <div className="grid grid-cols-2 gap-2.5">
          <button
            type="button"
            data-testid="battle-return-home"
            onClick={() => void afterResult(() => navigate('/'))}
            className="nb-btn nb-btn-ghost"
          >
            <Home className="w-4 h-4" /> Accueil
          </button>
          <button type="button" onClick={() => void afterResult(initMatch)} className="nb-btn nb-btn-primary">
            <RotateCcw className="w-4 h-4" /> {mode === BattleMode.solo ? 'Rejouer' : 'Revanche'}
          </button>
        </div>

        <div className="flex justify-center gap-4 text-sm text-muted">
          <span>Précision {precisionPercent} %</span>
          <span>+{xpGained} XP</span>
          <span>Lycée {schoolPointsLabel}</span>
        </div>

        <AnswerReview answers={answerHistory} />

        <AdBlockSheet
          isOpen={adBlockNext !== null}
          onLater={() => closeAdBlock()}
          onPass={() => closeAdBlock(() => navigate('/profile?pass=1'))}
          onAdsBack={() => {
            const then = adBlockNext;
            setAdBlockNext(null);
            void (async () => {
              if (await showInterstitialIfReady()) markAdShown();
              then?.();
            })();
          }}
        />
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
      // Appui long sur téléphone : on bloque le menu, sans compter d'alerte.
      onContextMenu={(e) => e.preventDefault()}
    >
      {matchNotice && !isOnlineMatch && (
        <div
          role="status"
          className="px-4 py-2.5 rounded-2xl bg-lemon/30 text-sm font-semibold text-ink"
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
          className="px-4 py-3 rounded-2xl bg-coral/15 text-coral-ink text-sm font-semibold flex items-center justify-between gap-2"
        >
          <div className="flex items-center gap-2 min-w-0">
            <ShieldAlert className="w-4 h-4 shrink-0" />
            <span className="truncate">
              NerdsShield ({totalStrikes}/{ANTI_CHEAT_THRESHOLDS.maxStrikesBeforeDisqualification}) : {latestAlert}
            </span>
          </div>
          <span className="font-mono font-bold shrink-0">
            {!clientScoresElo ? '' : totalStrikes === 1 ? '-50 % Elo' : totalStrikes >= 2 ? '0 Elo' : ''}
          </span>
        </div>
      )}

      {/* Main Academic Question Board */}
      <section
        aria-label="Question officielle du duel"
        className="bg-white rounded-3xl overflow-hidden"
      >
        <div className="px-4 sm:px-6 pt-4 space-y-3.5">
          <div className="flex items-center justify-between gap-3">
            <div className="flex items-center gap-2 min-w-0 text-sm">
              <span className="px-3 py-1 rounded-full bg-brand-soft font-bold text-brand-dark shrink-0">
                {subject.shortName}
              </span>
              <span className="text-muted truncate">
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
                className={`w-9 h-9 rounded-full inline-flex items-center justify-center cursor-pointer transition-colors ${
                  totalStrikes === 0 ? 'bg-paper text-muted' : 'bg-coral/15 text-coral-ink'
                }`}
              >
                {totalStrikes === 0 ? <ShieldCheck className="w-4 h-4" /> : <ShieldAlert className="w-4 h-4" />}
              </button>
            </div>
          </div>
          <QuestionTimer
            secondsLeft={secondsLeft}
            total={15}
            frozen={isCurrentAnswered || verdictPending || unsent !== null || awaitingOpponent}
          />
        </div>

        {/* Question Prompt & Scrambled Options */}
        <div className="p-4 sm:p-6 space-y-4">
          <div role="heading" aria-level={1} className="font-display text-xl sm:text-2xl font-semibold text-ink leading-snug">
            <MathText text={currentQuestion.prompt} />
          </div>

          <AnswerOptions
            question={currentQuestion}
            selected={selectedAnswer}
            pending={verdictPending || unsent !== null}
            onSelect={handleSelectAnswer}
          />
        </div>

        {verdictPending && (
          <div className="px-4 sm:px-6 pb-5 flex items-center gap-2 text-sm font-semibold text-muted">
            <Loader2 className="w-4 h-4 animate-spin text-brand" aria-hidden />
            Vérification de ta réponse…
          </div>
        )}

        {unsent && (
          <div role="alert" className="px-4 sm:px-6 pb-5 space-y-3">
            <p className="text-sm font-semibold text-coral-ink">Ta réponse n’est pas partie. Vérifie ton réseau : le chrono est arrêté.</p>
            <button type="button" onClick={() => sendAnswer(unsent.optionIndex, unsent.sample)} className="nb-btn nb-btn-ink w-full">
              <RotateCcw className="w-4 h-4" /> Renvoyer ma réponse
            </button>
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
                className="nb-btn nb-btn-ink w-full sm:w-auto whitespace-nowrap disabled:cursor-wait disabled:opacity-80"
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

      <BottomSheet isOpen={showShieldModal} onClose={() => setShowShieldModal(false)} title="Partie équitable">
        <div className="space-y-4">
          <p className="text-muted">Pour que chaque Elo soit mérité, la partie surveille trois choses :</p>
          <ul className="space-y-2">
            {[
              ['Tu restes sur l’écran', 'Changer d’onglet pendant une question compte comme une alerte.'],
              ['Réponses mélangées', 'Les choix changent de place à chaque partie, et la bonne réponse reste sur le serveur jusqu’à la tienne.'],
              ['Rythme naturel', 'Les réponses trop rapides ou automatiques sont repérées.'],
            ].map(([title, desc]) => (
              <li key={title} className="flex gap-3 p-3.5 rounded-2xl bg-paper">
                <ShieldCheck className="w-5 h-5 text-brand shrink-0 mt-0.5" />
                <div>
                  <div className="font-bold">{title}</div>
                  <div className="text-sm text-muted">{desc}</div>
                </div>
              </li>
            ))}
          </ul>
          <div className={`p-3.5 rounded-2xl text-sm font-semibold ${totalStrikes === 0 ? 'bg-ok/10 text-ok' : 'bg-coral/15 text-coral-ink'}`}>
            {totalStrikes === 0
              ? 'Aucune alerte pour l’instant.'
              : `${totalStrikes} alerte${totalStrikes > 1 ? 's' : ''} sur ${ANTI_CHEAT_THRESHOLDS.maxStrikesBeforeDisqualification}.`}
          </div>
          <div className="text-sm text-muted space-y-1">
            {clientScoresElo && (
              <>
                <div>1 alerte : tes gains d’Elo sont divisés par deux.</div>
                <div>2 alertes : tu ne gagnes plus d’Elo sur ce duel.</div>
              </>
            )}
            {mode === BattleMode.solo ? (
              <div>En entraînement, les alertes ne changent pas ton résultat.</div>
            ) : (
              <div>{ANTI_CHEAT_THRESHOLDS.maxStrikesBeforeDisqualification} alertes : défaite par forfait.</div>
            )}
          </div>
          <button type="button" onClick={() => setShowShieldModal(false)} className="nb-btn nb-btn-ink w-full">
            Compris
          </button>
        </div>
      </BottomSheet>

      <BottomSheet
        isOpen={showQuitConfirm}
        onClose={() => setShowQuitConfirm(false)}
        title={mode === BattleMode.solo ? 'Arrêter l’entraînement ?' : 'Abandonner le duel ?'}
      >
        <div className="space-y-4">
          <p className="text-muted">
            {mode === BattleMode.solo
              ? 'Rien n’est perdu : l’entraînement ne compte pas pour ton Elo.'
              : isOnlineMatch
              ? 'Un abandon compte comme une défaite : ton adversaire gagne et tu perds des points Elo.'
              : 'Un abandon en duel classé compte comme une défaite.'}
          </p>
          <button type="button" onClick={() => setShowQuitConfirm(false)} className="nb-btn nb-btn-primary w-full">
            Continuer à jouer
          </button>
          <button
            type="button"
            onClick={() => {
              if (onlineRoomRef.current) leaveOnlineRoom(true);
              navigate('/');
            }}
            className="w-full h-12 rounded-2xl font-bold text-coral-ink cursor-pointer"
          >
            {mode === BattleMode.solo ? 'Arrêter' : 'Abandonner'}
          </button>
        </div>
      </BottomSheet>
    </div>
  );
};
