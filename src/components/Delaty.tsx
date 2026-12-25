import React from 'react';
import cherche from '../assets/delaty/cherche.webp';
import defie from '../assets/delaty/defie.webp';
import gagne from '../assets/delaty/gagne.webp';
import lit from '../assets/delaty/lit.webp';
import perd from '../assets/delaty/perd.webp';
import salut from '../assets/delaty/salut.webp';

const POSES = { salut, cherche, gagne, perd, lit, defie };
export type DelatyPose = keyof typeof POSES;

/** Delaty, la mascotte de NerdsBattle. Chaque écran choisit la pose qui dit ce qui se passe. */
export const Delaty: React.FC<{ size?: number; pose?: DelatyPose; label?: string; className?: string }> = ({
  size = 170,
  pose = 'salut',
  label = '',
  className = '',
}) => (
  <img
    src={POSES[pose]}
    alt={label}
    width={size}
    height={size}
    draggable={false}
    className={`select-none ${className}`}
  />
);
