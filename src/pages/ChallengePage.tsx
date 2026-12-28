/**
 * Défi par lien (/defi/CODE) : présentation, 5 questions, résultat à partager.
 * Ouvert à tous, sans compte. L'auteur joue en premier, ses amis jouent les mêmes questions.
 */
import 'katex/dist/katex.min.css';
import React, { useCallback, useEffect, useRef, useState } from 'react';
import { useLocation, useNavigate, useParams } from 'react-router-dom';
import { ArrowRight, Home, Loader2, RotateCcw } from 'lucide-react';
import { AnswerFeedback, AnswerOptions, AnswerReview, DuelScoreboard, QuestionTimer, ResultHero, type AnswerRecord } from '../components/BattleScreens';
import { ChallengeShare } from '../components/ChallengeShare';
import { Delaty } from '../components/Delaty';
import { SubjectArt } from '../components/SubjectArt';
import { MathText } from '../components/MathText';
import { BottomSheet } from '../components/BottomSheet';
import { useAppState } from '../context/AppStateContext';
import {
  answerChallenge,
  fetchChallenge,
  startChallenge,
  type ChallengeError,
  type ChallengeRun,
  type ChallengeView,
} from '../data/challengeRepository';
import { findSubjectById, type QuizQuestion } from '../data/curriculum';
import { haptic } from '../lib/haptics';
import { publicOrigin } from '../lib/native';
import { challengeMessage, challengeUrl } from '../logic/challenge';
import { AcademicLevelRules, BattleMode, EloCalculator } from '../logic/elo';

const SECONDS = 15;

const ERRORS: Partial<Record<ChallengeError, { title: string; text: string }>> = {
  not_found: { title: 'Défi introuvable', text: 'Vérifie le code avec ton ami : il compte 6 lettres et chiffres.' },
  expired: { title: 'Ce défi est terminé', text: 'Un défi reste ouvert 14 jours. Lance le tien pour prendre ta revanche.' },
  full: { title: 'Ce défi est complet', text: '200 élèves l’ont déjà joué. Lance le tien.' },
};
const NETWORK = { title: 'Connexion perdue', text: 'Vérifie ton réseau, puis réessaie.' };

