import React, { useState, useRef } from 'react';
import {
  Camera,
  Check,
  Trash2,
  Upload,
  Eye,
  EyeOff,
  AlertCircle,
  Loader2,
} from 'lucide-react';
import { BottomSheet } from './Sheets';

export interface AcademicAvatarPreset {
  id: string;
  name: string;
  subtitle: string;
  bgGradient: [string, string];
  borderHex: string;
}

export const ACADEMIC_AVATAR_PRESETS: AcademicAvatarPreset[] = [
  {
    id: 'avatar:euler',
    name: 'Algébriste',
    subtitle: 'Mathématiques',
    bgGradient: ['#065F46', '#047857'],
    borderHex: '#DCD3FF',
  },
  {
    id: 'avatar:newton',
    name: 'Quantique',
    subtitle: 'Physique-Chimie',
    bgGradient: ['#1E3A8A', '#1D4ED8'],
    borderHex: '#60A5FA',
  },
  {
    id: 'avatar:olympiade',
    name: 'Olympiade',
    subtitle: 'Élite Nationale',
    bgGradient: ['#78350F', '#B45309'],
    borderHex: '#FBBF24',
  },
  {
    id: 'avatar:socrate',
    name: 'Philosophe',
    subtitle: 'Lettres & Philo',
    bgGradient: ['#4C1D95', '#6D28D9'],
    borderHex: '#C084FC',
  },
  {
    id: 'avatar:pasteur',
    name: 'Génétique',
    subtitle: 'Biologie & SVT',
    bgGradient: ['#134E4A', '#0F766E'],
    borderHex: '#2DD4BF',
  },
  {
    id: 'avatar:cyber',
    name: 'Algorithmique',
    subtitle: 'Logique & Code',
    bgGradient: ['#17142A', '#4A4660'],
    borderHex: '#38BDF8',
  },
];

export const PSEUDO_COOLDOWN_DAYS = 30;
export const PSEUDO_COOLDOWN_MS = PSEUDO_COOLDOWN_DAYS * 24 * 60 * 60 * 1000;

const RESERVED_OR_FORBIDDEN_WORDS = [
  'admin',
  'administrateur',
  'moderateur',
  'modo',
  'nerdsbattle',
  'officiel',
  'support',
  'staff',
  'system',
  'root',
];

export interface PseudoValidationResult {
  valid: boolean;
  sanitizedName: string;
  error?: string;
  remainingCooldownDays?: number;
}

export function validatePseudoChange(params: {
  newName: string;
  currentName: string;
  lockedUntilMs?: number | null;
  existingNames?: string[];
  nowMs?: number;
}): PseudoValidationResult {
  const {
    newName,
    currentName,
    lockedUntilMs = null,
    existingNames = [],
    nowMs = Date.now(),
  } = params;

  const sanitized = newName.trim().replace(/\s+/g, ' ');

  if (sanitized.toLowerCase() === currentName.trim().toLowerCase()) {
    return {
      valid: false,
      sanitizedName: sanitized,
      error: 'Ce pseudo est déjà ton pseudo actuel.',
    };
  }

  if (lockedUntilMs && lockedUntilMs > nowMs) {
    const remainingDays = Math.max(
      1,
      Math.ceil((lockedUntilMs - nowMs) / (24 * 60 * 60 * 1000))
    );
    return {
      valid: false,
      sanitizedName: sanitized,
      remainingCooldownDays: remainingDays,
      error: `Changement verrouillé pendant encore ${remainingDays} jour(s).`,
    };
  }

  if (sanitized.length < 3) {
    return {
      valid: false,
      sanitizedName: sanitized,
      error: 'Le pseudo doit contenir au moins 3 caractères.',
    };
  }

  if (sanitized.length > 16) {
    return {
      valid: false,
      sanitizedName: sanitized,
      error: 'Le pseudo ne peut pas dépasser 16 caractères.',
    };
  }

  const validPattern =
    /^[A-Za-zÀ-ÖØ-öø-ÿ0-9][A-Za-zÀ-ÖØ-öø-ÿ0-9 _.-]*[A-Za-zÀ-ÖØ-öø-ÿ0-9]$/;
  if (!validPattern.test(sanitized)) {
    return {
      valid: false,
      sanitizedName: sanitized,
      error:
        'Caractères autorisés : lettres, chiffres, espaces, tirets et underscores.',
    };
  }

  const lower = sanitized.toLowerCase();
  if (RESERVED_OR_FORBIDDEN_WORDS.some((w) => lower.includes(w))) {
    return {
      valid: false,
      sanitizedName: sanitized,
      error: 'Ce pseudo contient un terme réservé ou non autorisé.',
    };
  }

  const isTaken = existingNames.some(
    (n) =>
      n.trim().toLowerCase() === lower &&
      n.trim().toLowerCase() !== currentName.trim().toLowerCase()
  );
  if (isTaken) {
    return {
      valid: false,
      sanitizedName: sanitized,
      error: 'Ce pseudo est déjà utilisé par un autre élève classé.',
    };
  }

  return {
    valid: true,
    sanitizedName: sanitized,
  };
}

