import React from 'react';
import { Sparkles, ArrowUpRight, X } from 'lucide-react';
import { EloCalculator, EloTier } from '../logic/elo';

export interface RankCrestProps {
  elo: number;
  tierOverride?: EloTier;
  size?: number | 'sm' | 'md' | 'lg' | 'xl';
  showDivision?: boolean;
  animateRankUp?: boolean;
  shimmer?: boolean;
  className?: string;
}

export interface TierVisualTheme {
  stop1: string;
  stop2: string;
  stop3: string;
  stop4: string;
  rimLight: string;
  rimDark: string;
  emblemFill: string;
  emblemAccent: string;
  badgeBgClass: string;
  ringClass: string;
  cardClass: string;
  insigniaLabel: string;
}

export const TIER_VISUAL_THEMES: Record<EloTier, TierVisualTheme> = {
  [EloTier.bronze]: {
    stop1: '#FDBA74',
    stop2: '#D97706',
    stop3: '#9A3412',
    stop4: '#431407',
    rimLight: '#FED7AA',
    rimDark: '#7C2D12',
    emblemFill: '#FFF7ED',
    emblemAccent: '#F97316',
    badgeBgClass: 'bg-[#7C2D12]',
    ringClass: 'border-[#EA580C] bg-[#EA580C]/15',
    cardClass: 'bg-[#FFF7ED] border-[#FDBA74] hover:bg-[#FFEDD5]',
    insigniaLabel: 'Écu Cuivre',
  },
  [EloTier.silver]: {
    stop1: '#FFFFFF',
    stop2: '#CBD5E1',
    stop3: '#64748B',
    stop4: '#1E293B',
    rimLight: '#F8FAFC',
    rimDark: '#334155',
    emblemFill: '#FFFFFF',
    emblemAccent: '#94A3B8',
    badgeBgClass: 'bg-[#334155]',
    ringClass: 'border-[#94A3B8] bg-[#94A3B8]/15',
    cardClass: 'bg-[#F8FAFC] border-[#CBD5E1] hover:bg-[#F1F5F9]',
    insigniaLabel: 'Double Écu',
  },
  [EloTier.gold]: {
    stop1: '#FEF9C3',
    stop2: '#FACC15',
    stop3: '#CA8A04',
    stop4: '#713F12',
    rimLight: '#FEF08A',
    rimDark: '#854D0E',
    emblemFill: '#FFFFFF',
    emblemAccent: '#EAB308',
    badgeBgClass: 'bg-[#854D0E]',
    ringClass: 'border-[#EAB308] bg-[#EAB308]/15',
    cardClass: 'bg-[#FEFCE8] border-[#FDE047] hover:bg-[#FEF9C3]',
    insigniaLabel: 'Couronne Or',
  },
  [EloTier.platinum]: {
    stop1: '#ECFEFF',
    stop2: '#22D3EE',
    stop3: '#0891B2',
    stop4: '#164E63',
    rimLight: '#A5F3FC',
    rimDark: '#155E75',
    emblemFill: '#FFFFFF',
    emblemAccent: '#06B6D4',
    badgeBgClass: 'bg-[#155E75]',
    ringClass: 'border-[#06B6D4] bg-[#06B6D4]/15',
    cardClass: 'bg-[#ECFEFF] border-[#67E8F9] hover:bg-[#CFFAFE]',
    insigniaLabel: 'Étoile Platine',
  },
  [EloTier.diamond]: {
    stop1: '#F5F3FF',
    stop2: '#C084FC',
    stop3: '#7C3AED',
    stop4: '#3B0764',
    rimLight: '#DDD6FE',
    rimDark: '#4C1D95',
    emblemFill: '#FFFFFF',
    emblemAccent: '#A855F7',
    badgeBgClass: 'bg-[#4C1D95]',
    ringClass: 'border-[#8B5CF6] bg-[#8B5CF6]/15',
    cardClass: 'bg-[#F5F3FF] border-[#C4B5FD] hover:bg-[#EDE9FE]',
    insigniaLabel: 'Prisme Diamant',
  },
  [EloTier.legend]: {
    stop1: '#FECDD3',
    stop2: '#F43F5E',
    stop3: '#BE123C',
    stop4: '#4C0519',
    rimLight: '#FDE047',
    rimDark: '#881337',
    emblemFill: '#FEF08A',
    emblemAccent: '#FACC15',
    badgeBgClass: 'bg-[#881337]',
    ringClass: 'border-[#E11D48] bg-[#E11D48]/15',
    cardClass: 'bg-[#FFF1F2] border-[#FDA4AF] hover:bg-[#FFE4E6]',
    insigniaLabel: 'Ailes Rubis',
  },
};

