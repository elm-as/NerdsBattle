export enum BattleStatus {
  matching = 'matching',
  active = 'active',
  finished = 'finished',
}

export enum BattleOutcome {
  victory = 'victory',
  defeat = 'defeat',
  draw = 'draw',
}

export enum BattleMode {
  ranked = 'ranked',
  solo = 'solo',
  friend = 'friend',
}

export enum EloTier {
  bronze = 'bronze',
  silver = 'silver',
  gold = 'gold',
  platinum = 'platinum',
  diamond = 'diamond',
  legend = 'legend',
}

export interface EloTierConfig {
  id: EloTier;
  label: string;
  kFactor: number;
  minWinDelta: number;
}

export const ELO_TIER_CONFIGS: Record<EloTier, EloTierConfig> = {
  [EloTier.bronze]: { id: EloTier.bronze, label: 'Bronze', kFactor: 40, minWinDelta: 3 },
  [EloTier.silver]: { id: EloTier.silver, label: 'Argent', kFactor: 32, minWinDelta: 3 },
  [EloTier.gold]: { id: EloTier.gold, label: 'Or', kFactor: 24, minWinDelta: 2 },
  [EloTier.platinum]: { id: EloTier.platinum, label: 'Platine', kFactor: 16, minWinDelta: 1 },
  [EloTier.diamond]: { id: EloTier.diamond, label: 'Diamant', kFactor: 10, minWinDelta: 1 },
  [EloTier.legend]: { id: EloTier.legend, label: 'Légende', kFactor: 10, minWinDelta: 1 },
};

export const INITIAL_ELO = 400;
export const MIN_ELO = 200;
export const MIN_LOSS_DELTA = 2;
export const MAX_DELTA = 36;

function clamp(val: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, val));
}

