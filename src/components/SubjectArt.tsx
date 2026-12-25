import React from 'react';
import { AcademicLevelRules } from '../logic/elo';

const IMAGES = import.meta.glob<string>('../assets/matieres/*.webp', { eager: true, import: 'default' });

/** Objet 3D de la matière. Décoratif : le nom de la matière est toujours écrit à côté. */
export const SubjectArt: React.FC<{ subjectId: string; size?: number; className?: string }> = ({
  subjectId,
  size = 56,
  className = '',
}) => {
  const src = IMAGES[`../assets/matieres/${AcademicLevelRules.normalizeSubjectId(subjectId)}.webp`];
  if (!src) return null;
  return <img src={src} alt="" width={size} height={size} draggable={false} className={`select-none ${className}`} />;
};
