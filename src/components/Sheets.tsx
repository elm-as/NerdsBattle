/**
 * Modales en tiroir (bottom sheet) du nouveau design :
 * défier un ami, capsule du jour, objectif de série.
 */
import React, { useEffect, useState } from 'react';
import { createPortal } from 'react-dom';
import { useNavigate } from 'react-router-dom';
import { Check, Loader2, X } from 'lucide-react';
import { useAppState } from '../context/AppStateContext';
import { findSubjectById } from '../data/curriculum';
import { saveServerStreakGoal } from '../data/authRepository';
import { createChallenge, type ChallengeError } from '../data/challengeRepository';
import { parseChallengeCode } from '../logic/challenge';
import { haptic } from '../lib/haptics';
import {
  STREAK_GOALS,
  StreakGoal,
  readStreakGoal,
  saveStreakGoal,
} from '../logic/streakGoal';
import { CapsuleGem } from './CapsuleGem';
import type { CapsuleRarity, CapsuleReward } from '../data/progressRepository';

const RARITY_LOOK: Record<CapsuleRarity, { tag: string; text: string; cls: string; rays: boolean }> = {
  common: { tag: 'COMMUN', text: 'Ajoutés à ta progression.', cls: 'bg-ink-2 text-white', rays: false },
  uncommon: { tag: 'PEU COMMUN', text: 'Un peu plus que d’habitude.', cls: 'bg-brand-soft text-brand-dark', rays: false },
  rare: { tag: 'RARE · 1 CHANCE SUR 10', text: 'Belle pioche aujourd’hui.', cls: 'bg-lemon text-ink', rays: true },
  legendary: { tag: 'LÉGENDAIRE · 3 %', text: 'Ça n’arrive presque jamais.', cls: 'bg-coral text-white', rays: true },
};

// ---------------------------------------------------------------------------
// Tiroir commun
// ---------------------------------------------------------------------------

