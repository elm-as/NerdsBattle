/**
 * Modales en tiroir (bottom sheet) du nouveau design :
 * défier un ami, capsule du jour, objectif de série.
 */
import React, { useEffect, useState } from 'react';
import { createPortal } from 'react-dom';
import { useNavigate } from 'react-router-dom';
import { Check, Copy, Share2, X } from 'lucide-react';
import { useAppState } from '../context/AppStateContext';
import { findSubjectById } from '../data/curriculum';
import { haptic } from '../lib/haptics';
import {
  STREAK_GOALS,
  StreakGoal,
  readStreakGoal,
  saveStreakGoal,
} from '../logic/streakGoal';
import { CapsuleGem } from './CapsuleGem';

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

export const FriendRoomModal: React.FC<{
  isOpen: boolean;
  onClose: () => void;
  subjectId: string;
  friendName?: string;
}> = ({ isOpen, onClose, subjectId, friendName }) => {
  const navigate = useNavigate();
  const [code] = useState(() => `NB-${1000 + Math.floor(Math.random() * 9000)}`);
  const [joinCode, setJoinCode] = useState('');
  const [copied, setCopied] = useState(false);
  const [joinError, setJoinError] = useState<string | null>(null);
  const subject = findSubjectById(subjectId);

  const copy = () => {
    navigator.clipboard?.writeText(code).catch(() => {});
    haptic('light');
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  };

  const share = async () => {
    const text = `Viens me défier sur NerdsBattle avec le code ${code}`;
    if (navigator.share) {
      await navigator.share({ text }).catch(() => {});
    } else {
      copy();
    }
  };

  const start = () => {
    haptic('medium');
    onClose();
    const friendQuery = friendName ? `&friend=${encodeURIComponent(friendName)}` : '';
    navigate(`/battle?mode=friend&room=${code}&subject=${subject.id}${friendQuery}`);
  };

  const join = (e: React.FormEvent) => {
    e.preventDefault();
    const cleaned = joinCode.trim().toUpperCase();
    if (cleaned.length < 3) {
      setJoinError('Le code ressemble à NB-4821. Demande-le à ton ami.');
      return;
    }
    haptic('medium');
    onClose();
    navigate(`/battle?mode=friend&room=${encodeURIComponent(cleaned)}&subject=${subject.id}`);
  };

  return (
    <BottomSheet isOpen={isOpen} onClose={onClose} title="Défier un ami">
      <div className="space-y-4">
        <div className="rounded-3xl bg-paper p-5 text-center space-y-2">
          <div className="text-sm text-muted">Ton code de salon</div>
          <div className="font-mono text-4xl tracking-[0.2em]">{code}</div>
          <div className="text-sm text-muted">{subject.shortName} · 5 questions</div>
        </div>
        <div className="grid grid-cols-2 gap-2.5">
          <button type="button" onClick={copy} className="nb-btn bg-paper text-ink">
            {copied ? <Check className="w-4 h-4 text-ok" /> : <Copy className="w-4 h-4" />}
            {copied ? 'Copié' : 'Copier'}
          </button>
          <button type="button" onClick={share} className="nb-btn nb-btn-ghost border border-line">
            <Share2 className="w-4 h-4" /> Partager
          </button>
        </div>
        <button type="button" onClick={start} className="nb-btn nb-btn-primary w-full">
          Ouvrir le salon
        </button>

        <div className="flex items-center gap-3 text-sm text-muted">
          <span className="flex-1 h-px bg-line" /> ou rejoindre <span className="flex-1 h-px bg-line" />
        </div>
        <form onSubmit={join} className="space-y-1.5">
          <div className="flex gap-2.5">
            <input
              value={joinCode}
              onChange={(e) => {
                setJoinCode(e.target.value);
                setJoinError(null);
              }}
              placeholder="Code de ton ami"
              aria-label="Code de ton ami"
              className="flex-1 min-w-0 h-14 rounded-[18px] border-2 border-line px-4 font-mono text-base outline-none focus:border-brand"
            />
            <button type="submit" className="nb-btn nb-btn-ink">Entrer</button>
          </div>
          {joinError && <p className="text-sm text-coral-ink">{joinError}</p>}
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
  const [xp, setXp] = useState(0);

  useEffect(() => {
    if (isOpen) setStep(0);
  }, [isOpen]);

  const unlocked = retention.duelsToday >= 3;
  const claimed = retention.chestClaimedToday && step === 0;
  const left = Math.max(0, 3 - retention.duelsToday);

  const open = () => {
    const gained = claimDailyChest();
    if (gained <= 0) return;
    haptic('strong');
    setXp(gained);
    setStep(1);
  };
  const next = () => {
    haptic('light');
    if (step < 2) setStep(step + 1);
    else onClose();
  };

  const rewards = [
    { title: `${xp} XP`, text: 'Ajoutés à ta progression.', big: `+${xp}`, cls: 'bg-[#2E2A45] text-white' },
    { title: 'Un gel de série', text: 'Il protège un jour raté, automatiquement.', big: '+1', cls: 'bg-[#DCEBFF] text-[#1D4ED8]' },
  ];
  const reward = rewards[Math.max(0, step - 1)];

  return (
    <BottomSheet isOpen={isOpen} onClose={onClose} title="Capsule du jour" dark>
      <div className="flex flex-col items-center text-center gap-5 pb-1">
        {step === 0 ? (
          <>
            <button
              type="button"
              onClick={unlocked && !claimed ? open : undefined}
              disabled={!unlocked || claimed}
              aria-label={unlocked && !claimed ? 'Ouvrir la capsule' : 'Capsule verrouillée'}
              className={`${unlocked && !claimed ? 'nb-float cursor-pointer' : ''}`}
            >
              <CapsuleGem size={150} dimmed={!unlocked || claimed} />
            </button>
            <div className="space-y-1.5">
              <div className="font-display font-extrabold text-2xl">
                {claimed ? 'Déjà ouverte aujourd’hui' : unlocked ? 'Touche le cristal' : `Encore ${left} duel${left > 1 ? 's' : ''}`}
              </div>
              <p className="text-[#B9B4D6] text-sm max-w-xs">
                {claimed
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
            <div className="text-sm font-mono text-[#B9B4D6]">{step}/2</div>
            <div key={step} className={`w-36 h-36 rounded-[40px] flex items-center justify-center nb-pop ${reward.cls}`}>
              <span className="font-display font-extrabold text-5xl">{reward.big}</span>
            </div>
            <div className="space-y-1.5">
              <div className="font-display font-extrabold text-2xl">{reward.title}</div>
              <p className="text-[#B9B4D6] text-sm">{reward.text}</p>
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
  const { retention } = useAppState();
  const [goal, setGoal] = useState<StreakGoal>(readStreakGoal);

  const save = () => {
    saveStreakGoal(goal);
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
        <div className="rounded-[18px] bg-[#DCEBFF] text-[#1E3A8A] p-4 text-sm leading-relaxed">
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