export interface StudentAvatarProps {
  name: string;
  avatarUrl?: string;
  size?: number;
  className?: string;
}

export const StudentAvatar: React.FC<StudentAvatarProps> = ({
  name,
  avatarUrl,
  size = 44,
  className = '',
}) => {
  const uid = React.useId().replace(/:/g, '');
  const [imageFailed, setImageFailed] = React.useState(false);
  React.useEffect(() => setImageFailed(false), [avatarUrl]);
  const isCustomImage =
    !imageFailed &&
    avatarUrl &&
    (avatarUrl.startsWith('data:image/') ||
      avatarUrl.startsWith('http://') ||
      avatarUrl.startsWith('https://'));

  if (isCustomImage) {
    return (
      <span
        style={{ width: size, height: size }}
        className={`relative inline-block rounded-2xl overflow-hidden border-2 border-white/25 bg-ink shrink-0 select-none ${className}`}
      >
        <img
          src={avatarUrl}
          alt={`Photo de profil de ${name}`}
          width={size}
          height={size}
          referrerPolicy="no-referrer"
          loading="lazy"
          onError={() => setImageFailed(true)}
          className="w-full h-full object-cover block"
        />
      </span>
    );
  }

  // Pas d'avatar choisi : initiales, plus sobre qu'un emblème générique.
  if (!avatarUrl || imageFailed || !ACADEMIC_AVATAR_PRESETS.some((p) => p.id === avatarUrl)) {
    const initials =
      name
        .split(/\s+/)
        .filter(Boolean)
        .slice(0, 2)
        .map((w) => w[0]?.toUpperCase())
        .join('') || '?';
    return (
      <span
        role="img"
        aria-label={`Avatar de ${name}`}
        style={{ width: size, height: size, fontSize: Math.round(size * 0.36) }}
        className={`rounded-full bg-brand-soft text-brand font-bold inline-flex items-center justify-center shrink-0 select-none ${className}`}
      >
        {initials}
      </span>
    );
  }

  const preset =
    ACADEMIC_AVATAR_PRESETS.find((p) => p.id === avatarUrl) ??
    ACADEMIC_AVATAR_PRESETS[0];
  const gradId = `avatar-bg-${preset.id.replace(':', '-')}-${uid}`;

  const renderPresetIcon = () => {
    switch (preset.id) {
      case 'avatar:newton':
        return (
          <g stroke="#FFFFFF" strokeWidth="1.7" fill="none">
            <ellipse
              cx="24"
              cy="24"
              rx="14"
              ry="5.5"
              transform="rotate(30 24 24)"
            />
            <ellipse
              cx="24"
              cy="24"
              rx="14"
              ry="5.5"
              transform="rotate(-30 24 24)"
            />
            <circle cx="24" cy="24" r="3.2" fill="#FDE047" stroke="none" />
          </g>
        );
      case 'avatar:olympiade':
        return (
          <g>
            <path
              d="M24 9L27.6 17.4L36.5 18.2L29.8 24.1L31.8 33L24 28.2L16.2 33L18.2 24.1L11.5 18.2L20.4 17.4L24 9Z"
              fill="#FEF08A"
              stroke="#FFFFFF"
              strokeWidth="1.4"
              strokeLinejoin="round"
            />
            <circle cx="24" cy="22" r="2.6" fill="#B45309" />
          </g>
        );
      case 'avatar:socrate':
        return (
          <g stroke="#FFFFFF" strokeWidth="1.8" fill="none" strokeLinecap="round">
            <polygon
              points="24,9 35,24 24,39 13,24"
              fill="#DDD6FE"
              fillOpacity="0.25"
            />
            <circle
              cx="24"
              cy="24"
              r="4.5"
              fill="#FEF08A"
              stroke="#FFFFFF"
              strokeWidth="1.4"
            />
          </g>
        );
      case 'avatar:pasteur':
        return (
          <g stroke="#FFFFFF" strokeWidth="2" strokeLinecap="round" fill="none">
            <path d="M16 12C22 18 26 30 32 36" />
            <path d="M32 12C26 18 22 30 16 36" />
            <line
              x1="19"
              y1="16"
              x2="29"
              y2="16"
              stroke="#99F6E4"
              strokeWidth="1.6"
            />
            <line
              x1="21"
              y1="24"
              x2="27"
              y2="24"
              stroke="#99F6E4"
              strokeWidth="1.6"
            />
            <line
              x1="19"
              y1="32"
              x2="29"
              y2="32"
              stroke="#99F6E4"
              strokeWidth="1.6"
            />
          </g>
        );
      case 'avatar:cyber':
        return (
          <g stroke="#38BDF8" strokeWidth="1.8" fill="none">
            <polygon
              points="24,10 35,16.5 35,31.5 24,38 13,31.5 13,16.5"
              fill="#0284C7"
              fillOpacity="0.3"
              stroke="#FFFFFF"
            />
            <circle
              cx="24"
              cy="24"
              r="4"
              fill="#38BDF8"
              stroke="#FFFFFF"
              strokeWidth="1.4"
            />
          </g>
        );
      case 'avatar:euler':
      default:
        return (
          <g
            stroke="#FFFFFF"
            strokeWidth="1.9"
            strokeLinecap="round"
            strokeLinejoin="round"
            fill="none"
          >
            <polygon
              points="24,10 35,34 13,34"
              fill="#A7F3D0"
              fillOpacity="0.22"
            />
            <circle cx="24" cy="26" r="3.5" fill="#FDE047" stroke="none" />
          </g>
        );
    }
  };

  return (
    <div
      className={`relative inline-flex items-center justify-center rounded-2xl overflow-hidden shrink-0 select-none ${className}`}
      title={`${name} · ${preset.name}`}
    >
      <svg
        viewBox="0 0 48 48"
        width={size}
        height={size}
        fill="none"
        xmlns="http://www.w3.org/2000/svg"
        className="block"
      >
        <defs>
          <linearGradient
            id={gradId}
            x1="0"
            y1="0"
            x2="48"
            y2="48"
            gradientUnits="userSpaceOnUse"
          >
            <stop offset="0%" stopColor={preset.bgGradient[0]} />
            <stop offset="100%" stopColor={preset.bgGradient[1]} />
          </linearGradient>
        </defs>
        <rect
          x="1"
          y="1"
          width="46"
          height="46"
          rx="13"
          fill={`url(#${gradId})`}
          stroke={preset.borderHex}
          strokeWidth="2"
        />
        {renderPresetIcon()}
      </svg>
    </div>
  );
};

