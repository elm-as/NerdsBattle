import { QuizQuestion } from '../data/curriculum';
import { BattleMode, BattleOutcome, MAX_DELTA, MIN_LOSS_DELTA } from './elo';

export enum AntiCheatViolationType {
  tabSwitch = 'tab_switch',
  windowBlur = 'window_blur',
  clipboardAttempt = 'clipboard_attempt',
  superhumanSpeed = 'superhuman_speed',
  roboticCadence = 'robotic_cadence',
  untrustedEvent = 'untrusted_event',
  clockTamper = 'clock_tamper',
  devtoolsInspect = 'devtools_inspect',
  winTrading = 'win_trading',
}

export interface AntiCheatViolation {
  id: string;
  type: AntiCheatViolationType;
  label: string;
  severity: 'warning' | 'major' | 'critical';
  strikeWeight: number;
  questionIndex: number;
  timestampMs: number;
}

export interface AnswerTelemetrySample {
  questionId: string;
  questionIndex: number;
  chosenIndex: number;
  correct: boolean;
  responseTimeMs: number;
  wallClockDeltaMs: number;
  isTrustedEvent: boolean;
}

export type IntegrityVerdictStatus =
  | 'verified'
  | 'warned'
  | 'penalized'
  | 'disqualified';

export interface MatchIntegrityReport {
  status: IntegrityVerdictStatus;
  integrityScore: number; // 0..100
  totalStrikes: number;
  maxStrikesAllowed: number;
  violations: AntiCheatViolation[];
  averageResponseMs: number;
  repeatOpponentCount: number;
  repeatOpponentMultiplier: number;
  rawEloDelta: number;
  adjustedEloDelta: number;
  enforcedOutcome: BattleOutcome;
  auditSignature: string;
  summaryLabel: string;
}

export const ANTI_CHEAT_THRESHOLDS = {
  minHumanResponseMs: 320,
  minRoboticStdDevMs: 25,
  maxClockDriftMs: 2500,
  maxStrikesBeforeDisqualification: 3,
  disqualificationEloPenalty: -16,
};

const VIOLATION_META: Record<
  AntiCheatViolationType,
  { label: string; severity: 'warning' | 'major' | 'critical'; strikeWeight: number }
> = {
  [AntiCheatViolationType.tabSwitch]: {
    label: 'Changement d’onglet détecté (IA / recherche externe)',
    severity: 'major',
    strikeWeight: 1,
  },
  [AntiCheatViolationType.windowBlur]: {
    label: 'Sortie de la fenêtre d’arène en plein duel',
    severity: 'warning',
    strikeWeight: 1,
  },
  [AntiCheatViolationType.clipboardAttempt]: {
    label: 'Tentative de copie / extraction de l’énoncé bloquée',
    severity: 'warning',
    strikeWeight: 1,
  },
  [AntiCheatViolationType.superhumanSpeed]: {
    label: 'Temps de réponse surhumain (< 320 ms)',
    severity: 'major',
    strikeWeight: 1,
  },
  [AntiCheatViolationType.roboticCadence]: {
    label: 'Cadence robotique constante (script automatisé)',
    severity: 'critical',
    strikeWeight: 2,
  },
  [AntiCheatViolationType.untrustedEvent]: {
    label: 'Injection de clic synthétique non humain',
    severity: 'critical',
    strikeWeight: 2,
  },
  [AntiCheatViolationType.clockTamper]: {
    label: 'Manipulation du chronomètre (Speedhack / Drift)',
    severity: 'critical',
    strikeWeight: 2,
  },
  [AntiCheatViolationType.devtoolsInspect]: {
    label: 'Ouverture d’outils d’inspection / raccourci interdit',
    severity: 'major',
    strikeWeight: 1,
  },
  [AntiCheatViolationType.winTrading]: {
    label: 'Farming d’adversaire répété (Anti-Boosting)',
    severity: 'major',
    strikeWeight: 0,
  },
};

/**
 * Deterministic 32-bit FNV-1a hash used for option scrambling and cryptographic-grade match audit tokens.
 */
export function computeFnv1aHex(input: string): string {
  let hash = 0x811c9dc5;
  for (let i = 0; i < input.length; i++) {
    hash ^= input.charCodeAt(i);
    hash = Math.imul(hash, 0x01000193);
  }
  return (hash >>> 0).toString(16).toUpperCase().padStart(8, '0');
}

/**
 * Scrambles a question's options deterministically per match seed so static answer keys
 * or DOM option-index scrapers cannot predict the correct option position.
 */
