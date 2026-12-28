import React, { useState } from 'react';
import { Link, useSearchParams, useNavigate } from 'react-router-dom';
import { Search, UserPlus, UserMinus, Ban, Swords, Camera, Check, MoreHorizontal } from 'lucide-react';
import { getSupabase } from '../lib/supabaseClient';
import { deleteOwnAccount } from '../data/authRepository';
import { BottomSheet } from '../components/BottomSheet';
import { useAppState, FriendModel } from '../context/AppStateContext';
import { AcademicLevelRules, EloCalculator } from '../logic/elo';
import { RankCrest } from '../components/RankCrest';
import { Delaty } from '../components/Delaty';
import {
  StudentAvatar,
  ProfileIdentityModal,
} from '../components/StudentAvatar';
import {
  FriendRoomModal,
  ClassModal,
  PremiumPassModal,
  StreakGoalModal,
  UserSearchModal,
} from '../components/Modals';
import { buildDashboardSeries } from '../logic/progressSeries';
import { readStreakGoal } from '../logic/streakGoal';
import { handleArrowKeys } from '../lib/roving';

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
    selectedSubjectId,
    updateProfileAvatar,
    acceptFriendRequest,
    declineFriendRequest,
    cancelFriendRequest,
    removeFriend,
    blockUser,
    unblockUser,
    signOut,
    accountId,
    isOnlineAccount,
    authReady,
    recentDuels,
  } = useAppState();
  const isGuestAccount = authReady && !isOnlineAccount;

  const initialTab = searchParams.get('tab') === 'friends' ? 'friends' : 'stats';
  const [activeTab, setActiveTab] = useState<'stats' | 'friends'>(initialTab);

  const [friendFilterQuery, setFriendFilterQuery] = useState('');

  const [isIdentityModalOpen, setIsIdentityModalOpen] = useState(false);
  const [isUserSearchModalOpen, setIsUserSearchModalOpen] = useState(false);
  const [isUpgradeModalOpen, setIsUpgradeModalOpen] = useState(false);
  const [isPremiumModalOpen, setIsPremiumModalOpen] = useState(() => searchParams.has('paiement') || searchParams.get('pass') === '1');
  const [challengeFriendName, setChallengeFriendName] = useState<
    string | undefined
  >(undefined);
  const [isFriendRoomOpen, setIsFriendRoomOpen] = useState(false);
  const [isGoalOpen, setIsGoalOpen] = useState(false);
  const [isDeleteOpen, setIsDeleteOpen] = useState(false);
  const [isDeleting, setIsDeleting] = useState(false);
  const [deleteError, setDeleteError] = useState<string | null>(null);
  /** Ami dont on ouvre les options (retirer, bloquer). */
  const [managed, setManaged] = useState<FriendModel | null>(null);
  const [friendError, setFriendError] = useState<string | null>(null);

  if (!profile) {
    return (
      <div className="max-w-lg mx-auto my-12 bg-white rounded-3xl p-6 text-center space-y-3">
        <h1 className="font-display text-lg font-bold text-ink">
          Profil non connecté
        </h1>
        <button
          type="button"
          onClick={() => navigate('/sign-in')}
          className="px-5 py-2.5 bg-brand text-white text-xs font-bold rounded-xl"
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
  const formattedClass = AcademicLevelRules.formatLevelName(profile.levelId);
  const trustScore = profile.trustScore ?? 100;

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
    navigate('/sign-in', { replace: true });
  };

  const handleDeleteAccount = async () => {
    if (!accountId) return;
    setIsDeleting(true);
    setDeleteError(null);
    const res = await deleteOwnAccount(accountId);
    setIsDeleting(false);
    if (!res.ok) {
      setDeleteError(res.error ?? 'La suppression a échoué.');
      return;
    }
    setIsDeleteOpen(false);
    await signOut();
    navigate('/sign-in', { replace: true });
  };

  /** Action sur un ami : l'écran change tout de suite, et on prévient si le serveur refuse. */
  const actOnFriend = async (action: Promise<boolean>) => {
    setManaged(null);
    setFriendError(null);
    if (!(await action)) setFriendError('Ça n’a pas marché. Vérifie ton réseau, puis réessaie.');
  };

  const rowCls =
    'w-full min-h-14 px-5 py-2 flex items-center justify-between gap-3 font-semibold text-left cursor-pointer hover:bg-paper/60 transition-colors';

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

      <div role="tablist" aria-label="Sections du profil" onKeyDown={handleArrowKeys} className="grid grid-cols-2 gap-1 p-1 rounded-2xl bg-line lg:max-w-md">
        {(['stats', 'friends'] as const).map((t) => (
          <button
            key={t}
            role="tab"
            type="button"
            aria-selected={activeTab === t}
            tabIndex={activeTab === t ? 0 : -1}
            onClick={() => setActiveTab(t)}
            className={`h-11 rounded-xl text-sm cursor-pointer inline-flex items-center justify-center gap-1.5 ${
              activeTab === t ? 'bg-white font-bold text-ink' : 'font-semibold text-muted-dark'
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
        <div className="grid gap-3 lg:gap-5 lg:grid-cols-2 lg:items-start">
          <div className="space-y-3 min-w-0">
          <section aria-label="Ton Elo" className="nb-card p-5 space-y-3">
            <div className="flex flex-wrap items-baseline justify-between gap-x-3">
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
              <div className="font-mono text-xl">{retention.streakDays}</div>
              <div className="text-xs text-muted">{retention.streakDays > 1 ? 'jours de suite' : 'jour de suite'}</div>
            </div>
          </div>
          </div>

          <div className="space-y-3 min-w-0">

          <ul className="nb-card overflow-hidden divide-y divide-paper" aria-label="Réglages">
            <li>
              <button type="button" onClick={() => setIsGoalOpen(true)} className={rowCls}>
                Objectif de série
                <span className="text-muted font-medium">{readStreakGoal()} jours / sem.</span>
              </button>
            </li>
            <li>
              <button
                type="button"
                data-testid="open-identity-modal-btn"
                onClick={() => setIsIdentityModalOpen(true)}
                className={rowCls}
              >
                Photo de profil
                <span className="text-muted font-medium">Modifier</span>
              </button>
            </li>
            <li>
              <button type="button" onClick={() => setIsUpgradeModalOpen(true)} className={rowCls}>
                Ma classe
                <span className="text-muted font-medium truncate">{formattedClass}</span>
              </button>
            </li>
            {!isPremium && (
              <li>
                <button type="button" onClick={() => setIsPremiumModalOpen(true)} className={rowCls}>
                  Sans publicité
                  <span className="text-brand font-semibold">Découvrir</span>
                </button>
              </li>
            )}
            <li>
              {isGuestAccount && getSupabase() ? (
                <button
                  type="button"
                  onClick={() => navigate('/sign-in?mode=signup&next=%2Fprofile')}
                  className={`${rowCls} text-brand`}
                >
                  Créer un compte
                  <span className="text-muted font-medium text-sm">Garde ta progression</span>
                </button>
              ) : (
                <button type="button" onClick={handleSignOut} className={`${rowCls} text-coral-ink`}>
                  Se déconnecter
                </button>
              )}
            </li>
            <li>
              <Link to="/confidentialite" className={rowCls}>
                Confidentialité
                <span className="text-muted font-medium text-sm">Tes données</span>
              </Link>
            </li>
            <li>
              <Link to="/conditions" className={rowCls}>
                Conditions d’utilisation
                <span className="text-muted font-medium text-sm">Règles et pass</span>
              </Link>
            </li>
            {isOnlineAccount && (
              <li>
                <button type="button" onClick={() => setIsDeleteOpen(true)} className={`${rowCls} text-muted`}>
                  Supprimer mon compte
                </button>
              </li>
            )}
          </ul>
          <p className="text-center text-xs text-muted">Indice de confiance anti-triche : {trustScore} %</p>
          </div>
          <BottomSheet isOpen={isDeleteOpen} onClose={() => setIsDeleteOpen(false)} title="Supprimer ton compte ?">
            <div className="space-y-4 pt-1">
              <p className="text-[15px] text-ink leading-relaxed">
                Ton profil, ton Elo, tes amis, ton historique et ta photo seront effacés pour toujours. Si tu as acheté le pass, il est perdu aussi.
              </p>
              {deleteError && <p role="alert" className="p-3.5 rounded-2xl bg-coral-soft text-sm text-coral-ink font-medium">{deleteError}</p>}
              <button type="button" onClick={() => setIsDeleteOpen(false)} className="nb-btn nb-btn-primary w-full">
                Garder mon compte
              </button>
              <button
                type="button"
                onClick={handleDeleteAccount}
                disabled={isDeleting}
                className="nb-btn w-full bg-coral-soft text-coral-ink disabled:opacity-60"
              >
                {isDeleting ? 'Suppression…' : 'Supprimer définitivement'}
              </button>
            </div>
          </BottomSheet>
        </div>
      ) : (
        /* Friends & Requests Tab (Compact, High-Density, Request/Accept Workflow) */
        !authReady ? (
          <div className="space-y-3.5" aria-busy="true" aria-label="Chargement des amis">
            <div className="h-14 rounded-full bg-line animate-pulse" />
            <div className="h-40 rounded-3xl bg-white animate-pulse" />
          </div>
        ) : !isOnlineAccount ? (
          <section className="bg-white rounded-3xl p-6 flex flex-col items-center text-center gap-3 lg:max-w-2xl">
            <Delaty size={120} pose="defie" />
            <h2 className="font-display font-extrabold text-lg">Défie tes camarades</h2>
            <p className="text-sm text-muted max-w-xs">
              Avec un compte, tu ajoutes tes amis par leur pseudo ou leur tag et tu les défies en duel.
            </p>
            {getSupabase() && (
              <Link to="/sign-in?mode=signup&next=%2Fprofile%3Ftab%3Dfriends" className="nb-btn nb-btn-primary w-full">
                Créer un compte
              </Link>
            )}
          </section>
        ) : (
        <div className="space-y-3.5 lg:max-w-2xl">
          {friendError && (
            <p role="alert" className="p-3.5 rounded-2xl bg-coral-soft text-sm text-coral-ink font-medium">{friendError}</p>
          )}
          {isOnlineAccount && (
          <button
            type="button"
            data-testid="open-user-search-modal-btn"
            onClick={() => setIsUserSearchModalOpen(true)}
            className="nb-btn nb-btn-ink w-full"
          >
            <UserPlus className="w-5 h-5" />
            Trouver un camarade
          </button>
          )}

          {friendRequestsReceived.length > 0 && (
            <section aria-label="Demandes reçues" className="bg-white rounded-3xl p-4 space-y-3">
              <h2 className="font-display font-extrabold text-lg flex items-center gap-2">
                Demandes reçues
                <span className="min-w-6 h-6 px-1.5 rounded-full bg-coral text-white text-xs font-bold inline-flex items-center justify-center">
                  {friendRequestsReceived.length}
                </span>
              </h2>
              <ul className="space-y-2">
                {friendRequestsReceived.map((req) => (
                  <li key={req.id} className="p-3 rounded-2xl bg-paper space-y-3">
                    <div className="flex items-center gap-3">
                      <RankCrest elo={req.elo} size={40} showDivision={false} />
                      <div className="min-w-0 flex-1">
                        <div className="font-bold truncate">{req.name}</div>
                        <div className="text-xs text-muted truncate">
                          {req.elo} Elo · #{req.playerTag}
                        </div>
                      </div>
                      <button
                        type="button"
                        aria-label={`Options pour ${req.name}`}
                        onClick={() => setManaged(req)}
                        className="w-11 h-11 rounded-full bg-white text-muted-dark flex items-center justify-center shrink-0 cursor-pointer"
                      >
                        <MoreHorizontal className="w-5 h-5" />
                      </button>
                    </div>
                    <div className="flex flex-wrap gap-2">
                      <button
                        type="button"
                        data-testid={`accept-request-${req.playerTag}`}
                        onClick={() => void actOnFriend(acceptFriendRequest(req.id))}
                        className="flex-1 h-11 px-3 rounded-full bg-brand text-white text-sm font-bold inline-flex items-center justify-center gap-1 cursor-pointer"
                      >
                        <Check className="w-4 h-4" strokeWidth={3} aria-hidden />
                        Accepter
                      </button>
                      <button
                        type="button"
                        aria-label={`Refuser ${req.name}`}
                        data-testid={`decline-request-${req.playerTag}`}
                        onClick={() => void actOnFriend(declineFriendRequest(req.id))}
                        className="h-11 px-3.5 rounded-full bg-white text-sm font-bold text-muted-dark cursor-pointer"
                      >
                        Refuser
                      </button>
                    </div>
                  </li>
                ))}
              </ul>
            </section>
          )}

          <section className="bg-white rounded-3xl p-4 space-y-3">
            <div className="flex items-center justify-between gap-2">
              <h2 className="font-display font-extrabold text-lg">
                Mes amis {friends.length > 0 && <span className="text-muted">({friends.length})</span>}
              </h2>
            </div>

            {friends.length > 4 && (
              <div className="relative">
                <Search className="w-4 h-4 text-muted absolute left-3.5 top-1/2 -translate-y-1/2 pointer-events-none" />
                <input
                  type="text"
                  aria-label="Filtrer mes amis"
                  value={friendFilterQuery}
                  onChange={(e) => setFriendFilterQuery(e.target.value)}
                  placeholder="Chercher dans mes amis"
                  className="w-full h-11 pl-10 pr-3 bg-paper rounded-full text-sm focus:outline-none focus:ring-2 focus:ring-brand"
                />
              </div>
            )}

            {friends.length === 0 ? (
              <div className="py-4 flex flex-col items-center text-center gap-2">
                <Delaty size={120} pose="cherche" />
                <p className="font-bold">Delaty se sent un peu seul</p>
                <p className="text-sm text-muted max-w-xs">
                  Cherche un camarade par son pseudo ou son tag (ex. NERD-4821) pour le défier.
                </p>
              </div>
            ) : filteredFriends.length === 0 ? (
              <p className="py-3 text-sm text-muted text-center">
                Aucun ami ne correspond à « {friendFilterQuery} »
              </p>
            ) : (
              <ul className="space-y-2">
                {filteredFriends.map((friend) => (
                  <li
                    key={friend.id}
                    data-testid={`friend-row-${friend.playerTag}`}
                    className="p-3 rounded-2xl bg-paper flex max-[260px]:flex-wrap items-center gap-3"
                  >
                    <div className="relative shrink-0">
                      <RankCrest elo={friend.elo} size={40} showDivision={false} />
                      {friend.isOnline === true && (
                        <span
                          aria-label="En ligne"
                          className="w-3 h-3 rounded-full bg-ok border-2 border-paper absolute -bottom-0.5 -right-0.5"
                        />
                      )}
                    </div>
                    <div className="min-w-0 flex-1">
                      <div className="font-bold truncate">{friend.name}</div>
                      <div className="text-xs text-muted truncate">
                        {EloCalculator.formatFullRank(friend.elo)} · {friend.elo} Elo
                      </div>
                    </div>
                    <button
                      type="button"
                      aria-label={`Options pour ${friend.name}`}
                      onClick={() => setManaged(friend)}
                      className="w-11 h-11 rounded-full bg-white text-muted flex items-center justify-center shrink-0 cursor-pointer"
                    >
                      <MoreHorizontal className="w-5 h-5" />
                    </button>
                    <button
                      type="button"
                      aria-label={`Défier ${friend.name}`}
                      onClick={() => handleChallengeFriend(friend)}
                      className="h-11 px-3.5 sm:px-4 rounded-full bg-brand text-white text-sm font-bold inline-flex items-center gap-1.5 shrink-0 cursor-pointer"
                    >
                      <Swords className="w-4 h-4" />
                      <span className="max-[380px]:hidden">Duel</span>
                    </button>
                  </li>
                ))}
              </ul>
            )}
          </section>

          {friendRequestsSent.length > 0 && (
            <section aria-label="Demandes envoyées" className="bg-white rounded-3xl p-4 space-y-2">
              <h2 className="font-display font-extrabold text-base text-muted">
                En attente de réponse ({friendRequestsSent.length})
              </h2>
              <ul className="divide-y divide-line">
                {friendRequestsSent.map((req) => (
                  <li
                    key={req.id}
                    data-testid={`sent-request-${req.playerTag}`}
                    className="py-2.5 flex items-center gap-3"
                  >
                    <RankCrest elo={req.elo} size={32} showDivision={false} />
                    <div className="min-w-0 flex-1">
                      <div className="font-bold text-sm truncate">{req.name}</div>
                      <div className="text-xs text-muted truncate">#{req.playerTag}</div>
                    </div>
                    <button
                      type="button"
                      aria-label={`Annuler la demande à ${req.name}`}
                      onClick={() => cancelFriendRequest(req.id)}
                      className="h-11 px-3.5 rounded-full bg-paper text-sm font-bold text-muted-dark shrink-0 cursor-pointer"
                    >
                      Annuler
                    </button>
                  </li>
                ))}
              </ul>
            </section>
          )}

          {blockedUsers.length > 0 && (
            <section className="bg-white rounded-3xl p-4 space-y-2">
              <h2 className="font-display font-extrabold text-base text-muted">
                Bloqués ({blockedUsers.length})
              </h2>
              {blockedUsers.map((b) => (
                <div key={b.id} className="flex items-center justify-between gap-3 py-1">
                  <span className="text-sm font-semibold text-muted truncate">
                    {b.name} (#{b.playerTag})
                  </span>
                  <button
                    type="button"
                    onClick={() => unblockUser(b.id)}
                    className="h-11 px-3.5 rounded-full bg-paper text-sm font-bold text-brand shrink-0 cursor-pointer"
                  >
                    Débloquer
                  </button>
                </div>
              ))}
            </section>
          )}
        </div>
        )
      )}

      <BottomSheet isOpen={managed !== null} onClose={() => setManaged(null)} title={managed?.name ?? ''}>
        {managed && (
          <div className="space-y-2.5">
            {friends.some((f) => f.id === managed.id) && (
              <button type="button" onClick={() => void actOnFriend(removeFriend(managed.id))} className="nb-btn w-full bg-paper">
                <UserMinus className="w-5 h-5" aria-hidden /> Retirer de mes amis
              </button>
            )}
            <button type="button" onClick={() => void actOnFriend(blockUser(managed))} className="nb-btn w-full bg-coral-soft text-coral-ink">
              <Ban className="w-5 h-5" aria-hidden /> Bloquer
            </button>
            <p className="text-sm text-muted text-center pt-1">
              Un élève bloqué ne peut plus t’envoyer de demande. Il n’est pas prévenu, et tu peux le débloquer quand tu veux.
            </p>
          </div>
        )}
      </BottomSheet>

      <ProfileIdentityModal
        isOpen={isIdentityModalOpen}
        onClose={() => setIsIdentityModalOpen(false)}
        currentName={profile.name}
        playerTag={profile.playerTag}
        avatarUrl={profile.avatarUrl}
        onSelectAvatar={(newUrl) => updateProfileAvatar(newUrl)}
      />


      <ClassModal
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