export const BottomSheet: React.FC<{
  isOpen: boolean;
  onClose: () => void;
  title: string;
  dark?: boolean;
  children: React.ReactNode;
}> = ({ isOpen, onClose, title, dark = false, children }) => {
  useEffect(() => {
    if (!isOpen) return;
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && onClose();
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [isOpen, onClose]);

  if (!isOpen) return null;
  return createPortal(
    <div className="fixed inset-0 z-50 flex items-end sm:items-center justify-center">
      <button
        type="button"
        aria-label="Fermer"
        onClick={onClose}
        className="absolute inset-0 bg-ink/50 nb-fade cursor-default"
      />
      <section
        role="dialog"
        aria-modal="true"
        aria-label={title}
        className={`relative w-full max-w-[480px] rounded-t-[32px] sm:rounded-[32px] px-5 pt-3 pb-7 nb-sheet ${
          dark ? 'bg-ink text-white' : 'bg-white text-ink'
        }`}
      >
        <span className={`block mx-auto w-10 h-1.5 rounded-full ${dark ? 'bg-white/20' : 'bg-line'}`} />
        <div className="flex items-center justify-between mt-3 mb-4">
          <h2 className="font-display font-extrabold text-2xl">{title}</h2>
          <button
            type="button"
            onClick={onClose}
            aria-label="Fermer"
            className={`w-11 h-11 rounded-full flex items-center justify-center cursor-pointer ${
              dark ? 'bg-white/10' : 'bg-paper'
            }`}
          >
            <X className="w-4 h-4" strokeWidth={2.4} />
          </button>
        </div>
        {children}
      </section>
    </div>,
    document.body
  );
};

// ---------------------------------------------------------------------------
// Défier un ami
// ---------------------------------------------------------------------------

const CREATE_ERRORS: Partial<Record<ChallengeError, string>> = {
  no_questions: 'Pas encore assez de questions dans cette matière. Choisis-en une autre.',
  too_many: 'Tu as déjà lancé 30 défis aujourd’hui. Reviens demain.',
  login_required: 'Ta session a expiré. Reconnecte-toi, puis relance ton défi.',
  banned: 'Ton compte est suspendu : tu ne peux pas lancer de défi.',
};

export const FriendRoomModal: React.FC<{
  isOpen: boolean;
  onClose: () => void;
  subjectId: string;
  friendName?: string;
}> = ({ isOpen, onClose, subjectId, friendName }) => {
  const navigate = useNavigate();
  const { isOnlineAccount, profile } = useAppState();
  const [joinCode, setJoinCode] = useState('');
  const [joinError, setJoinError] = useState<string | null>(null);
  const [createError, setCreateError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const subject = findSubjectById(subjectId);

  const create = async () => {
    haptic('medium');
    if (!isOnlineAccount) {
      onClose();
      navigate(`/sign-in?mode=signup&next=${encodeURIComponent('/?defi=1')}`);
      return;
    }
    setBusy(true);
    setCreateError(null);
    const res = await createChallenge(subject.id, profile?.levelId ?? 'terminale-c');
    setBusy(false);
    if (!res.ok) {
      setCreateError(CREATE_ERRORS[res.error] ?? 'Connexion perdue. Vérifie ton réseau, puis réessaie.');
      return;
    }
    onClose();
    navigate(`/defi/${res.data}`, { state: { autoplay: true } });
  };

  const join = (e: React.FormEvent) => {
    e.preventDefault();
    const code = parseChallengeCode(joinCode);
    if (!code) {
      setJoinError('Un code compte 6 lettres et chiffres, par exemple AWK472. Tu peux aussi coller le lien.');
      return;
    }
    haptic('medium');
    onClose();
    navigate(`/defi/${code}`);
  };

  return (
    <BottomSheet isOpen={isOpen} onClose={onClose} title={friendName ? `Défier ${friendName}` : 'Défier un ami'}>
      <div className="space-y-4">
        <ol className="rounded-3xl bg-paper p-5 space-y-3">
          {[
            `Tu réponds à 5 questions de ${subject.shortName}.`,
            'Tu envoies le lien sur WhatsApp.',
            'Ton ami joue les mêmes, quand il veut et sans compte.',
          ].map((step, i) => (
            <li key={step} className="flex gap-3">
              <span className="w-6 h-6 rounded-full bg-brand text-white text-xs font-bold flex items-center justify-center shrink-0">
                {i + 1}
              </span>
              {step}
            </li>
          ))}
        </ol>
        <button type="button" onClick={() => void create()} disabled={busy} className="nb-btn nb-btn-primary w-full">
          {busy && <Loader2 className="w-5 h-5 animate-spin" />}
          {isOnlineAccount ? 'Jouer mes 5 questions' : 'Créer mon compte pour défier'}
        </button>
        {createError && <p role="alert" className="text-sm text-coral-ink">{createError}</p>}

        <div className="flex items-center gap-3 text-sm text-muted">
          <span className="flex-1 h-px bg-line" /> ou relever un défi <span className="flex-1 h-px bg-line" />
        </div>
        <form onSubmit={join} className="space-y-1.5">
          <div className="flex gap-2.5">
            <input
              value={joinCode}
              onChange={(e) => {
                setJoinCode(e.target.value);
                setJoinError(null);
              }}
              placeholder="Code ou lien"
              aria-label="Code ou lien du défi"
              className="flex-1 min-w-0 h-14 rounded-[18px] border-2 border-line px-4 font-mono text-base outline-none focus:border-brand"
            />
            <button type="submit" className="nb-btn nb-btn-ink">Jouer</button>
          </div>
          {joinError && <p role="alert" className="text-sm text-coral-ink">{joinError}</p>}
        </form>
      </div>
    </BottomSheet>
  );
};

// ---------------------------------------------------------------------------
// Capsule du jour : inconnu, révélation une par une, célébration
// ---------------------------------------------------------------------------

export const RewardChestModal: React.FC<{ isOpen: boolean; onClose: () => void }> = ({
  isOpen,
  onClose,
}) => {
  const { retention, claimDailyChest } = useAppState();
  const navigate = useNavigate();
  const [step, setStep] = useState(0);
  const [reward, setReward] = useState<CapsuleReward | null>(null);
  const [busy, setBusy] = useState(false);
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    if (isOpen) {
      setStep(0);
      setFailed(false);
    }
  }, [isOpen]);

  const unlocked = retention.duelsToday >= 3;
  const claimed = retention.chestClaimedToday && step === 0 && !busy;
  const left = Math.max(0, 3 - retention.duelsToday);

  const open = async () => {
    if (busy) return;
    setBusy(true);
    setFailed(false);
    const got = await claimDailyChest();
    setBusy(false);
    if (!got) {
      setFailed(true);
      haptic('medium');
      return;
    }
    const special = got.rarity === 'rare' || got.rarity === 'legendary';
    haptic(special ? 'strong' : 'medium');
    setReward(got);
    setStep(1);
  };
  const next = () => {
    haptic('light');
    if (step < 2) setStep(step + 1);
    else onClose();
  };

  const look = RARITY_LOOK[reward?.rarity ?? 'common'];
  const slides = [
    { tag: look.tag, title: `${reward?.xp ?? 0} XP`, text: look.text, big: `+${reward?.xp ?? 0}`, cls: look.cls, rays: look.rays },
    { tag: 'BONUS', title: 'Un gel de série', text: 'Il protège un jour raté, automatiquement.', big: '+1', cls: 'bg-sky-soft text-sky-ink', rays: false },
  ];
  const slide = slides[Math.max(0, step - 1)];

  return (
    <BottomSheet isOpen={isOpen} onClose={onClose} title="Capsule du jour" dark>
      <div className="flex flex-col items-center text-center gap-5 pb-1">
        {step === 0 ? (
          <>
            <button
              type="button"
              onClick={unlocked && !claimed ? open : undefined}
              disabled={!unlocked || claimed || busy}
              aria-label={unlocked && !claimed ? 'Ouvrir la capsule' : 'Capsule verrouillée'}
              className={`${unlocked && !claimed ? 'nb-float cursor-pointer' : ''}`}
            >
              <CapsuleGem size={150} dimmed={!unlocked || claimed} />
            </button>
            <div className="space-y-1.5">
              <div className="font-display font-extrabold text-2xl">
                {busy
                  ? 'Ouverture…'
                  : failed
                  ? 'La capsule n’a pas pu s’ouvrir'
                  : claimed
                  ? 'Déjà ouverte aujourd’hui'
                  : unlocked
                  ? 'Touche le cristal'
                  : `Encore ${left} duel${left > 1 ? 's' : ''}`}
              </div>
              <p className="text-ink-muted text-sm max-w-xs">
                {failed
                  ? 'Vérifie ta connexion puis touche à nouveau le cristal. Rien n’est perdu.'
                  : claimed
                  ? 'Une nouvelle capsule t’attend demain après 3 duels.'
                  : unlocked
                  ? 'Ta journée est bouclée. Découvre ce qu’il y a dedans.'
                  : `Termine ${retention.duelsToday}/3 duels aujourd’hui pour l’ouvrir.`}
              </p>
            </div>
            {!unlocked && !claimed && (
              <button
                type="button"
                onClick={() => {
                  onClose();
                  navigate('/battle?mode=ranked');
                }}
                className="nb-btn nb-btn-lemon w-full"
              >
                Lancer un duel
              </button>
            )}
          </>
        ) : (
          <>
            <div className="text-sm font-mono text-ink-muted">{step}/2</div>
            <div className="relative w-56 h-56 flex items-center justify-center">
              {slide.rays && (
                <svg viewBox="0 0 220 220" aria-hidden="true" className="absolute inset-0 nb-spin">
                  <g fill="#FFD23F" opacity=".25">
                    <path d="M110 110L100 0h20z" /><path d="M110 110L220 100v20z" />
                    <path d="M110 110L120 220h-20z" /><path d="M110 110L0 120v-20z" />
                    <path d="M110 110L180 25l15 15z" /><path d="M110 110L195 180l-15 15z" />
                    <path d="M110 110L40 195l-15-15z" /><path d="M110 110L25 40l15-15z" />
                  </g>
                </svg>
              )}
              <div key={step} className={`relative w-36 h-36 rounded-[40px] flex items-center justify-center nb-pop ${slide.cls}`}>
                <span className="font-display font-extrabold text-5xl">{slide.big}</span>
              </div>
            </div>
            <div className="space-y-1.5">
              <div className={`text-xs font-bold tracking-[0.15em] ${slide.rays ? 'text-lemon' : 'text-ink-muted'}`}>{slide.tag}</div>
              <div className="font-display font-extrabold text-2xl">{slide.title}</div>
              <p className="text-ink-muted text-sm">{slide.text}</p>
            </div>
            <button type="button" onClick={next} className="nb-btn nb-btn-lemon w-full">
              {step < 2 ? 'Suivant' : 'Récupérer'}
            </button>
          </>
        )}
      </div>
    </BottomSheet>
  );
};