export const RankCrest: React.FC<RankCrestProps> = ({
  elo,
  tierOverride,
  size = 36,
  showDivision = true,
  animateRankUp = false,
  shimmer = false,
  className = '',
}) => {
  const pixelSize =
    typeof size === 'number'
      ? size
      : size === 'sm'
      ? 34
      : size === 'lg'
      ? 52
      : size === 'xl'
      ? 76
      : 40;
  const tier = tierOverride ?? EloCalculator.resolveTier(elo);
  const division = EloCalculator.resolveDivision(elo);
  const colors = TIER_VISUAL_THEMES[tier];
  const uid = React.useId().replace(/:/g, '');
  const bodyGradId = `crest-body-${tier}-${uid}`;
  const rimGradId = `crest-rim-${tier}-${uid}`;
  const sheenGradId = `crest-sheen-${tier}-${uid}`;

  const renderTierSvg = () => {
    switch (tier) {
      case EloTier.bronze:
        // BRONZE: Forged Copper Round-Bottom Shield + Rivets + Single Chevron & Spark
        return (
          <>
            {/* Outer Forged Rim */}
            <path
              d="M20 3.5L33.5 8.8V22.2C33.5 29.6 27 34.6 20 37.2C13 34.6 6.5 29.6 6.5 22.2V8.8L20 3.5Z"
              fill={`url(#${rimGradId})`}
              stroke={colors.rimDark}
              strokeWidth="1.8"
              strokeLinejoin="round"
            />
            {/* Inner Burnished Copper Plate */}
            <path
              d="M20 6.2L30.8 10.4V21.8C30.8 27.6 25.5 31.8 20 34C14.5 31.8 9.2 27.6 9.2 21.8V10.4L20 6.2Z"
              fill={`url(#${bodyGradId})`}
              stroke={colors.rimLight}
              strokeWidth="0.9"
              strokeLinejoin="round"
            />
            {/* Specular Diagonal Sheen */}
            <path
              d="M11 11L20 7.5L26 9.8L13 26.5C11.5 24.5 11 22 11 19V11Z"
              fill={`url(#${sheenGradId})`}
            />
            {/* Corner Forged Rivets */}
            <circle cx="12" cy="12" r="1.1" fill={colors.rimLight} />
            <circle cx="28" cy="12" r="1.1" fill={colors.rimLight} />
            {/* Single Bold Forged Chevron + Anvil Diamond */}
            <path
              d="M13.5 23.5L20 17L26.5 23.5"
              stroke={colors.emblemFill}
              strokeWidth="3.2"
              strokeLinecap="round"
              strokeLinejoin="round"
            />
            <polygon
              points="20,11 22,13.5 20,16 18,13.5"
              fill={colors.rimLight}
            />
          </>
        );

      case EloTier.silver:
        // SILVER: Brushed Sterling Heater Shield with Side Notches + Double Chevrons & North Star
        return (
          <>
            {/* Metallic Side Flanges */}
            <path
              d="M4.5 12L8.5 9.5V22.5L4.5 19.5V12ZM35.5 12L31.5 9.5V22.5L35.5 19.5V12Z"
              fill={`url(#${rimGradId})`}
              stroke={colors.rimDark}
              strokeWidth="1.3"
              strokeLinejoin="round"
            />
            {/* Outer Chrome Rim */}
            <path
              d="M20 3L34 7.8L32 24.2C29.4 31 23.8 35 20 37.4C16.2 35 10.6 31 8 24.2L6 7.8L20 3Z"
              fill={`url(#${rimGradId})`}
              stroke={colors.rimDark}
              strokeWidth="1.8"
              strokeLinejoin="round"
            />
            {/* Inner Brushed Steel Core */}
            <path
              d="M20 5.8L31.2 9.6L29.5 23.4C27.4 28.8 23 32.2 20 34.2C17 32.2 12.6 28.8 10.5 23.4L8.8 9.6L20 5.8Z"
              fill={`url(#${bodyGradId})`}
              stroke="#FFFFFF"
              strokeWidth="0.9"
              strokeLinejoin="round"
            />
            {/* Metallic Specular Sheen */}
            <path
              d="M10.5 10.2L20 6.8L27 9.2L13.5 27.5L10.5 22V10.2Z"
              fill={`url(#${sheenGradId})`}
            />
            {/* Twin Crossed Silver Chevrons + Top Star */}
            <path
              d="M14 21.5L20 16L26 21.5"
              stroke="#FFFFFF"
              strokeWidth="2.6"
              strokeLinecap="round"
              strokeLinejoin="round"
            />
            <path
              d="M14.5 26.8L20 21.5L25.5 26.8"
              stroke={colors.rimLight}
              strokeWidth="2.3"
              strokeLinecap="round"
              strokeLinejoin="round"
            />
            <path
              d="M20 9.2L21.2 12L24 13.2L21.2 14.4L20 17.2L18.8 14.4L16 13.2L18.8 12L20 9.2Z"
              fill="#FFFFFF"
            />
          </>
        );

      case EloTier.gold:
        // GOLD: Imperial 24K Gold Winged Crest with Sunburst Bevel & 3-Jewel Royal Crown
        return (
          <>
            {/* Golden Laurel Wings */}
            <path
              d="M2.5 11.5L8.5 8V24.5L2.5 19.5V11.5ZM37.5 11.5L31.5 8V24.5L37.5 19.5V11.5Z"
              fill={`url(#${rimGradId})`}
              stroke={colors.rimDark}
              strokeWidth="1.5"
              strokeLinejoin="round"
            />
            {/* Outer Imperial Gold Rim */}
            <path
              d="M20 2.5L34 8.2L32.2 24.8C29.6 31.8 23.8 35.8 20 37.6C16.2 35.8 10.4 31.8 7.8 24.8L6 8.2L20 2.5Z"
              fill={`url(#${rimGradId})`}
              stroke={colors.rimDark}
              strokeWidth="1.9"
              strokeLinejoin="round"
            />
            {/* Inner Sunburst Gold Core */}
            <path
              d="M20 5.5L31.2 10L29.7 23.8C27.5 29.4 23 32.8 20 34.4C17 32.8 12.5 29.4 10.3 23.8L8.8 10L20 5.5Z"
              fill={`url(#${bodyGradId})`}
              stroke="#FEF9C3"
              strokeWidth="1"
              strokeLinejoin="round"
            />
            {/* Specular Sheen */}
            <path
              d="M10.5 10.5L20 6.5L27.5 9.5L13.5 28L10.5 22.5V10.5Z"
              fill={`url(#${sheenGradId})`}
            />
            {/* 3-Point Royal Crown with Jewels */}
            <path
              d="M12.5 25L11.2 15.5L16.4 19.5L20 12.8L23.6 19.5L28.8 15.5L27.5 25H12.5Z"
              fill="#FFFFFF"
              stroke={colors.rimDark}
              strokeWidth="1.2"
              strokeLinejoin="round"
            />
            <circle cx="20" cy="11.2" r="1.3" fill="#FEF08A" />
            <circle cx="11" cy="14" r="1.1" fill="#FEF08A" />
            <circle cx="29" cy="14" r="1.1" fill="#FEF08A" />
          </>
        );

      case EloTier.platinum:
        // PLATINUM: Iridescent Cyan-Titanium Hexagonal Crest with Twin Wing Blades & 8-Point Compass Star
        return (
          <>
            {/* Layered Titanium Wing Blades */}
            <path
              d="M2 10L8.5 6.8V25.5L2 19.5V10ZM38 10L31.5 6.8V25.5L38 19.5V10Z"
              fill={`url(#${rimGradId})`}
              stroke={colors.rimDark}
              strokeWidth="1.5"
              strokeLinejoin="round"
            />
            {/* Outer Hexagonal Titanium Frame */}
            <polygon
              points="20,2 33.8,9.2 33.8,25.8 20,38 6.2,25.8 6.2,9.2"
              fill={`url(#${rimGradId})`}
              stroke={colors.rimDark}
              strokeWidth="1.9"
              strokeLinejoin="round"
            />
            {/* Inner Cyan-Platinum Core */}
            <polygon
              points="20,5.2 30.8,10.8 30.8,24.4 20,34.6 9.2,24.4 9.2,10.8"
              fill={`url(#${bodyGradId})`}
              stroke="#ECFEFF"
              strokeWidth="1"
              strokeLinejoin="round"
            />
            {/* Specular Sheen */}
            <polygon
              points="20,5.5 28.5,10 14,29 9.5,24 9.5,11"
              fill={`url(#${sheenGradId})`}
            />
            {/* 8-Point Celestial Compass Star */}
            <polygon
              points="20,12 22,18 28,20 22,22 20,28 18,22 12,20 18,18"
              fill="#A5F3FC"
              transform="rotate(45 20 20)"
            />
            <path
              d="M20 9.5L22.5 17.5L30.5 20L22.5 22.5L20 30.5L17.5 22.5L9.5 20L17.5 17.5L20 9.5Z"
              fill="#FFFFFF"
              stroke={colors.rimDark}
              strokeWidth="0.9"
            />
            <circle cx="20" cy="20" r="2.2" fill={colors.stop3} />
          </>
        );

      case EloTier.diamond:
        // DIAMOND: Prismatic Amethyst & Sapphire Crystal with Floating Shards & Brilliant-Cut Solitaire Gem
        return (
          <>
            {/* Floating Prismatic Crystal Shards */}
            <polygon
              points="1.5,14.5 7.8,6.5 7.8,26"
              fill={`url(#${rimGradId})`}
              stroke={colors.rimDark}
              strokeWidth="1.4"
            />
            <polygon
              points="38.5,14.5 32.2,6.5 32.2,26"
              fill={`url(#${rimGradId})`}
              stroke={colors.rimDark}
              strokeWidth="1.4"
            />
            {/* Top Crown Crystal Shard */}
            <polygon
              points="20,1 24.5,5.5 20,8.5 15.5,5.5"
              fill="#F5F3FF"
              stroke={colors.rimDark}
              strokeWidth="1.2"
            />
            {/* Outer Faceted Diamond Shield */}
            <polygon
              points="20,3 34.5,11.2 31.5,27.2 20,38.2 8.5,27.2 5.5,11.2"
              fill={`url(#${rimGradId})`}
              stroke={colors.rimDark}
              strokeWidth="1.9"
              strokeLinejoin="round"
            />
            {/* Inner Deep Amethyst Prism */}
            <polygon
              points="20,6 31.5,12.5 29,26 20,35 11,26 8.5,12.5"
              fill={`url(#${bodyGradId})`}
              stroke="#F5F3FF"
              strokeWidth="1"
              strokeLinejoin="round"
            />
            {/* Internal Refraction Facet Lines */}
            <line x1="8.5" y1="12.5" x2="31.5" y2="12.5" stroke="rgba(255,255,255,0.28)" strokeWidth="0.9" />
            <line x1="20" y1="6" x2="11" y2="26" stroke="rgba(255,255,255,0.22)" strokeWidth="0.9" />
            <line x1="20" y1="6" x2="29" y2="26" stroke="rgba(255,255,255,0.22)" strokeWidth="0.9" />
            {/* Center Brilliant-Cut Diamond Gem */}
            <polygon
              points="15.5,14 24.5,14 28,18.5 20,29.5 12,18.5"
              fill="#FFFFFF"
              stroke={colors.rimDark}
              strokeWidth="1.1"
              strokeLinejoin="round"
            />
            <polyline
              points="12,18.5 28,18.5"
              stroke={colors.stop3}
              strokeWidth="1.2"
            />
            <polyline
              points="15.5,14 17.5,18.5 20,29.5 22.5,18.5 24.5,14"
              fill="none"
              stroke={colors.stop2}
              strokeWidth="1.1"
            />
          </>
        );

      case EloTier.legend:
      default:
        // LEGEND: Sovereign Crimson Ruby & Molten Gold Grand Winged Crest
        return (
          <>
            {/* Grand Multi-Feather Golden Wings */}
            <path
              d="M1 9.5L9.5 6.5L8.2 26L1.8 19.5L1 9.5ZM39 9.5L30.5 6.5L31.8 26L38.2 19.5L39 9.5Z"
              fill="#FACC15"
              stroke="#854D0E"
              strokeWidth="1.5"
              strokeLinejoin="round"
            />
            {/* Top Sovereign Crown */}
            <polygon
              points="13.5,6.2 16.5,1.5 20,4.8 23.5,1.5 26.5,6.2"
              fill="#FEF08A"
              stroke="#854D0E"
              strokeWidth="1.2"
            />
            {/* Ruby & Gold Shield */}
            <path
              d="M20 4.5L33.8 9.5L31.8 25.8C29 32.2 23.5 36 20 38C16.5 36 11 32.2 8.2 25.8L6.2 9.5L20 4.5Z"
              fill={`url(#${bodyGradId})`}
              stroke="#FACC15"
              strokeWidth="2.2"
              strokeLinejoin="round"
            />
            <path
              d="M10.5 11L20 7.2L27.5 10L13.5 28L10.5 22.5V11Z"
              fill={`url(#${sheenGradId})`}
            />
            {/* Blazing Golden Star Emblem */}
            <path
              d="M20 10.2L22.6 16.4L29.2 17L24.2 21.4L25.8 28L20 24.4L14.2 28L15.8 21.4L10.8 17L17.4 16.4L20 10.2Z"
              fill="#FEF08A"
              stroke="#854D0E"
              strokeWidth="1.1"
              strokeLinejoin="round"
            />
            <circle cx="20" cy="20" r="2.2" fill="#FFFFFF" />
          </>
        );
    }
  };

  return (
    <div
      className={`relative inline-flex items-center justify-center shrink-0 select-none ${
        animateRankUp ? 'animate-rank-up-pop' : ''
      } ${className}`}
      title={`Rang ${EloCalculator.formatFullRank(elo)} (${elo} Elo)`}
    >
      <div
        className={`relative overflow-hidden rounded-xl flex items-center justify-center ${
          animateRankUp ? 'animate-rank-float' : ''
        }`}
      >
        <svg
          viewBox="0 0 40 40"
          width={pixelSize}
          height={pixelSize}
          fill="none"
          xmlns="http://www.w3.org/2000/svg"
          className="relative z-10"
        >
          <defs>
            {/* 4-Stop Metallic Body Gradient */}
            <linearGradient
              id={bodyGradId}
              x1="6"
              y1="4"
              x2="34"
              y2="37"
              gradientUnits="userSpaceOnUse"
            >
              <stop offset="0%" stopColor={colors.stop1} />
              <stop offset="32%" stopColor={colors.stop2} />
              <stop offset="72%" stopColor={colors.stop3} />
              <stop offset="100%" stopColor={colors.stop4} />
            </linearGradient>

            {/* Metallic Rim Bevel Gradient */}
            <linearGradient
              id={rimGradId}
              x1="4"
              y1="2"
              x2="36"
              y2="38"
              gradientUnits="userSpaceOnUse"
            >
              <stop offset="0%" stopColor={colors.rimLight} />
              <stop offset="50%" stopColor={colors.stop2} />
              <stop offset="100%" stopColor={colors.rimDark} />
            </linearGradient>

            {/* Specular Highlight Gloss */}
            <linearGradient
              id={sheenGradId}
              x1="8"
              y1="6"
              x2="26"
              y2="28"
              gradientUnits="userSpaceOnUse"
            >
              <stop offset="0%" stopColor="rgba(255,255,255,0.52)" />
              <stop offset="50%" stopColor="rgba(255,255,255,0.14)" />
              <stop offset="100%" stopColor="rgba(255,255,255,0)" />
            </linearGradient>
          </defs>
          {renderTierSvg()}
        </svg>
      </div>

      {showDivision && division && (
        <span
          className={`absolute -bottom-0.5 -right-0.5 z-20 text-white font-mono font-bold leading-none px-1 py-0.5 rounded text-[9px] border border-white/40 shadow-xs ${colors.badgeBgClass}`}
        >
          {division}
        </span>
      )}
    </div>
  );
};

