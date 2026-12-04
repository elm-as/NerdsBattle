import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  X,
  Copy,
  Check,
  Users,
  GraduationCap,
  Award,
  ShieldCheck,
  FileText,
  ArrowRight,
  Lock,
} from 'lucide-react';
import { useAppState } from '../context/AppStateContext';
import { AcademicLevelRules } from '../logic/elo';
import { findSubjectById } from '../data/curriculum';

export const FriendRoomModal: React.FC<{
  isOpen: boolean;
  onClose: () => void;
  subjectId: string;
  friendName?: string;
}> = ({ isOpen, onClose, subjectId, friendName }) => {
  const navigate = useNavigate();
  const [mode, setMode] = useState<'host' | 'join'>('host');
  const [generatedCode] = useState(
    () => `NB-${1000 + Math.floor(Math.random() * 9000)}`
  );
  const [joinCode, setJoinCode] = useState('');
  const [copied, setCopied] = useState(false);
  const [joinError, setJoinError] = useState<string | null>(null);

  if (!isOpen) return null;

  const subject = findSubjectById(subjectId);

  const handleCopy = () => {
    navigator.clipboard?.writeText(generatedCode).catch(() => {});
    setCopied(true);
    setTimeout(() => setCopied(false), 2500);
  };

  const handleStartHost = () => {
    onClose();
    const friendQuery = friendName ? `&friend=${encodeURIComponent(friendName)}` : '';
    navigate(`/battle?mode=friend&room=${generatedCode}&subject=${subject.id}${friendQuery}`);
  };

  const handleJoinRoom = (e: React.FormEvent) => {
    e.preventDefault();
    const cleaned = joinCode.trim().toUpperCase();
    if (!cleaned || cleaned.length < 3) {
      setJoinError('Veuillez saisir un code de salon valide (ex. NB-4821).');
      return;
    }
    onClose();
    navigate(`/battle?mode=friend&room=${encodeURIComponent(cleaned)}&subject=${subject.id}`);
  };

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-[2px] p-4"
      role="dialog"
      aria-modal="true"
      aria-labelledby="friend-modal-title"
    >
      <div className="w-full max-w-md bg-white border border-[#E4E2DC] rounded-xl shadow-xl overflow-hidden">
        <div className="flex items-center justify-between px-6 py-4 border-b border-[#E4E2DC] bg-[#FAF9F5]">
          <div className="flex items-center gap-2.5">
            <Users className="w-4 h-4 text-[#15803D]" />
            <h2 id="friend-modal-title" className="text-base font-bold text-[#181C20]">
              {friendName ? `Défier ${friendName}` : 'Salon privé entre camarades'}
            </h2>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Fermer la fenêtre"
            className="p-1.5 text-[#64748B] hover:text-[#181C20] rounded-lg transition-colors"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <div className="p-6 space-y-5">
          <div className="flex items-center gap-1 p-1 bg-[#F1EFEA] rounded-lg">
            <button
              type="button"
              onClick={() => {
                setMode('host');
                setJoinError(null);
              }}
              className={`flex-1 py-2 px-3 text-xs font-semibold rounded-md transition-colors whitespace-nowrap ${
                mode === 'host'
                  ? 'bg-white text-[#181C20] shadow-xs'
                  : 'text-[#64748B] hover:text-[#181C20]'
              }`}
            >
              Créer un salon
            </button>
            <button
              type="button"
              onClick={() => {
                setMode('join');
                setJoinError(null);
              }}
              className={`flex-1 py-2 px-3 text-xs font-semibold rounded-md transition-colors whitespace-nowrap ${
                mode === 'join'
                  ? 'bg-white text-[#181C20] shadow-xs'
                  : 'text-[#64748B] hover:text-[#181C20]'
              }`}
            >
              Rejoindre avec un code
            </button>
          </div>

          <div className="text-xs text-[#64748B]">
            Discipline sélectionnée : <strong className="text-[#181C20]">{subject.name}</strong> · 5 questions officielles
          </div>

          {mode === 'host' ? (
            <div className="space-y-4">
              <p className="text-sm text-[#475569]">
                {friendName
                  ? `Partage ce code d'invitation avec ${friendName} pour démarrer la confrontation :`
                  : 'Transmets ce code à ton camarade de classe pour lancer la partie en direct :'}
              </p>

              <div className="flex items-center justify-between px-4 py-3.5 bg-[#FAF9F5] border border-[#E4E2DC] rounded-lg">
                <div>
                  <div className="text-[11px] text-[#64748B]">Code d'invitation</div>
                  <div className="font-mono text-2xl font-bold tracking-wider text-[#181C20] tabular-nums">
                    {generatedCode}
                  </div>
                </div>
                <button
                  type="button"
                  onClick={handleCopy}
                  className="inline-flex items-center gap-1.5 px-3 py-2 text-xs font-semibold text-[#181C20] bg-white border border-[#D8D5CE] rounded-lg hover:bg-[#F6F5F0] transition-colors whitespace-nowrap"
                >
                  {copied ? (
                    <>
                      <Check className="w-3.5 h-3.5 text-[#15803D]" />
                      Copié
                    </>
                  ) : (
                    <>
                      <Copy className="w-3.5 h-3.5" />
                      Copier le code
                    </>
                  )}
                </button>
              </div>

              <button
                type="button"
                onClick={handleStartHost}
                className="w-full py-2.5 px-4 bg-[#15803D] hover:bg-[#166534] text-white text-sm font-semibold rounded-lg transition-colors whitespace-nowrap"
              >
                Ouvrir le salon d'attente
              </button>
            </div>
          ) : (
            <form onSubmit={handleJoinRoom} className="space-y-4">
              <div>
                <label
                  htmlFor="room-code-input"
                  className="block text-xs font-medium text-[#475569] mb-1.5"
                >
                  Code du salon partagé par ton ami
                </label>
                <input
                  id="room-code-input"
                  type="text"
                  value={joinCode}
                  onChange={(e) => {
                    setJoinCode(e.target.value.toUpperCase());
                    setJoinError(null);
                  }}
                  placeholder="Ex. NB-4821"
                  className="w-full px-3.5 py-2.5 bg-[#FAF9F5] border border-[#D8D5CE] rounded-lg font-mono text-base text-[#181C20] focus:outline-none focus:border-[#15803D]"
                />
                {joinError && (
                  <p className="mt-1.5 text-xs text-[#DC2626]">{joinError}</p>
                )}
              </div>

              <button
                type="submit"
                className="w-full py-2.5 px-4 bg-[#1D4ED8] hover:bg-[#1E40AF] text-white text-sm font-semibold rounded-lg transition-colors whitespace-nowrap"
              >
                Rejoindre le duel
              </button>
            </form>
          )}
        </div>
      </div>
    </div>
  );
};

