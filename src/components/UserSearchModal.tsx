import React, { useState, useMemo } from 'react';
import {
  X,
  Search,
  UserPlus,
  Check,
  Clock,
  AlertCircle,
  Copy,
  Users,
} from 'lucide-react';
import { describeFriendAction } from '../data/friendsRepository';
import { useAppState, FriendModel } from '../context/AppStateContext';
import { EloCalculator, AcademicLevelRules } from '../logic/elo';
import {
  isSelfUser,
  searchUsersByUsername,
} from '../data/socialRepository';
import { RankCrest } from './RankCrest';

export interface UserSearchModalProps {
  isOpen: boolean;
  onClose: () => void;
  initialQuery?: string;
}

export const UserSearchModal: React.FC<UserSearchModalProps> = ({
  isOpen,
  onClose,
  initialQuery = '',
}) => {
  const {
    profile,
    friends,
    friendRequestsSent,
    friendRequestsReceived,
    blockedUsers,
    topPlayers,
    searchFriendByTag,
    addFriend,
    acceptFriendRequest,
    cancelFriendRequest,
  } = useAppState();

  const [query, setQuery] = useState(initialQuery);
  const [isSearchingRemote, setIsSearchingRemote] = useState(false);
  const [remoteResult, setRemoteResult] = useState<FriendModel | null>(null);
  const [feedback, setFeedback] = useState<{
    type: 'success' | 'warning' | 'error';
    message: string;
  } | null>(null);
  const [copiedOwnTag, setCopiedOwnTag] = useState(false);

  // Convert leaderboard entries into FriendModel candidates
  const leaderboardCandidates: FriendModel[] = useMemo(
    () =>
      topPlayers.map((p) => ({
        id: p.id,
        name: p.name,
        playerTag: p.playerTag || `NERD-${p.elo}`,
        elo: p.elo,
        levelId: p.levelId,
        schoolName: p.schoolName,
        isOnline: true,
      })),
    [topPlayers]
  );

  const { results: localResults, isSelfQueryMatch } = useMemo(
    () =>
      searchUsersByUsername({
        query,
        currentUserId: profile?.id,
        currentUserTag: profile?.playerTag,
        currentUserName: profile?.name,
        candidates: [
          ...(remoteResult ? [remoteResult] : []),
          ...leaderboardCandidates,
          ...friendRequestsReceived,
          ...friendRequestsSent,
          ...friends,
        ],
        blockedUsers,
      }),
    [
      query,
      profile?.id,
      profile?.playerTag,
      profile?.name,
      remoteResult,
      leaderboardCandidates,
      friendRequestsReceived,
      friendRequestsSent,
      friends,
      blockedUsers,
    ]
  );

  if (!isOpen || !profile) return null;

  const handleCopyOwnIdentity = () => {
    const text = `${profile.name} (#${profile.playerTag})`;
    navigator.clipboard?.writeText(text).catch(() => {});
    setCopiedOwnTag(true);
    setTimeout(() => setCopiedOwnTag(false), 2000);
  };

  const handleSearchSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    const cleaned = query.trim();
    if (!cleaned) {
      setFeedback({
        type: 'warning',
        message: 'Saisis un pseudo ou un #Tag pour lancer la recherche.',
      });
      return;
    }

    // Immediate self-friending check on submit
    if (
      isSelfUser({
        currentUserId: profile.id,
        currentUserTag: profile.playerTag,
        currentUserName: profile.name,
        candidate: {
          name: cleaned,
          playerTag: cleaned.replace(/^#/, ''),
        },
      })
    ) {
      setFeedback({
        type: 'error',
        message:
          'Impossible de t’ajouter toi-même. Cherche le pseudo d’un autre élève.',
      });
      return;
    }

    setIsSearchingRemote(true);
    setFeedback(null);
    try {
      const found = await searchFriendByTag(cleaned);
      if (found) {
        if (
          isSelfUser({
            currentUserId: profile.id,
            currentUserTag: profile.playerTag,
            currentUserName: profile.name,
            candidate: found,
          })
        ) {
          setFeedback({
            type: 'error',
            message:
              'Ce profil correspond au tien. Tu ne peux pas t’envoyer de demande d’ami.',
          });
          setRemoteResult(null);
        } else {
          setRemoteResult(found);
        }
      } else if (localResults.length === 0) {
        setFeedback({
          type: 'warning',
          message: `Aucun élève trouvé pour « ${cleaned} ».`,
        });
      }
    } finally {
      setIsSearchingRemote(false);
    }
  };

  const handleInitiateRequest = async (target: FriendModel) => {
    if (
      isSelfUser({
        currentUserId: profile.id,
        currentUserTag: profile.playerTag,
        currentUserName: profile.name,
        candidate: target,
      })
    ) {
      setFeedback({
        type: 'error',
        message: 'Action refusée : impossible de t’envoyer une demande à toi-même.',
      });
      return;
    }

    const status = await addFriend(target);
    setFeedback(describeFriendAction(status, target.name));
  };

  const resolveRelationship = (
    candidate: FriendModel
  ): 'self' | 'friend' | 'sent' | 'received' | 'none' => {
    if (
      isSelfUser({
        currentUserId: profile.id,
        currentUserTag: profile.playerTag,
        currentUserName: profile.name,
        candidate,
      })
    ) {
      return 'self';
    }
    const tagUpper = candidate.playerTag.toUpperCase();
    if (
      friends.some(
        (f) => f.id === candidate.id || f.playerTag.toUpperCase() === tagUpper
      )
    ) {
      return 'friend';
    }
    if (
      friendRequestsSent.some(
        (r) => r.id === candidate.id || r.playerTag.toUpperCase() === tagUpper
      )
    ) {
      return 'sent';
    }
    if (
      friendRequestsReceived.some(
        (r) => r.id === candidate.id || r.playerTag.toUpperCase() === tagUpper
      )
    ) {
      return 'received';
    }
    return 'none';
  };

  return (
    <div
      className="fixed inset-0 z-50 flex items-end sm:items-center justify-center bg-black/60 backdrop-blur-xs p-0 sm:p-4"
      role="dialog"
      aria-modal="true"
      aria-labelledby="user-search-modal-title"
    >
      <div className="w-full max-w-md bg-white border-t-2 sm:border border-[#E6E4EE] rounded-t-3xl sm:rounded-3xl shadow-2xl overflow-hidden flex flex-col max-h-[88vh]">
        {/* Modal Header */}
        <div className="px-4 py-3.5 border-b border-[#ECEBF2] bg-[#F7F6FB] flex items-center justify-between gap-2">
          <div className="flex items-center gap-2.5 min-w-0">
            <div className="w-9 h-9 rounded-2xl bg-[#ECE8FF] text-[#5B3DF5] flex items-center justify-center shrink-0">
              <UserPlus className="w-4 h-4 stroke-[2.3]" />
            </div>
            <div className="min-w-0">
              <h2
                id="user-search-modal-title"
                className="font-display font-extrabold text-sm sm:text-base text-[#17142A] truncate"
              >
                Rechercher un élève
              </h2>
              <p className="text-[11px] text-[#6A6680] whitespace-nowrap">
                Par pseudo ou #Tag · Acceptation requise
              </p>
            </div>
          </div>

          <button
            type="button"
            onClick={onClose}
            aria-label="Fermer la recherche"
            className="w-9 h-9 rounded-xl bg-white border border-[#E6E4EE] text-[#6A6680] hover:text-[#17142A] flex items-center justify-center shrink-0 cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        {/* Modal Body */}
        <div className="p-4 space-y-3.5 overflow-y-auto">
          {/* Current User Identity Reminder (Self-Friending Guard Context) */}
          <div className="px-3 py-2 rounded-xl bg-[#F7F6FB] border border-[#E6E4EE] flex items-center justify-between gap-2">
            <div className="min-w-0">
              <span className="text-[10px] font-bold uppercase text-[#6A6680] block">
                Ton identité (non ajoutable)
              </span>
              <div className="text-xs font-display font-bold text-[#17142A] truncate">
                {profile.name}{' '}
                <span className="font-mono text-[11px] text-[#5B3DF5]">
                  #{profile.playerTag}
                </span>
              </div>
            </div>
            <button
              type="button"
              onClick={handleCopyOwnIdentity}
              className="h-8 px-2.5 rounded-lg bg-white border border-[#E6E4EE] hover:bg-[#ECEBF2] text-[11px] font-bold text-[#17142A] inline-flex items-center gap-1 shrink-0 cursor-pointer"
            >
              {copiedOwnTag ? (
                <>
                  <Check className="w-3 h-3 text-[#5B3DF5]" />
                  <span>Copié</span>
                </>
              ) : (
                <>
                  <Copy className="w-3 h-3 text-[#6A6680]" />
                  <span>Copier</span>
                </>
              )}
            </button>
          </div>

          {/* Search Form by Username or Tag */}
          <form onSubmit={handleSearchSubmit} className="flex gap-2">
            <div className="relative flex-1">
              <Search className="w-4 h-4 text-[#6A6680] absolute left-3 top-1/2 -translate-y-1/2 pointer-events-none" />
              <input
                type="text"
                data-testid="username-search-input"
                aria-label="Rechercher par pseudo ou tag"
                value={query}
                onChange={(e) => {
                  setQuery(e.target.value);
                  setFeedback(null);
                }}
                placeholder="Pseudo (ex. Elmas, Dayana, Sékou)…"
                className="w-full min-h-[42px] pl-9 pr-8 py-2 bg-[#F7F6FB] border border-[#E6E4EE] rounded-xl text-xs sm:text-sm text-[#17142A] focus:outline-none focus:border-[#5B3DF5]"
              />
              {query && (
                <button
                  type="button"
                  aria-label="Effacer la recherche"
                  onClick={() => {
                    setQuery('');
                    setRemoteResult(null);
                    setFeedback(null);
                  }}
                  className="w-6 h-6 rounded-md text-[#6A6680] hover:text-[#17142A] absolute right-2 top-1/2 -translate-y-1/2 flex items-center justify-center cursor-pointer"
                >
                  <X className="w-3.5 h-3.5" />
                </button>
              )}
            </div>
            <button
              type="submit"
              disabled={isSearchingRemote}
              className="min-h-[42px] px-3.5 bg-[#17142A] hover:bg-[#3A3555] text-white font-display font-bold text-xs rounded-xl transition-colors whitespace-nowrap shrink-0 cursor-pointer"
            >
              {isSearchingRemote ? '...' : 'Chercher'}
            </button>
          </form>

          {/* Self-Friending Prevention Banner */}
          {isSelfQueryMatch && (
            <div
              data-testid="self-friend-warning"
              className="p-3 rounded-xl bg-[#FEF2F2] border border-[#FECACA] flex items-center gap-2.5 text-xs text-[#B91C1C]"
            >
              <AlertCircle className="w-4 h-4 shrink-0 text-[#DC2626]" />
              <span className="font-semibold leading-snug">
                C’est ton propre pseudo ({profile.name} · #{profile.playerTag}).
                Tu ne peux pas t’envoyer une demande d’ami à toi-même.
              </span>
            </div>
          )}

          {/* Action Feedback Banner */}
          {feedback && !isSelfQueryMatch && (
            <div
              data-testid="user-search-modal-feedback"
              className={`px-3 py-2 rounded-xl border text-xs font-semibold flex items-center gap-2 ${
                feedback.type === 'success'
                  ? 'bg-[#F4F1FF] border-[#DCD3FF] text-[#5B3DF5]'
                  : feedback.type === 'error'
                  ? 'bg-[#FEF2F2] border-[#FECACA] text-[#B91C1C]'
                  : 'bg-[#FFFBEB] border-[#FDE68A] text-[#B45309]'
              }`}
            >
              <span>{feedback.message}</span>
            </div>
          )}

          {/* Results List */}
          <div className="space-y-1.5">
            <div className="flex items-center justify-between px-0.5">
              <span className="font-display font-extrabold text-xs text-[#17142A] flex items-center gap-1.5">
                <Users className="w-3.5 h-3.5 text-[#5B3DF5]" />
                {query.trim()
                  ? `Résultats (${localResults.length})`
                  : 'Élèves suggérés'}
              </span>
              <span className="text-[10px] font-semibold text-[#6A6680]">
                {AcademicLevelRules.formatLevelName(profile.levelId)} & National
              </span>
            </div>

            {localResults.length === 0 ? (
              <div className="p-4 rounded-xl bg-[#F7F6FB] border border-dashed border-[#E6E4EE] text-center">
                <p className="text-xs text-[#6A6680]">
                  {isSelfQueryMatch
                    ? 'Saisis le pseudo d’un autre camarade pour l’inviter.'
                    : 'Aucun élève trouvé avec ce pseudo.'}
                </p>
              </div>
            ) : (
              <div className="divide-y divide-[#ECEBF2] border border-[#E6E4EE] rounded-xl bg-[#F7F6FB] overflow-hidden max-h-[260px] overflow-y-auto">
                {localResults.map((candidate) => {
                  const rel = resolveRelationship(candidate);
                  return (
                    <div
                      key={candidate.playerTag}
                      data-testid={`modal-user-row-${candidate.playerTag}`}
                      className="px-2.5 py-2 flex items-center justify-between gap-2 hover:bg-white transition-colors"
                    >
                      <div className="flex items-center gap-2 min-w-0 flex-1">
                        <div className="relative shrink-0">
                          <RankCrest
                            elo={candidate.elo}
                            size={24}
                            showDivision={false}
                          />
                          <span
                            className={`w-2 h-2 rounded-full border border-white absolute -bottom-0.5 -right-0.5 ${
                              candidate.isOnline === true
                                ? 'bg-[#16A34A]'
                                : 'bg-[#8E8AA3]'
                            }`}
                          />
                        </div>

                        <div className="min-w-0 flex-1">
                          <div className="flex items-center gap-1.5 min-w-0">
                            <span className="font-display font-bold text-xs text-[#17142A] truncate leading-tight">
                              {candidate.name}
                            </span>
                            <span className="font-mono text-[10px] font-semibold text-[#6A6680] whitespace-nowrap shrink-0 leading-tight">
                              #{candidate.playerTag}
                            </span>
                          </div>
                          <div className="font-mono text-[10px] text-[#6A6680] whitespace-nowrap leading-tight mt-0.5">
                            <span className="font-bold text-[#5B3DF5]">
                              {candidate.elo} Elo
                            </span>{' '}
                            · {EloCalculator.formatFullRank(candidate.elo)}
                          </div>
                        </div>
                      </div>

                      <div className="flex items-center gap-1 shrink-0">
                        {rel === 'self' ? (
                          <span className="px-2 py-1 rounded-lg bg-[#F1EFEA] text-[#6A6680] text-[10px] font-bold whitespace-nowrap">
                            Toi-même
                          </span>
                        ) : rel === 'friend' ? (
                          <span className="px-2 py-1 rounded-lg bg-[#ECE8FF] text-[#5B3DF5] text-[10px] font-bold inline-flex items-center gap-1 whitespace-nowrap">
                            <Check className="w-3 h-3" />
                            <span>Ami</span>
                          </span>
                        ) : rel === 'sent' ? (
                          <button
                            type="button"
                            onClick={() => {
                              const sentObj = friendRequestsSent.find(
                                (r) =>
                                  r.id === candidate.id ||
                                  r.playerTag.toUpperCase() ===
                                    candidate.playerTag.toUpperCase()
                              );
                              if (sentObj) cancelFriendRequest(sentObj.id);
                            }}
                            title="Cliquer pour annuler la demande"
                            className="h-7 px-2 rounded-lg bg-[#FEF3C7] border border-[#FDE68A] text-[#B45309] text-[10px] font-bold inline-flex items-center gap-1 whitespace-nowrap cursor-pointer"
                          >
                            <Clock className="w-3 h-3" />
                            <span>En attente</span>
                          </button>
                        ) : rel === 'received' ? (
                          <button
                            type="button"
                            onClick={() => {
                              const recObj = friendRequestsReceived.find(
                                (r) =>
                                  r.id === candidate.id ||
                                  r.playerTag.toUpperCase() ===
                                    candidate.playerTag.toUpperCase()
                              );
                              if (recObj) acceptFriendRequest(recObj.id);
                            }}
                            className="h-7 px-2.5 rounded-lg bg-[#5B3DF5] hover:bg-[#4327D9] text-white text-[10px] font-bold inline-flex items-center gap-1 whitespace-nowrap cursor-pointer"
                          >
                            <Check className="w-3 h-3" />
                            <span>Accepter</span>
                          </button>
                        ) : (
                          <button
                            type="button"
                            data-testid={`modal-send-request-${candidate.playerTag}`}
                            onClick={() => handleInitiateRequest(candidate)}
                            className="h-7 px-2.5 rounded-lg bg-[#5B3DF5] hover:bg-[#4327D9] text-white text-[11px] font-bold inline-flex items-center gap-1 whitespace-nowrap cursor-pointer"
                          >
                            <UserPlus className="w-3 h-3" />
                            <span>Demander</span>
                          </button>
                        )}
                      </div>
                    </div>
                  );
                })}
              </div>
            )}
          </div>
        </div>

        {/* Modal Footer */}
        <div className="px-4 py-3 border-t border-[#ECEBF2] bg-[#F7F6FB] flex justify-end">
          <button
            type="button"
            onClick={onClose}
            className="min-h-[38px] px-4 py-1.5 rounded-xl bg-[#17142A] text-white font-display font-bold text-xs cursor-pointer"
          >
            Terminé
          </button>
        </div>
      </div>
    </div>
  );
};
