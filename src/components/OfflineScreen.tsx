import React from 'react';
import { Delaty } from './Delaty';

export const OfflineScreen: React.FC<{ onRetry: () => void; onTrainOffline: () => void }> = ({
  onRetry,
  onTrainOffline,
}) => (
  <div className="min-h-[70dvh] flex flex-col">
    <div className="flex-1 flex flex-col items-center justify-center gap-4 text-center">
      <div className="nb-float">
        <Delaty searching label="Delaty tend son antenne pour chercher le réseau" />
      </div>
      <h1 className="font-display font-extrabold text-3xl">Delaty cherche le réseau</h1>
      <p className="max-w-xs text-muted leading-relaxed">
        Pas de connexion pour l’instant. Ta série ne bouge pas, et l’entraînement marche sans réseau.
      </p>
    </div>
    <div className="space-y-2.5">
      <button type="button" onClick={onTrainOffline} className="nb-btn nb-btn-primary w-full">
        S’entraîner hors ligne
      </button>
      <button type="button" onClick={onRetry} className="nb-btn nb-btn-ghost w-full">
        Réessayer
      </button>
      <p className="text-center text-sm text-muted pt-1">Vérifie le Wi-Fi ou les données mobiles.</p>
    </div>
  </div>
);
