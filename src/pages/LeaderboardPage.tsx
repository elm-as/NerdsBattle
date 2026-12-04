import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  Building2,
  Users,
  Swords,
  Shield,
  MapPin,
  Trophy,
  Sparkles,
} from 'lucide-react';
import { useAppState } from '../context/AppStateContext';
import { AcademicLevelRules, EloCalculator, EloTier } from '../logic/elo';
import { resolveCompetitiveLeagueGroup } from '../data/socialRepository';
import {
  RankCrest,
  RankUpCelebrationModal,
  TIER_VISUAL_THEMES,
} from '../components/RankCrest';

const RANK_CATEGORIES = [
  {
    tier: EloTier.bronze,
    name: 'Bronze',
    minElo: 200,
    prevElo: 380,
    sampleElo: 400,
    rangeLabel: '200–1199',
  },
  {
    tier: EloTier.silver,
    name: 'Argent',
    minElo: 1200,
    prevElo: 1185,
    sampleElo: 1210,
    rangeLabel: '1200–1499',
  },
  {
    tier: EloTier.gold,
    name: 'Or',
    minElo: 1500,
    prevElo: 1488,
    sampleElo: 1515,
    rangeLabel: '1500–1799',
  },
  {
    tier: EloTier.platinum,
    name: 'Platine',
    minElo: 1800,
    prevElo: 1790,
    sampleElo: 1812,
    rangeLabel: '1800–2099',
  },
  {
    tier: EloTier.diamond,
    name: 'Diamant',
    minElo: 2100,
    prevElo: 2092,
    sampleElo: 2110,
    rangeLabel: '2100–2399',
  },
  {
    tier: EloTier.legend,
    name: 'Légende',
    minElo: 2400,
    prevElo: 2394,
    sampleElo: 2410,
    rangeLabel: '2400+',
  },
];