const PROOF_TYPES = [
  'Bulletin du 3ème Trimestre',
  'Attestation de Réussite au Passage',
  'Relevé de Notes Officiel (MENA)',
  'Certificat de Scolarité N+1',
];

const SERIES_OPTIONS = ['C', 'D', 'A1', 'A2'];

export const LevelUpgradeModal: React.FC<{
  isOpen: boolean;
  onClose: () => void;
}> = ({ isOpen, onClose }) => {
  const { profile, submitLevelUpgrade } = useAppState();
  const [proofType, setProofType] = useState(PROOF_TYPES[0]);
  const [selectedSerie, setSelectedSerie] = useState('C');
  const [averageStr, setAverageStr] = useState('13.50');
  const [schoolName, setSchoolName] = useState(profile?.schoolName ?? '');
  const [error, setError] = useState<string | null>(null);

  if (!isOpen || !profile) return null;

  const currentLevelId = profile.levelId || 'premiere-c';
  const nextBaseLevel = AcademicLevelRules.resolveNextAcademicLevel(currentLevelId);
  const requiresSerie = nextBaseLevel === 'premiere' || nextBaseLevel === 'terminale';
  const targetLevelId = nextBaseLevel
    ? requiresSerie
      ? `${nextBaseLevel}-${selectedSerie.toLowerCase()}`
      : nextBaseLevel
    : currentLevelId;

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!nextBaseLevel) return;

    const avg = parseFloat(averageStr.replace(',', '.'));
    if (isNaN(avg) || avg < 10.0 || avg > 20.0) {
      setError('Le passage en classe supérieure requiert une moyenne annuelle comprise entre 10.00 et 20.00 / 20.');
      return;
    }
    if (!schoolName.trim()) {
      setError('Veuillez indiquer le nom de votre établissement scolaire.');
      return;
    }

    submitLevelUpgrade({
      targetLevel: targetLevelId,
      documentName: `${proofType.replace(/\s+/g, '_')}.pdf`,
      schoolName: schoolName.trim(),
      annualAverage: avg,
    });
    onClose();
  };

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-[2px] p-4"
      role="dialog"
      aria-modal="true"
      aria-labelledby="upgrade-modal-title"
    >
      <div className="w-full max-w-lg bg-white border border-[#E4E2DC] rounded-xl shadow-xl overflow-hidden">
        <div className="flex items-center justify-between px-6 py-4 border-b border-[#E4E2DC] bg-[#FAF9F5]">
          <div className="flex items-center gap-2.5">
            <GraduationCap className="w-4 h-4 text-[#15803D]" />
            <h2 id="upgrade-modal-title" className="text-base font-bold text-[#181C20]">
              Demande de passage en classe supérieure
            </h2>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Fermer"
            className="p-1.5 text-[#64748B] hover:text-[#181C20] rounded-lg"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <div className="p-6">
          {!nextBaseLevel ? (
            <div className="py-6 text-center space-y-3">
              <ShieldCheck className="w-10 h-10 text-[#15803D] mx-auto" />
              <h3 className="text-base font-bold text-[#181C20]">
                Niveau terminal atteint ({AcademicLevelRules.formatLevelName(currentLevelId)})
              </h3>
              <p className="text-sm text-[#475569] max-w-sm mx-auto">
                Tu évolues déjà en classe de Terminale, dernier palier officiel du programme secondaire avant le Baccalauréat.
              </p>
              <button
                type="button"
                onClick={onClose}
                className="mt-2 px-4 py-2 bg-[#181C20] text-white text-xs font-semibold rounded-lg"
              >
                Fermer
              </button>
            </div>
          ) : (
            <form onSubmit={handleSubmit} className="space-y-4">
              <div className="flex items-center justify-between px-4 py-3 bg-[#FAF9F5] border border-[#E4E2DC] rounded-lg">
                <div>
                  <div className="text-[11px] text-[#64748B]">Classe actuelle</div>
                  <div className="text-sm font-bold text-[#181C20]">
                    {AcademicLevelRules.formatLevelName(currentLevelId)}
                  </div>
                </div>
                <ArrowRight className="w-4 h-4 text-[#15803D]" />
                <div className="text-right">
                  <div className="text-[11px] text-[#15803D]">Classe visée</div>
                  <div className="text-sm font-bold text-[#15803D]">
                    {AcademicLevelRules.formatLevelName(targetLevelId)}
                  </div>
                </div>
              </div>

              {requiresSerie && (
                <div>
                  <label className="block text-xs font-medium text-[#475569] mb-1.5">
                    Série visée au lycée
                  </label>
                  <div className="grid grid-cols-4 gap-2">
                    {SERIES_OPTIONS.map((serie) => (
                      <button
                        key={serie}
                        type="button"
                        onClick={() => setSelectedSerie(serie)}
                        className={`py-2 px-3 text-xs font-semibold rounded-lg border transition-colors ${
                          selectedSerie === serie
                            ? 'bg-[#15803D] text-white border-[#15803D]'
                            : 'bg-white text-[#181C20] border-[#D8D5CE] hover:bg-[#F6F5F0]'
                        }`}
                      >
                        Série {serie}
                      </button>
                    ))}
                  </div>
                </div>
              )}

              <div>
                <label
                  htmlFor="proof-type-select"
                  className="block text-xs font-medium text-[#475569] mb-1.5"
                >
                  Justificatif académique officiel
                </label>
                <div className="relative">
                  <select
                    id="proof-type-select"
                    value={proofType}
                    onChange={(e) => setProofType(e.target.value)}
                    className="w-full px-3.5 py-2.5 bg-[#FAF9F5] border border-[#D8D5CE] rounded-lg text-sm text-[#181C20] focus:outline-none focus:border-[#15803D]"
                  >
                    {PROOF_TYPES.map((pt) => (
                      <option key={pt} value={pt}>
                        {pt}
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label
                    htmlFor="annual-average-input"
                    className="block text-xs font-medium text-[#475569] mb-1.5"
                  >
                    Moyenne annuelle (/20)
                  </label>
                  <input
                    id="annual-average-input"
                    type="number"
                    step="0.01"
                    value={averageStr}
                    onChange={(e) => {
                      setAverageStr(e.target.value);
                      setError(null);
                    }}
                    className="w-full px-3.5 py-2 bg-[#FAF9F5] border border-[#D8D5CE] rounded-lg font-mono text-sm text-[#181C20] tabular-nums focus:outline-none focus:border-[#15803D]"
                  />
                </div>
                <div>
                  <label
                    htmlFor="upgrade-school-input"
                    className="block text-xs font-medium text-[#475569] mb-1.5"
                  >
                    Établissement scolaire
                  </label>
                  <input
                    id="upgrade-school-input"
                    type="text"
                    value={schoolName}
                    onChange={(e) => {
                      setSchoolName(e.target.value);
                      setError(null);
                    }}
                    placeholder="Ex. Lycée Classique d'Abidjan"
                    className="w-full px-3.5 py-2 bg-[#FAF9F5] border border-[#D8D5CE] rounded-lg text-sm text-[#181C20] focus:outline-none focus:border-[#15803D]"
                  />
                </div>
              </div>

              <div className="flex items-center gap-2.5 px-3.5 py-2.5 bg-[#F6F5F0] rounded-lg text-xs text-[#475569]">
                <FileText className="w-4 h-4 text-[#15803D] shrink-0" />
                <span>
                  Pièce jointe préparée : <strong className="text-[#181C20]">{proofType}.pdf</strong>
                </span>
              </div>

              {error && <p className="text-xs text-[#DC2626] font-medium">{error}</p>}

              <div className="pt-2 flex items-center justify-end gap-3">
                <button
                  type="button"
                  onClick={onClose}
                  className="px-4 py-2 text-xs font-semibold text-[#475569] hover:text-[#181C20]"
                >
                  Annuler
                </button>
                <button
                  type="submit"
                  className="px-5 py-2.5 bg-[#15803D] hover:bg-[#166534] text-white text-xs font-semibold rounded-lg transition-colors whitespace-nowrap"
                >
                  Transmettre mon dossier académique
                </button>
              </div>
            </form>
          )}
        </div>
      </div>
    </div>
  );
};

export const RewardChestModal: React.FC<{
  isOpen: boolean;
  onClose: () => void;
}> = ({ isOpen, onClose }) => {
  const { retention, claimDailyChest } = useAppState();
  const [justClaimed, setJustClaimed] = useState(false);

  if (!isOpen) return null;

  const isUnlocked = retention.duelsToday >= 3;
  const alreadyClaimed = retention.chestClaimedToday || justClaimed;

  const handleClaim = () => {
    const xp = claimDailyChest();
    if (xp > 0) {
      setJustClaimed(true);
    }
  };

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-[2px] p-4"
      role="dialog"
      aria-modal="true"
      aria-labelledby="chest-modal-title"
    >
      <div className="w-full max-w-md bg-white border border-[#E4E2DC] rounded-xl shadow-xl overflow-hidden">
        <div className="flex items-center justify-between px-6 py-4 border-b border-[#E4E2DC] bg-[#FAF9F5]">
          <div className="flex items-center gap-2">
            <Award className="w-4 h-4 text-[#B45309]" />
            <h2 id="chest-modal-title" className="text-base font-bold text-[#181C20]">
              Coffre de révision quotidien
            </h2>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Fermer"
            className="p-1.5 text-[#64748B] hover:text-[#181C20] rounded-lg"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <div className="p-6 text-center space-y-4">
          <div
            className={`w-16 h-16 mx-auto rounded-full flex items-center justify-center border ${
              alreadyClaimed
                ? 'bg-[#ECFDF5] border-[#15803D] text-[#15803D]'
                : isUnlocked
                ? 'bg-[#FFFBEB] border-[#D97706] text-[#B45309]'
                : 'bg-[#F6F5F0] border-[#D8D5CE] text-[#64748B]'
            }`}
          >
            {alreadyClaimed || isUnlocked ? (
              <Award className="w-8 h-8" />
            ) : (
              <Lock className="w-7 h-7" />
            )}
          </div>

          <div className="space-y-1.5">
            <h3 className="text-lg font-bold text-[#181C20]">
              {alreadyClaimed
                ? 'Récompense quotidienne créditée'
                : isUnlocked
                ? 'Coffre quotidien débloqué'
                : `Objectif en cours (${retention.duelsToday}/3 duels)`}
            </h3>
            <p className="text-sm text-[#475569]">
              {alreadyClaimed
                ? 'Tes +75 XP et la recharge de ton gel de série ont été ajoutés à ton dossier élève.'
                : isUnlocked
                ? 'Tu as complété tes 3 sessions du jour. Réclame tes +75 XP et ton gel de série.'
                : `Termine encore ${Math.max(
                    1,
                    3 - retention.duelsToday
                  )} duel(s) aujourd'hui pour déverrouiller ce coffre (+75 XP).`}
            </p>
          </div>

          <div className="pt-2">
            {alreadyClaimed ? (
              <button
                type="button"
                onClick={onClose}
                className="w-full py-2.5 px-4 bg-[#181C20] text-white text-sm font-semibold rounded-lg"
              >
                Continuer
              </button>
            ) : isUnlocked ? (
              <button
                type="button"
                onClick={handleClaim}
                className="w-full py-2.5 px-4 bg-[#B45309] hover:bg-[#92400E] text-white text-sm font-semibold rounded-lg transition-colors"
              >
                Ouvrir le coffre (+75 XP)
              </button>
            ) : (
              <button
                type="button"
                onClick={onClose}
                className="w-full py-2.5 px-4 bg-[#15803D] hover:bg-[#166534] text-white text-sm font-semibold rounded-lg transition-colors"
              >
                Poursuivre les révisions
              </button>
            )}
          </div>
        </div>
      </div>
    </div>
  );
};