// ---------------------------------------------------------------------------
// Objectif de série choisi
// ---------------------------------------------------------------------------

export const StreakGoalModal: React.FC<{
  isOpen: boolean;
  onClose: () => void;
  onSaved?: (goal: StreakGoal) => void;
}> = ({ isOpen, onClose, onSaved }) => {
  const { retention, isOnlineAccount } = useAppState();
  const [goal, setGoal] = useState<StreakGoal>(readStreakGoal);
  useEffect(() => {
    if (isOpen) setGoal(readStreakGoal());
  }, [isOpen]);

  const save = () => {
    saveStreakGoal(goal);
    if (isOnlineAccount) void saveServerStreakGoal(goal);
    haptic('medium');
    onSaved?.(goal);
    onClose();
  };

  return (
    <BottomSheet isOpen={isOpen} onClose={onClose} title="Ton rythme">
      <div className="space-y-4">
        <p className="text-muted">Combien de jours par semaine veux-tu jouer ? Tu peux changer quand tu veux.</p>
        <div className="space-y-2" role="radiogroup" aria-label="Objectif de la semaine">
          {STREAK_GOALS.map((g) => {
            const on = g.days === goal;
            return (
              <button
                key={g.days}
                type="button"
                role="radio"
                aria-checked={on}
                onClick={() => {
                  haptic('light');
                  setGoal(g.days);
                }}
                className={`w-full min-h-16 rounded-[18px] border-2 px-4 py-2.5 flex items-center gap-4 text-left cursor-pointer transition-colors ${
                  on ? 'border-brand bg-brand-soft' : 'border-line bg-white'
                }`}
              >
                <span className="font-display font-extrabold text-2xl w-12">{g.days} j</span>
                <span className="flex-1">
                  <span className="block font-bold">{g.name}</span>
                  <span className="block text-sm text-muted">{g.desc}</span>
                </span>
                {on && <Check className="w-5 h-5 text-brand" />}
              </button>
            );
          })}
        </div>
        <div className="rounded-[18px] bg-sky-soft text-sky-ink p-4 text-sm leading-relaxed">
          {retention.streakFreezeAvailable
            ? 'Tu as 1 gel. Il protège automatiquement un jour raté.'
            : 'Pas de gel pour l’instant. La capsule du jour t’en donne un.'}
        </div>
        <button type="button" onClick={save} className="nb-btn nb-btn-primary w-full">
          Enregistrer
        </button>
      </div>
    </BottomSheet>
  );
};
