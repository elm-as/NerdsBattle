import React, { useState } from 'react';
import { Link } from 'react-router-dom';
import { Check, Loader2 } from 'lucide-react';
import { BottomSheet } from './BottomSheet';
import { isNativeApp, openExternal } from '../lib/native';
import { haptic } from '../lib/haptics';
import { useAppState } from '../context/AppStateContext';
import { getSubjectsForLevel } from '../data/curriculum';

export { FriendRoomModal, RewardChestModal, StreakGoalModal } from './Sheets';

const LEVELS = ['Terminale', 'Première', 'Seconde', 'Troisième', 'Quatrième', 'Cinquième', 'Sixième'];
const LYCEE_SERIES = ['C', 'D', 'A1', 'A2'];
const SECONDE_SERIES = ['C', 'A'];
const stripAccents = (t: string) => t.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');

const FIELD = 'w-full h-13 px-4 bg-paper border-2 border-paper rounded-2xl text-base text-ink outline-none focus:border-brand focus:bg-white';

/** Classe, série, matières et lycée : enregistrés tout de suite dans le compte. */
export const ClassModal: React.FC<{
  isOpen: boolean;
  onClose: () => void;
}> = ({ isOpen, onClose }) => {
  const { profile, completeOnboarding } = useAppState();
  const [level, setLevel] = useState('Terminale');
  const [serie, setSerie] = useState('C');
  const [subjects, setSubjects] = useState<string[]>(['maths']);
  const [school, setSchool] = useState('');

  // Préremplit avec le profil à chaque ouverture.
  React.useEffect(() => {
    if (!isOpen || !profile) return;
    const [base, rawSerie] = (profile.levelId || 'terminale-c').split('-');
    setLevel(LEVELS.find((l) => stripAccents(l) === base) ?? 'Terminale');
    setSerie((rawSerie ?? 'c').toUpperCase());
    setSubjects(profile.subjects?.length ? profile.subjects : ['maths']);
    setSchool(profile.schoolName && profile.schoolName !== 'Non renseigné' ? profile.schoolName : '');
  }, [isOpen, profile]);

  if (!profile) return null;

  const requiresSerie = ['Terminale', 'Première', 'Seconde'].includes(level);
  const seriesList = level === 'Seconde' ? SECONDE_SERIES : LYCEE_SERIES;
  const effectiveSerie = seriesList.includes(serie) ? serie : seriesList[0];
  const levelId = requiresSerie ? `${stripAccents(level)}-${effectiveSerie.toLowerCase()}` : stripAccents(level);
  const available = getSubjectsForLevel(levelId);
  const keptSubjects = subjects.filter((id) => available.some((s) => s.id === id));

  const toggle = (id: string) => {
    haptic('light');
    setSubjects((prev) => (prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id]));
  };

  const save = (e: React.FormEvent) => {
    e.preventDefault();
    if (keptSubjects.length === 0) return;
    completeOnboarding({ name: profile.name, levelId, subjects: keptSubjects, schoolName: school.trim() || 'Non renseigné' });
    haptic('medium');
    onClose();
  };

  const chip = (on: boolean) =>
    `min-h-11 px-4 rounded-full text-sm font-semibold inline-flex items-center gap-1.5 cursor-pointer ${on ? 'bg-ink text-white' : 'bg-paper text-ink'}`;

  return (
    <BottomSheet isOpen={isOpen} onClose={onClose} title="Ma classe">
      <form onSubmit={save} className="space-y-5">
        <div className="space-y-2">
          <div className="font-semibold text-sm">Classe</div>
          <div className="flex flex-wrap gap-2">
            {LEVELS.map((l) => (
              <button key={l} type="button" aria-pressed={level === l} onClick={() => { haptic('light'); setLevel(l); }} className={chip(level === l)}>
                {l}
              </button>
            ))}
          </div>
        </div>

        {requiresSerie && (
          <div className="space-y-2">
            <div className="font-semibold text-sm">Série</div>
            <div className="grid grid-cols-4 gap-2">
              {seriesList.map((s) => (
                <button key={s} type="button" aria-pressed={effectiveSerie === s} onClick={() => { haptic('light'); setSerie(s); }} className={`h-11 rounded-2xl font-bold cursor-pointer ${effectiveSerie === s ? 'bg-ink text-white' : 'bg-paper text-ink'}`}>
                  {s}
                </button>
              ))}
            </div>
          </div>
        )}

        <div className="space-y-2">
          <div className="font-semibold text-sm">Matières à réviser</div>
          <div className="flex flex-wrap gap-2">
            {available.map((sub) => {
              const on = keptSubjects.includes(sub.id);
              return (
                <button key={sub.id} type="button" aria-pressed={on} onClick={() => toggle(sub.id)} className={chip(on)}>
                  {on && <Check className="w-4 h-4" strokeWidth={3} />}
                  {sub.name}
                </button>
              );
            })}
          </div>
          {keptSubjects.length === 0 && <p className="text-sm text-coral-ink">Choisis au moins une matière.</p>}
        </div>

        <label className="block space-y-1.5">
          <span className="font-semibold text-sm">Établissement <span className="text-muted font-normal">(facultatif)</span></span>
          <input type="text" value={school} maxLength={80} onChange={(e) => setSchool(e.target.value)} placeholder="Ex. Lycée Classique d’Abidjan" className={FIELD} />
        </label>

        <div className="sticky -bottom-7 -mx-5 px-5 py-3 bg-white">
          <button type="submit" disabled={keptSubjects.length === 0} className="nb-btn nb-btn-primary w-full disabled:opacity-50">
            Enregistrer
          </button>
        </div>
      </form>
    </BottomSheet>
  );
};