function cropAndCompressImageFile(file: File): Promise<string> {
  return new Promise((resolve, reject) => {
    if (!file.type.startsWith('image/')) {
      reject(new Error('Format image requis (PNG, JPG, WebP).'));
      return;
    }
    if (file.size > 5 * 1024 * 1024) {
      reject(new Error('Image trop volumineuse (max 5 Mo).'));
      return;
    }

    const reader = new FileReader();
    reader.onerror = () =>
      reject(new Error('Impossible de lire ce fichier image.'));
    reader.onload = () => {
      const img = new Image();
      img.onerror = () => reject(new Error('Image invalide ou corrompue.'));
      img.onload = () => {
        const canvas = document.createElement('canvas');
        const targetSize = 256;
        canvas.width = targetSize;
        canvas.height = targetSize;
        const ctx = canvas.getContext('2d');
        if (!ctx) {
          reject(new Error('Canvas non disponible.'));
          return;
        }
        const minSide = Math.min(img.width, img.height);
        const sx = (img.width - minSide) / 2;
        const sy = (img.height - minSide) / 2;
        ctx.drawImage(
          img,
          sx,
          sy,
          minSide,
          minSide,
          0,
          0,
          targetSize,
          targetSize
        );
        resolve(canvas.toDataURL('image/jpeg', 0.86));
      };
      img.src = String(reader.result);
    };
    reader.readAsDataURL(file);
  });
}

