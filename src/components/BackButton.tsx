import React from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import { ArrowLeft } from 'lucide-react';

/** Revient à l'écran d'avant ; page ouverte directement (lien, Play Store) : à l'accueil. */
export const BackButton: React.FC = () => {
  const navigate = useNavigate();
  const { key } = useLocation();
  return (
    <button
      type="button"
      onClick={() => (key === 'default' ? navigate('/') : navigate(-1))}
      className="h-11 px-4 -ml-1 rounded-full bg-white inline-flex items-center gap-2 text-sm font-semibold cursor-pointer"
    >
      <ArrowLeft className="w-4 h-4" aria-hidden /> Retour
    </button>
  );
};
