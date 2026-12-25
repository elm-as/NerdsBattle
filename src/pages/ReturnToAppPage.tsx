import React, { useEffect } from 'react';
import { Delaty } from '../components/Delaty';
import { APP_SCHEME } from '../lib/native';

/** Page du site où SasPay ramène après un paiement lancé depuis l'app : elle rouvre l'app. */
export const ReturnToAppPage: React.FC = () => {
  const appLink = `${APP_SCHEME}://paiement${window.location.search}`;

  useEffect(() => {
    window.location.href = appLink;
  }, [appLink]);

  return (
    <div className="min-h-[80dvh] flex flex-col items-center justify-center text-center gap-5 px-6">
      <div className="nb-float"><Delaty size={170} pose="gagne" /></div>
      <div className="space-y-2">
        <h1 className="font-display font-extrabold text-3xl">Paiement terminé</h1>
        <p className="text-muted max-w-xs">Retourne dans l’app NerdsBattle : ton pass s’active dans quelques secondes.</p>
      </div>
      <a href={appLink} className="nb-btn nb-btn-primary w-full max-w-xs">Ouvrir l’app</a>
    </div>
  );
};