export const PremiumPassModal: React.FC<{
  isOpen: boolean;
  onClose: () => void;
}> = ({ isOpen, onClose }) => {
  const { isPremium, unlockPremium, isOnlineAccount, authReady } = useAppState();
  const [isStarting, setIsStarting] = useState(false);
  const [checkoutError, setCheckoutError] = useState<string | null>(null);
  const isReturningFromPayment =
    typeof window !== 'undefined' && new URLSearchParams(window.location.search).has('paiement');

  const handleActivate = async () => {
    setCheckoutError(null);
    setIsStarting(true);
    haptic('light');
    const result = await unlockPremium();
    if (result.kind === 'redirect') {
      await openExternal(result.url);
      if (isNativeApp) setIsStarting(false);
      return;
    }
    setIsStarting(false);
    if (result.kind === 'error') setCheckoutError(result.message);
    else haptic('strong');
  };

  const perks = [
    'Plus aucune publicité entre les duels',
    'Lié à ton compte, même si tu changes de téléphone',
    'Les mêmes cours et les mêmes duels que tout le monde',
  ];

  return (
    <BottomSheet isOpen={isOpen} onClose={onClose} title="Révise sans coupure" dark>
      <div className="space-y-5 pt-1">
        <div className="space-y-2">
          <span className="inline-block px-3 py-1 rounded-full bg-lemon text-ink text-sm font-bold">Une seule fois, pour toujours</span>
          <p className="text-white/70">Tu aides aussi à payer les serveurs de NerdsBattle.</p>
        </div>
        <ul className="space-y-3">
          {perks.map((perk) => (
            <li key={perk} className="flex items-center gap-3">
              <span className="w-7 h-7 rounded-full bg-white/10 flex items-center justify-center shrink-0">
                <Check className="w-4 h-4 text-lemon" />
              </span>
              <span>{perk}</span>
            </li>
          ))}
        </ul>
        {isPremium ? (
          <div className="p-4 rounded-2xl bg-white/10 text-center font-semibold">Déjà actif sur ton compte. Merci !</div>
        ) : (
          <div className="space-y-3">
            {isReturningFromPayment && (
              <div className="p-3.5 rounded-2xl bg-white/10 text-sm flex items-center gap-2">
                <Loader2 className="w-4 h-4 animate-spin shrink-0" />
                On attend la confirmation de ton paiement. Ça prend quelques secondes.
              </div>
            )}
            {!isOnlineAccount && authReady ? (
              <>
                <a href="/sign-in?mode=signup&next=%2Fprofile" className="nb-btn nb-btn-lemon w-full">
                  Créer un compte pour payer
                </a>
                <p className="text-sm text-white/70 text-center">Le pass reste lié à ton compte, même si tu changes de téléphone.</p>
              </>
            ) : (
            <button
              type="button"
              onClick={handleActivate}
              disabled={isStarting}
              className="nb-btn nb-btn-lemon w-full disabled:opacity-70"
            >
              {isStarting ? <Loader2 className="w-5 h-5 animate-spin" /> : null}
              {isStarting ? 'Ouverture du paiement…' : 'Payer 2 500 FCFA'}
            </button>
            )}
            {checkoutError && <p role="alert" className="text-sm text-coral text-center">{checkoutError}</p>}
            <p className="text-xs text-white/70 text-center">
              Paiement par SasPay, Mobile Money ou carte. Le pass n’est pas remboursable :{' '}
              <Link to="/conditions" className="underline">voir les conditions</Link>.
            </p>
          </div>
        )}
      </div>
    </BottomSheet>
  );
};

export { UserSearchModal } from './UserSearchModal';

