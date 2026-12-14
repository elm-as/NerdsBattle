/**
 * Éléments d'écran du quiz et des résultats : tableau de score, chrono,
 * correction immédiate et revue des réponses.
 */
import React, { useState } from 'react';
import { CheckCircle2, ChevronDown, MinusCircle, Wifi, X, XCircle } from 'lucide-react';
import type { QuizQuestion } from '../data/curriculum';
import { EloCalculator } from '../logic/elo';
import { MathText } from './MathText';
import { RankCrest } from './RankCrest';
import { StudentAvatar } from './StudentAvatar';

export interface AnswerRecord {
  question: QuizQuestion;
  chosenIndex: number;
  correct: boolean;
}

/** Explications génériques qui n'apprennent rien à l'élève : on ne les affiche pas. */
const GENERIC_EXPLANATIONS = [/^question issue du programme officiel\.?$/i];

export function usefulExplanation(text: string | undefined): string {
  const clean = (text ?? '').trim();
  return GENERIC_EXPLANATIONS.some((re) => re.test(clean)) ? '' : clean;
}

// ---------------------------------------------------------------------------
// Pendant le quiz
// ---------------------------------------------------------------------------

type DotState = 'right' | 'wrong' | 'current' | 'todo';

function ProgressDots({ states, label }: { states: DotState[]; label: string }) {
  return (
    <ol className="flex items-center gap-1" aria-label={label}>
      {states.map((state, i) => (
        <li
          key={i}
          aria-label={`Question ${i + 1} : ${
            state === 'right' ? 'juste' : state === 'wrong' ? 'fausse' : state === 'current' ? 'en cours' : 'à venir'
          }`}
          className={`h-1.5 rounded-full transition-all ${
            state === 'right'
              ? 'w-5 bg-[#13895A]'
              : state === 'wrong'
              ? 'w-5 bg-[#DC2626]'
              : state === 'current'
              ? 'w-7 bg-[#17142A]'
              : 'w-5 bg-[#E6E4EE]'
          }`}
        />
      ))}
    </ol>
  );
}

export interface DuelScoreboardProps {
  isSolo: boolean;
  isOnline: boolean;
  player: { name: string; elo: number; score: number; avatarUrl?: string };
  opponent: { name: string; elo: number; score: number; status: string };
  answers: AnswerRecord[];
  currentIndex: number;
  total: number;
  onQuit: () => void;
}

export function DuelScoreboard({
  isSolo,
  isOnline,
  player,
  opponent,
  answers,
  currentIndex,
  total,
  onQuit,
}: DuelScoreboardProps) {
  const dots: DotState[] = Array.from({ length: total }, (_, i) =>
    i < answers.length ? (answers[i].correct ? 'right' : 'wrong') : i === currentIndex ? 'current' : 'todo'
  );
  const segColor: Record<DotState, string> = {
    right: 'bg-ok',
    wrong: 'bg-coral',
    current: 'bg-ink',
    todo: 'bg-line',
  };

  return (
    <section aria-label="Score du duel" className="space-y-3">
      <div className="flex items-center gap-3">
        <button
          type="button"
          onClick={onQuit}
          aria-label="Quitter la partie"
          className="w-11 h-11 shrink-0 rounded-full bg-white flex items-center justify-center text-muted hover:text-coral-ink cursor-pointer"
        >
          <X className="w-5 h-5" />
        </button>
        <div className="flex-1 flex gap-1.5" role="img" aria-label={`Question ${Math.min(currentIndex + 1, total)} sur ${total}`}>
          {dots.map((d, i) => (
            <span key={i} className={`h-2 flex-1 rounded-full transition-colors ${segColor[d]}`} />
          ))}
        </div>
        {isSolo && (
          <span className="shrink-0 h-11 px-4 rounded-full bg-white inline-flex items-center font-display font-extrabold tabular-nums">
            {player.score}
            <span className="text-muted font-bold">/{total}</span>
          </span>
        )}
      </div>

      {!isSolo && (
        <div className="bg-white rounded-3xl px-4 py-3 flex items-center gap-2">
          <div className="flex items-center gap-2.5 min-w-0 flex-1 basis-0">
            <StudentAvatar name={player.name} avatarUrl={player.avatarUrl} size={40} />
            <div className="min-w-0">
              <div className="font-bold truncate leading-tight">Toi</div>
              <div className="text-sm text-muted tabular-nums truncate">{player.elo} Elo</div>
            </div>
          </div>
          <div className="shrink-0 font-display font-extrabold text-3xl tabular-nums leading-none px-2">
            <span className="text-brand">{player.score}</span>
            <span className="text-line mx-1.5">:</span>
            <span>{opponent.score}</span>
          </div>
          <div className="flex items-center justify-end gap-2.5 min-w-0 flex-1 basis-0">
            <div className="min-w-0 text-right">
              <div className="font-bold truncate leading-tight">{opponent.name}</div>
              <div className="text-sm text-muted truncate flex items-center justify-end gap-1">
                {isOnline && <Wifi className="w-3.5 h-3.5 text-brand shrink-0" aria-label="Duel en ligne" />}
                <span className="truncate">{opponent.status}</span>
              </div>
            </div>
            <RankCrest elo={opponent.elo} size={36} />
          </div>
        </div>
      )}
    </section>
  );
}