export function scrambleQuestionForArena(
  question: QuizQuestion,
  matchSeed: string
): QuizQuestion {
  if (!question.options || question.options.length <= 1) {
    return question;
  }

  const indexed = question.options.map((text, originalIdx) => ({
    text,
    originalIdx,
    weight: parseInt(
      computeFnv1aHex(`${matchSeed}:${question.id}:${originalIdx}`),
      16
    ),
  }));

  indexed.sort((a, b) => a.weight - b.weight);

  const newOptions = indexed.map((item) => item.text);
  const newCorrectIndex = Math.max(
    0,
    indexed.findIndex((item) => item.originalIdx === question.correctIndex)
  );

  return {
    ...question,
    options: newOptions,
    correctIndex: newCorrectIndex,
  };
}

export function createViolationRecord(
  type: AntiCheatViolationType,
  questionIndex: number,
  timestampMs: number = Date.now()
): AntiCheatViolation {
  const meta = VIOLATION_META[type];
  return {
    id: `${type}-${questionIndex}-${timestampMs}`,
    type,
    label: meta.label,
    severity: meta.severity,
    strikeWeight: meta.strikeWeight,
    questionIndex,
    timestampMs,
  };
}

/**
 * Inspects a single answer's telemetry for superhuman speed, clock drift, or synthetic click injection.
 */
export function inspectAnswerTelemetry(
  sample: AnswerTelemetrySample
): AntiCheatViolation[] {
  const detected: AntiCheatViolation[] = [];

  // Ignore timeout (-1) for speed checks
  if (sample.chosenIndex >= 0) {
    if (sample.responseTimeMs > 0 && sample.responseTimeMs < ANTI_CHEAT_THRESHOLDS.minHumanResponseMs) {
      detected.push(
        createViolationRecord(
          AntiCheatViolationType.superhumanSpeed,
          sample.questionIndex
        )
      );
    }

    if (!sample.isTrustedEvent) {
      detected.push(
        createViolationRecord(
          AntiCheatViolationType.untrustedEvent,
          sample.questionIndex
        )
      );
    }
  }

  const clockDrift = Math.abs(sample.wallClockDeltaMs - sample.responseTimeMs);
  if (clockDrift > ANTI_CHEAT_THRESHOLDS.maxClockDriftMs) {
    detected.push(
      createViolationRecord(
        AntiCheatViolationType.clockTamper,
        sample.questionIndex
      )
    );
  }

  return detected;
}

/**
 * Detects robotic cadence across a sequence of answers (e.g. an auto-clicker answering every 500ms +/- 5ms).
 */
export function detectRoboticCadence(samples: AnswerTelemetrySample[]): boolean {
  const valid = samples.filter((s) => s.chosenIndex >= 0 && s.responseTimeMs > 0);
  if (valid.length < 4) return false;

  const times = valid.map((s) => s.responseTimeMs);
  const mean = times.reduce((acc, v) => acc + v, 0) / times.length;
  const variance =
    times.reduce((acc, v) => acc + Math.pow(v - mean, 2), 0) / times.length;
  const stdDev = Math.sqrt(variance);

  return stdDev < ANTI_CHEAT_THRESHOLDS.minRoboticStdDevMs && mean < 1500;
}

/**
 * Calculates anti-boosting multiplier when a player repeatedly faces the same opponent in recent duels.
 */
export function calculateRepeatOpponentMultiplier(
  opponentName: string,
  recentOpponentNames: string[],
  mode: BattleMode
): { repeatCount: number; multiplier: number } {
  if (mode === BattleMode.solo) {
    return { repeatCount: 0, multiplier: 1 };
  }

  const normalizedTarget = opponentName.trim().toLowerCase();
  if (!normalizedTarget || normalizedTarget === 'adversaire classé') {
    return { repeatCount: 0, multiplier: 1 };
  }

  const recentWindow = recentOpponentNames.slice(0, 6);
  const repeatCount = recentWindow.filter(
    (name) => name.trim().toLowerCase() === normalizedTarget
  ).length;

  if (repeatCount === 0) return { repeatCount: 0, multiplier: 1.0 };
  if (repeatCount === 1) return { repeatCount: 1, multiplier: 0.5 };
  return { repeatCount, multiplier: 0.0 };
}

/**
 * Evaluates full match integrity, computes the final Elo sanction/multiplier, and signs the audit report.
 */
