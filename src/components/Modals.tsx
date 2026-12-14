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

export { FriendRoomModal, RewardChestModal, StreakGoalModal } from './Sheets';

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
      <div className="w-full max-w-lg bg-white border border-[#E6E4EE] rounded-xl shadow-xl overflow-hidden">
        <div className="flex items-center justify-between px-6 py-4 border-b border-[#E6E4EE] bg-[#F7F6FB]">
          <div className="flex items-center gap-2.5">
            <GraduationCap className="w-4 h-4 text-[#5B3DF5]" />
            <h2 id="upgrade-modal-title" className="text-base font-bold text-[#17142A]">
              Demande de passage en classe supérieure
            </h2>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Fermer"
            className="p-1.5 text-[#6A6680] hover:text-[#17142A] rounded-lg"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <div className="p-6">
          {!nextBaseLevel ? (
            <div className="py-6 text-center space-y-3">
              <ShieldCheck className="w-10 h-10 text-[#5B3DF5] mx-auto" />
              <h3 className="text-base font-bold text-[#17142A]">
                Niveau terminal atteint ({AcademicLevelRules.formatLevelName(currentLevelId)})
              </h3>
              <p className="text-sm text-[#4A4660] max-w-sm mx-auto">
                Tu évolues déjà en classe de Terminale, dernier palier officiel du programme secondaire avant le Baccalauréat.
              </p>
              <button
                type="button"
                onClick={onClose}
                className="mt-2 px-4 py-2 bg-[#17142A] text-white text-xs font-semibold rounded-lg"
              >
                Fermer
              </button>
            </div>
          ) : (
            <form onSubmit={handleSubmit} className="space-y-4">
              <div className="flex items-center justify-between px-4 py-3 bg-[#F7F6FB] border border-[#E6E4EE] rounded-lg">
                <div>
                  <div className="text-[11px] text-[#6A6680]">Classe actuelle</div>
                  <div className="text-sm font-bold text-[#17142A]">
                    {AcademicLevelRules.formatLevelName(currentLevelId)}
                  </div>
                </div>
                <ArrowRight className="w-4 h-4 text-[#5B3DF5]" />
                <div className="text-right">
                  <div className="text-[11px] text-[#5B3DF5]">Classe visée</div>
                  <div className="text-sm font-bold text-[#5B3DF5]">
                    {AcademicLevelRules.formatLevelName(targetLevelId)}
                  </div>
                </div>
              </div>

              {requiresSerie && (
                <div>
                  <label className="block text-xs font-medium text-[#4A4660] mb-1.5">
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
                            ? 'bg-[#5B3DF5] text-white border-[#5B3DF5]'
                            : 'bg-white text-[#17142A] border-[#E6E4EE] hover:bg-[#F3F2F8]'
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
                  className="block text-xs font-medium text-[#4A4660] mb-1.5"
                >
                  Justificatif académique officiel
                </label>
                <div className="relative">
                  <select
                    id="proof-type-select"
                    value={proofType}
                    onChange={(e) => setProofType(e.target.value)}
                    className="w-full px-3.5 py-2.5 bg-[#F7F6FB] border border-[#E6E4EE] rounded-lg text-sm text-[#17142A] focus:outline-none focus:border-[#5B3DF5]"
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
                    className="block text-xs font-medium text-[#4A4660] mb-1.5"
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
                    className="w-full px-3.5 py-2 bg-[#F7F6FB] border border-[#E6E4EE] rounded-lg font-mono text-sm text-[#17142A] tabular-nums focus:outline-none focus:border-[#5B3DF5]"
                  />
                </div>
                <div>
                  <label
                    htmlFor="upgrade-school-input"
                    className="block text-xs font-medium text-[#4A4660] mb-1.5"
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
                    className="w-full px-3.5 py-2 bg-[#F7F6FB] border border-[#E6E4EE] rounded-lg text-sm text-[#17142A] focus:outline-none focus:border-[#5B3DF5]"
                  />
                </div>
              </div>

              <div className="flex items-center gap-2.5 px-3.5 py-2.5 bg-[#F3F2F8] rounded-lg text-xs text-[#4A4660]">
                <FileText className="w-4 h-4 text-[#5B3DF5] shrink-0" />
                <span>
                  Pièce jointe préparée : <strong className="text-[#17142A]">{proofType}.pdf</strong>
                </span>
              </div>

              {error && <p className="text-xs text-[#DC2626] font-medium">{error}</p>}

              <div className="pt-2 flex items-center justify-end gap-3">
                <button
                  type="button"
                  onClick={onClose}
                  className="px-4 py-2 text-xs font-semibold text-[#4A4660] hover:text-[#17142A]"
                >
                  Annuler
                </button>
                <button
                  type="submit"
                  className="px-5 py-2.5 bg-[#5B3DF5] hover:bg-[#4327D9] text-white text-xs font-semibold rounded-lg transition-colors whitespace-nowrap"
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
      <div className="w-full max-w-md bg-white border border-[#E6E4EE] rounded-xl shadow-xl overflow-hidden">
        <div className="flex items-center justify-between px-6 py-4 border-b border-[#E6E4EE] bg-[#F7F6FB]">
          <h2 id="premium-modal-title" className="text-base font-bold text-[#17142A]">
            Pass Académique Sans Publicité
          </h2>
          <button
            type="button"
            onClick={onClose}
            aria-label="Fermer"
            className="p-1.5 text-[#6A6680] hover:text-[#17142A] rounded-lg"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <div className="p-6 space-y-5">
          <div className="space-y-1.5">
            <div className="text-xs font-semibold text-[#B45309]">
              Contribution unique · Accès à vie
            </div>
            <h3 className="text-lg font-bold text-[#17142A]">
              Révise sans aucune interruption
            </h3>
            <p className="text-sm text-[#4A4660]">
              Soutiens l'hébergement des tournois inter-lycées et supprime 100 % des pauses publicitaires après tes duels.
            </p>
          </div>

          <ul className="space-y-2.5 text-sm text-[#17142A] border-t border-b border-[#E6E4EE] py-4">
            <li className="flex items-center gap-2.5">
              <Check className="w-4 h-4 text-[#5B3DF5] shrink-0" />
              <span>Zéro coupure publicitaire entre les séries de duels</span>
            </li>
            <li className="flex items-center gap-2.5">
              <Check className="w-4 h-4 text-[#5B3DF5] shrink-0" />
              <span>Mention Membre Soutien sur ton profil académique</span>
            </li>
            <li className="flex items-center gap-2.5">
              <Check className="w-4 h-4 text-[#5B3DF5] shrink-0" />
              <span>Recharge automatique du gel de série dans le coffre quotidien</span>
            </li>
          </ul>

          {isPremium ? (
            <div className="py-2.5 px-4 bg-[#ECE8FF] border border-[#5B3DF5]/30 rounded-lg text-center text-xs font-semibold text-[#5B3DF5]">
              Pass Académique Sans Publicité actif sur ce compte
            </div>
          ) : (
            <button
              type="button"
              onClick={handleActivate}
              className="w-full py-2.5 px-4 bg-[#17142A] hover:bg-[#3A3555] text-white text-sm font-semibold rounded-lg transition-colors whitespace-nowrap"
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