export function QuestionTimer({
  secondsLeft,
  total,
  frozen,
}: {
  secondsLeft: number;
  total: number;
  frozen: boolean;
}) {
  const ratio = Math.max(0, Math.min(1, secondsLeft / total));
  const urgent = secondsLeft <= 5 && !frozen;
  return (
    <div className="flex items-center gap-3" role="timer" aria-label={`${secondsLeft} secondes restantes`}>
      <div className="flex-1 h-2.5 rounded-full bg-paper overflow-hidden">
        <div
          className={`h-full rounded-full transition-[width] duration-1000 ease-linear ${
            frozen ? 'bg-muted' : urgent ? 'bg-coral' : 'bg-brand'
          }`}
          style={{ width: `${ratio * 100}%` }}
        />
      </div>
      <span
        className={`font-display font-extrabold tabular-nums w-10 text-right ${
          urgent ? 'text-coral-ink animate-pulse' : 'text-ink'
        }`}
      >
        {secondsLeft}s
      </span>
    </div>
  );
}

export function AnswerFeedback({
  question,
  chosenIndex,
  isCorrect,
  action,
}: {
  question: QuizQuestion;
  chosenIndex: number | null;
  isCorrect: boolean;
  action: React.ReactNode;
}) {
  const timedOut = chosenIndex === -1;
  const correctText = question.options[question.correctIndex];
  const explanation = usefulExplanation(question.explanation);
  const tone = isCorrect
    ? { box: 'bg-[#E3F6EC] border-[#13895A]/30', title: 'text-[#0B5E3D]' }
    : { box: 'bg-[#FEF2F2] border-[#DC2626]/30', title: 'text-[#B91C1C]' };

  return (
    <div className={`px-4 sm:px-6 py-4 border-t ${tone.box} space-y-3`} aria-live="polite">
      <div className="space-y-1.5">
        <div className={`flex items-center gap-1.5 font-display font-extrabold text-sm ${tone.title}`}>
          {isCorrect ? (
            <CheckCircle2 className="w-4.5 h-4.5" aria-hidden />
          ) : timedOut ? (
            <MinusCircle className="w-4.5 h-4.5" aria-hidden />
          ) : (
            <XCircle className="w-4.5 h-4.5" aria-hidden />
          )}
          {isCorrect ? 'Bonne réponse ! +1 point' : timedOut ? 'Temps écoulé' : 'Pas tout à fait'}
        </div>
        {!isCorrect && (
          <div className="text-sm text-[#17142A]">
            {correctText !== undefined ? (
              <>
                La bonne réponse était : <strong><MathText text={correctText} /></strong>
              </>
            ) : (
              <span className="text-[#6A6680]">Correction indisponible pour cette question.</span>
            )}
          </div>
        )}
        {explanation && (
          <div className="text-xs sm:text-sm text-[#4A4660] leading-relaxed">
            <MathText text={explanation} />
          </div>
        )}
      </div>
      {action}
    </div>
  );
}

// ---------------------------------------------------------------------------
// Après le quiz
// ---------------------------------------------------------------------------