export const PremiumPassModal: React.FC<{
  isOpen: boolean;
  onClose: () => void;
}> = ({ isOpen, onClose }) => {
  const { isPremium, unlockPremium } = useAppState();

  if (!isOpen) return null;

  const handleActivate = () => {
    unlockPremium();
    onClose();
  };

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-[2px] p-4"
      role="dialog"
      aria-modal="true"
      aria-labelledby="premium-modal-title"
    >
      <div className="w-full max-w-md bg-white border border-[#E4E2DC] rounded-xl shadow-xl overflow-hidden">
        <div className="flex items-center justify-between px-6 py-4 border-b border-[#E4E2DC] bg-[#FAF9F5]">
          <h2 id="premium-modal-title" className="text-base font-bold text-[#181C20]">
            Pass Académique Sans Publicité
          </h2>
          <button
            type="button"
            onClick={onClose}
            aria-label="Fermer"
            className="p-1.5 text-[#64748B] hover:text-[#181C20] rounded-lg"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <div className="p-6 space-y-5">
          <div className="space-y-1.5">
            <div className="text-xs font-semibold text-[#B45309]">
              Contribution unique · Accès à vie
            </div>
            <h3 className="text-lg font-bold text-[#181C20]">
              Révise sans aucune interruption
            </h3>
            <p className="text-sm text-[#475569]">
              Soutiens l'hébergement des tournois inter-lycées et supprime 100 % des pauses publicitaires après tes duels.
            </p>
          </div>

          <ul className="space-y-2.5 text-sm text-[#181C20] border-t border-b border-[#E4E2DC] py-4">
            <li className="flex items-center gap-2.5">
              <Check className="w-4 h-4 text-[#15803D] shrink-0" />
              <span>Zéro coupure publicitaire entre les séries de duels</span>
            </li>
            <li className="flex items-center gap-2.5">
              <Check className="w-4 h-4 text-[#15803D] shrink-0" />
              <span>Mention Membre Soutien sur ton profil académique</span>
            </li>
            <li className="flex items-center gap-2.5">
              <Check className="w-4 h-4 text-[#15803D] shrink-0" />
              <span>Recharge automatique du gel de série dans le coffre quotidien</span>
            </li>
          </ul>

          {isPremium ? (
            <div className="py-2.5 px-4 bg-[#ECFDF5] border border-[#15803D]/30 rounded-lg text-center text-xs font-semibold text-[#15803D]">
              Pass Académique Sans Publicité actif sur ce compte
            </div>
          ) : (
            <button
              type="button"
              onClick={handleActivate}
              className="w-full py-2.5 px-4 bg-[#181C20] hover:bg-[#2C333A] text-white text-sm font-semibold rounded-lg transition-colors whitespace-nowrap"
            >
              Activer le Pass (2 500 FCFA)
            </button>
          )}
        </div>
      </div>
    </div>
  );
};

export { UserSearchModal } from './UserSearchModal';

