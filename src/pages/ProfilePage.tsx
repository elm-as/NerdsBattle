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
  UserSearchModal,
} from '../components/Modals';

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

  if (!profile) {
    return (
      <div className="max-w-lg mx-auto my-12 bg-white border-2 border-[#E4E2DC] rounded-2xl p-6 text-center space-y-3 shadow-[0_3px_0_0_#E4E2DC]">
        <h1 className="font-display text-lg font-bold text-[#181C20]">
          Profil non connecté
        </h1>
        <button
          type="button"
          onClick={() => navigate('/sign-in')}
          className="px-5 py-2.5 bg-[#15803D] text-white text-xs font-bold rounded-xl"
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
      iconStyle: 'bg-[#DCFCE7] text-[#15803D]',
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
    <div className="w-full space-y-5">
      {/* 1. Student Identity Hero Card with Photo/Avatar & Distinct Elo / Rang / Ligue */}
      <section
        className="bg-[#181C20] text-white border-2 border-[#262B31] rounded-2xl p-4 sm:p-5 shadow-[0_4px_0_0_#0F1215]"
        aria-label="Identité de l'élève"
      >
        <div className="flex items-center justify-between gap-2.5">
          <div className="flex items-center gap-2.5 min-w-0 flex-1 overflow-hidden">
            <button
              type="button"
              onClick={() => setIsIdentityModalOpen(true)}
              aria-label="Modifier la photo de profil et l'identité"
              className="relative group shrink-0 cursor-pointer"
            >
              <StudentAvatar
                name={profile.name}
                avatarUrl={profile.avatarUrl}
                size={48}
              />
              <span className="absolute -bottom-1 -right-1 w-5 h-5 rounded-lg bg-[#15803D] border border-[#181C20] text-white flex items-center justify-center shadow-xs">
                <Camera className="w-3 h-3" />
              </span>
            </button>

            <div className="min-w-0 flex-1 overflow-hidden">
              <div className="flex items-center gap-1.5 min-w-0">
                <h1 className="font-display text-base font-extrabold text-white truncate">
                  {profile.name}
                </h1>
              </div>
              <div className="text-[11px] font-mono text-[#10B981] font-bold mt-0.5 truncate">
                #{profile.playerTag} · {formattedClass}
              </div>
            </div>
          </div>

          <div className="flex items-center gap-2 bg-[#23282E] border border-[#343B44] rounded-2xl px-3 py-1.5 shrink-0">
            <RankCrest elo={profile.elo} size={30} />
            <div className="font-mono tabular-nums text-right">
              <div className="text-[10px] font-sans font-bold text-[#9CA3AF] uppercase">
                Rang {fullRank}
              </div>
              <div className="text-sm font-extrabold text-white">
                {profile.elo} Elo
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* 2. Tactile 2-Button Tab Switcher */}
      <div
        role="tablist"
        aria-label="Sections du profil"
        className="grid grid-cols-2 gap-3"
      >
        <button
          role="tab"
          aria-selected={activeTab === 'stats'}
          type="button"
          onClick={() => setActiveTab('stats')}
          className={`min-h-[44px] py-2 px-3 rounded-2xl border-2 font-display font-extrabold text-xs sm:text-sm flex items-center justify-center gap-2 transition-all cursor-pointer active:translate-y-[1px] ${
            activeTab === 'stats'
              ? 'bg-[#181C20] border-[#181C20] text-white shadow-[0_3px_0_0_#0B0D0F]'
              : 'bg-white border-[#E4E2DC] text-[#525866] hover:text-[#111418] shadow-[0_3px_0_0_#E4E2DC]'
          }`}
        >
          <User className="w-4 h-4 shrink-0" />
          <span>Stats</span>
        </button>

        <button
          role="tab"
          aria-selected={activeTab === 'friends'}
          type="button"
          onClick={() => setActiveTab('friends')}
          className={`min-h-[44px] py-2 px-3 rounded-2xl border-2 font-display font-extrabold text-xs sm:text-sm flex items-center justify-center gap-2 transition-all cursor-pointer active:translate-y-[1px] ${
            activeTab === 'friends'
              ? 'bg-[#181C20] border-[#181C20] text-white shadow-[0_3px_0_0_#0B0D0F]'
              : 'bg-white border-[#E4E2DC] text-[#525866] hover:text-[#111418] shadow-[0_3px_0_0_#E4E2DC]'
          }`}
        >
          <Users className="w-4 h-4 shrink-0" />
          <span>Amis ({friends.length})</span>
          {friendRequestsReceived.length > 0 && (
            <span className="px-1.5 py-0.5 rounded-md bg-[#16A34A] text-white font-mono text-[10px] font-extrabold leading-none">
              +{friendRequestsReceived.length}
            </span>
          )}
        </button>
      </div>

      {activeTab === 'stats' ? (
        <div className="space-y-5">
          {/* 3. Combat Statistics Grid (2 Cards per Row with Icons) */}
          <section className="space-y-2.5" aria-label="Statistiques">
            <h2 className="font-display font-extrabold text-base text-[#111418] px-0.5">
              Statistiques
            </h2>

            <div className="grid grid-cols-2 gap-3">
              {statCards.map((card) => {
                const Icon = card.icon;
                return (
                  <div
                    key={card.label}
                    className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-3.5 shadow-[0_3px_0_0_#E4E2DC] flex flex-col justify-between gap-2.5"
                  >
                    <div className="flex items-center justify-between gap-2">
                      <div
                        className={`w-9 h-9 rounded-2xl flex items-center justify-center shrink-0 ${card.iconStyle}`}
                      >
                        <Icon className="w-4 h-4 stroke-[2.2]" />
                      </div>
                      <span className="font-mono tabular-nums text-[11px] font-bold text-[#64748B]">
                        {card.sub}
                      </span>
                    </div>

                    <div>
                      <div className="font-mono tabular-nums font-extrabold text-lg text-[#111418] leading-tight">
                        {card.value}
                      </div>
                      <div className="text-xs font-semibold text-[#64748B]">
                        {card.label}
                      </div>
                    </div>
                  </div>
                );
              })}
            </div>
          </section>

          {/* 4. National Tournament & Events Preview (Group Stage + Knockout Bracket — Coming Soon) */}
          <section
            aria-label="Événements Nationaux"
            className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-3.5 shadow-[0_3px_0_0_#E4E2DC]"
          >
            <div className="flex items-center justify-between gap-2.5">
              <div className="flex items-center gap-2.5 min-w-0 flex-1 overflow-hidden">
                <div className="w-10 h-10 rounded-xl bg-[#FEF3C7] border border-[#FDE68A] text-[#B45309] flex items-center justify-center shrink-0">
                  <Trophy className="w-5 h-5" />
                </div>
                <div className="min-w-0 flex-1 overflow-hidden">
                  <div className="flex items-center gap-1.5">
                    <h2 className="font-display font-extrabold text-sm text-[#111418] truncate">
                      Coupe Inter-Lycées
                    </h2>
                    <span className="px-1.5 py-0.5 rounded-md bg-[#FFFBEB] border border-[#FDE68A] text-[10px] font-bold text-[#B45309] uppercase shrink-0">
                      Bientôt
                    </span>
                  </div>
                  <p className="text-xs text-[#64748B] truncate mt-0.5">
                    Poules + phase finale en direct
                  </p>
                </div>
              </div>

              <button
                type="button"
                onClick={() => setIsEventsPreviewOpen(true)}
                className="h-9 px-3 rounded-xl bg-[#FAF9F5] hover:bg-[#F3F2EE] border-2 border-[#E4E2DC] font-display font-bold text-xs text-[#111418] shrink-0 whitespace-nowrap cursor-pointer transition-colors"
              >
                Format
              </button>
            </div>
          </section>

          {/* 5. Academic Badges (2 Cards per Row with Icons) */}
          <section className="space-y-2.5" aria-label="Badges">
            <h2 className="font-display font-extrabold text-base text-[#111418] px-0.5">
              Badges
            </h2>

            <div className="grid grid-cols-2 gap-3">
              {badges.map((b) => (
                <div
                  key={b.name}
                  className={`rounded-2xl p-3.5 border-2 flex flex-col justify-between gap-2.5 ${
                    b.unlocked
                      ? 'bg-white border-[#15803D] shadow-[0_3px_0_0_#BBF7D0]'
                      : 'bg-white border-[#E4E2DC] shadow-[0_3px_0_0_#E4E2DC] opacity-75'
                  }`}
                >
                  <div className="flex items-center justify-between gap-2">
                    <div
                      className={`w-9 h-9 rounded-2xl flex items-center justify-center shrink-0 ${
                        b.unlocked
                          ? 'bg-[#DCFCE7] text-[#15803D]'
                          : 'bg-[#F3F2EE] text-[#64748B]'
                      }`}
                    >
                      {b.unlocked ? (
                        <Award className="w-4 h-4" />
                      ) : (
                        <Lock className="w-4 h-4" />
                      )}
                    </div>
                    {b.unlocked && (
                      <span className="px-1.5 py-0.5 rounded-lg bg-[#F0FDF4] border border-[#BBF7D0] text-[10px] font-bold text-[#15803D] uppercase">
                        OK
                      </span>
                    )}
                  </div>

                  <div>
                    <div className="font-display font-extrabold text-sm text-[#111418] truncate">
                      {b.name}
                    </div>
                    <div className="text-[11px] text-[#64748B] truncate">
                      {b.unlocked ? 'Acquis' : b.requirement}
                    </div>
                  </div>
                </div>
              ))}
            </div>
          </section>

          {/* 6. Clean Photo, Privacy & Class Settings Card */}
          <section
            aria-label="Identité officielle et paramètres"
            className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-4 shadow-[0_3px_0_0_#E4E2DC] space-y-3.5"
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
                  <div className="font-display font-extrabold text-sm text-[#111418] truncate">
                    Photo de profil
                  </div>
                  <div className="text-[11px] text-[#64748B] flex items-center gap-1 truncate">
                    {profile.isPublicProfile ?? true ? (
                      <>
                        <Eye className="w-3 h-3 text-[#15803D] shrink-0" />
                        <span>Profil public</span>
                      </>
                    ) : (
                      <>
                        <EyeOff className="w-3 h-3 text-[#64748B] shrink-0" />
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
                className="min-h-[38px] px-3 py-1.5 rounded-xl bg-[#FAF9F5] hover:bg-[#F3F2EE] border-2 border-[#E4E2DC] font-display font-bold text-xs text-[#111418] shrink-0 transition-colors cursor-pointer"
              >
                Photo
              </button>
            </div>

            {/* Row 2: Academic Class & Official Bulletin Verification */}
            <div className="pt-3 border-t border-[#EFECE6] flex items-center justify-between gap-3">
              <div className="flex items-center gap-2.5 min-w-0">
                <div className="w-[38px] h-[38px] rounded-2xl bg-[#F0FDF4] border border-[#BBF7D0] text-[#15803D] flex items-center justify-center shrink-0">
                  <GraduationCap className="w-4 h-4" />
                </div>
                <div className="min-w-0">
                  <div className="font-display font-extrabold text-sm text-[#111418] truncate">
                    {formattedClass}
                  </div>
                  <div className="text-[11px] text-[#64748B] truncate">
                    Intégrité NerdsShield :{' '}
                    <strong className="text-[#15803D] font-mono">
                      {trustScore}%
                    </strong>
                  </div>
                </div>
              </div>

              <button
                type="button"
                onClick={() => setIsUpgradeModalOpen(true)}
                className="min-h-[38px] px-3 py-1.5 rounded-xl bg-[#FAF9F5] hover:bg-[#F3F2EE] border-2 border-[#E4E2DC] font-display font-bold text-xs text-[#111418] shrink-0 transition-colors cursor-pointer"
              >
                Classe
              </button>
            </div>

            {pendingUpgrade && (
              <div className="p-3 bg-[#FFFBEB] border border-[#FDE68A] rounded-xl flex items-center gap-2 text-xs">
                <Clock className="w-4 h-4 text-[#B45309] shrink-0" />
                <span className="font-bold text-[#111418] truncate">
                  {AcademicLevelRules.formatLevelName(pendingUpgrade.targetLevel)} en attente de validation
                </span>
              </div>
            )}

            {/* Footer Actions */}
            <div className="pt-3 border-t border-[#EFECE6] grid grid-cols-2 gap-2.5">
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
                  className="min-h-[40px] py-2 px-3 rounded-xl bg-[#15803D] hover:bg-[#166534] border-2 border-[#15803D] text-white font-display font-bold text-xs flex items-center justify-center gap-1.5 transition-colors cursor-pointer"
                >
                  <LogIn className="w-4 h-4 shrink-0" />
                  <span>Se connecter</span>
                </button>
              ) : (
              <button
                type="button"
                onClick={handleSignOut}
                className="min-h-[40px] py-2 px-3 rounded-xl bg-[#FAF9F5] hover:bg-[#FEF2F2] border-2 border-[#E4E2DC] hover:border-[#FECACA] text-[#525866] hover:text-[#DC2626] font-display font-bold text-xs flex items-center justify-center gap-1.5 transition-colors cursor-pointer"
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
                  className="shrink-0 h-8 px-3 inline-flex items-center justify-center rounded-lg bg-[#181C20] text-white text-[11px] font-bold"
                >
                  Créer un compte
                </Link>
              )}
            </div>
          )}
          {/* 1. Envoyer une demande par Tag ou Pseudo */}
          <section className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-3.5 shadow-[0_3px_0_0_#E4E2DC] space-y-2.5">
            <div className="flex items-center justify-between gap-2">
              <h2 className="font-display font-extrabold text-xs sm:text-sm text-[#111418]">
                Inviter un élève
              </h2>
              <button
                type="button"
                data-testid="open-user-search-modal-btn"
                onClick={() => setIsUserSearchModalOpen(true)}
                className="h-7 px-2.5 rounded-lg bg-[#F0FDF4] hover:bg-[#DCFCE7] border border-[#BBF7D0] text-[#15803D] font-display font-bold text-[11px] inline-flex items-center gap-1 whitespace-nowrap cursor-pointer"
              >
                <UserPlus className="w-3 h-3" />
                <span>Rechercher par pseudo</span>
              </button>
            </div>

            <form onSubmit={handleFriendSearch} className="flex gap-2">
              <div className="relative flex-1">
                <Search className="w-3.5 h-3.5 text-[#64748B] absolute left-3 top-1/2 -translate-y-1/2 pointer-events-none" />
                <input
                  type="text"
                  aria-label="Tag d'ami"
                  value={tagQuery}
                  onChange={(e) => setTagQuery(e.target.value)}
                  placeholder="Ex. NERD-9901"
                  className="w-full h-9 pl-8 pr-3 bg-[#FAF9F5] border border-[#E4E2DC] rounded-xl text-xs text-[#111418] font-mono focus:outline-none focus:border-[#15803D]"
                />
              </div>
              <button
                type="submit"
                disabled={isSearchingTag}
                className="h-9 px-3 bg-[#181C20] hover:bg-[#2C333A] text-white font-display font-bold text-xs rounded-xl transition-colors whitespace-nowrap cursor-pointer"
              >
                {isSearchingTag ? '...' : 'Chercher'}
              </button>
            </form>

            {searchFeedback && (
              <p
                data-testid="friend-search-feedback"
                className="text-[11px] font-semibold text-[#15803D]"
              >
                {searchFeedback}
              </p>
            )}

            {searchedFriend && (
              <div className="px-2.5 py-2 bg-[#F0FDF4] border border-[#BBF7D0] rounded-xl flex items-center justify-between gap-2">
                <div className="flex items-center gap-2 min-w-0 flex-1">
                  <RankCrest
                    elo={searchedFriend.elo}
                    size={24}
                    showDivision={false}
                  />
                  <div className="min-w-0 flex-1">
                    <div className="flex items-center gap-1.5 min-w-0">
                      <span className="font-display font-bold text-xs text-[#111418] truncate leading-tight">
                        {searchedFriend.name}
                      </span>
                      <span className="font-mono text-[10px] font-semibold text-[#64748B] whitespace-nowrap shrink-0 leading-tight">
                        #{searchedFriend.playerTag}
                      </span>
                    </div>
                    <div className="font-mono text-[10px] text-[#15803D] font-bold whitespace-nowrap leading-tight mt-0.5">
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
                    <span className="px-2 py-1 rounded-lg bg-[#DCFCE7] text-[#15803D] text-[10px] font-bold whitespace-nowrap">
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
                      className="h-7 px-2.5 bg-[#15803D] hover:bg-[#166534] text-white text-[11px] font-bold rounded-lg inline-flex items-center gap-1 whitespace-nowrap cursor-pointer"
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
                    className="w-7 h-7 bg-white border border-[#E4E2DC] text-[#64748B] hover:text-[#DC2626] rounded-lg flex items-center justify-center cursor-pointer"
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
              className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-3.5 shadow-[0_3px_0_0_#E4E2DC] space-y-3"
            >
              {friendRequestsReceived.length > 0 && (
                <div className="space-y-1.5">
                  <div className="flex items-center justify-between">
                    <h2 className="font-display font-extrabold text-xs text-[#111418]">
                      Demandes reçues ({friendRequestsReceived.length})
                    </h2>
                    <span className="text-[10px] font-bold text-[#15803D]">
                      Accepter ou refuser
                    </span>
                  </div>
                  <div className="divide-y divide-[#EFECE6] border border-[#E4E2DC] rounded-xl bg-[#FAF9F5] overflow-hidden">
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
                            <div className="font-display font-bold text-xs text-[#111418] truncate leading-tight">
                              {req.name}
                            </div>
                            <div className="font-mono text-[10px] text-[#64748B] whitespace-nowrap leading-tight mt-0.5">
                              <span className="font-bold text-[#15803D]">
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
                            className="h-7 px-2 bg-[#15803D] hover:bg-[#166534] text-white text-[10px] font-bold rounded-lg inline-flex items-center gap-1 whitespace-nowrap cursor-pointer"
                          >
                            <Check className="w-3 h-3" />
                            <span>Accepter</span>
                          </button>
                          <button
                            type="button"
                            data-testid={`decline-request-${req.playerTag}`}
                            onClick={() => declineFriendRequest(req.id)}
                            className="h-7 px-2 bg-white border border-[#E4E2DC] hover:border-[#FECACA] text-[#64748B] hover:text-[#DC2626] text-[10px] font-bold rounded-lg inline-flex items-center gap-1 whitespace-nowrap cursor-pointer"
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
                    <h2 className="font-display font-extrabold text-xs text-[#111418]">
                      Demandes envoyées ({friendRequestsSent.length})
                    </h2>
                    <span className="px-1.5 py-0.5 rounded-md bg-[#FEF3C7] text-[#B45309] text-[10px] font-bold">
                      En attente
                    </span>
                  </div>
                  <div className="divide-y divide-[#EFECE6] border border-[#E4E2DC] rounded-xl bg-[#FAF9F5] overflow-hidden">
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
                              <span className="font-display font-bold text-xs text-[#111418] truncate leading-tight">
                                {req.name}
                              </span>
                              <span className="font-mono text-[10px] font-semibold text-[#64748B] whitespace-nowrap shrink-0 leading-tight">
                                #{req.playerTag}
                              </span>
                            </div>
                            <div className="font-mono text-[10px] text-[#64748B] whitespace-nowrap leading-tight mt-0.5">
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
                          className="h-7 px-2.5 bg-white border border-[#E4E2DC] hover:border-[#FECACA] text-[#64748B] hover:text-[#DC2626] text-[10px] font-bold rounded-lg whitespace-nowrap shrink-0 cursor-pointer"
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
          <section className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-3.5 shadow-[0_3px_0_0_#E4E2DC] space-y-2.5">
            <div className="flex items-center justify-between gap-2">
              <h2 className="font-display font-extrabold text-xs sm:text-sm text-[#111418]">
                Mes Amis ({friends.length})
              </h2>

              {friends.length > 1 && (
                <div className="relative w-36">
                  <Search className="w-3 h-3 text-[#64748B] absolute left-2.5 top-1/2 -translate-y-1/2 pointer-events-none" />
                  <input
                    type="text"
                    aria-label="Filtrer mes amis"
                    value={friendFilterQuery}
                    onChange={(e) => setFriendFilterQuery(e.target.value)}
                    placeholder="Filtrer…"
                    className="w-full h-7 pl-7 pr-2 bg-[#FAF9F5] border border-[#E4E2DC] rounded-lg text-[11px] text-[#111418] focus:outline-none focus:border-[#15803D]"
                  />
                </div>
              )}
            </div>

            {friends.length === 0 ? (
              <div className="p-3.5 rounded-xl bg-[#FAF9F5] border border-dashed border-[#D8D5CE] text-center">
                <p className="text-xs text-[#525866]">
                  Aucun ami pour l’instant · Accepte une demande ou invite par Tag
                </p>
              </div>
            ) : filteredFriends.length === 0 ? (
              <div className="p-3 rounded-xl bg-[#FAF9F5] border border-[#E4E2DC] text-center">
                <p className="text-xs text-[#64748B]">
                  Aucun ami ne correspond à « {friendFilterQuery} »
                </p>
              </div>
            ) : (
              <div className="divide-y divide-[#EFECE6] border border-[#E4E2DC] rounded-xl bg-[#FAF9F5] overflow-hidden max-h-[260px] overflow-y-auto">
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
                              : 'bg-[#94A3B8]'
                          }`}
                        />
                      </div>
                      <div className="min-w-0 flex-1">
                        <div className="flex items-center gap-1.5 min-w-0">
                          <span className="font-display font-bold text-xs text-[#111418] truncate leading-tight">
                            {friend.name}
                          </span>
                          <span className="font-mono text-[10px] font-semibold text-[#64748B] whitespace-nowrap shrink-0 leading-tight">
                            #{friend.playerTag}
                          </span>
                        </div>
                        <div className="font-mono text-[10px] text-[#64748B] whitespace-nowrap leading-tight mt-0.5">
                          <span className="font-bold text-[#15803D]">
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
                        className="h-7 px-2.5 bg-[#15803D] hover:bg-[#166534] text-white text-[11px] font-bold rounded-lg inline-flex items-center gap-1 transition-colors whitespace-nowrap cursor-pointer"
                      >
                        <Swords className="w-3 h-3" />
                        <span>Duel</span>
                      </button>
                      <button
                        type="button"
                        aria-label={`Retirer ${friend.name}`}
                        onClick={() => removeFriend(friend.id)}
                        className="w-7 h-7 bg-white border border-[#E4E2DC] text-[#64748B] hover:text-[#DC2626] hover:border-[#FECACA] rounded-lg flex items-center justify-center transition-colors cursor-pointer"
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
            <section className="bg-white border-2 border-[#E4E2DC] rounded-2xl p-3.5 shadow-[0_3px_0_0_#E4E2DC] space-y-1.5">
              <h2 className="font-display font-extrabold text-xs text-[#64748B]">
                Bloqués ({blockedUsers.length})
              </h2>
              {blockedUsers.map((b) => (
                <div
                  key={b.id}
                  className="flex items-center justify-between text-xs py-1"
                >
                  <span className="font-semibold text-[#525866]">
                    {b.name} (#{b.playerTag})
                  </span>
                  <button
                    type="button"
                    onClick={() => unblockUser(b.id)}
                    className="text-[#15803D] font-bold cursor-pointer"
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
          <div className="w-full max-w-sm bg-white border-2 border-[#E4E2DC] rounded-3xl shadow-[0_8px_0_0_#D8D5CE] overflow-hidden">
            {/* Modal Header */}
            <div className="px-4 py-3.5 bg-[#FAF9F5] border-b border-[#E4E2DC] flex items-center justify-between gap-2.5">
              <div className="flex items-center gap-2.5 min-w-0 flex-1 overflow-hidden">
                <div className="w-9 h-9 rounded-xl bg-[#FEF3C7] border border-[#FDE68A] text-[#B45309] flex items-center justify-center shrink-0">
                  <Trophy className="w-4 h-4" />
                </div>
                <div className="min-w-0 flex-1 overflow-hidden">
                  <h2 className="font-display font-extrabold text-sm text-[#111418] truncate leading-tight">
                    Coupe Nationale
                  </h2>
                  <p className="text-[11px] text-[#64748B] truncate leading-tight mt-0.5">
                    Format officiel inter-lycées
                  </p>
                </div>
              </div>
              <button
                type="button"
                onClick={() => setIsEventsPreviewOpen(false)}
                aria-label="Fermer l'aperçu tournoi"
                className="w-8 h-8 rounded-xl bg-white border border-[#E4E2DC] text-[#64748B] hover:text-[#111418] flex items-center justify-center shrink-0 cursor-pointer transition-colors"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <div className="p-4 space-y-3">
              {/* Visual Bracket Progression Strip */}
              <div className="grid grid-cols-4 gap-1.5 p-1.5 rounded-2xl bg-[#FAF9F5] border border-[#E4E2DC] text-center font-mono">
                <div className="py-1.5 px-1 rounded-xl bg-white border border-[#E4E2DC] shadow-2xs">
                  <div className="text-[10px] font-extrabold text-[#B45309] truncate">
                    Poules
                  </div>
                  <div className="text-[9px] text-[#64748B] truncate">3 matchs</div>
                </div>
                <div className="py-1.5 px-1 rounded-xl bg-white border border-[#E4E2DC] shadow-2xs">
                  <div className="text-[10px] font-extrabold text-[#111418] truncate">
                    1/8 & 1/4
                  </div>
                  <div className="text-[9px] text-[#64748B] truncate">Direct</div>
                </div>
                <div className="py-1.5 px-1 rounded-xl bg-white border border-[#E4E2DC] shadow-2xs">
                  <div className="text-[10px] font-extrabold text-[#111418] truncate">
                    Demi
                  </div>
                  <div className="text-[9px] text-[#64748B] truncate">Top 4</div>
                </div>
                <div className="py-1.5 px-1 rounded-xl bg-[#F0FDF4] border border-[#BBF7D0]">
                  <div className="text-[10px] font-extrabold text-[#15803D] truncate">
                    Finale
                  </div>
                  <div className="text-[9px] text-[#15803D] truncate">Titre</div>
                </div>
              </div>

              {/* Compact Icon Step Cards (No Multi-Line Text Walls) */}
              <div className="space-y-2">
                <div className="p-3 rounded-2xl bg-[#FAF9F5] border border-[#E4E2DC] flex items-center justify-between gap-2.5">
                  <div className="flex items-center gap-2.5 min-w-0 flex-1 overflow-hidden">
                    <div className="w-8 h-8 rounded-xl bg-[#FEF3C7] text-[#B45309] flex items-center justify-center shrink-0">
                      <Users className="w-4 h-4" />
                    </div>
                    <div className="min-w-0 flex-1 overflow-hidden">
                      <div className="font-display font-bold text-xs text-[#111418] truncate">
                        1. Phase de Poules
                      </div>
                      <div className="text-[11px] text-[#64748B] truncate">
                        Poules de 4 · Top 2 qualifiés
                      </div>
                    </div>
                  </div>
                  <span className="px-2 py-1 rounded-lg bg-white border border-[#E4E2DC] font-mono text-[10px] font-extrabold text-[#B45309] whitespace-nowrap shrink-0">
                    3 matchs
                  </span>
                </div>

                <div className="p-3 rounded-2xl bg-[#FAF9F5] border border-[#E4E2DC] flex items-center justify-between gap-2.5">
                  <div className="flex items-center gap-2.5 min-w-0 flex-1 overflow-hidden">
                    <div className="w-8 h-8 rounded-xl bg-[#DCFCE7] text-[#15803D] flex items-center justify-center shrink-0">
                      <GitBranch className="w-4 h-4" />
                    </div>
                    <div className="min-w-0 flex-1 overflow-hidden">
                      <div className="font-display font-bold text-xs text-[#111418] truncate">
                        2. Arbre Final
                      </div>
                      <div className="text-[11px] text-[#64748B] truncate">
                        Matchs à élimination directe
                      </div>
                    </div>
                  </div>
                  <span className="px-2 py-1 rounded-lg bg-white border border-[#E4E2DC] font-mono text-[10px] font-extrabold text-[#15803D] whitespace-nowrap shrink-0">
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
                    ? 'bg-[#F0FDF4] text-[#15803D] border-2 border-[#BBF7D0]'
                    : 'bg-[#15803D] hover:bg-[#166534] border-b-3 border-[#0F5328] active:border-b-0 active:translate-y-[2px] text-white'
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