function AnswerReviewItem({ item, index }: { item: AnswerRecord; index: number }) {
  const [open, setOpen] = useState(false);
  const { question, chosenIndex, correct } = item;
  const chosenText = chosenIndex >= 0 ? question.options[chosenIndex] : undefined;
  const correctText = question.options[question.correctIndex];
  const explanation = usefulExplanation(question.explanation);

  return (
    <li className="p-3 sm:p-3.5 bg-white space-y-2">
      <div className="flex items-start gap-2.5">
        <span
          className={`w-6 h-6 rounded-lg shrink-0 inline-flex items-center justify-center font-mono text-[11px] font-bold ${
            correct ? 'bg-[#E3F6EC] text-[#0B5E3D]' : 'bg-[#FFE9E4] text-[#9A330A]'
          }`}
          aria-label={correct ? 'Juste' : 'Fausse'}
        >
          {index + 1}
        </span>
        <div className="text-sm font-semibold text-[#17142A] leading-snug min-w-0 flex-1">
          <MathText text={question.prompt} />
        </div>
      </div>

      <div className="pl-8.5 space-y-1 text-xs">
        <div className={correct ? 'text-[#0B5E3D]' : 'text-[#9A330A]'}>
          <span className="text-[#6A6680]">Ta réponse : </span>
          {chosenText !== undefined ? (
            <strong className={correct ? '' : 'line-through decoration-1'}>
              <MathText text={chosenText} />
            </strong>
          ) : (
            <strong>aucune (temps écoulé)</strong>
          )}
        </div>
        {!correct && correctText !== undefined && (
          <div className="text-[#0B5E3D]">
            <span className="text-[#6A6680]">Bonne réponse : </span>
            <strong>
              <MathText text={correctText} />
            </strong>
          </div>
        )}
        {explanation && (
          <>
            <button
              type="button"
              onClick={() => setOpen((v) => !v)}
              aria-expanded={open}
              className="inline-flex items-center gap-1 text-[11px] font-bold text-[#4A4660] hover:text-[#17142A] cursor-pointer pt-0.5"
            >
              {open ? 'Masquer l’explication' : 'Voir l’explication'}
              <ChevronDown className={`w-3.5 h-3.5 transition-transform ${open ? 'rotate-180' : ''}`} />
            </button>
            {open && (
              <div className="p-2.5 rounded-lg bg-[#F7F6FB] border border-[#E6E4EE] text-[#4A4660] leading-relaxed">
                <MathText text={explanation} />
              </div>
            )}
          </>
        )}
      </div>
    </li>
  );
}

export function AnswerReview({ answers }: { answers: AnswerRecord[] }) {
  const mistakes = answers.filter((a) => !a.correct).length;
  const [onlyMistakes, setOnlyMistakes] = useState(false);
  const shown = answers
    .map((item, index) => ({ item, index }))
    .filter(({ item }) => !onlyMistakes || !item.correct);

  return (
    <section aria-label="Correction" className="space-y-2.5">
      <div className="flex items-center justify-between gap-2">
        <h2 className="font-display font-extrabold text-sm text-[#17142A]">Correction</h2>
        <div className="inline-flex p-0.5 rounded-lg bg-[#ECEBF2] text-[11px] font-bold" role="group">
          <button
            type="button"
            aria-pressed={!onlyMistakes}
            onClick={() => setOnlyMistakes(false)}
            className={`px-2.5 py-1 rounded-md cursor-pointer ${!onlyMistakes ? 'bg-white text-[#17142A] shadow-sm' : 'text-[#6A6680]'}`}
          >
            Tout ({answers.length})
          </button>
          <button
            type="button"
            aria-pressed={onlyMistakes}
            disabled={mistakes === 0}
            onClick={() => setOnlyMistakes(true)}
            className={`px-2.5 py-1 rounded-md cursor-pointer disabled:cursor-default disabled:opacity-50 ${onlyMistakes ? 'bg-white text-[#17142A] shadow-sm' : 'text-[#6A6680]'}`}
          >
            Mes erreurs ({mistakes})
          </button>
        </div>
      </div>
      {mistakes === 0 && answers.length > 0 && (
        <p className="text-xs font-semibold text-[#5B3DF5]">Aucune erreur : sans faute !</p>
      )}
      <ol className="divide-y divide-[#E6E4EE] border border-[#E6E4EE] rounded-2xl overflow-hidden">
        {shown.map(({ item, index }) => (
          <AnswerReviewItem key={`${item.question.id}-${index}`} item={item} index={index} />
        ))}
      </ol>
    </section>
  );
}