export interface RankUpCelebrationModalProps {
  isOpen: boolean;
  onClose: () => void;
  previousElo: number;
  newElo: number;
  tierOverride?: EloTier;
  customTitle?: string;
}

/**
 * Interactive Rank-Up Celebration Modal displaying the animated metallic badge burst,
 * insignia details, and Elo progression.
 */
export const RankUpCelebrationModal: React.FC<RankUpCelebrationModalProps> = ({
  isOpen,
  onClose,
  previousElo,
  newElo,
  tierOverride,
  customTitle,
}) => {
  if (!isOpen) return null;

  const targetTier = tierOverride ?? EloCalculator.resolveTier(newElo);
  const theme = TIER_VISUAL_THEMES[targetTier];
  const promotion = EloCalculator.detectRankPromotion(previousElo, newElo);
  const rankLabel = tierOverride
    ? EloCalculator.formatFullRank(newElo)
    : promotion.newRankLabel;
  const delta = newElo - previousElo;

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/65 backdrop-blur-xs p-4"
      role="dialog"
      aria-modal="true"
      aria-label="Animation de promotion de rang"
    >
      <div className="relative w-full max-w-sm bg-[#181C20] text-white border-2 border-[#2C333B] rounded-3xl p-6 text-center space-y-5 shadow-2xl overflow-hidden">
        <button
          type="button"
          onClick={onClose}
          aria-label="Fermer l'animation de rang"
          className="absolute top-3.5 right-3.5 w-9 h-9 rounded-xl bg-[#23282E] hover:bg-[#2E353D] text-[#9CA3AF] hover:text-white flex items-center justify-center transition-colors cursor-pointer"
        >
          <X className="w-4 h-4" />
        </button>

        {/* Top Kicker */}
        <div className="inline-flex items-center gap-1.5 text-xs font-mono font-bold uppercase tracking-wider text-[#10B981]">
          <Sparkles className="w-3.5 h-3.5" />
          <span>
            {customTitle ??
              (promotion.promoted ? 'Promotion de Rang !' : 'Progression Elo')}
          </span>
        </div>

        {/* Center Animated Metallic Crest Stage */}
        <div className="py-3 flex flex-col items-center justify-center">
          <RankCrest
            elo={newElo}
            tierOverride={targetTier}
            size="xl"
            animateRankUp={true}
            shimmer={true}
          />
        </div>

        {/* Rank Title & Metallic Insignia */}
        <div className="space-y-1">
          <h2 className="font-display text-2xl font-extrabold tracking-tight text-white">
            Rang {rankLabel}
          </h2>
          <p className="text-xs font-medium text-[#9CA3AF]">
            Insigne : <span className="text-white font-semibold">{theme.insigniaLabel}</span>
          </p>
        </div>

        {/* Elo Transition Strip */}
        <div className="p-3.5 rounded-2xl bg-[#23282E] border border-[#343B44] flex items-center justify-around font-mono tabular-nums">
          <div className="text-left">
            <div className="text-[10px] font-sans text-[#9CA3AF]">Avant</div>
            <div className="text-sm font-bold text-[#CBD5E1]">{previousElo} Elo</div>
          </div>

          <div className="inline-flex items-center gap-1 text-xs font-extrabold text-[#10B981]">
            <ArrowUpRight className="w-4 h-4" />
            <span>{delta >= 0 ? `+${delta}` : delta} Elo</span>
          </div>

          <div className="text-right">
            <div className="text-[10px] font-sans text-[#9CA3AF]">Nouveau</div>
            <div className="text-sm font-extrabold text-white">{newElo} Elo</div>
          </div>
        </div>

        <button
          type="button"
          onClick={onClose}
          className="w-full min-h-[44px] py-2.5 px-4 rounded-2xl bg-[#15803D] hover:bg-[#166534] border-b-3 border-[#0D5226] active:border-b-0 active:translate-y-[1px] text-white font-display font-extrabold text-xs transition-all cursor-pointer"
        >
          Continuer
        </button>
      </div>
    </div>
  );
};
