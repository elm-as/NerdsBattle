import React from 'react';

/** Le cristal de la capsule du jour (remplace l'ancien coffre). */
export const CapsuleGem: React.FC<{ size?: number; dimmed?: boolean; className?: string }> = ({
  size = 36,
  dimmed = false,
  className,
}) => (
  <svg
    width={size}
    height={size * 1.15}
    viewBox="0 0 200 230"
    aria-hidden="true"
    className={className}
    style={dimmed ? { filter: 'grayscale(1)', opacity: 0.45 } : undefined}
  >
    <path d="M100 10l80 46v92l-80 46-80-46V56z" fill="#5B3DF5" />
    <path d="M100 10l80 46-80 46-80-46z" fill="#8E79FF" />
    <path d="M100 102v92l80-46V56z" fill="#4327D9" />
    <path d="M100 52l36 21-36 21-36-21z" fill="#FFD23F" />
    <path d="M44 66l14 8" stroke="#FFFFFF" strokeWidth="5" strokeLinecap="round" opacity=".7" />
  </svg>
);
