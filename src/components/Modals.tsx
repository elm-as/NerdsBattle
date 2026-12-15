import React, { useState } from 'react';
import { Check, ArrowRight, Loader2 } from 'lucide-react';
import { BottomSheet } from './Sheets';
import { Delaty } from './Delaty';
import { isNativeApp, openExternal } from '../lib/native';
import { haptic } from '../lib/haptics';
import { useAppState } from '../context/AppStateContext';
import { AcademicLevelRules } from '../logic/elo';

export { FriendRoomModal, RewardChestModal, StreakGoalModal } from './Sheets';

const PROOF_TYPES = [
  'Bulletin du 3ème Trimestre',
  'Attestation de Réussite au Passage',
  'Relevé de Notes Officiel (MENA)',
  'Certificat de Scolarité N+1',
];

const SERIES_OPTIONS = ['C', 'D', 'A1', 'A2'];

const FIELD = 'w-full h-13 px-4 bg-paper border-2 border-paper rounded-2xl text-base text-ink outline-none focus:border-brand focus:bg-white';

export const LevelUpgradeModal: React.FC<{
  isOpen: boolean;
  onClose: () => void;
}> = ({ isOpen, onClose }) => {
  const { profile, submitLevelUpgrade } = useAppState();
  const [proofType, setProofType] = useState(PROOF_TYPES[0]);
  const [selectedSerie, setSelectedSerie] = useState('C');
  const [averageStr, setAverageStr] = useState('');
  const [schoolName, setSchoolName] = useState(profile?.schoolName === 'Non renseigné' ? '' : profile?.schoolName ?? '');
  const [error, setError] = useState<string | null>(null);

  if (!profile) return null;

  const currentLevelId = profile.levelId || 'premiere-c';
  const nextBaseLevel = AcademicLevelRules.resolveNextAcademicLevel(currentLevelId);
  const requiresSerie = nextBaseLevel === 'premiere' || nextBaseLevel === 'terminale';
  const targetLevelId = nextBaseLevel
    ? requiresSerie
      ? `${nextBaseLevel}-${selectedSerie.toLowerCase()}`
      : nextBaseLevel
    : currentLevelId;

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!nextBaseLevel) return;
    const avg = parseFloat(averageStr.replace(',', '.'));
    if (isNaN(avg) || avg < 10 || avg > 20) {
      setError('Indique ta moyenne annuelle : entre 10 et 20 pour passer en classe supérieure.');
      return;
    }
    if (!schoolName.trim()) {
      setError('Indique le nom de ton établissement.');
      return;
    }
    submitLevelUpgrade({
      targetLevel: targetLevelId,
      documentName: `${proofType.replace(/\s+/g, '_')}.pdf`,
      schoolName: schoolName.trim(),
      annualAverage: avg,
    });
    haptic('medium');
    onClose();
  };

  return (
    <BottomSheet isOpen={isOpen} onClose={onClose} title={nextBaseLevel ? 'Passer en classe supérieure' : 'Tu es déjà au sommet'}>
      {!nextBaseLevel ? (
        <div className="text-center space-y-3 pt-2">
          <div className="mx-auto w-fit"><Delaty size={88} /></div>
          <p className="text-muted max-w-xs mx-auto">
            La {AcademicLevelRules.formatLevelName(currentLevelId)} est la dernière classe avant le Bac. Il ne reste plus qu’à le décrocher.
          </p>
          <button type="button" onClick={onClose} className="nb-btn nb-btn-ink w-full">Compris</button>
        </div>
      ) : (
        <form onSubmit={handleSubmit} className="space-y-4">
          <div className="flex items-center gap-3 p-4 rounded-3xl bg-paper">
            <div className="flex-1">
              <div className="text-sm text-muted">Maintenant</div>
              <div className="font-bold">{AcademicLevelRules.formatLevelName(currentLevelId)}</div>
            </div>
            <ArrowRight className="w-5 h-5 text-brand shrink-0" />
            <div className="flex-1 text-right">
              <div className="text-sm text-brand">Après validation</div>
              <div className="font-bold text-brand">{AcademicLevelRules.formatLevelName(targetLevelId)}</div>
            </div>
          </div>

          {requiresSerie && (
            <div className="space-y-1.5">
              <div className="font-semibold text-sm">Ta série</div>
              <div className="grid grid-cols-4 gap-2" role="radiogroup" aria-label="Série">
                {SERIES_OPTIONS.map((serie) => (
                  <button
                    key={serie}
                    type="button"
                    role="radio"
                    aria-checked={selectedSerie === serie}
                    onClick={() => setSelectedSerie(serie)}
                    className={`h-12 rounded-2xl font-bold cursor-pointer ${selectedSerie === serie ? 'bg-ink text-white' : 'bg-paper text-ink'}`}
                  >
                    {serie}
                  </button>
                ))}
              </div>
            </div>
          )}

          <label className="block space-y-1.5">
            <span className="font-semibold text-sm">Justificatif</span>
            <select value={proofType} onChange={(e) => setProofType(e.target.value)} className={FIELD}>
              {PROOF_TYPES.map((pt) => (
                <option key={pt} value={pt}>{pt}</option>
              ))}
            </select>
          </label>

          <div className="grid grid-cols-[110px_1fr] gap-3">
            <label className="block space-y-1.5">
              <span className="font-semibold text-sm">Moyenne</span>
              <input
                type="text"
                inputMode="decimal"
                value={averageStr}
                placeholder="13,50"
                onChange={(e) => { setAverageStr(e.target.value); setError(null); }}
                className={`${FIELD} tabular-nums`}
              />
            </label>
            <label className="block space-y-1.5">
              <span className="font-semibold text-sm">Établissement</span>
              <input
                type="text"
                value={schoolName}
                placeholder="Ex. Lycée Classique d’Abidjan"
                onChange={(e) => { setSchoolName(e.target.value); setError(null); }}
                className={FIELD}
              />
            </label>
          </div>

          {error && <p role="alert" className="p-3.5 rounded-2xl bg-coral-soft text-sm text-coral-ink font-medium">{error}</p>}

          <p className="text-sm text-muted">Ta demande est vérifiée avant que ta classe change.</p>
          <button type="submit" className="nb-btn nb-btn-primary w-full">Envoyer ma demande</button>
        </form>
      )}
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
    'Mention « Soutien » sur ton profil',
    'Un gel de série en plus chaque semaine',
  ];

  return (
    <BottomSheet isOpen={isOpen} onClose={onClose} title="Révise sans coupure" dark>
      <div className="space-y-5 pt-1">
        <div className="space-y-2">
          <span className="inline-block px-3 py-1 rounded-full bg-lemon text-ink text-sm font-bold">Une seule fois, pour toujours</span>
          <p className="text-white/70">Tu soutiens aussi l’hébergement des tournois entre lycées.</p>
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
            {checkoutError && <p className="text-sm text-coral text-center">{checkoutError}</p>}
            <p className="text-xs text-white/50 text-center">
              Paiement sécurisé par SasPay, Mobile Money ou carte.
            </p>
          </div>
        )}
      </div>
    </BottomSheet>
  );
};

export { UserSearchModal } from './UserSearchModal';

