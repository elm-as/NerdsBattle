import React, { useId } from 'react';

/**
 * Delaty dessiné en SVG, pour l'icône et l'écran de démarrage (l'app utilise les images 3D).
 * `searching` lui fait lever les yeux vers son antenne, qui capte un signal.
 */
export const DelatySvg: React.FC<{ size?: number; searching?: boolean; label?: string }> = ({
  size = 170,
  searching = false,
  label = 'Delaty, la mascotte',
}) => {
  const id = useId().replace(/:/g, '');
  const body = `delaty-body-${id}`;
  const glow = `delaty-glow-${id}`;
  const lookX = searching ? 3 : 0;
  const lookY = searching ? -5 : 1;

  return (
    <svg width={size} height={size} viewBox="0 0 170 170" role="img" aria-label={label}>
      <defs>
        <linearGradient id={body} x1="0.2" y1="0" x2="0.8" y2="1">
          <stop offset="0" stopColor="#8366FF" />
          <stop offset="0.55" stopColor="#5B3DF5" />
          <stop offset="1" stopColor="#4327D9" />
        </linearGradient>
        <radialGradient id={glow}>
          <stop offset="0" stopColor="#FFD23F" stopOpacity="0.7" />
          <stop offset="1" stopColor="#FFD23F" stopOpacity="0" />
        </radialGradient>
      </defs>

      {/* ombre au sol */}
      <ellipse cx="85" cy="158" rx="42" ry="6" fill="#17142A" opacity="0.1" />

      {/* antenne */}
      <path d="M85 44C84 32 88 24 96 18" fill="none" stroke="#17142A" strokeWidth="4" strokeLinecap="round" />
      <circle cx="98" cy="16" r="16" fill={`url(#${glow})`} />
      <circle cx="98" cy="16" r="7.5" fill="#FFD23F" stroke="#17142A" strokeWidth="3" />
      <circle cx="95.5" cy="13.5" r="2.2" fill="#FFFFFF" opacity="0.8" />
      {searching && (
        <g fill="none" stroke="#5B3DF5" strokeWidth="3" strokeLinecap="round" opacity="0.55">
          <path d="M112 8a18 18 0 010 16" />
          <path d="M120 2a28 28 0 010 28" />
        </g>
      )}

      {/* bras */}
      <ellipse cx="31" cy="112" rx="10" ry="14" fill="#4327D9" transform="rotate(28 31 112)" />
      {searching ? (
        <ellipse cx="139" cy="112" rx="10" ry="14" fill="#4327D9" transform="rotate(-28 139 112)" />
      ) : (
        <ellipse cx="141" cy="84" rx="10" ry="15" fill="#4327D9" transform="rotate(-38 141 84)" />
      )}

      {/* corps */}
      <path
        d="M85 42c36 0 56 24 56 58 0 31-24 50-56 50S29 131 29 100c0-34 20-58 56-58z"
        fill={`url(#${body})`}
      />
      <ellipse cx="85" cy="137" rx="28" ry="8" fill="#FFFFFF" opacity="0.12" />
      <ellipse cx="58" cy="64" rx="13" ry="7" fill="#FFFFFF" opacity="0.28" transform="rotate(-32 58 64)" />

      {/* lunettes */}
      <path d="M81 90q4-5 8 0" fill="none" stroke="#17142A" strokeWidth="4" strokeLinecap="round" />
      <circle cx="64" cy="92" r="17" fill="#FFFFFF" stroke="#17142A" strokeWidth="4.5" />
      <circle cx="106" cy="92" r="17" fill="#FFFFFF" stroke="#17142A" strokeWidth="4.5" />
      <circle cx={64 + lookX} cy={92 + lookY} r="7.5" fill="#17142A" />
      <circle cx={106 + lookX} cy={92 + lookY} r="7.5" fill="#17142A" />
      <circle cx={61.5 + lookX} cy={89 + lookY} r="2.6" fill="#FFFFFF" />
      <circle cx={103.5 + lookX} cy={89 + lookY} r="2.6" fill="#FFFFFF" />

      {/* joues */}
      <ellipse cx="46" cy="116" rx="7" ry="4.5" fill="#FF6B4A" opacity="0.45" />
      <ellipse cx="124" cy="116" rx="7" ry="4.5" fill="#FF6B4A" opacity="0.45" />

      {/* bouche */}
      {searching ? (
        <ellipse cx="85" cy="122" rx="5" ry="6" fill="#17142A" />
      ) : (
        <>
          <path d="M75 117q10 12 20 0z" fill="#17142A" stroke="#17142A" strokeWidth="3" strokeLinejoin="round" />
          <path d="M80 122q5 3 10 0" fill="none" stroke="#FF6B4A" strokeWidth="3" strokeLinecap="round" />
        </>
      )}
    </svg>
  );
};
