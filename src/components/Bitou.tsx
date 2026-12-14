import React from 'react';

/** Bitou, la mascotte de NerdsBattle. Utilisée dans les états vides et les erreurs. */
export const Bitou: React.FC<{ size?: number; searching?: boolean; label?: string }> = ({
  size = 170,
  searching = false,
  label = 'Bitou, la mascotte',
}) => (
  <svg width={size} height={size} viewBox="0 0 170 170" role="img" aria-label={label}>
    <circle cx="85" cy="92" r="70" fill="#ECE8FF" />
    <path d="M85 42V20" stroke="#17142A" strokeWidth="4" strokeLinecap="round" />
    <circle cx="85" cy="16" r="7" fill="#FF6B4A" />
    {searching && (
      <path
        d="M70 12a20 20 0 0130 0M62 4a32 32 0 0146 0"
        fill="none"
        stroke="#B9B4D6"
        strokeWidth="3"
        strokeLinecap="round"
        strokeDasharray="4 6"
      />
    )}
    <rect x="35" y="42" width="100" height="88" rx="32" fill="#5B3DF5" />
    <circle cx="66" cy="84" r="15" fill="#FFFFFF" />
    <circle cx="104" cy="84" r="15" fill="#FFFFFF" />
    <path d="M81 84h8" stroke="#FFFFFF" strokeWidth="4" />
    <circle cx={searching ? 70 : 66} cy={searching ? 80 : 86} r="6" fill="#17142A" />
    <circle cx={searching ? 108 : 104} cy={searching ? 80 : 86} r="6" fill="#17142A" />
    <path
      d={searching ? 'M72 112q13 -7 26 0' : 'M72 108q13 9 26 0'}
      fill="none"
      stroke="#FFFFFF"
      strokeWidth="4"
      strokeLinecap="round"
    />
  </svg>
);