export const EloCalculator = {
  initialElo: INITIAL_ELO,
  minElo: MIN_ELO,
  minLossDelta: MIN_LOSS_DELTA,
  maxDelta: MAX_DELTA,

  resolveTier(elo: number): EloTier {
    if (elo < 1200) return EloTier.bronze;
    if (elo < 1500) return EloTier.silver;
    if (elo < 1800) return EloTier.gold;
    if (elo < 2100) return EloTier.platinum;
    if (elo < 2400) return EloTier.diamond;
    return EloTier.legend;
  },

  resolveDivision(elo: number): string {
    if (elo >= 2400) return '';
    const sub = clamp(elo, 0, 2399) % 300;
    if (sub < 100) return 'III';
    if (sub < 200) return 'II';
    return 'I';
  },

  formatFullRank(elo: number): string {
    const tier = this.resolveTier(elo);
    const label = ELO_TIER_CONFIGS[tier].label;
    const division = this.resolveDivision(elo);
    if (!division) return label;
    return `${label} ${division}`;
  },

  detectRankPromotion(
    previousElo: number,
    newElo: number
  ): {
    promoted: boolean;
    tierChanged: boolean;
    divisionChanged: boolean;
    previousTier: EloTier;
    newTier: EloTier;
    previousRankLabel: string;
    newRankLabel: string;
  } {
    const previousTier = this.resolveTier(previousElo);
    const newTier = this.resolveTier(newElo);
    const previousDiv = this.resolveDivision(previousElo);
    const newDiv = this.resolveDivision(newElo);
    const previousRankLabel = this.formatFullRank(previousElo);
    const newRankLabel = this.formatFullRank(newElo);

    const tierOrder = [
      EloTier.bronze,
      EloTier.silver,
      EloTier.gold,
      EloTier.platinum,
      EloTier.diamond,
      EloTier.legend,
    ];
    const prevTierIdx = tierOrder.indexOf(previousTier);
    const newTierIdx = tierOrder.indexOf(newTier);
    const tierChanged = newTierIdx > prevTierIdx;

    const divOrder: Record<string, number> = { III: 1, II: 2, I: 3, '': 4 };
    const divisionChanged =
      newElo > previousElo &&
      (tierChanged || (newTierIdx === prevTierIdx && (divOrder[newDiv] ?? 0) > (divOrder[previousDiv] ?? 0)));

    return {
      promoted: tierChanged || divisionChanged,
      tierChanged,
      divisionChanged,
      previousTier,
      newTier,
      previousRankLabel,
      newRankLabel,
    };
  },

  calculateKFactor(playerElo: number): number {
    const tier = this.resolveTier(playerElo);
    return ELO_TIER_CONFIGS[tier].kFactor;
  },

  calculateDelta(params: {
    playerElo: number;
    opponentElo: number;
    outcome: BattleOutcome;
  }): number {
    const { playerElo, opponentElo, outcome } = params;
    const tier = this.resolveTier(playerElo);
    const config = ELO_TIER_CONFIGS[tier];
    const kFactor = config.kFactor;

    const eloDifference = clamp(opponentElo - playerElo, -400, 400);
    const exponent = eloDifference / 400.0;
    const expectedScore = 1.0 / (1.0 + Math.pow(10.0, exponent));

    const actualScore =
      outcome === BattleOutcome.victory
        ? 1.0
        : outcome === BattleOutcome.draw
        ? 0.5
        : 0.0;

    const rawDelta = Math.round(kFactor * (actualScore - expectedScore));

    if (outcome === BattleOutcome.victory) {
      return clamp(rawDelta, config.minWinDelta, MAX_DELTA);
    }
    if (outcome === BattleOutcome.defeat) {
      return clamp(rawDelta, -MAX_DELTA, -MIN_LOSS_DELTA);
    }
    return clamp(rawDelta, -MAX_DELTA, MAX_DELTA);
  },

  describeMatchPerformance(params: {
    playerElo: number;
    opponentElo: number;
    outcome: BattleOutcome;
  }): string {
    const { playerElo, opponentElo, outcome } = params;
    const tier = this.resolveTier(playerElo);
    const label = ELO_TIER_CONFIGS[tier].label;
    const diff = opponentElo - playerElo;

    if (outcome === BattleOutcome.victory) {
      if (
        tier === EloTier.legend ||
        tier === EloTier.diamond ||
        tier === EloTier.platinum
      ) {
        return `Victoire au sommet (${label}) : chaque point arraché vaut de l'or.`;
      }
      if (diff >= 100) return 'Exploit face à un adversaire nettement supérieur !';
      if (diff <= -100) return 'Victoire logique confirmant ton rang.';
      return 'Belle victoire équilibrée.';
    }

    if (outcome === BattleOutcome.defeat) {
      if (diff <= -100) {
        return 'Attention : lourde sanction face à un adversaire moins bien classé.';
      }
      if (diff >= 100) {
        return 'Défaite honorable face à un joueur de calibre supérieur.';
      }
      return "Duel serré, la revanche t'attend.";
    }

    return 'Match nul âprement disputé.';
  },

  calculateXpGained(playerScore: number, outcome: BattleOutcome): number {
    return playerScore * 20 + (outcome === BattleOutcome.victory ? 50 : 10);
  },

  formatEloDeltaIndicator(eloDelta: number, mode: BattleMode): {
    text: string;
    direction: 'up' | 'down' | 'neutral';
    opponentRank?: string;
  } {
    if (mode === BattleMode.solo || eloDelta === 0) {
      return {
        text: '0 Elo',
        direction: 'neutral',
      };
    }
    if (eloDelta > 0) {
      return {
        text: `+${eloDelta} Elo`,
        direction: 'up',
      };
    }
    return {
      text: `${eloDelta} Elo`,
      direction: 'down',
    };
  },

  buildWeeklyStreakDays(params: {
    streakDays: number;
    duelsToday: number;
    todayDayOfWeek?: number; // 0 (Sun) - 6 (Sat)
  }): Array<{
    key: string;
    label: string;
    status: 'completed' | 'today-pending' | 'upcoming';
    isToday: boolean;
  }> {
    const { streakDays, duelsToday, todayDayOfWeek = new Date().getDay() } = params;
    // Convert JS Sunday=0..Saturday=6 to Monday=0..Sunday=6
    const todayIdx = (todayDayOfWeek + 6) % 7;
    const labels = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    const completedToday = duelsToday > 0;

    return labels.map((label, idx) => {
      const isToday = idx === todayIdx;
      if (isToday) {
        return {
          key: `day-${idx}`,
          label,
          status: completedToday ? 'completed' : 'today-pending',
          isToday: true,
        };
      }
      if (idx < todayIdx) {
        const daysAgo = todayIdx - idx;
        const coveredDays = completedToday ? streakDays - 1 : streakDays;
        return {
          key: `day-${idx}`,
          label,
          status: daysAgo <= coveredDays && streakDays > 0 ? 'completed' : 'upcoming',
          isToday: false,
        };
      }
      return {
        key: `day-${idx}`,
        label,
        status: 'upcoming',
        isToday: false,
      };
    });
  },
};

