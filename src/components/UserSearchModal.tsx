import React, { useState, useMemo } from 'react';
import { createPortal } from 'react-dom';
import { Delaty } from './Delaty';
import {
  X,
  Search,
  UserPlus,
  Check,
  Clock,
  AlertCircle,
  Copy,
  Loader2,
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
        // Présence non vérifiée : pas de point « en ligne ».
        isOnline: false,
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

  const pill = 'h-10 px-4 rounded-full text-sm font-bold inline-flex items-center gap-1.5 whitespace-nowrap cursor-pointer';

  return createPortal(
    <div className="fixed inset-0 z-50 flex items-end sm:items-center justify-center" role="dialog" aria-modal="true" aria-labelledby="user-search-modal-title">
      <button type="button" aria-label="Fermer" onClick={onClose} className="absolute inset-0 bg-ink/50 nb-fade cursor-default" />
      <div className="relative w-full max-w-[480px] bg-white rounded-t-[32px] sm:rounded-[32px] flex flex-col max-h-[90dvh] nb-sheet">
        <div className="px-5 pt-3 pb-3">
          <div className="mx-auto w-10 h-1.5 rounded-full bg-line mb-3" aria-hidden />
          <div className="flex items-center justify-between gap-3">
            <h2 id="user-search-modal-title" className="font-display font-extrabold text-2xl">Trouver un camarade</h2>
            <button type="button" onClick={onClose} aria-label="Fermer la recherche" className="w-11 h-11 rounded-full bg-paper flex items-center justify-center shrink-0 cursor-pointer">
              <X className="w-5 h-5" />
            </button>
          </div>
        </div>

        <div className="px-5 pb-6 space-y-4 overflow-y-auto">
          <form onSubmit={handleSearchSubmit} className="flex gap-2">
            <div className="relative flex-1">
              <Search className="w-5 h-5 text-muted absolute left-4 top-1/2 -translate-y-1/2 pointer-events-none" />
              <input
                type="text"
                data-testid="username-search-input"
                aria-label="Rechercher par pseudo ou tag"
                value={query}
                autoFocus
                onChange={(e) => {
                  setQuery(e.target.value);
                  setFeedback(null);
                }}
                placeholder="Pseudo ou tag"
                className="w-full h-13 pl-12 pr-10 bg-paper border-2 border-paper rounded-2xl text-base outline-none focus:border-brand focus:bg-white"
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
                  className="w-8 h-8 rounded-full text-muted absolute right-2.5 top-1/2 -translate-y-1/2 flex items-center justify-center cursor-pointer"
                >
                  <X className="w-4 h-4" />
                </button>
              )}
            </div>
            <button type="submit" disabled={isSearchingRemote} className="nb-btn nb-btn-ink shrink-0 px-5">
              {isSearchingRemote ? <Loader2 className="w-5 h-5 animate-spin" aria-label="Recherche" /> : 'Chercher'}
            </button>
          </form>

          <div className="flex items-center justify-between gap-2 p-3 pl-4 rounded-2xl bg-brand-soft">
            <div className="min-w-0 text-sm">
              <span className="text-brand-dark">Ton tag : </span>
              <span className="font-bold text-brand-dark">#{profile.playerTag}</span>
            </div>
            <button type="button" onClick={handleCopyOwnIdentity} className={`${pill} bg-white text-ink h-9`}>
              {copiedOwnTag ? <Check className="w-4 h-4 text-ok" /> : <Copy className="w-4 h-4" />}
              {copiedOwnTag ? 'Copié' : 'Copier'}
            </button>
          </div>

          {isSelfQueryMatch && (
            <div data-testid="self-friend-warning" className="p-3.5 rounded-2xl bg-coral-soft flex items-center gap-2.5 text-sm text-coral-ink font-medium">
              <AlertCircle className="w-5 h-5 shrink-0" />
              C’est toi ! Cherche le pseudo d’un autre élève.
            </div>
          )}

          {feedback && !isSelfQueryMatch && (
            <div
              data-testid="user-search-modal-feedback"
              className={`p-3.5 rounded-2xl text-sm font-medium ${
                feedback.type === 'success'
                  ? 'bg-ok-soft text-ok'
                  : feedback.type === 'error'
                  ? 'bg-coral-soft text-coral-ink'
                  : 'bg-lemon-soft text-lemon-ink'
              }`}
            >
              {feedback.message}
            </div>
          )}

          <div className="space-y-2">
            <div className="flex items-baseline justify-between px-1">
              <span className="font-bold">{query.trim() ? `Résultats (${localResults.length})` : 'Élèves à défier'}</span>
              <span className="text-sm text-muted">{AcademicLevelRules.formatLevelName(profile.levelId)}</span>
            </div>

            {localResults.length === 0 ? (
              <div className="py-4 flex flex-col items-center text-center gap-2">
                <Delaty size={104} pose="cherche" />
                <p className="text-sm text-muted max-w-xs">
                  {isSelfQueryMatch ? 'Saisis le pseudo d’un camarade pour l’inviter.' : 'Personne avec ce pseudo. Essaie son tag, comme NERD-4821.'}
                </p>
              </div>
            ) : (
              <ul className="space-y-1">
                {localResults.map((candidate) => {
                  const rel = resolveRelationship(candidate);
                  return (
                    <li
                      key={candidate.playerTag}
                      data-testid={`modal-user-row-${candidate.playerTag}`}
                      className="flex items-center gap-3 p-2 pr-1 rounded-2xl hover:bg-paper transition-colors"
                    >
                      <RankCrest elo={candidate.elo} size={36} showDivision={false} />
                      <div className="min-w-0 flex-1">
                        <div className="font-bold truncate leading-tight">{candidate.name}</div>
                        <div className="text-sm text-muted truncate">
                          {candidate.elo} Elo · {EloCalculator.formatFullRank(candidate.elo)}
                        </div>
                      </div>
                      <div className="shrink-0">
                        {rel === 'self' ? (
                          <span className={`${pill} bg-paper text-muted cursor-default`}>Toi</span>
                        ) : rel === 'friend' ? (
                          <span className={`${pill} bg-ok-soft text-ok cursor-default`}>
                            <Check className="w-4 h-4" />
                            Ami
                          </span>
                        ) : rel === 'sent' ? (
                          <button
                            type="button"
                            onClick={() => {
                              const sentObj = friendRequestsSent.find(
                                (r) => r.id === candidate.id || r.playerTag.toUpperCase() === candidate.playerTag.toUpperCase()
                              );
                              if (sentObj) cancelFriendRequest(sentObj.id);
                            }}
                            title="Annuler la demande"
                            className={`${pill} bg-paper text-muted`}
                          >
                            <Clock className="w-4 h-4" />
                            Envoyée
                          </button>
                        ) : rel === 'received' ? (
                          <button
                            type="button"
                            onClick={() => {
                              const recObj = friendRequestsReceived.find(
                                (r) => r.id === candidate.id || r.playerTag.toUpperCase() === candidate.playerTag.toUpperCase()
                              );
                              if (recObj) acceptFriendRequest(recObj.id);
                            }}
                            className={`${pill} bg-brand text-white`}
                          >
                            <Check className="w-4 h-4" />
                            Accepter
                          </button>
                        ) : (
                          <button
                            type="button"
                            data-testid={`modal-send-request-${candidate.playerTag}`}
                            onClick={() => handleInitiateRequest(candidate)}
                            aria-label={`Ajouter ${candidate.name}`}
                            className={`${pill} bg-brand-soft text-brand-dark`}
                          >
                            <UserPlus className="w-4 h-4" />
                            Ajouter
                          </button>
                        )}
                      </div>
                    </li>
                  );
                })}
              </ul>
            )}
          </div>
        </div>
      </div>
    </div>,
    document.body
  );
};