export const LeaderboardPage: React.FC = () => {
  const navigate = useNavigate();
  const { profile, topPlayers, topSchools, selectedSubjectId } = useAppState();
  const [activeTab, setActiveTab] = useState<'league' | 'general' | 'schools'>(
    'general'
  );
  const [previewRankTier, setPreviewRankTier] = useState<
    (typeof RANK_CATEGORIES)[number] | null
  >(null);

  const playerElo = profile?.elo ?? EloCalculator.initialElo;
  const fullRank = EloCalculator.formatFullRank(playerElo);
  const currentTier = EloCalculator.resolveTier(playerElo);
  const leagueInfo = resolveCompetitiveLeagueGroup(playerElo, 1);

  const nextTierIndex =
    RANK_CATEGORIES.findIndex((t) => t.tier === currentTier) + 1;
  const nextTier =
    nextTierIndex > 0 && nextTierIndex < RANK_CATEGORIES.length
      ? RANK_CATEGORIES[nextTierIndex]
      : null;
  const currentTierObj =
    RANK_CATEGORIES.find((t) => t.tier === currentTier) ?? RANK_CATEGORIES[0];
  const progressPercent = nextTier
    ? Math.min(
        100,
        Math.max(
          5,
          Math.round(
            ((playerElo - currentTierObj.minElo) /
              Math.max(1, nextTier.minElo - currentTierObj.minElo)) *
              100
          )
        )
      )
    : 100;

  // Players belonging to the same Rank category form the internal League Group
  const myLeaguePlayers = React.useMemo(() => {
    const filtered = topPlayers.filter(
      (p) =>
        EloCalculator.resolveTier(p.elo).toLowerCase() ===
        currentTier.toLowerCase()
    );
    return filtered.map((p, idx) => ({
      ...p,
      rank: idx + 1,
    }));
  }, [topPlayers, currentTier]);

  const displayedPlayers =
    activeTab === 'league' ? myLeaguePlayers : topPlayers;

  return (
    <div className="w-full space-y-5">
      {/* 1. Distinct Elo / Rang / Ligue Hero Card */}
      <section
        className="bg-[#181C20] text-white border-2 border-[#262B31] rounded-2xl p-4 sm:p-5 shadow-[0_4px_0_0_#0F1215] space-y-3"
        aria-label="Statut compétitif"
      >
        <div className="flex items-center justify-between gap-2.5">
          <div className="flex items-center gap-2.5 min-w-0 flex-1 overflow-hidden">
            <button
              type="button"
              onClick={() => setPreviewRankTier(currentTierObj)}
              aria-label="Voir l'animation de ton rang"
              className="relative flex items-center justify-center shrink-0 transition-transform hover:scale-105 active:scale-95 cursor-pointer"
            >
              <RankCrest elo={playerElo} size={42} shimmer={true} />
            </button>

            <div className="min-w-0 flex-1 overflow-hidden">
              <h1 className="font-display font-extrabold text-base sm:text-lg text-white leading-tight truncate">
                Ligue {currentTierObj.name}
              </h1>
              <div className="font-mono tabular-nums text-xs font-bold text-[#10B981] truncate mt-0.5">
                {playerElo} Elo · {fullRank}
              </div>
            </div>
          </div>

          <button
            type="button"
            onClick={() =>
              navigate(`/battle?mode=ranked&subject=${selectedSubjectId}`)
            }
            className="h-9 px-3 rounded-xl bg-[#15803D] hover:bg-[#166534] border-b-3 border-[#0D5226] active:border-b-0 active:translate-y-[2px] text-white font-display font-bold text-xs inline-flex items-center gap-1.5 shrink-0 transition-all cursor-pointer"
          >
            <Swords className="w-3.5 h-3.5 shrink-0" />
            <span>Jouer</span>
          </button>
        </div>

        {/* Progress Bar to Next Rank */}
        <div className="pt-2.5 border-t border-[#262B31] space-y-1.5">
          <div className="flex items-center justify-between gap-2 text-[11px]">
            <span className="font-semibold text-[#9CA3AF] truncate">
              {nextTier
                ? `Prochain rang : ${nextTier.name}`
                : 'Palier Suprême atteint'}
            </span>
            <span className="font-mono tabular-nums font-bold text-[#10B981] shrink-0">
              {nextTier
                ? `${playerElo}/${nextTier.minElo} (${progressPercent}%)`
                : '100%'}
            </span>
          </div>
          <svg
            className="w-full h-2 bg-[#23282E] rounded-full overflow-hidden border border-[#343B44] block"
            aria-hidden="true"
          >
            <rect
              x="0"
              y="0"
              width={`${progressPercent}%`}
              height="100%"
              rx="4"
              fill="#10B981"
            />
          </svg>
        </div>
      </section>

      {/* 2. Tactile 3-Button Tab Switcher: Général / Ma Ligue / Lycées */}
      <div
        role="tablist"
        aria-label="Type de classement"
        className="grid grid-cols-3 gap-2.5"
      >
        <button
          role="tab"
          aria-selected={activeTab === 'general'}
          type="button"
          onClick={() => setActiveTab('general')}
          className={`min-h-[44px] py-2 px-2.5 rounded-2xl border-2 font-display font-extrabold text-xs flex items-center justify-center gap-1.5 transition-all cursor-pointer active:translate-y-[1px] ${
            activeTab === 'general'
              ? 'bg-[#181C20] border-[#181C20] text-white shadow-[0_3px_0_0_#0B0D0F]'
              : 'bg-white border-[#E4E2DC] text-[#525866] hover:text-[#111418] shadow-[0_3px_0_0_#E4E2DC]'
          }`}
        >
          <Users className="w-3.5 h-3.5 shrink-0" />
          <span>Général</span>
        </button>

        <button
          role="tab"
          aria-selected={activeTab === 'league'}
          type="button"
          onClick={() => setActiveTab('league')}
          className={`min-h-[44px] py-2 px-2.5 rounded-2xl border-2 font-display font-extrabold text-xs flex items-center justify-center gap-1.5 transition-all cursor-pointer active:translate-y-[1px] ${
            activeTab === 'league'
              ? 'bg-[#181C20] border-[#181C20] text-white shadow-[0_3px_0_0_#0B0D0F]'
              : 'bg-white border-[#E4E2DC] text-[#525866] hover:text-[#111418] shadow-[0_3px_0_0_#E4E2DC]'
          }`}
        >
          <Trophy className="w-3.5 h-3.5 shrink-0" />
          <span>Ma Ligue</span>
        </button>

        <button
          role="tab"
          aria-selected={activeTab === 'schools'}
          type="button"
          onClick={() => setActiveTab('schools')}
          className={`min-h-[44px] py-2 px-2.5 rounded-2xl border-2 font-display font-extrabold text-xs flex items-center justify-center gap-1.5 transition-all cursor-pointer active:translate-y-[1px] ${
            activeTab === 'schools'
              ? 'bg-[#181C20] border-[#181C20] text-white shadow-[0_3px_0_0_#0B0D0F]'
              : 'bg-white border-[#E4E2DC] text-[#525866] hover:text-[#111418] shadow-[0_3px_0_0_#E4E2DC]'
          }`}
        >
          <Building2 className="w-3.5 h-3.5 shrink-0" />
          <span>Lycées</span>
        </button>
      </div>

      {/* 3. Standings Cards */}
      {activeTab !== 'schools' ? (
        <section className="space-y-2.5" aria-label="Classement des élèves">
          <div className="space-y-2">
            {displayedPlayers.map((entry) => {
              const isCurrentUser =
                profile &&
                (entry.id === profile.id ||
                  entry.name.toLowerCase() === profile.name.toLowerCase());
              const entryRankName = EloCalculator.formatFullRank(entry.elo);
              const rankBadgeStyle =
                entry.rank === 1
                  ? 'bg-[#FEF3C7] border-[#F59E0B] text-[#B45309]'
                  : entry.rank === 2
                  ? 'bg-[#F1F5F9] border-[#94A3B8] text-[#475569]'
                  : entry.rank === 3
                  ? 'bg-[#FFEDD5] border-[#F97316] text-[#C2410C]'
                  : 'bg-[#FAF9F5] border-[#E4E2DC] text-[#64748B]';

              return (
                <div
                  key={entry.id}
                  className={`rounded-2xl p-3 border-2 flex items-center justify-between gap-2.5 transition-colors ${
                    isCurrentUser
                      ? 'bg-[#F0FDF4] border-[#15803D] shadow-[0_3px_0_0_#BBF7D0]'
                      : 'bg-white border-[#E4E2DC] shadow-[0_3px_0_0_#E4E2DC]'
                  }`}
                >
                  <div className="flex items-center gap-2.5 min-w-0 flex-1 overflow-hidden">
                    <div
                      className={`w-8 h-8 rounded-xl border font-mono tabular-nums text-xs font-extrabold flex items-center justify-center shrink-0 ${rankBadgeStyle}`}
                    >
                      #{entry.rank}
                    </div>

                    <RankCrest elo={entry.elo} size={34} />

                    <div className="min-w-0 flex-1 overflow-hidden">
                      <div className="flex items-center gap-1.5 min-w-0">
                        <span className="font-display font-extrabold text-sm text-[#111418] truncate">
                          {entry.name}
                        </span>
                        {entry.playerTag && (
                          <span className="font-mono text-[10px] font-bold text-[#64748B] whitespace-nowrap shrink-0">
                            #{entry.playerTag}
                          </span>
                        )}
                        {isCurrentUser && (
                          <span className="text-[11px] font-bold text-[#15803D] whitespace-nowrap shrink-0">
                            · Toi
                          </span>
                        )}
                      </div>
                      <div className="text-[11px] text-[#64748B] truncate">
                        {AcademicLevelRules.formatLevelName(entry.levelId)} ·{' '}
                        {entryRankName}
                      </div>
                    </div>
                  </div>

                  <div className="text-right shrink-0 font-mono tabular-nums">
                    <div className="text-sm font-extrabold text-[#111418]">
                      {entry.elo} Elo
                    </div>
                    <div className="text-[11px] font-semibold text-[#15803D]">
                      {entry.winRate}% V
                    </div>
                  </div>
                </div>
              );
            })}
          </div>
        </section>
      ) : (
        <section
          className="space-y-2"
          aria-label="Classement des établissements"
        >
          {topSchools.map((school) => {
            const isUserSchool =
              profile?.schoolName &&
              school.name.toLowerCase() ===
                profile.schoolName.trim().toLowerCase();

            return (
              <div
                key={school.id}
                className={`rounded-2xl p-3.5 border-2 flex items-center justify-between gap-3 ${
                  isUserSchool
                    ? 'bg-[#F0FDF4] border-[#15803D] shadow-[0_3px_0_0_#BBF7D0]'
                    : 'bg-white border-[#E4E2DC] shadow-[0_3px_0_0_#E4E2DC]'
                }`}
              >
                <div className="flex items-center gap-2.5 min-w-0">
                  <div className="w-8 h-8 rounded-xl bg-[#FAF9F5] border border-[#E4E2DC] font-mono tabular-nums text-xs font-extrabold text-[#111418] flex items-center justify-center shrink-0">
                    #{school.rank}
                  </div>
                  <div className="min-w-0">
                    <div className="font-display font-extrabold text-sm text-[#111418] truncate">
                      {school.name}
                    </div>
                    <div className="text-[11px] text-[#64748B] flex items-center gap-1">
                      <MapPin className="w-3 h-3 shrink-0" />
                      <span className="truncate">{school.city}</span>
                    </div>
                  </div>
                </div>

                <div className="font-mono tabular-nums text-xs font-extrabold text-[#B45309] shrink-0">
                  {school.points} pts
                </div>
              </div>
            );
          })}
        </section>
      )}

      {/* 4. Individual Rank Categories (2 Cards per Row with Distinct Metallic Crests & Rank-Up Preview) */}
      <section className="space-y-2.5" aria-label="Rangs individuels">
        <div className="flex items-center justify-between px-0.5">
          <div className="flex items-center gap-2">
            <h2 className="font-display font-extrabold text-base text-[#111418]">
              Rangs (Elo)
            </h2>
            <span className="text-[11px] text-[#64748B]">
              · Touche un rang pour l’animation
            </span>
          </div>
          <Shield className="w-4 h-4 text-[#64748B]" />
        </div>

        <div className="grid grid-cols-2 gap-3">
          {RANK_CATEGORIES.map((tier) => {
            const isCurrent = tier.tier === currentTier;
            const visual = TIER_VISUAL_THEMES[tier.tier];
            return (
              <button
                key={tier.name}
                type="button"
                onClick={() => setPreviewRankTier(tier)}
                aria-label={`Aperçu promotion Rang ${tier.name}`}
                className={`min-h-[68px] text-left rounded-2xl p-3 border-2 flex items-center gap-3 transition-all cursor-pointer active:translate-y-[1px] ${
                  isCurrent
                    ? 'bg-[#181C20] border-[#181C20] text-white shadow-[0_3px_0_0_#0B0D0F]'
                    : `${visual.cardClass} text-[#111418] shadow-[0_3px_0_0_#E4E2DC]`
                }`}
              >
                <RankCrest
                  elo={tier.sampleElo}
                  tierOverride={tier.tier}
                  size={40}
                  showDivision={false}
                  shimmer={isCurrent}
                />
                <div className="min-w-0 flex-1">
                  <div className="flex items-center justify-between gap-1">
                    <span className="font-display font-extrabold text-sm leading-tight truncate">
                      {tier.name}
                    </span>
                    <Sparkles
                      className={`w-3 h-3 shrink-0 ${
                        isCurrent ? 'text-[#10B981]' : 'text-[#64748B]'
                      }`}
                    />
                  </div>
                  <div
                    className={`font-mono tabular-nums text-[11px] ${
                      isCurrent
                        ? 'text-[#10B981] font-bold'
                        : 'text-[#475569] font-semibold'
                    }`}
                  >
                    {tier.rangeLabel}
                  </div>
                  <div
                    className={`text-[10px] truncate ${
                      isCurrent ? 'text-[#9CA3AF]' : 'text-[#64748B]'
                    }`}
                  >
                    {visual.insigniaLabel}
                  </div>
                </div>
              </button>
            );
          })}
        </div>
      </section>

      <RankUpCelebrationModal
        isOpen={previewRankTier !== null}
        onClose={() => setPreviewRankTier(null)}
        previousElo={previewRankTier?.prevElo ?? 400}
        newElo={previewRankTier?.sampleElo ?? 420}
        tierOverride={previewRankTier?.tier}
        customTitle={
          previewRankTier ? `Promotion Rang ${previewRankTier.name}` : undefined
        }
      />
    </div>
  );
};