export const AcademicLevelRules = {
  resolveNextAcademicLevel(currentLevelId: string): string | null {
    const baseLevel = currentLevelId.split('-')[0].trim().toLowerCase();
    switch (baseLevel) {
      case 'sixieme':
        return 'cinquieme';
      case 'cinquieme':
        return 'quatrieme';
      case 'quatrieme':
        return 'troisieme';
      case 'troisieme':
        return 'seconde';
      case 'seconde':
        return 'premiere';
      case 'premiere':
        return 'terminale';
      case 'terminale':
      default:
        return null;
    }
  },

  resolveBaseLevel(levelId?: string | null): string | null {
    if (!levelId) return null;
    const clean = levelId.trim().toLowerCase();
    if (!clean || clean === 'tous') return null;
    const rawBase = clean.split(/[-\s]+/)[0].trim();
    switch (rawBase) {
      case '6ème':
      case '6eme':
      case '6e':
      case 'sixième':
      case 'sixieme':
        return 'sixieme';
      case '5ème':
      case '5eme':
      case '5e':
      case 'cinquième':
      case 'cinquieme':
        return 'cinquieme';
      case '4ème':
      case '4eme':
      case '4e':
      case 'quatrième':
      case 'quatrieme':
        return 'quatrieme';
      case '3ème':
      case '3eme':
      case '3e':
      case 'troisième':
      case 'troisieme':
        return 'troisieme';
      case '2nde':
      case '2de':
      case 'seconde':
        return 'seconde';
      case '1ère':
      case '1ere':
      case '1re':
      case 'première':
      case 'premiere':
        return 'premiere';
      case 'tle':
      case 'term':
      case 'terminale':
        return 'terminale';
      default:
        return rawBase;
    }
  },

  formatLevelName(levelId?: string | null): string {
    if (!levelId) return 'Terminale';
    const parts = levelId.trim().split(/[-\s]+/);
    const base = this.resolveBaseLevel(parts[0]) || parts[0].toLowerCase();
    const serie =
      parts.length > 1
        ? ` ${parts
            .slice(1)
            .map((p) => p.toUpperCase())
            .filter((p) => p !== 'SERIE' && p !== 'SÉRIE')
            .join(' ')}`
        : '';

    switch (base) {
      case 'sixieme':
        return `6ème${serie}`;
      case 'cinquieme':
        return `5ème${serie}`;
      case 'quatrieme':
        return `4ème${serie}`;
      case 'troisieme':
        return `3ème${serie}`;
      case 'seconde':
        return `Seconde${serie}`;
      case 'premiere':
        return `Première${serie}`;
      case 'terminale':
        return `Terminale${serie}`;
      default:
        return levelId.toUpperCase();
    }
  },

  normalizeSubjectId(id: string): string {
    const cleaned = id.trim().toLowerCase();
    return cleaned === 'histoire_geo' ? 'histoire' : cleaned;
  },

  extractSeries(level: string): string | null {
    const parts = level.trim().toLowerCase().split(/[-\s]+/);
    if (parts.length < 2) return null;
    const tail = parts[parts.length - 1].toUpperCase();
    if (['A', 'A1', 'A2', 'C', 'D'].includes(tail)) {
      return tail;
    }
    return null;
  },

  isSubjectAvailableForLevel(
    subjectId: string,
    level: string,
    seriesAvailability: string[] | null
  ): boolean {
    if (!level || level.toLowerCase() === 'tous') return true;
    const normalizedId = this.normalizeSubjectId(subjectId);
    const cleanLevel = this.resolveBaseLevel(level) || level.split('-')[0].trim().toLowerCase();

    if (normalizedId === 'philosophie') {
      return cleanLevel === 'premiere' || cleanLevel === 'terminale';
    }
    if (
      normalizedId === 'edhc' ||
      normalizedId === 'education-musicale' ||
      normalizedId === 'eps'
    ) {
      return ['sixieme', 'cinquieme', 'quatrieme', 'troisieme'].includes(
        cleanLevel
      );
    }
    if (normalizedId === 'espagnol' || normalizedId === 'allemand') {
      if (cleanLevel === 'sixieme' || cleanLevel === 'cinquieme') {
        return false;
      }
    }

    const series = this.extractSeries(level);
    if (series !== null && seriesAvailability !== null) {
      return seriesAvailability.includes(series.toUpperCase());
    }

    return true;
  },
};

