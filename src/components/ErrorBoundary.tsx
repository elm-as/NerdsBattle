import React from 'react';
import { Delaty } from './Delaty';

/** Dernier filet : une erreur d'affichage montre Delaty et une issue, jamais un écran blanc. */
export class ErrorBoundary extends React.Component<{ children: React.ReactNode }, { failed: boolean }> {
  state = { failed: false };

  static getDerivedStateFromError() {
    return { failed: true };
  }

  componentDidCatch(error: unknown) {
    console.error('[app] écran en erreur :', error);
  }

  render() {
    if (!this.state.failed) return this.props.children;
    return (
      <div role="alert" className="min-h-[80dvh] flex flex-col items-center justify-center text-center gap-5 px-6">
        <Delaty size={170} pose="perd" />
        <div className="space-y-2">
          <h1 className="font-display font-extrabold text-3xl leading-tight">Cet écran n’a pas pu s’ouvrir</h1>
          <p className="text-muted max-w-xs mx-auto">Vérifie ton réseau, puis recharge. Ta progression est gardée.</p>
        </div>
        <div className="w-full max-w-xs space-y-2.5">
          <button type="button" onClick={() => window.location.reload()} className="nb-btn nb-btn-primary w-full">
            Recharger
          </button>
          <a href="/" className="nb-btn nb-btn-ghost w-full">Accueil</a>
        </div>
      </div>
    );
  }
}