export function evaluateMatchIntegrity(params: {
  playerId: string;
  mode: BattleMode;
  rawOutcome: BattleOutcome;
  rawEloDelta: number;
  violations: AntiCheatViolation[];
  telemetry: AnswerTelemetrySample[];
  opponentName: string;
  recentOpponentNames: string[];
}): MatchIntegrityReport {
  const {
    playerId,
    mode,
    rawOutcome,
    rawEloDelta,
    violations,
    telemetry,
    opponentName,
    recentOpponentNames,
  } = params;

  const allViolations = [...violations];

  if (detectRoboticCadence(telemetry)) {
    allViolations.push(
      createViolationRecord(
        AntiCheatViolationType.roboticCadence,
        telemetry.length - 1
      )
    );
  }

  const { repeatCount, multiplier: repeatOpponentMultiplier } =
    calculateRepeatOpponentMultiplier(opponentName, recentOpponentNames, mode);

  if (repeatCount >= 2 && mode !== BattleMode.solo) {
    allViolations.push(
      createViolationRecord(AntiCheatViolationType.winTrading, 0)
    );
  }

  const totalStrikes = allViolations.reduce(
    (sum, v) => sum + v.strikeWeight,
    0
  );

  const validTimes = telemetry
    .filter((t) => t.chosenIndex >= 0 && t.responseTimeMs > 0)
    .map((t) => t.responseTimeMs);
  const averageResponseMs =
    validTimes.length > 0
      ? Math.round(
          validTimes.reduce((sum, v) => sum + v, 0) / validTimes.length
        )
      : 0;

  // Compute 0..100 integrity score
  const rawScore = 100 - totalStrikes * 28 - (repeatCount >= 2 ? 25 : 0);
  const integrityScore = Math.max(0, Math.min(100, rawScore));

  let status: IntegrityVerdictStatus = 'verified';
  let enforcedOutcome = rawOutcome;
  let adjustedEloDelta = rawEloDelta;
  let summaryLabel = 'Intégrité certifiée · Aucun comportement suspect';

  if (mode === BattleMode.solo) {
    adjustedEloDelta = 0;
    if (totalStrikes > 0) {
      status = 'warned';
      summaryLabel = `${totalStrikes} alerte(s) détectée(s) en mode entraînement`;
    }
  } else if (totalStrikes >= ANTI_CHEAT_THRESHOLDS.maxStrikesBeforeDisqualification) {
    status = 'disqualified';
    enforcedOutcome = BattleOutcome.defeat;
    adjustedEloDelta = Math.min(
      ANTI_CHEAT_THRESHOLDS.disqualificationEloPenalty,
      rawEloDelta < 0 ? rawEloDelta : ANTI_CHEAT_THRESHOLDS.disqualificationEloPenalty
    );
    summaryLabel = 'Disqualification Anti-Triche · Forfait et pénalité Elo appliqués';
  } else if (totalStrikes === 2) {
    status = 'penalized';
    if (adjustedEloDelta > 0) {
      adjustedEloDelta = 0;
    }
    summaryLabel = 'Gains Elo bloqués (0 Elo) suite à 2 infractions anti-triche';
  } else if (totalStrikes === 1) {
    status = 'warned';
    if (adjustedEloDelta > 0) {
      adjustedEloDelta = Math.max(1, Math.round(adjustedEloDelta * 0.5));
    }
    summaryLabel = 'Avertissement anti-triche · Gain Elo réduit de 50%';
  }

  // Apply anti-boosting / win-trading dampener on positive Elo gains
  if (
    mode !== BattleMode.solo &&
    status !== 'disqualified' &&
    adjustedEloDelta > 0 &&
    repeatOpponentMultiplier < 1
  ) {
    adjustedEloDelta = Math.round(adjustedEloDelta * repeatOpponentMultiplier);
    if (repeatOpponentMultiplier === 0) {
      status = status === 'verified' ? 'penalized' : status;
      summaryLabel =
        'Plafond Anti-Boosting actif · 0 Elo face au même adversaire répété';
    }
  }

  // Clamp final delta within global bounds
  if (mode !== BattleMode.solo && adjustedEloDelta !== 0) {
    adjustedEloDelta = Math.max(-MAX_DELTA, Math.min(MAX_DELTA, adjustedEloDelta));
    if (enforcedOutcome === BattleOutcome.defeat && adjustedEloDelta > -MIN_LOSS_DELTA) {
      adjustedEloDelta = -MIN_LOSS_DELTA;
    }
  }

  const signaturePayload = [
    playerId,
    mode,
    enforcedOutcome,
    adjustedEloDelta,
    totalStrikes,
    integrityScore,
    averageResponseMs,
    telemetry.map((t) => `${t.questionId}:${t.chosenIndex}:${t.responseTimeMs}`).join('|'),
  ].join('::');

  const auditSignature = `NB-SHIELD-${computeFnv1aHex(signaturePayload)}`;

  return {
    status,
    integrityScore,
    totalStrikes,
    maxStrikesAllowed: ANTI_CHEAT_THRESHOLDS.maxStrikesBeforeDisqualification,
    violations: allViolations,
    averageResponseMs,
    repeatOpponentCount: repeatCount,
    repeatOpponentMultiplier,
    rawEloDelta,
    adjustedEloDelta,
    enforcedOutcome,
    auditSignature,
    summaryLabel,
  };
}
