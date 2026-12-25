import React, { useState } from 'react';
import { Check, Link2, MessageCircle, Share2 } from 'lucide-react';
import { haptic } from '../lib/haptics';
import { isNativeApp } from '../lib/native';
import { whatsappUrl } from '../logic/challenge';

/** Envoyer un défi : WhatsApp d'abord, puis copie du lien et partage du téléphone. */
export function ChallengeShare({ message, url }: { message: string; url: string }) {
  const [copied, setCopied] = useState<'yes' | 'failed' | null>(null);

  const copy = async () => {
    haptic('light');
    try {
      await navigator.clipboard.writeText(url);
      setCopied('yes');
    } catch {
      setCopied('failed');
    }
    setTimeout(() => setCopied(null), 2500);
  };

  // La WebView Android n'a pas de menu de partage : le bouton n'apparaît que là où il marche.
  const canShare = typeof navigator !== 'undefined' && typeof navigator.share === 'function';

  return (
    <div className="space-y-2.5">
      <a
        href={whatsappUrl(message)}
        target={isNativeApp ? undefined : '_blank'}
        rel="noopener noreferrer"
        onClick={() => haptic('medium')}
        className="nb-btn nb-btn-primary w-full"
      >
        <MessageCircle className="w-5 h-5" /> Envoyer sur WhatsApp
      </a>
      <div className={`grid gap-2.5 ${canShare ? 'grid-cols-2' : 'grid-cols-1'}`}>
        <button type="button" onClick={() => void copy()} aria-label="Copier le lien" className="nb-btn bg-paper text-ink">
          {copied === 'yes' ? <Check className="w-4 h-4 text-ok" /> : <Link2 className="w-4 h-4" />}
          {copied === 'yes' ? 'Copié' : 'Copier'}
        </button>
        {canShare && (
          <button
            type="button"
            onClick={() => void navigator.share({ text: message }).catch(() => {})}
            className="nb-btn bg-paper text-ink"
          >
            <Share2 className="w-4 h-4" /> Partager
          </button>
        )}
      </div>
      {copied === 'failed' && (
        <p role="alert" className="text-sm text-muted text-center break-all select-text">
          Copie impossible ici. Le lien : {url}
        </p>
      )}
    </div>
  );
}
