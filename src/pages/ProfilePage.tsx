import React, { useState } from 'react';
import { Link, useSearchParams, useNavigate } from 'react-router-dom';
import {
  User,
  Users,
  GraduationCap,
  ShieldCheck,
  Search,
  UserPlus,
  UserMinus,
  Ban,
  Swords,
  LogIn,
  LogOut,
  Lock,
  Award,
  Clock,
  Trophy,
  Flame,
  Target,
  Sparkles,
  Eye,
  EyeOff,
  Camera,
  GitBranch,
  Check,
  X,
} from 'lucide-react';
import { getSupabase } from '../lib/supabaseClient';
import { describeFriendAction } from '../data/friendsRepository';
import { useAppState, FriendModel } from '../context/AppStateContext';
import { AcademicLevelRules, EloCalculator } from '../logic/elo';
import { resolveCompetitiveLeagueGroup } from '../data/socialRepository';
import { RankCrest } from '../components/RankCrest';
import {
  StudentAvatar,
  ProfileIdentityModal,
} from '../components/StudentAvatar';
import {
  FriendRoomModal,
  LevelUpgradeModal,
  PremiumPassModal,
  StreakGoalModal,
  UserSearchModal,
} from '../components/Modals';
import { buildDashboardSeries } from '../logic/progressSeries';
import { readStreakGoal } from '../logic/streakGoal';