export const ChallengePage: React.FC = () => {
  const { code = '' } = useParams<{ code: string }>();
  const navigate = useNavigate();
  const location = useLocation();
  const { profile, authReady, isOnlineAccount, recordBattleResult, setSelectedSubjectId } = useAppState();

  const [view, setView] = useState<ChallengeView | null>(null);
  const [error, setError] = useState<ChallengeError | null>(null);
  const [run, setRun] = useState<ChallengeRun | null>(null);
  const [starting, setStarting] = useState(false);
  const [name, setName] = useState(() => (profile?.name && profile.name !== 'Élève' ? profile.name.split(' ')[0] : ''));

  const load = useCallback(async () => {
    const res = await fetchChallenge(code);
    if (res.ok) {
      setView(res.data);
      setError(null);
    } else setError(res.error);
    return res;
  }, [code]);

  const begin = useCallback(async () => {
    setStarting(true);
    setError(null);
    const res = await startChallenge(code, name);
    setStarting(false);
    if (res.ok) setRun(res.data);
    else setError(res.error);
  }, [code, name]);

  // Arrivée depuis « Jouer mes 5 questions » : l'auteur joue sans écran intermédiaire.
  const autoplay = useRef(Boolean((location.state as { autoplay?: boolean } | null)?.autoplay));
  useEffect(() => {
    if (!authReady) return;
    void load().then((res) => {
      if (autoplay.current && res.ok && res.data.mine && !res.data.mine.finished) {
        autoplay.current = false;
        void begin();
      }
    });
    // `begin` change à chaque lettre du prénom : seul le chargement doit relancer cet effet.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [authReady, load]);

  // De retour de WhatsApp : les scores des amis ont pu arriver.
  const finished = Boolean(view?.mine?.finished) && !run;
  useEffect(() => {
    if (!finished) return;
    const onVisible = () => document.visibilityState === 'visible' && void load();
    document.addEventListener('visibilitychange', onVisible);
    return () => document.removeEventListener('visibilitychange', onVisible);
  }, [finished, load]);

  const [history, setHistory] = useState<AnswerRecord[]>([]);
  const onDone = async (score: number, answers: AnswerRecord[]) => {
    if (view) {
      // Compte pour la journée et l'XP d'entraînement, jamais pour l'Elo.
      recordBattleResult({
        subjectId: view.subjectId,
        mode: BattleMode.solo,
        opponentName: view.mine?.isCreator ? 'Mon défi' : `Défi de ${view.creatorName}`,
        opponentElo: profile?.elo ?? EloCalculator.initialElo,
        playerScore: score,
        opponentScore: 0,
        totalQuestions: view.total,
      });
      setView({ ...view, mine: { isCreator: view.mine?.isCreator ?? false, score, finished: true } });
    }
    setHistory(answers);
    setRun(null);
    window.scrollTo(0, 0);
    await load();
  };

  const launchMine = () => {
    haptic('medium');
    if (view) setSelectedSubjectId(findSubjectById(view.subjectId).id);
    navigate(isOnlineAccount ? '/?defi=1' : `/sign-in?mode=signup&next=${encodeURIComponent('/?defi=1')}`);
  };

  if (run && view) return <ChallengeQuiz view={view} run={run} onDone={onDone} onQuit={() => navigate('/')} />;

  if (error && (error !== 'network' || !view)) {
    const copy = ERRORS[error] ?? NETWORK;
    return (
      <div className="min-h-[80dvh] flex flex-col items-center justify-center text-center gap-5">
        <Delaty size={160} pose="cherche" />
        <div className="space-y-2">
          <h1 className="font-display font-extrabold text-3xl">{copy.title}</h1>
          <p className="text-muted max-w-xs mx-auto">{copy.text}</p>
        </div>
        {error === 'network' ? (
          <button type="button" onClick={() => void load()} className="nb-btn nb-btn-primary px-8">
            <RotateCcw className="w-4 h-4" /> Réessayer
          </button>
        ) : (
          <button type="button" onClick={launchMine} className="nb-btn nb-btn-primary px-8">Lancer mon défi</button>
        )}
        <button type="button" onClick={() => navigate('/')} className="font-bold text-brand h-11 cursor-pointer">
          Aller à l’accueil
        </button>
      </div>
    );
  }

  if (!view || (starting && autoplay.current)) {
    return (
      <div className="min-h-[80dvh] flex items-center justify-center" aria-label="Chargement du défi">
        <Loader2 className="w-8 h-8 animate-spin text-brand" />
      </div>
    );
  }

  const subject = findSubjectById(view.subjectId);
  if (view.mine?.finished) {
    return <ChallengeResult view={view} history={history} onLaunchMine={launchMine} onHome={() => navigate('/')} />;
  }

  const isCreator = Boolean(view.mine?.isCreator);
  const needsName = !isOnlineAccount && !view.mine;
  return (
    <div className="min-h-[85dvh] flex flex-col justify-center gap-6">
      <div className="text-center space-y-3">
        <div className="relative mx-auto w-48 h-44 flex items-center justify-center">
          <span className="absolute w-40 h-40 rounded-full bg-lemon" />
          <Delaty size={184} pose="defie" className="relative nb-pop" />
        </div>
        <span className="inline-flex items-center gap-2 pl-2 pr-4 h-11 rounded-full bg-white font-bold text-sm">
          <SubjectArt subjectId={subject.id} size={32} />
          {subject.shortName} · {AcademicLevelRules.formatLevelName(view.levelId)}
        </span>
        <h1 className="font-display font-extrabold text-4xl leading-tight">
          {isCreator ? 'À toi de jouer d’abord' : `${view.creatorName} te défie`}
        </h1>
        <p className="text-muted max-w-xs mx-auto">
          {isCreator
            ? 'Réponds à tes 5 questions, puis envoie le lien à tes amis.'
            : view.creatorScore !== null
            ? `Score à battre : ${view.creatorScore}/${view.total}. Les mêmes questions, ${SECONDS} secondes chacune.`
            : `${view.total} questions, ${SECONDS} secondes chacune. Les mêmes pour vous deux.`}
        </p>
      </div>

      <form
        onSubmit={(e) => {
          e.preventDefault();
          haptic('medium');
          void begin();
        }}
        className="bg-white rounded-3xl p-5 space-y-4"
      >
        {needsName && (
          <label className="block space-y-1.5">
            <span className="font-semibold text-sm">Ton prénom</span>
            <input
              value={name}
              onChange={(e) => setName(e.target.value)}
              maxLength={24}
              required
              autoComplete="given-name"
              placeholder="Ex. Awa"
              className="w-full h-14 px-4 bg-paper border-2 border-paper rounded-2xl text-base outline-none focus:border-brand focus:bg-white"
            />
            <span className="block text-sm text-muted">Prénom ou pseudo : toute personne qui a le lien le verra, avec ton score.</span>
          </label>
        )}
        <button type="submit" disabled={starting || (needsName && !name.trim())} className="nb-btn nb-btn-primary w-full">
          {starting ? <Loader2 className="w-5 h-5 animate-spin" /> : <ArrowRight className="w-5 h-5" />}
          {view.mine ? 'Continuer' : 'Relever le défi'}
        </button>
        {error && <p role="alert" className="text-sm text-coral-ink text-center">{NETWORK.text}</p>}
        {!isOnlineAccount && <p className="text-sm text-muted text-center">Gratuit, sans créer de compte.</p>}
      </form>
    </div>
  );
};

// ---------------------------------------------------------------------------
// Les 5 questions
// ---------------------------------------------------------------------------

function ChallengeQuiz({
  view,
  run,
  onDone,
  onQuit,
}: {
  view: ChallengeView;
  run: ChallengeRun;
  onDone: (score: number, answers: AnswerRecord[]) => void;
  onQuit: () => void;
}) {
  const { profile } = useAppState();
  const [index, setIndex] = useState(run.answered);
  const [score, setScore] = useState(run.score);
  const [rivalScore, setRivalScore] = useState(run.rivalScore);
  const [secondsLeft, setSecondsLeft] = useState(SECONDS);
  const [selected, setSelected] = useState<number | null>(null);
  const [revealed, setRevealed] = useState<QuizQuestion | null>(null);
  const [pending, setPending] = useState(false);
  /** Réponse choisie mais pas arrivée au serveur : à renvoyer telle quelle. */
  const [unsent, setUnsent] = useState<number | null>(null);
  const [history, setHistory] = useState<AnswerRecord[]>([]);
  const [quitOpen, setQuitOpen] = useState(false);

  const total = run.questions.length;
  const question = revealed ?? run.questions[index];
  const answered = selected !== null;

  const submit = useCallback(
    async (choice: number) => {
      setPending(true);
      setUnsent(null);
      const res = await answerChallenge(run.attemptId, index, choice);
      setPending(false);
      if (!res.ok) {
        setUnsent(choice);
        return;
      }
      const v = res.data;
      const full = { ...run.questions[index], correctIndex: v.correctIndex, explanation: v.explanation };
      haptic(v.isCorrect ? 'medium' : 'light');
      setRevealed(full);
      setSelected(v.selectedIndex);
      setScore(v.score);
      if (v.rivalCorrect) setRivalScore((s) => s + 1);
      setHistory((h) => [...h, { question: full, chosenIndex: v.selectedIndex, correct: v.isCorrect }]);
    },
    [run, index]
  );

  useEffect(() => {
    if (answered || pending || unsent !== null) return;
    if (secondsLeft <= 0) {
      void submit(-1);
      return;
    }
    const timer = setTimeout(() => setSecondsLeft((s) => s - 1), 1000);
    return () => clearTimeout(timer);
  }, [answered, pending, unsent, secondsLeft, submit]);

  const next = () => {
    if (index + 1 >= total) {
      onDone(score, history);
      return;
    }
    setIndex(index + 1);
    setSelected(null);
    setRevealed(null);
    setSecondsLeft(SECONDS);
  };

  if (!question) return null;
  return (
    <div className="max-w-3xl mx-auto space-y-4 select-none">
      <DuelScoreboard
        isSolo={run.isCreator}
        isOnline={false}
        player={{ name: profile?.name ?? 'Toi', elo: profile?.elo ?? EloCalculator.initialElo, score, avatarUrl: profile?.avatarUrl }}
        opponent={{
          name: view.creatorName,
          elo: EloCalculator.initialElo,
          score: rivalScore,
          status: view.creatorScore === null ? 'N’a pas fini' : `A fait ${view.creatorScore}/${total}`,
        }}
        answers={history}
        currentIndex={index}
        total={total}
        onQuit={() => setQuitOpen(true)}
      />

      <section aria-label={`Question ${index + 1} sur ${total}`} className="bg-white rounded-3xl overflow-hidden">
        <div className="px-4 sm:px-6 pt-4 space-y-3.5">
          <div className="flex items-center justify-between text-sm">
            <span className="px-3 py-1 rounded-full bg-brand-soft font-bold text-brand-dark">
              {findSubjectById(view.subjectId).shortName}
            </span>
            <span className="text-muted">Question {index + 1} sur {total}</span>
          </div>
          <QuestionTimer secondsLeft={secondsLeft} total={SECONDS} frozen={answered || pending || unsent !== null} />
        </div>
        <div className="p-4 sm:p-6 space-y-4">
          <div role="heading" aria-level={1} className="font-display text-xl sm:text-2xl font-semibold leading-snug">
            <MathText text={question.prompt} />
          </div>
          <AnswerOptions
            question={question}
            selected={selected}
            pending={pending || unsent !== null}
            onSelect={(i) => {
              haptic('light');
              void submit(i);
            }}
          />
        </div>

        {unsent !== null && (
          <div role="alert" className="px-4 sm:px-6 pb-5 space-y-3">
            <p className="text-sm font-semibold text-coral-ink">Ta réponse n’est pas partie. Vérifie ton réseau : le chrono est arrêté.</p>
            <button type="button" onClick={() => void submit(unsent)} className="nb-btn nb-btn-ink w-full">
              <RotateCcw className="w-4 h-4" /> Renvoyer ma réponse
            </button>
          </div>
        )}

        {answered && revealed && (
          <AnswerFeedback
            question={revealed}
            chosenIndex={selected}
            isCorrect={selected === revealed.correctIndex}
            action={
              <button type="button" data-testid="battle-next-button" onClick={next} className="nb-btn nb-btn-ink w-full sm:w-auto">
                {index + 1 >= total ? 'Voir le résultat' : 'Question suivante'} <ArrowRight className="w-4 h-4" />
              </button>
            }
          />
        )}
      </section>

      <BottomSheet isOpen={quitOpen} onClose={() => setQuitOpen(false)} title="Faire une pause ?">
        <div className="space-y-4">
          <p className="text-muted">Tes réponses sont gardées. Rouvre le lien pour reprendre à la question où tu en es.</p>
          <button type="button" onClick={() => setQuitOpen(false)} className="nb-btn nb-btn-primary w-full">Continuer à jouer</button>
          <button type="button" onClick={onQuit} className="w-full h-12 rounded-2xl font-bold text-muted cursor-pointer">Quitter</button>
        </div>
      </BottomSheet>
    </div>
  );
}

// ---------------------------------------------------------------------------
// Résultat et partage
// ---------------------------------------------------------------------------

function ChallengeResult({
  view,
  history,
  onLaunchMine,
  onHome,
}: {
  view: ChallengeView;
  history: AnswerRecord[];
  onLaunchMine: () => void;
  onHome: () => void;
}) {
  const { isOnlineAccount } = useAppState();
  const subject = findSubjectById(view.subjectId);
  const score = view.mine?.score ?? 0;
  const isCreator = Boolean(view.mine?.isCreator);
  const rival = !isCreator && view.creatorScore !== null ? { name: view.creatorName, score: view.creatorScore } : undefined;
  const friends = view.players.filter((p) => !p.isCreator);
  const url = challengeUrl(publicOrigin(), view.code);

  const title = !rival
    ? `${score}/${view.total}`
    : score > rival.score
    ? 'Gagné'
    : score < rival.score
    ? 'Perdu'
    : 'Égalité';
  const line = isCreator
    ? friends.length === 0
      ? 'Ton défi est prêt. Envoie-le : tes amis auront les mêmes questions.'
      : `${friends.length} ami${friends.length > 1 ? 's ont' : ' a'} relevé ton défi.`
    : rival
    ? `${score} pour toi, ${rival.score} pour ${rival.name}.`
    : `${view.creatorName} n’a pas encore fini ses questions.`;

  return (
    <div className="max-w-xl mx-auto space-y-4 pb-4 nb-rise">
      <ResultHero
        kind={!rival ? (score >= 4 ? 'win' : 'solo') : score > rival.score ? 'win' : score < rival.score ? 'loss' : 'draw'}
        label="Résultat du défi"
        eyebrow={`${isCreator ? 'Ton défi' : `Défi de ${view.creatorName}`} · ${subject.shortName}`}
        title={title}
      >
        <p className="opacity-90 max-w-xs mx-auto">{line}</p>
      </ResultHero>

      {!isCreator && (
        <button type="button" onClick={onLaunchMine} className="nb-btn nb-btn-lemon w-full">
          {isOnlineAccount ? 'Lancer mon défi' : 'Créer mon compte et lancer mon défi'}
        </button>
      )}

      <section aria-label="Envoyer le défi" className="nb-card p-5 space-y-3">
        <div className="flex items-baseline justify-between gap-3">
          <h2 className="font-display font-extrabold text-xl">{isCreator ? 'Envoie ton défi' : 'Fais jouer un ami'}</h2>
          <span className="font-mono text-sm text-muted select-text">{view.code}</span>
        </div>
        <ChallengeShare url={url} message={challengeMessage({ subject: subject.shortName, score, total: view.total, url, rival })} />
      </section>

      {view.players.length > 1 && (
        <section aria-label="Scores du défi" className="nb-card p-5 space-y-3">
          <h2 className="font-display font-extrabold text-xl">Les scores</h2>
          <ol className="space-y-2">
            {view.players.map((p, i) => (
              <li key={i} className={`flex items-center gap-3 px-4 h-12 rounded-2xl ${p.isMe ? 'bg-brand-soft font-bold' : 'bg-paper'}`}>
                <span className="font-mono text-sm text-muted w-5">{i + 1}</span>
                <span className="flex-1 truncate">{p.isMe ? 'Toi' : p.name}</span>
                <span className="font-mono">{p.score}/{view.total}</span>
              </li>
            ))}
          </ol>
        </section>
      )}

      {history.length > 0 && <AnswerReview answers={history} />}

      <button type="button" onClick={onHome} className="nb-btn nb-btn-ghost w-full">
        <Home className="w-4 h-4" /> Accueil
      </button>
    </div>
  );
}
