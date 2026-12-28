import React, { useState } from 'react';
import { Loader2, RotateCcw } from 'lucide-react';
import { BottomSheet } from './BottomSheet';
import { Delaty } from './Delaty';
import { haptic } from '../lib/haptics';
import { retryAds } from '../lib/ads';

/**
 * Affichée seulement quand une pub était prévue et qu'elle semble bloquée
 * (bloqueur ou DNS filtrant) alors qu'internet fonctionne.
 */
export const AdBlockSheet: React.FC<{
  isOpen: boolean;
  /** Pub de nouveau disponible : l'appelant peut l'afficher. */
  onAdsBack: () => void;
  onLater: () => void;
  onPass: () => void;
}> = ({ isOpen, onAdsBack, onLater, onPass }) => {
  const [busy, setBusy] = useState(false);
  const [stillBlocked, setStillBlocked] = useState(false);

  const reload = async () => {
    setBusy(true);
    setStillBlocked(false);
    haptic('light');
    const ok = await retryAds();
    setBusy(false);
    if (ok) {
      haptic('medium');
      onAdsBack();
    } else {
      setStillBlocked(true);
    }
  };

  return (
    <BottomSheet isOpen={isOpen} onClose={onLater} title="Un petit coup de main ?">
      <div className="space-y-4 text-center">
        <div className="mx-auto w-fit">
          <Delaty size={120} />
        </div>
        <p className="text-muted">
          On dirait qu’un bloqueur de pub est actif. NerdsBattle est gratuit grâce à quelques pubs entre les duels :
          elles nous aident à payer les serveurs et à continuer d’exister.
        </p>
        <p className="font-semibold">Désactive ton bloqueur pour NerdsBattle, puis appuie sur « Recharger ».</p>
        {stillBlocked && (
          <p role="alert" className="p-3 rounded-2xl bg-coral-soft text-sm text-coral-ink font-medium">
            Les pubs sont toujours bloquées. Vérifie ton bloqueur ou le « DNS privé » dans les réglages du téléphone.
          </p>
        )}
        <button type="button" onClick={reload} disabled={busy} className="nb-btn nb-btn-primary w-full disabled:opacity-60">
          {busy ? <Loader2 className="w-5 h-5 animate-spin" /> : <RotateCcw className="w-5 h-5" />}
          {busy ? 'Vérification…' : 'Recharger'}
        </button>
        <button type="button" onClick={onPass} className="nb-btn nb-btn-ghost w-full">
          Prendre le pass sans pub
        </button>
        <button type="button" onClick={onLater} className="block mx-auto text-sm text-muted underline underline-offset-4 cursor-pointer">
          Plus tard
        </button>
      </div>
    </BottomSheet>
  );
};