export const ProfilePage: React.FC = () => {
  const [searchParams] = useSearchParams();
  const navigate = useNavigate();
  const {
    profile,
    retention,
    isPremium,
    friends,
    friendRequestsSent,
    friendRequestsReceived,
    blockedUsers,
    pendingUpgrade,
    topPlayers,
    selectedSubjectId,
    updateProfileName,
    updateProfileAvatar,
    toggleProfilePrivacy,
    searchFriendByTag,
    addFriend,
    acceptFriendRequest,
    declineFriendRequest,
    cancelFriendRequest,
    removeFriend,
    blockUser,
    unblockUser,
    signOut,
    isOnlineAccount,
    recentDuels,
  } = useAppState();

  const initialTab = searchParams.get('tab') === 'friends' ? 'friends' : 'stats';
  const [activeTab, setActiveTab] = useState<'stats' | 'friends'>(initialTab);

  const [tagQuery, setTagQuery] = useState('');
  const [friendFilterQuery, setFriendFilterQuery] = useState('');
  const [isSearchingTag, setIsSearchingTag] = useState(false);
  const [searchedFriend, setSearchedFriend] = useState<FriendModel | null>(null);
  const [searchFeedback, setSearchFeedback] = useState<string | null>(null);

  const [isIdentityModalOpen, setIsIdentityModalOpen] = useState(false);
  const [isUserSearchModalOpen, setIsUserSearchModalOpen] = useState(false);
  const [isUpgradeModalOpen, setIsUpgradeModalOpen] = useState(false);
  const [isPremiumModalOpen, setIsPremiumModalOpen] = useState(false);
  const [isEventsPreviewOpen, setIsEventsPreviewOpen] = useState(false);
  const [eventPreRegistered, setEventPreRegistered] = useState(false);
  const [challengeFriendName, setChallengeFriendName] = useState<
    string | undefined
  >(undefined);
  const [isFriendRoomOpen, setIsFriendRoomOpen] = useState(false);
  const [isGoalOpen, setIsGoalOpen] = useState(false);

  if (!profile) {
    return (
      <div className="max-w-lg mx-auto my-12 bg-white border border-[#E6E4EE] rounded-2xl p-6 text-center space-y-3">
        <h1 className="font-display text-lg font-bold text-[#17142A]">
          Profil non connecté
        </h1>
        <button
          type="button"
          onClick={() => navigate('/sign-in')}
          className="px-5 py-2.5 bg-[#5B3DF5] text-white text-xs font-bold rounded-xl"
        >
          Connexion
        </button>
      </div>
    );
  }

  const totalGames = profile.wins + profile.losses;
  const winRatio =
    totalGames > 0 ? Math.round((profile.wins / totalGames) * 100) : 0;
  const fullRank = EloCalculator.formatFullRank(profile.elo);
  const leagueInfo = resolveCompetitiveLeagueGroup(profile.elo, 1);
  const formattedClass = AcademicLevelRules.formatLevelName(profile.levelId);
  const trustScore = profile.trustScore ?? 100;
  const isPseudoLocked = Boolean(
    profile.pseudoLockedUntil && profile.pseudoLockedUntil > Date.now()
  );

  const handleFriendSearch = async (e: React.FormEvent) => {
    e.preventDefault();
    const cleaned = tagQuery.trim();
    if (!cleaned) {
      setSearchFeedback('Tag ou pseudo requis (ex. NERD-9901)');
      setSearchedFriend(null);
      return;
    }
    setIsSearchingTag(true);
    setSearchFeedback(null);
    try {
      const found = await searchFriendByTag(cleaned);
      if (!found) {
        setSearchedFriend(null);
        setSearchFeedback('Aucun joueur trouvé avec ce tag');
      } else {
        setSearchedFriend(found);
        setSearchFeedback(null);
      }
    } finally {
      setIsSearchingTag(false);
    }
  };

  const handleAddFriend = async (friend: FriendModel) => {
    const status = await addFriend(friend);
    if (status === 'request_sent' || status === 'added') {
      setSearchedFriend(null);
      setTagQuery('');
    }
    setSearchFeedback(describeFriendAction(status, friend.name).message);
  };

  const filteredFriends = friends.filter((f) => {
    const q = friendFilterQuery.trim().toLowerCase();
    if (!q) return true;
    return (
      f.name.toLowerCase().includes(q) ||
      f.playerTag.toLowerCase().includes(q)
    );
  });

  const handleChallengeFriend = (friend: FriendModel) => {
    setChallengeFriendName(friend.name);
    setIsFriendRoomOpen(true);
  };

  const handleSignOut = async () => {
    await signOut();
    navigate('/');
  };

  const statCards = [
    {
      label: 'Victoires',
      value: `${profile.wins}`,
      sub: `${profile.losses} D`,
      icon: Trophy,
      iconStyle: 'bg-[#ECE8FF] text-[#5B3DF5]',
    },
    {
      label: 'Série',
      value: `${retention.streakDays} j`,
      sub: `Max ${Math.max(retention.streakDays, profile.winStreak)}`,
      icon: Flame,
      iconStyle: 'bg-[#FEF3C7] text-[#D97706]',
    },
    {
      label: 'Ratio V/D',
      value: `${winRatio}%`,
      sub: `${totalGames} matchs`,
      icon: Target,
      iconStyle: 'bg-[#DBEAFE] text-[#1D4ED8]',
    },
    {
      label: 'XP',
      value: `${profile.totalXp}`,
      sub: fullRank,
      icon: Sparkles,
      iconStyle: 'bg-[#EDE9FE] text-[#6D28D9]',
    },
  ];

  const series = buildDashboardSeries({
    currentElo: profile.elo,
    totalXp: profile.totalXp,
    recentDuels,
    retention,
  });
  const eloPath = (() => {
    const pts = series.eloSeries;
    if (pts.length < 2) return '';
    const min = Math.min(...pts.map((p) => p.elo));
    const max = Math.max(...pts.map((p) => p.elo));
    const span = Math.max(1, max - min);
    return pts
      .map((p, i) => `${i ? 'L' : 'M'}${((i / (pts.length - 1)) * 320).toFixed(1)} ${(80 - ((p.elo - min) / span) * 70).toFixed(1)}`)
      .join(' ');
  })();

  const badges = [
    {
      name: '1er Duel',
      requirement: '1 victoire',
      unlocked: profile.wins >= 1,
    },
    {
      name: '500 XP',
      requirement: `${profile.totalXp}/500`,
      unlocked: profile.totalXp >= 500,
    },
    {
      name: 'Régulier',
      requirement: '3j série',
      unlocked: retention.streakDays >= 3 || profile.winStreak >= 3,
    },
    {
      name: 'Argent',
      requirement: '1200 Elo',
      unlocked: profile.elo >= 1200,
    },
  ];

  return (
    <div className="w-full space-y-4">
      <header className="flex items-center gap-3.5">
        <button
          type="button"
          onClick={() => setIsIdentityModalOpen(true)}
          aria-label="Modifier la photo de profil et l'identité"
          className="relative shrink-0 cursor-pointer rounded-full ring-4 ring-lemon"
        >
          <StudentAvatar name={profile.name} avatarUrl={profile.avatarUrl} size={64} />
          <span className="absolute -bottom-1 -right-1 w-6 h-6 rounded-full bg-brand text-white flex items-center justify-center">
            <Camera className="w-3.5 h-3.5" />
          </span>
        </button>
        <div className="min-w-0">
          <h1 className="font-display font-extrabold text-2xl truncate">{profile.name}</h1>
          <div className="text-sm text-muted truncate">
            {formattedClass} · <span className="font-mono">#{profile.playerTag}</span>
          </div>
        </div>
      </header>

      <div role="tablist" aria-label="Sections du profil" className="grid grid-cols-2 gap-1 p-1 rounded-2xl bg-line">
        {(['stats', 'friends'] as const).map((t) => (
          <button
            key={t}
            role="tab"
            type="button"
            aria-selected={activeTab === t}
            onClick={() => setActiveTab(t)}
            className={`h-10 rounded-xl text-sm cursor-pointer inline-flex items-center justify-center gap-1.5 ${
              activeTab === t ? 'bg-white font-bold text-ink' : 'font-semibold text-[#4A4660]'
            }`}
          >
            {t === 'stats' ? 'Progression' : `Amis (${friends.length})`}
            {t === 'friends' && friendRequestsReceived.length > 0 && (
              <span className="px-1.5 rounded-full bg-coral text-white text-[11px] font-bold">
                +{friendRequestsReceived.length}
              </span>
            )}
          </button>
        ))}
      </div>

      {activeTab === 'stats' ? (
        <div className="space-y-3">
          <section aria-label="Ton Elo" className="nb-card p-5 space-y-3">
            <div className="flex items-baseline justify-between">
              <span className="font-display font-extrabold text-4xl">{profile.elo}</span>
              {series.hasRealRankedMatches && (
                <span className={`text-sm font-semibold ${series.netEloChange >= 0 ? 'text-ok' : 'text-coral-ink'}`}>
                  {series.netEloChange >= 0 ? '+' : ''}{series.netEloChange} sur tes {series.rankedMatchesCount} derniers duels
                </span>
              )}
            </div>
            <div className="text-sm text-muted">
              {fullRank} · prochain palier à {series.nextMilestoneElo} Elo ({series.eloToNextMilestone} à gagner)
            </div>
            {eloPath ? (
              <svg viewBox="0 0 320 90" className="w-full h-24" role="img" aria-label="Évolution de ton Elo">
                <path d={eloPath} fill="none" stroke="#5B3DF5" strokeWidth="3" strokeLinejoin="round" strokeLinecap="round" />
                <line x1="0" y1="88" x2="320" y2="88" stroke="#E6E4EE" />
              </svg>
            ) : (
              <p className="text-sm text-muted">Ta courbe apparaîtra après quelques duels classés.</p>
            )}
          </section>

          <div className="grid grid-cols-3 gap-2 text-center">
            <div className="nb-card px-2 py-3.5">
              <div className="font-mono text-xl">{winRatio} %</div>
              <div className="text-xs text-muted">victoires</div>
            </div>
            <div className="nb-card px-2 py-3.5">
              <div className="font-mono text-xl">{totalGames}</div>
              <div className="text-xs text-muted">duels joués</div>
            </div>
            <div className="nb-card px-2 py-3.5">
              <div className="font-mono text-xl">{Math.max(retention.streakDays, profile.winStreak)}</div>
              <div className="text-xs text-muted">meilleure série</div>
            </div>
          </div>

          <button
            type="button"
            onClick={() => setIsGoalOpen(true)}
            className="nb-card w-full h-14 px-5 flex items-center justify-between font-semibold cursor-pointer"
          >
            Objectif de série
            <span className="text-muted font-medium">{readStreakGoal()} jours / sem.</span>
          </button>

          {/* 6. Clean Photo, Privacy & Class Settings Card */}
          <section
            aria-label="Identité officielle et paramètres"
            className="bg-white border border-[#E6E4EE] rounded-2xl p-4 space-y-3.5"
          >
            {/* Row 1: Photo de Profil & Visibilité */}
            <div className="flex items-center justify-between gap-3">
              <div className="flex items-center gap-2.5 min-w-0">
                <StudentAvatar
                  name={profile.name}
                  avatarUrl={profile.avatarUrl}
                  size={38}
                />
                <div className="min-w-0">
                  <div className="font-display font-extrabold text-sm text-[#17142A] truncate">
                    Photo de profil
                  </div>
                  <div className="text-[11px] text-[#6A6680] flex items-center gap-1 truncate">
                    {profile.isPublicProfile ?? true ? (
                      <>
                        <Eye className="w-3 h-3 text-[#5B3DF5] shrink-0" />
                        <span>Profil public</span>
                      </>
                    ) : (
                      <>
                        <EyeOff className="w-3 h-3 text-[#6A6680] shrink-0" />
                        <span>Profil privé</span>
                      </>
                    )}
                  </div>
                </div>
              </div>

              <button
                type="button"
                data-testid="open-identity-modal-btn"
                onClick={() => setIsIdentityModalOpen(true)}
                className="min-h-[38px] px-3 py-1.5 rounded-xl bg-[#F7F6FB] hover:bg-[#ECEBF2] border border-[#E6E4EE] font-display font-bold text-xs text-[#17142A] shrink-0 transition-colors cursor-pointer"
              >
                Photo
              </button>
            </div>

            {/* Row 2: Academic Class & Official Bulletin Verification */}
            <div className="pt-3 border-t border-[#ECEBF2] flex items-center justify-between gap-3">
              <div className="flex items-center gap-2.5 min-w-0">
                <div className="w-[38px] h-[38px] rounded-2xl bg-[#F4F1FF] border border-[#DCD3FF] text-[#5B3DF5] flex items-center justify-center shrink-0">
                  <GraduationCap className="w-4 h-4" />
                </div>
                <div className="min-w-0">
                  <div className="font-display font-extrabold text-sm text-[#17142A] truncate">
                    {formattedClass}
                  </div>
                  <div className="text-[11px] text-[#6A6680] truncate">
                    Intégrité NerdsShield :{' '}
                    <strong className="text-[#5B3DF5] font-mono">
                      {trustScore}%
                    </strong>
                  </div>
                </div>
              </div>

              <button
                type="button"
                onClick={() => setIsUpgradeModalOpen(true)}
                className="min-h-[38px] px-3 py-1.5 rounded-xl bg-[#F7F6FB] hover:bg-[#ECEBF2] border border-[#E6E4EE] font-display font-bold text-xs text-[#17142A] shrink-0 transition-colors cursor-pointer"
              >
                Classe
              </button>
            </div>

            {pendingUpgrade && (
              <div className="p-3 bg-[#FFFBEB] border border-[#FDE68A] rounded-xl flex items-center gap-2 text-xs">
                <Clock className="w-4 h-4 text-[#B45309] shrink-0" />
                <span className="font-bold text-[#17142A] truncate">
                  {AcademicLevelRules.formatLevelName(pendingUpgrade.targetLevel)} en attente de validation
                </span>
              </div>
            )}

            {/* Footer Actions */}
            <div className="pt-3 border-t border-[#ECEBF2] grid grid-cols-2 gap-2.5">
              {!isPremium && (
                <button
                  type="button"
                  onClick={() => setIsPremiumModalOpen(true)}
                  className="min-h-[40px] py-2 px-3 rounded-xl bg-[#FFFBEB] hover:bg-[#FEF3C7] border-2 border-[#FDE68A] text-[#B45309] font-display font-bold text-xs flex items-center justify-center gap-1.5 transition-colors cursor-pointer"
                >
                  <ShieldCheck className="w-4 h-4 shrink-0" />
                  <span>Sans Pub</span>
                </button>
              )}

              {!isOnlineAccount && getSupabase() ? (
                <button
                  type="button"
                  onClick={() => navigate('/sign-in?mode=signup&next=%2Fprofile')}
                  className="min-h-[40px] py-2 px-3 rounded-xl bg-[#5B3DF5] hover:bg-[#4327D9] border-2 border-[#5B3DF5] text-white font-display font-bold text-xs flex items-center justify-center gap-1.5 transition-colors cursor-pointer"
                >
                  <LogIn className="w-4 h-4 shrink-0" />
                  <span>Se connecter</span>
                </button>
              ) : (
              <button
                type="button"
                onClick={handleSignOut}
                className="min-h-[40px] py-2 px-3 rounded-xl bg-[#F7F6FB] hover:bg-[#FEF2F2] border border-[#E6E4EE] hover:border-[#FECACA] text-[#6A6680] hover:text-[#DC2626] font-display font-bold text-xs flex items-center justify-center gap-1.5 transition-colors cursor-pointer"
              >
                <LogOut className="w-4 h-4 shrink-0" />
                <span>Sortir</span>
              </button>
              )}
            </div>
          </section>
        </div>
      ) : (
        /* Friends & Requests Tab (Compact, High-Density, Request/Accept Workflow) */
        <div className="space-y-3.5">
          {!isOnlineAccount && (
            <div className="flex flex-col sm:flex-row sm:items-center gap-2 justify-between px-3.5 py-3 rounded-2xl bg-[#FFFBEB] border-2 border-[#FDE68A]">
              <p className="text-xs font-semibold text-[#92400E]">
                Les amis sont liés à un compte : connecte-toi pour envoyer et recevoir des demandes.
              </p>
              {getSupabase() && (
                <Link
                  to="/sign-in?mode=signup&next=%2Fprofile"
                  className="shrink-0 h-8 px-3 inline-flex items-center justify-center rounded-lg bg-[#17142A] text-white text-[11px] font-bold"
                >
                  Créer un compte
                </Link>
              )}
            </div>
          )}
          {/* 1. Envoyer une demande par Tag ou Pseudo */}
          <section className="bg-white border border-[#E6E4EE] rounded-2xl p-3.5 space-y-2.5">
            <div className="flex items-center justify-between gap-2">
              <h2 className="font-display font-extrabold text-xs sm:text-sm text-[#17142A]">
                Inviter un élève
              </h2>
              <button
                type="button"
                data-testid="open-user-search-modal-btn"
                onClick={() => setIsUserSearchModalOpen(true)}
                className="h-7 px-2.5 rounded-lg bg-[#F4F1FF] hover:bg-[#ECE8FF] border border-[#DCD3FF] text-[#5B3DF5] font-display font-bold text-[11px] inline-flex items-center gap-1 whitespace-nowrap cursor-pointer"
              >
                <UserPlus className="w-3 h-3" />
                <span>Rechercher par pseudo</span>
              </button>
            </div>

            <form onSubmit={handleFriendSearch} className="flex gap-2">
              <div className="relative flex-1">
                <Search className="w-3.5 h-3.5 text-[#6A6680] absolute left-3 top-1/2 -translate-y-1/2 pointer-events-none" />
                <input
                  type="text"
                  aria-label="Tag d'ami"
                  value={tagQuery}
                  onChange={(e) => setTagQuery(e.target.value)}
                  placeholder="Ex. NERD-9901"
                  className="w-full h-9 pl-8 pr-3 bg-[#F7F6FB] border border-[#E6E4EE] rounded-xl text-xs text-[#17142A] font-mono focus:outline-none focus:border-[#5B3DF5]"
                />
              </div>
              <button
                type="submit"
                disabled={isSearchingTag}
                className="h-9 px-3 bg-[#17142A] hover:bg-[#3A3555] text-white font-display font-bold text-xs rounded-xl transition-colors whitespace-nowrap cursor-pointer"
              >
                {isSearchingTag ? '...' : 'Chercher'}
              </button>
            </form>

            {searchFeedback && (
              <p
                data-testid="friend-search-feedback"
                className="text-[11px] font-semibold text-[#5B3DF5]"
              >
                {searchFeedback}
              </p>
            )}

            {searchedFriend && (
              <div className="px-2.5 py-2 bg-[#F4F1FF] border border-[#DCD3FF] rounded-xl flex items-center justify-between gap-2">
                <div className="flex items-center gap-2 min-w-0 flex-1">
                  <RankCrest
                    elo={searchedFriend.elo}
                    size={24}
                    showDivision={false}
                  />
                  <div className="min-w-0 flex-1">
                    <div className="flex items-center gap-1.5 min-w-0">
                      <span className="font-display font-bold text-xs text-[#17142A] truncate leading-tight">
                        {searchedFriend.name}
                      </span>
                      <span className="font-mono text-[10px] font-semibold text-[#6A6680] whitespace-nowrap shrink-0 leading-tight">
                        #{searchedFriend.playerTag}
                      </span>
                    </div>
                    <div className="font-mono text-[10px] text-[#5B3DF5] font-bold whitespace-nowrap leading-tight mt-0.5">
                      {searchedFriend.elo} Elo ·{' '}
                      {EloCalculator.formatFullRank(searchedFriend.elo)}
                    </div>
                  </div>
                </div>

                <div className="flex items-center gap-1 shrink-0">
                  {friends.some(
                    (f) =>
                      f.id === searchedFriend.id ||
                      f.playerTag.toUpperCase() ===
                        searchedFriend.playerTag.toUpperCase()
                  ) ? (
                    <span className="px-2 py-1 rounded-lg bg-[#ECE8FF] text-[#5B3DF5] text-[10px] font-bold whitespace-nowrap">
                      Déjà ami
                    </span>
                  ) : friendRequestsSent.some(
                      (r) =>
                        r.id === searchedFriend.id ||
                        r.playerTag.toUpperCase() ===
                          searchedFriend.playerTag.toUpperCase()
                    ) ? (
                    <span className="px-2 py-1 rounded-lg bg-[#FEF3C7] text-[#B45309] text-[10px] font-bold whitespace-nowrap">
                      En attente
                    </span>
                  ) : (
                    <button
                      type="button"
                      data-testid="send-friend-request-btn"
                      onClick={() => handleAddFriend(searchedFriend)}
                      className="h-7 px-2.5 bg-[#5B3DF5] hover:bg-[#4327D9] text-white text-[11px] font-bold rounded-lg inline-flex items-center gap-1 whitespace-nowrap cursor-pointer"
                    >
                      <UserPlus className="w-3 h-3" />
                      <span>Demander</span>
                    </button>
                  )}
                  <button
                    type="button"
                    aria-label={`Bloquer ${searchedFriend.name}`}
                    onClick={() => {
                      blockUser(searchedFriend);
                      setSearchedFriend(null);
                      setSearchFeedback(`${searchedFriend.name} bloqué`);
                    }}
                    className="w-7 h-7 bg-white border border-[#E6E4EE] text-[#6A6680] hover:text-[#DC2626] rounded-lg flex items-center justify-center cursor-pointer"
                  >
                    <Ban className="w-3 h-3" />
                  </button>
                </div>
              </div>
            )}
          </section>

          {/* 2. Demandes reçues (Accepter / Refuser) & Demandes envoyées (En attente / Annuler) */}
          {(friendRequestsReceived.length > 0 ||
            friendRequestsSent.length > 0) && (
            <section
              aria-label="Demandes d'amis"
              className="bg-white border border-[#E6E4EE] rounded-2xl p-3.5 space-y-3"
            >
              {friendRequestsReceived.length > 0 && (
                <div className="space-y-1.5">
                  <div className="flex items-center justify-between">
                    <h2 className="font-display font-extrabold text-xs text-[#17142A]">
                      Demandes reçues ({friendRequestsReceived.length})
                    </h2>
                    <span className="text-[10px] font-bold text-[#5B3DF5]">
                      Accepter ou refuser
                    </span>
                  </div>
                  <div className="divide-y divide-[#ECEBF2] border border-[#E6E4EE] rounded-xl bg-[#F7F6FB] overflow-hidden">
                    {friendRequestsReceived.map((req) => (
                      <div
                        key={req.id}
                        className="px-2.5 py-2 flex items-center justify-between gap-2"
                      >
                        <div className="flex items-center gap-2 min-w-0 flex-1">
                          <RankCrest
                            elo={req.elo}
                            size={24}
                            showDivision={false}
                          />
                          <div className="min-w-0 flex-1">
                            <div className="font-display font-bold text-xs text-[#17142A] truncate leading-tight">
                              {req.name}
                            </div>
                            <div className="font-mono text-[10px] text-[#6A6680] whitespace-nowrap leading-tight mt-0.5">
                              <span className="font-bold text-[#5B3DF5]">
                                {req.elo} Elo
                              </span>{' '}
                              · #{req.playerTag}
                            </div>
                          </div>
                        </div>

                        <div className="flex items-center gap-1 shrink-0">
                          <button
                            type="button"
                            data-testid={`accept-request-${req.playerTag}`}
                            onClick={() => acceptFriendRequest(req.id)}
                            className="h-7 px-2 bg-[#5B3DF5] hover:bg-[#4327D9] text-white text-[10px] font-bold rounded-lg inline-flex items-center gap-1 whitespace-nowrap cursor-pointer"
                          >
                            <Check className="w-3 h-3" />
                            <span>Accepter</span>
                          </button>
                          <button
                            type="button"
                            data-testid={`decline-request-${req.playerTag}`}
                            onClick={() => declineFriendRequest(req.id)}
                            className="h-7 px-2 bg-white border border-[#E6E4EE] hover:border-[#FECACA] text-[#6A6680] hover:text-[#DC2626] text-[10px] font-bold rounded-lg inline-flex items-center gap-1 whitespace-nowrap cursor-pointer"
                          >
                            <X className="w-3 h-3" />
                            <span>Refuser</span>
                          </button>
                        </div>
                      </div>
                    ))}
                  </div>
                </div>
              )}

              {friendRequestsSent.length > 0 && (
                <div className="space-y-1.5">
                  <div className="flex items-center justify-between">
                    <h2 className="font-display font-extrabold text-xs text-[#17142A]">
                      Demandes envoyées ({friendRequestsSent.length})
                    </h2>
                    <span className="px-1.5 py-0.5 rounded-md bg-[#FEF3C7] text-[#B45309] text-[10px] font-bold">
                      En attente
                    </span>
                  </div>
                  <div className="divide-y divide-[#ECEBF2] border border-[#E6E4EE] rounded-xl bg-[#F7F6FB] overflow-hidden">
                    {friendRequestsSent.map((req) => (
                      <div
                        key={req.id}
                        data-testid={`sent-request-${req.playerTag}`}
                        className="px-2.5 py-2 flex items-center justify-between gap-2"
                      >
                        <div className="flex items-center gap-2 min-w-0 flex-1">
                          <RankCrest
                            elo={req.elo}
                            size={24}
                            showDivision={false}
                          />
                          <div className="min-w-0 flex-1">
                            <div className="flex items-center gap-1.5 min-w-0">
                              <span className="font-display font-bold text-xs text-[#17142A] truncate leading-tight">
                                {req.name}
                              </span>
                              <span className="font-mono text-[10px] font-semibold text-[#6A6680] whitespace-nowrap shrink-0 leading-tight">
                                #{req.playerTag}
                              </span>
                            </div>
                            <div className="font-mono text-[10px] text-[#6A6680] whitespace-nowrap leading-tight mt-0.5">
                              <span className="font-bold text-[#B45309]">
                                {req.elo} Elo
                              </span>{' '}
                              · {EloCalculator.formatFullRank(req.elo)}
                            </div>
                          </div>
                        </div>

                        <button
                          type="button"
                          aria-label={`Annuler la demande à ${req.name}`}
                          onClick={() => cancelFriendRequest(req.id)}
                          className="h-7 px-2.5 bg-white border border-[#E6E4EE] hover:border-[#FECACA] text-[#6A6680] hover:text-[#DC2626] text-[10px] font-bold rounded-lg whitespace-nowrap shrink-0 cursor-pointer"
                        >
                          Annuler
                        </button>
                      </div>
                    ))}
                  </div>
                </div>
              )}
            </section>
          )}

          {/* 3. Mes Amis (Compact, Scalable High-Density List) */}
          <section className="bg-white border border-[#E6E4EE] rounded-2xl p-3.5 space-y-2.5">
            <div className="flex items-center justify-between gap-2">
              <h2 className="font-display font-extrabold text-xs sm:text-sm text-[#17142A]">
                Mes Amis ({friends.length})
              </h2>

              {friends.length > 1 && (
                <div className="relative w-36">
                  <Search className="w-3 h-3 text-[#6A6680] absolute left-2.5 top-1/2 -translate-y-1/2 pointer-events-none" />
                  <input
                    type="text"
                    aria-label="Filtrer mes amis"
                    value={friendFilterQuery}
                    onChange={(e) => setFriendFilterQuery(e.target.value)}
                    placeholder="Filtrer…"
                    className="w-full h-7 pl-7 pr-2 bg-[#F7F6FB] border border-[#E6E4EE] rounded-lg text-[11px] text-[#17142A] focus:outline-none focus:border-[#5B3DF5]"
                  />
                </div>
              )}
            </div>

            {friends.length === 0 ? (
              <div className="p-3.5 rounded-xl bg-[#F7F6FB] border border-dashed border-[#E6E4EE] text-center">
                <p className="text-xs text-[#6A6680]">
                  Aucun ami pour l’instant · Accepte une demande ou invite par Tag
                </p>
              </div>
            ) : filteredFriends.length === 0 ? (
              <div className="p-3 rounded-xl bg-[#F7F6FB] border border-[#E6E4EE] text-center">
                <p className="text-xs text-[#6A6680]">
                  Aucun ami ne correspond à « {friendFilterQuery} »
                </p>
              </div>
            ) : (
              <div className="divide-y divide-[#ECEBF2] border border-[#E6E4EE] rounded-xl bg-[#F7F6FB] overflow-hidden max-h-[260px] overflow-y-auto">
                {filteredFriends.map((friend) => (
                  <div
                    key={friend.id}
                    data-testid={`friend-row-${friend.playerTag}`}
                    className="px-2.5 py-2 flex items-center justify-between gap-2 hover:bg-white transition-colors"
                  >
                    <div className="flex items-center gap-2 min-w-0 flex-1">
                      <div className="relative shrink-0">
                        <RankCrest
                          elo={friend.elo}
                          size={24}
                          showDivision={false}
                        />
                        <span
                          className={`w-2 h-2 rounded-full border border-white absolute -bottom-0.5 -right-0.5 ${
                            friend.isOnline === true
                              ? 'bg-[#16A34A]'
                              : 'bg-[#8E8AA3]'
                          }`}
                        />
                      </div>
                      <div className="min-w-0 flex-1">
                        <div className="flex items-center gap-1.5 min-w-0">
                          <span className="font-display font-bold text-xs text-[#17142A] truncate leading-tight">
                            {friend.name}
                          </span>
                          <span className="font-mono text-[10px] font-semibold text-[#6A6680] whitespace-nowrap shrink-0 leading-tight">
                            #{friend.playerTag}
                          </span>
                        </div>
                        <div className="font-mono text-[10px] text-[#6A6680] whitespace-nowrap leading-tight mt-0.5">
                          <span className="font-bold text-[#5B3DF5]">
                            {friend.elo} Elo
                          </span>{' '}
                          · {EloCalculator.formatFullRank(friend.elo)}
                        </div>
                      </div>
                    </div>

                    <div className="flex items-center gap-1 shrink-0">
                      <button
                        type="button"
                        onClick={() => handleChallengeFriend(friend)}
                        className="h-7 px-2.5 bg-[#5B3DF5] hover:bg-[#4327D9] text-white text-[11px] font-bold rounded-lg inline-flex items-center gap-1 transition-colors whitespace-nowrap cursor-pointer"
                      >
                        <Swords className="w-3 h-3" />
                        <span>Duel</span>
                      </button>
                      <button
                        type="button"
                        aria-label={`Retirer ${friend.name}`}
                        onClick={() => removeFriend(friend.id)}
                        className="w-7 h-7 bg-white border border-[#E6E4EE] text-[#6A6680] hover:text-[#DC2626] hover:border-[#FECACA] rounded-lg flex items-center justify-center transition-colors cursor-pointer"
                      >
                        <UserMinus className="w-3 h-3" />
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </section>

          {blockedUsers.length > 0 && (
            <section className="bg-white border border-[#E6E4EE] rounded-2xl p-3.5 space-y-1.5">
              <h2 className="font-display font-extrabold text-xs text-[#6A6680]">
                Bloqués ({blockedUsers.length})
              </h2>
              {blockedUsers.map((b) => (
                <div
                  key={b.id}
                  className="flex items-center justify-between text-xs py-1"
                >
                  <span className="font-semibold text-[#6A6680]">
                    {b.name} (#{b.playerTag})
                  </span>
                  <button
                    type="button"
                    onClick={() => unblockUser(b.id)}
                    className="text-[#5B3DF5] font-bold cursor-pointer"
                  >
                    Débloquer
                  </button>
                </div>
              ))}
            </section>
          )}
        </div>
      )}

      {/* Photo de Profil & Visibilité Modal */}
      <ProfileIdentityModal
        isOpen={isIdentityModalOpen}
        onClose={() => setIsIdentityModalOpen(false)}
        currentName={profile.name}
        playerTag={profile.playerTag}
        avatarUrl={profile.avatarUrl}
        isPublicProfile={profile.isPublicProfile ?? true}
        onSelectAvatar={(newUrl) => updateProfileAvatar(newUrl)}
        onTogglePrivacy={toggleProfilePrivacy}
      />

      {/* Clean Tactile Coupe Nationale Modal */}
      {isEventsPreviewOpen && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/55 backdrop-blur-[2px] p-4"
          role="dialog"
          aria-modal="true"
          aria-label="Architecture Coupe Nationale"
          onClick={
            (e) => {
              if (e.target === e.currentTarget) setIsEventsPreviewOpen(false);
            }
          }
        >
          <div className="w-full max-w-sm bg-white border border-[#E6E4EE] rounded-3xl overflow-hidden">
            {/* Modal Header */}
            <div className="px-4 py-3.5 bg-[#F7F6FB] border-b border-[#E6E4EE] flex items-center justify-between gap-2.5">
              <div className="flex items-center gap-2.5 min-w-0 flex-1 overflow-hidden">
                <div className="w-9 h-9 rounded-xl bg-[#FEF3C7] border border-[#FDE68A] text-[#B45309] flex items-center justify-center shrink-0">
                  <Trophy className="w-4 h-4" />
                </div>
                <div className="min-w-0 flex-1 overflow-hidden">
                  <h2 className="font-display font-extrabold text-sm text-[#17142A] truncate leading-tight">
                    Coupe Nationale
                  </h2>
                  <p className="text-[11px] text-[#6A6680] truncate leading-tight mt-0.5">
                    Format officiel inter-lycées
                  </p>
                </div>
              </div>
              <button
                type="button"
                onClick={() => setIsEventsPreviewOpen(false)}
                aria-label="Fermer l'aperçu tournoi"
                className="w-8 h-8 rounded-xl bg-white border border-[#E6E4EE] text-[#6A6680] hover:text-[#17142A] flex items-center justify-center shrink-0 cursor-pointer transition-colors"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <div className="p-4 space-y-3">
              {/* Visual Bracket Progression Strip */}
              <div className="grid grid-cols-4 gap-1.5 p-1.5 rounded-2xl bg-[#F7F6FB] border border-[#E6E4EE] text-center font-mono">
                <div className="py-1.5 px-1 rounded-xl bg-white border border-[#E6E4EE] shadow-2xs">
                  <div className="text-[10px] font-extrabold text-[#B45309] truncate">
                    Poules
                  </div>
                  <div className="text-[9px] text-[#6A6680] truncate">3 matchs</div>
                </div>
                <div className="py-1.5 px-1 rounded-xl bg-white border border-[#E6E4EE] shadow-2xs">
                  <div className="text-[10px] font-extrabold text-[#17142A] truncate">
                    1/8 & 1/4
                  </div>
                  <div className="text-[9px] text-[#6A6680] truncate">Direct</div>
                </div>
                <div className="py-1.5 px-1 rounded-xl bg-white border border-[#E6E4EE] shadow-2xs">
                  <div className="text-[10px] font-extrabold text-[#17142A] truncate">
                    Demi
                  </div>
                  <div className="text-[9px] text-[#6A6680] truncate">Top 4</div>
                </div>
                <div className="py-1.5 px-1 rounded-xl bg-[#F4F1FF] border border-[#DCD3FF]">
                  <div className="text-[10px] font-extrabold text-[#5B3DF5] truncate">
                    Finale
                  </div>
                  <div className="text-[9px] text-[#5B3DF5] truncate">Titre</div>
                </div>
              </div>

              {/* Compact Icon Step Cards (No Multi-Line Text Walls) */}
              <div className="space-y-2">
                <div className="p-3 rounded-2xl bg-[#F7F6FB] border border-[#E6E4EE] flex items-center justify-between gap-2.5">
                  <div className="flex items-center gap-2.5 min-w-0 flex-1 overflow-hidden">
                    <div className="w-8 h-8 rounded-xl bg-[#FEF3C7] text-[#B45309] flex items-center justify-center shrink-0">
                      <Users className="w-4 h-4" />
                    </div>
                    <div className="min-w-0 flex-1 overflow-hidden">
                      <div className="font-display font-bold text-xs text-[#17142A] truncate">
                        1. Phase de Poules
                      </div>
                      <div className="text-[11px] text-[#6A6680] truncate">
                        Poules de 4 · Top 2 qualifiés
                      </div>
                    </div>
                  </div>
                  <span className="px-2 py-1 rounded-lg bg-white border border-[#E6E4EE] font-mono text-[10px] font-extrabold text-[#B45309] whitespace-nowrap shrink-0">
                    3 matchs
                  </span>
                </div>

                <div className="p-3 rounded-2xl bg-[#F7F6FB] border border-[#E6E4EE] flex items-center justify-between gap-2.5">
                  <div className="flex items-center gap-2.5 min-w-0 flex-1 overflow-hidden">
                    <div className="w-8 h-8 rounded-xl bg-[#ECE8FF] text-[#5B3DF5] flex items-center justify-center shrink-0">
                      <GitBranch className="w-4 h-4" />
                    </div>
                    <div className="min-w-0 flex-1 overflow-hidden">
                      <div className="font-display font-bold text-xs text-[#17142A] truncate">
                        2. Arbre Final
                      </div>
                      <div className="text-[11px] text-[#6A6680] truncate">
                        Matchs à élimination directe
                      </div>
                    </div>
                  </div>
                  <span className="px-2 py-1 rounded-lg bg-white border border-[#E6E4EE] font-mono text-[10px] font-extrabold text-[#5B3DF5] whitespace-nowrap shrink-0">
                    1/8 → Finale
                  </span>
                </div>
              </div>

              {/* Tactile Action Button */}
              <button
                type="button"
                onClick={() => setEventPreRegistered(true)}
                className={`w-full h-10 px-4 font-display font-bold text-xs rounded-xl inline-flex items-center justify-center gap-1.5 transition-all cursor-pointer ${
                  eventPreRegistered
                    ? 'bg-[#F4F1FF] text-[#5B3DF5] border-2 border-[#DCD3FF]'
                    : 'bg-[#5B3DF5] hover:bg-[#4327D9] active:border-b-0 active:translate-y-[2px] text-white'
                }`}
              >
                {eventPreRegistered ? (
                  <>
                    <Check className="w-4 h-4 shrink-0" />
                    <span className="truncate">Alerte d’ouverture activée</span>
                  </>
                ) : (
                  <>
                    <Sparkles className="w-3.5 h-3.5 shrink-0" />
                    <span className="truncate">M’alerter à l’ouverture</span>
                  </>
                )}
              </button>
            </div>
          </div>
        </div>
      )}

      <LevelUpgradeModal
        isOpen={isUpgradeModalOpen}
        onClose={() => setIsUpgradeModalOpen(false)}
      />
      <PremiumPassModal
        isOpen={isPremiumModalOpen}
        onClose={() => setIsPremiumModalOpen(false)}
      />
      <StreakGoalModal isOpen={isGoalOpen} onClose={() => setIsGoalOpen(false)} />
      <FriendRoomModal
        isOpen={isFriendRoomOpen}
        onClose={() => setIsFriendRoomOpen(false)}
        subjectId={selectedSubjectId}
        friendName={challengeFriendName}
      />
      <UserSearchModal
        isOpen={isUserSearchModalOpen}
        onClose={() => setIsUserSearchModalOpen(false)}
      />
    </div>
  );
};