export interface ProfileIdentityModalProps {
  isOpen: boolean;
  onClose: () => void;
  currentName: string;
  playerTag: string;
  avatarUrl?: string;
  isPublicProfile: boolean;
  onSelectAvatar: (newAvatarUrl: string) => Promise<boolean> | void;
  onTogglePrivacy: () => void;
}

export const ProfileIdentityModal: React.FC<ProfileIdentityModalProps> = ({
  isOpen,
  onClose,
  currentName,
  playerTag,
  avatarUrl,
  isPublicProfile,
  onSelectAvatar,
  onTogglePrivacy,
}) => {
  const [feedbackError, setFeedbackError] = useState<string | null>(null);
  const [feedbackSuccess, setFeedbackSuccess] = useState<string | null>(null);
  const fileInputRef = useRef<HTMLInputElement | null>(null);
  const [isUploading, setIsUploading] = useState(false);

  React.useEffect(() => {
    if (isOpen) {
      setFeedbackError(null);
      setFeedbackSuccess(null);
    }
  }, [isOpen]);

  if (!isOpen) return null;

  const isCustomPhoto = Boolean(
    avatarUrl &&
      (avatarUrl.startsWith('data:image/') ||
        avatarUrl.startsWith('http://') ||
        avatarUrl.startsWith('https://'))
  );

  const handleFileChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    setFeedbackError(null);
    setFeedbackSuccess(null);
    setIsUploading(true);
    try {
      const dataUrl = await cropAndCompressImageFile(file);
      const ok = await onSelectAvatar(dataUrl);
      if (ok === false) {
        setFeedbackError('La photo n’a pas pu être envoyée. Vérifie ta connexion et réessaie.');
      } else {
        setFeedbackSuccess('Photo de profil mise à jour.');
      }
    } catch (err: unknown) {
      setFeedbackError(err instanceof Error ? err.message : 'Erreur lors du chargement.');
    } finally {
      setIsUploading(false);
      if (fileInputRef.current) fileInputRef.current.value = '';
    }
  };

  return (
    <BottomSheet isOpen={isOpen} onClose={onClose} title="Ton identité">
      <div className="space-y-5">
        <div className="flex flex-col items-center text-center gap-2">
          <div className="relative">
            <StudentAvatar name={currentName} avatarUrl={avatarUrl} size={88} />
            <button
              type="button"
              onClick={() => fileInputRef.current?.click()}
              disabled={isUploading}
              aria-label="Importer une photo"
              className="absolute -bottom-1 -right-1 w-10 h-10 rounded-full bg-brand text-white border-4 border-white flex items-center justify-center cursor-pointer disabled:cursor-wait"
            >
              {isUploading ? <Loader2 className="w-4 h-4 animate-spin" /> : <Camera className="w-4 h-4" />}
            </button>
          </div>
          <div>
            <div className="font-display font-extrabold text-xl">{currentName}</div>
            <div className="font-mono text-sm font-bold text-muted">#{playerTag}</div>
          </div>
          <input
            ref={fileInputRef}
            type="file"
            accept="image/png,image/jpeg,image/webp"
            onChange={handleFileChange}
            className="hidden"
          />
          <div className="flex items-center gap-2">
            <button
              type="button"
              onClick={() => fileInputRef.current?.click()}
              disabled={isUploading}
              className="h-10 px-4 rounded-full bg-brand-soft text-brand font-bold text-sm inline-flex items-center gap-1.5 cursor-pointer disabled:opacity-70"
            >
              <Upload className="w-4 h-4" />
              {isUploading ? 'Envoi…' : 'Importer une photo'}
            </button>
            {isCustomPhoto && (
              <button
                type="button"
                aria-label="Supprimer la photo"
                onClick={() => onSelectAvatar('avatar:euler')}
                className="w-10 h-10 rounded-full bg-paper text-coral-ink flex items-center justify-center cursor-pointer"
              >
                <Trash2 className="w-4 h-4" />
              </button>
            )}
          </div>
        </div>

        <div className="space-y-2">
          <div className="text-sm font-bold text-muted">Ou choisis un blason</div>
          <div className="grid grid-cols-3 gap-2">
            {ACADEMIC_AVATAR_PRESETS.map((preset) => {
              const isSelected = avatarUrl === preset.id;
              return (
                <button
                  key={preset.id}
                  type="button"
                  aria-pressed={isSelected}
                  onClick={() => {
                    onSelectAvatar(preset.id);
                    setFeedbackSuccess(null);
                  }}
                  className={`relative p-2.5 rounded-2xl border-2 flex flex-col items-center gap-1.5 transition-colors cursor-pointer ${
                    isSelected ? 'bg-brand-soft border-brand' : 'bg-paper border-transparent'
                  }`}
                >
                  {isSelected && (
                    <span className="absolute top-1.5 right-1.5 w-5 h-5 rounded-full bg-brand text-white flex items-center justify-center">
                      <Check className="w-3 h-3" strokeWidth={3} />
                    </span>
                  )}
                  <StudentAvatar name={preset.name} avatarUrl={preset.id} size={44} />
                  <div className="font-display font-bold text-xs truncate max-w-full">{preset.name}</div>
                </button>
              );
            })}
          </div>
        </div>

        <button
          type="button"
          role="switch"
          aria-checked={isPublicProfile}
          onClick={onTogglePrivacy}
          className="w-full p-3.5 rounded-2xl bg-paper flex items-center justify-between gap-3 text-left cursor-pointer"
        >
          <span className="flex items-center gap-3 min-w-0">
            <span className="w-10 h-10 rounded-full bg-white flex items-center justify-center shrink-0">
              {isPublicProfile ? <Eye className="w-4 h-4 text-brand" /> : <EyeOff className="w-4 h-4 text-muted" />}
            </span>
            <span className="min-w-0">
              <span className="block font-bold text-sm">Profil public</span>
              <span className="block text-xs text-muted">
                {isPublicProfile ? 'On peut te trouver par ton tag' : 'Personne ne peut te trouver'}
              </span>
            </span>
          </span>
          <span className={`w-12 h-7 rounded-full p-1 shrink-0 transition-colors ${isPublicProfile ? 'bg-brand' : 'bg-line'}`}>
            <span className={`block w-5 h-5 rounded-full bg-white transition-transform ${isPublicProfile ? 'translate-x-5' : ''}`} />
          </span>
        </button>

        {feedbackError && (
          <p className="text-sm text-coral-ink font-semibold flex items-center gap-1.5">
            <AlertCircle className="w-4 h-4 shrink-0" />
            <span>{feedbackError}</span>
          </p>
        )}
        {feedbackSuccess && (
          <p className="text-sm text-ok font-semibold flex items-center gap-1.5">
            <Check className="w-4 h-4 shrink-0" />
            <span>{feedbackSuccess}</span>
          </p>
        )}

        <button type="button" onClick={onClose} className="nb-btn nb-btn-ink w-full">
          C'est bon
        </button>
      </div>
    </BottomSheet>
  );
};
