/**
 * Éléments d'écran du quiz et des résultats : tableau de score, chrono,
 * correction immédiate et revue des réponses.
 */
import React, { useState } from 'react';
import { Link } from 'react-router-dom';
import { BookOpen, CheckCircle2, ChevronDown, MinusCircle, Wifi, X, XCircle } from 'lucide-react';
import type { QuizQuestion } from '../data/curriculum';
import { EloCalculator } from '../logic/elo';
import { Delaty, type DelatyPose } from './Delaty';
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
              ? 'w-5 bg-ok'
              : state === 'wrong'
              ? 'w-5 bg-coral-ink'
              : state === 'current'
              ? 'w-7 bg-ink'
              : 'w-5 bg-line'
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

export function AnswerOptions({
  question,
  selected,
  pending,
  onSelect,
}: {
  question: QuizQuestion;
  /** `null` tant que l'élève n'a pas répondu, -1 si le temps est écoulé. */
  selected: number | null;
  pending: boolean;
  onSelect: (index: number, isTrustedEvent: boolean) => void;
}) {
  const answered = selected !== null;
  return (
    <div className="space-y-2.5">
      {question.options.map((text, idx) => {
        const isSelected = selected === idx;
        const isRight = question.correctIndex === idx;
        const tone = !answered
          ? 'bg-paper border-paper text-ink hover:border-brand/30 active:scale-[0.98]'
          : isRight
          ? 'bg-ok/10 border-ok text-ok font-semibold nb-pop'
          : isSelected
          ? 'bg-coral/15 border-coral-ink text-coral-ink'
          : 'bg-paper border-paper text-muted opacity-70';
        return (
          <button
            key={`${question.id}-${idx}`}
            type="button"
            data-testid={`battle-option-${idx}`}
            disabled={answered || pending}
            aria-busy={pending && !answered ? true : undefined}
            onClick={(e) => onSelect(idx, e.nativeEvent.isTrusted)}
            className={`w-full min-h-[60px] flex items-center gap-3.5 px-4 py-3 rounded-[18px] border-2 text-left text-base font-medium transition-all cursor-pointer disabled:cursor-default ${tone}`}
          >
            <span className="w-8 h-8 rounded-full bg-white font-display text-sm font-extrabold text-muted flex items-center justify-center shrink-0">
              {String.fromCharCode(65 + idx)}
            </span>
            <span className="flex-1">
              <MathText text={text} />
            </span>
            {answered && isRight && <CheckCircle2 className="w-5 h-5 text-ok shrink-0" />}
            {answered && isSelected && !isRight && <XCircle className="w-5 h-5 text-coral-ink shrink-0" />}
          </button>
        );
      })}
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
    ? { box: 'bg-ok/10 border-ok/30', title: 'text-ok' }
    : { box: 'bg-coral/15 border-coral-ink/30', title: 'text-coral-ink' };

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
          <div className="text-sm text-ink">
            {correctText !== undefined ? (
              <>
                La bonne réponse était : <strong><MathText text={correctText} /></strong>
              </>
            ) : (
              <span className="text-muted">Correction indisponible pour cette question.</span>
            )}
          </div>
        )}
        {explanation && (
          <div className="text-xs sm:text-sm text-muted leading-relaxed">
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

export type ResultKind = 'win' | 'loss' | 'draw' | 'solo';

const RESULT_LOOK: Record<ResultKind, { box: string; title: string; pose: DelatyPose }> = {
  win: { box: 'bg-ink text-white', title: 'text-lemon', pose: 'gagne' },
  loss: { box: 'bg-coral-soft text-ink', title: '', pose: 'perd' },
  draw: { box: 'bg-brand-soft text-ink', title: '', pose: 'defie' },
  solo: { box: 'bg-brand-soft text-ink', title: '', pose: 'lit' },
};

/** En-tête du résultat : Delaty réagit comme un copain, dans la victoire comme dans la défaite. */
export function ResultHero({
  kind,
  label,
  eyebrow,
  title,
  children,
}: {
  kind: ResultKind;
  label: string;
  eyebrow: string;
  title: string;
  children: React.ReactNode;
}) {
  const look = RESULT_LOOK[kind];
  return (
    <section aria-label={label} className={`relative rounded-[32px] mt-16 px-6 pt-[108px] pb-6 text-center space-y-3 ${look.box}`}>
      <div className="absolute inset-x-0 -top-16 flex justify-center">
        <span className="nb-pop"><Delaty size={172} pose={look.pose} /></span>
      </div>
      <div className="text-sm opacity-75">{eyebrow}</div>
      <h1 className={`font-display text-6xl font-extrabold leading-none nb-pop ${look.title}`}>{title}</h1>
      {children}
    </section>
  );
}

function AnswerRow({ tone, label, text }: { tone: 'ok' | 'bad'; label: string; text: React.ReactNode }) {
  const ok = tone === 'ok';
  return (
    <div className={`flex items-start gap-2.5 p-3 rounded-2xl ${ok ? 'bg-ok-soft' : 'bg-coral-soft'}`}>
      {ok ? (
        <CheckCircle2 className="w-5 h-5 text-ok shrink-0 mt-px" aria-hidden />
      ) : (
        <XCircle className="w-5 h-5 text-coral-ink shrink-0 mt-px" aria-hidden />
      )}
      <div className="min-w-0 text-[15px] leading-snug">
        <span className={`block text-xs font-bold ${ok ? 'text-ok' : 'text-coral-ink'}`}>{label}</span>
        <span className="text-ink font-semibold">{text}</span>
      </div>
    </div>
  );
}

function AnswerReviewItem({ item, index }: { item: AnswerRecord; index: number }) {
  const { question, chosenIndex, correct } = item;
  const [open, setOpen] = useState(!correct);
  const chosenText = chosenIndex >= 0 ? question.options[chosenIndex] : undefined;
  const correctText = question.options[question.correctIndex];
  const explanation = usefulExplanation(question.explanation);

  return (
    <li className="p-4 rounded-[22px] bg-white space-y-3 nb-rise">
      <div className="flex items-start gap-3">
        <span
          className={`w-8 h-8 rounded-full shrink-0 inline-flex items-center justify-center font-mono text-sm font-bold ${
            correct ? 'bg-ok-soft text-ok' : 'bg-coral-soft text-coral-ink'
          }`}
          aria-label={`Question ${index + 1}, ${correct ? 'juste' : 'à revoir'}`}
        >
          {index + 1}
        </span>
        <div className="text-[15px] font-semibold text-ink leading-snug min-w-0 flex-1 pt-1">
          <MathText text={question.prompt} />
        </div>
      </div>

      <div className="space-y-2">
        {correct ? (
          <AnswerRow tone="ok" label="Ta réponse, juste" text={chosenText !== undefined ? <MathText text={chosenText} /> : ''} />
        ) : (
          <>
            <AnswerRow
              tone="bad"
              label={chosenText !== undefined ? 'Ta réponse' : 'Temps écoulé'}
              text={chosenText !== undefined ? <MathText text={chosenText} /> : 'Pas de réponse'}
            />
            {correctText !== undefined && (
              <AnswerRow tone="ok" label="Bonne réponse" text={<MathText text={correctText} />} />
            )}
          </>
        )}
      </div>

      {explanation && (
        <div>
          <button
            type="button"
            onClick={() => setOpen((v) => !v)}
            aria-expanded={open}
            className="min-h-11 inline-flex items-center gap-1.5 text-sm font-bold text-brand cursor-pointer"
          >
            {open ? 'Masquer l’explication' : 'Voir l’explication'}
            <ChevronDown className={`w-4 h-4 transition-transform ${open ? 'rotate-180' : ''}`} aria-hidden />
          </button>
          {open && (
            <div className="p-3.5 rounded-2xl bg-paper text-[15px] text-ink leading-relaxed">
              <MathText text={explanation} />
            </div>
          )}
        </div>
      )}

      {!correct && question.courseSlug && (
        <Link
          to={`/courses/${question.courseSlug}`}
          className="min-h-11 w-full flex items-center gap-1.5 text-sm font-bold text-ink cursor-pointer"
        >
          <BookOpen className="w-4 h-4 shrink-0" aria-hidden />
          <span className="whitespace-nowrap">Revoir le chapitre</span>
          {question.chapterRef ? <span className="min-w-0 font-medium text-muted truncate">· {question.chapterRef}</span> : null}
        </Link>
      )}
    </li>
  );
}

export function AnswerReview({ answers }: { answers: AnswerRecord[] }) {
  const mistakes = answers.filter((a) => !a.correct).length;
  const [onlyMistakes, setOnlyMistakes] = useState(mistakes > 0);
  const shown = answers
    .map((item, index) => ({ item, index }))
    .filter(({ item }) => !onlyMistakes || !item.correct);
  const tab = (on: boolean) =>
    `h-10 px-4 rounded-full text-sm cursor-pointer transition-colors ${on ? 'bg-ink text-white font-bold' : 'bg-white text-ink font-semibold'}`;

  return (
    <section aria-label="Correction" className="space-y-3 pt-2">
      <div className="space-y-1">
        <h2 className="font-display font-extrabold text-xl text-ink">Ta correction</h2>
        <p className="text-sm text-muted">
          {mistakes === 0
            ? 'Sans faute. Rien à revoir cette fois.'
            : `${answers.length - mistakes} juste${answers.length - mistakes > 1 ? 's' : ''} sur ${answers.length}. Lis les explications : c’est là que tu progresses.`}
        </p>
      </div>
      {mistakes > 0 && (
        <div className="flex gap-2" role="group" aria-label="Filtrer la correction">
          <button type="button" aria-pressed={onlyMistakes} onClick={() => setOnlyMistakes(true)} className={tab(onlyMistakes)}>
            À revoir ({mistakes})
          </button>
          <button type="button" aria-pressed={!onlyMistakes} onClick={() => setOnlyMistakes(false)} className={tab(!onlyMistakes)}>
            Tout ({answers.length})
          </button>
        </div>
      )}
      <ol className="space-y-2.5">
        {shown.map(({ item, index }) => (
          <AnswerReviewItem key={`${item.question.id}-${index}`} item={item} index={index} />
        ))}
      </ol>
    </section>
  );
}