/** Destination interne après connexion ; `//site` ou `/\\site` mèneraient hors de l'app. */
export function safeNextPath(next: string | null | undefined, fallback = '/'): string {
  return next && /^\/(?![/\\])/.test(next) ? next : fallback;
}

export function resolveRouteRedirect(params: {
  isAuthenticated: boolean;
  isProfileCompleted: boolean;
  pathname: string;
  search?: string;
  /** Profil invité local (pas de compte serveur) : peut ouvrir /sign-in pour créer un compte. */
  isGuest?: boolean;
}): string | null {
  const { isAuthenticated, isProfileCompleted, pathname, search = '', isGuest = false } = params;
  const searchParams = new URLSearchParams(search.startsWith('?') ? search.slice(1) : search);
  const nextParam = searchParams.get('next');
  const encodedNext = nextParam && nextParam.length > 0 ? encodeURIComponent(nextParam) : null;
  const fullUri = `${pathname}${search ? (search.startsWith('?') ? search : `?${search}`) : ''}`;

  if (pathname === '/login') {
    return encodedNext ? `/sign-in?mode=signin&next=${encodedNext}` : '/sign-in?mode=signin';
  }
  if (pathname === '/signup' || pathname === '/register') {
    return encodedNext ? `/sign-in?mode=signup&next=${encodedNext}` : '/sign-in?mode=signup';
  }
  if (pathname === '/auth/callback' || pathname === '/play') return '/';
  if (pathname === '/leaderboards') return '/leaderboard';
  if (pathname === '/friends') return '/profile?tab=friends';
  if (pathname.startsWith('/course/')) {
    const slug = pathname.slice('/course/'.length);
    return slug.length === 0 ? '/courses' : `/courses/${slug}`;
  }

  // Lien reçu d'un ami : on joue tout de suite, sans compte ni configuration.
  if (pathname.startsWith('/defi/')) return null;

  if (isAuthenticated) {
    if (!isProfileCompleted) {
      if (pathname === '/onboarding') return null;
      // Compte existant sur un nouveau téléphone, ou inscription : pas de détour par la configuration.
      if (pathname === '/sign-in' && isGuest) return null;
      const candidateNext =
        nextParam ?? (fullUri !== '/' && pathname !== '/sign-in' ? fullUri : null);
      if (candidateNext && candidateNext.length > 0) {
        return `/onboarding?next=${encodeURIComponent(candidateNext)}`;
      }
      return '/onboarding';
    }

    if (pathname === '/sign-in' && (isGuest || searchParams.get('mode') === 'reset')) {
      return null;
    }
    if (pathname === '/onboarding' || pathname === '/sign-in') {
      return safeNextPath(nextParam);
    }

    return null;
  }

  if (pathname === '/onboarding') {
    return '/sign-in';
  }
  if (pathname === '/profile') {
    return `/sign-in?next=${encodeURIComponent(fullUri)}`;
  }
  if (pathname === '/battle') {
    const mode = searchParams.get('mode') ?? 'ranked';
    if (mode !== 'solo') {
      return `/sign-in?next=${encodeURIComponent(fullUri)}`;
    }
  }

  return null;
}
