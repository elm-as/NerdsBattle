import React, { useState } from 'react';
import { useSearchParams, useNavigate } from 'react-router-dom';
import { Check, ArrowRight, ArrowLeft, Loader2 } from 'lucide-react';
import { useAppState } from '../context/AppStateContext';
import { getSubjectsForLevel } from '../data/curriculum';

type AuthMode = 'signin' | 'signup' | 'forgot' | 'reset';

const INPUT_CLASS =
  'w-full px-3.5 py-2.5 bg-[#FAF9F5] border border-[#D8D5CE] rounded-lg text-sm text-[#181C20] focus:outline-none focus:border-[#15803D] disabled:opacity-60';

const GoogleMark: React.FC = () => (
  <svg viewBox="0 0 48 48" className="w-4 h-4" aria-hidden>
    <path fill="#FFC107" d="M43.6 20.5H42V20H24v8h11.3C33.7 32.7 29.3 36 24 36c-6.6 0-12-5.4-12-12s5.4-12 12-12c3.1 0 5.8 1.2 7.9 3.1l5.7-5.7C34 6.1 29.3 4 24 4 12.9 4 4 12.9 4 24s8.9 20 20 20 20-8.9 20-20c0-1.3-.1-2.4-.4-3.5z" />
    <path fill="#FF3D00" d="M6.3 14.7l6.6 4.8C14.7 15.1 19 12 24 12c3.1 0 5.8 1.2 7.9 3.1l5.7-5.7C34 6.1 29.3 4 24 4 16.3 4 9.7 8.3 6.3 14.7z" />
    <path fill="#4CAF50" d="M24 44c5.2 0 9.9-2 13.4-5.2l-6.2-5.2C29.2 35.1 26.7 36 24 36c-5.3 0-9.7-3.3-11.3-8l-6.5 5C9.5 39.6 16.2 44 24 44z" />
    <path fill="#1976D2" d="M43.6 20.5H42V20H24v8h11.3c-.8 2.2-2.2 4.2-4.1 5.6l6.2 5.2C37 39.2 44 34 44 24c0-1.3-.1-2.4-.4-3.5z" />
  </svg>
);

export const SignInPage: React.FC = () => {
  const [searchParams] = useSearchParams();
  const navigate = useNavigate();
  const {
    signInWithEmail,
    signUpWithEmail,
    signInWithGoogle,
    sendPasswordReset,
    updatePassword,
    signInDemoStudent,
    isOnlineAccount,
  } = useAppState();

  const modeParam = searchParams.get('mode');
  const initialMode: AuthMode =
    modeParam === 'signup' ? 'signup' : modeParam === 'reset' ? 'reset' : 'signin';
  const nextPath = searchParams.get('next') || '/';

  const [mode, setMode] = useState<AuthMode>(initialMode);
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  const switchMode = (next: AuthMode) => {
    setMode(next);
    setError(null);
    setNotice(null);
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (busy) return;
    setError(null);
    setNotice(null);

    if (mode === 'signup' && !name.trim()) {
      setError('Renseigne ton prénom ou ton pseudo.');
      return;
    }
    if (mode !== 'reset' && (!email.trim() || !email.includes('@'))) {
      setError('Renseigne une adresse e-mail valide.');
      return;
    }
    if (mode !== 'forgot' && password.length < 6) {
      setError('Le mot de passe doit contenir au moins 6 caractères.');
      return;
    }

    setBusy(true);
    try {
      if (mode === 'signin') {
        const res = await signInWithEmail(email, password);
        if (!res.ok) return setError(res.error);
        navigate(nextPath, { replace: true });
      } else if (mode === 'signup') {
        const res = await signUpWithEmail(name, email, password);
        if (!res.ok) return setError(res.error);
        if (res.needsEmailConfirmation) {
          setNotice(
            `Compte créé ! Ouvre le lien envoyé à ${email.trim()} pour l’activer, puis connecte-toi.`
          );
          setMode('signin');
          setPassword('');
          return;
        }
        navigate(`/onboarding?next=${encodeURIComponent(nextPath)}`, { replace: true });
      } else if (mode === 'forgot') {
        const res = await sendPasswordReset(email);
        if (!res.ok) return setError(res.error);
        setNotice('Si un compte existe pour cet e-mail, un lien de réinitialisation vient d’être envoyé.');
      } else {
        const res = await updatePassword(password);
        if (!res.ok) return setError(res.error);
        setNotice('Mot de passe mis à jour.');
        navigate(nextPath, { replace: true });
      }
    } finally {
      setBusy(false);
    }
  };

  const handleGoogle = async () => {
    if (busy) return;
    setError(null);
    setBusy(true);
    const res = await signInWithGoogle(nextPath);
    // En cas de succès le navigateur part vers Google : on ne réactive le bouton qu'en cas d'erreur.
    if (!res.ok) {
      setError(res.error);
      setBusy(false);
    }
  };

  const handleDemoLogin = () => {
    signInDemoStudent();
    navigate(nextPath);
  };

  const titles: Record<AuthMode, string> = {
    signin: 'Reprends la partie',
    signup: "Rejoins l'Arène Académique",
    forgot: 'Mot de passe oublié',
    reset: 'Nouveau mot de passe',
  };
  const submitLabels: Record<AuthMode, string> = {
    signin: 'Se connecter',
    signup: 'Créer mon compte élève',
    forgot: 'Envoyer le lien',
    reset: 'Enregistrer le mot de passe',
  };

  return (
    <div className="max-w-md mx-auto my-8 bg-white border border-[#E4E2DC] rounded-xl p-6 sm:p-8 space-y-6">
      <div className="text-center space-y-2">
        <img
          src="/assets/images/app_logo.png"
          alt="Logo NerdsBattle"
          referrerPolicy="no-referrer"
          className="w-12 h-12 rounded-xl mx-auto object-cover bg-[#15803D]"
        />
        <div className="text-xs font-semibold text-[#15803D]">NerdsBattle Académie</div>
        <h1 className="font-display text-2xl font-bold text-[#181C20]">{titles[mode]}</h1>
        <p className="text-xs text-[#475569]">
          {mode === 'forgot'
            ? 'Indique ton e-mail : tu recevras un lien pour choisir un nouveau mot de passe.'
            : mode === 'reset'
            ? 'Choisis un nouveau mot de passe pour ton compte.'
            : 'Défie tes camarades, révise le programme officiel et représente ton établissement.'}
        </p>
      </div>

      {(mode === 'signin' || mode === 'signup') && (
        <>
          <button
            type="button"
            onClick={handleGoogle}
            disabled={busy}
            className="w-full flex items-center justify-center gap-2.5 py-2.5 px-4 bg-white hover:bg-[#FAF9F5] border border-[#D8D5CE] text-sm font-semibold text-[#181C20] rounded-lg transition-colors cursor-pointer disabled:opacity-60"
          >
            <GoogleMark />
            Continuer avec Google
          </button>
          <div className="flex items-center gap-3 text-[11px] font-semibold text-[#94A3B8]">
            <span className="h-px flex-1 bg-[#E4E2DC]" />
            ou avec ton e-mail
            <span className="h-px flex-1 bg-[#E4E2DC]" />
          </div>
        </>
      )}

      <form onSubmit={handleSubmit} className="space-y-4" noValidate>
        {mode === 'signup' && (
          <div>
            <label htmlFor="auth-name" className="block text-xs font-medium text-[#475569] mb-1">
              Prénom ou pseudo (ex. Kouamé)
            </label>
            <input
              id="auth-name"
              type="text"
              autoComplete="nickname"
              value={name}
              disabled={busy}
              maxLength={40}
              onChange={(e) => setName(e.target.value)}
              placeholder="Kouamé Yao"
              className={INPUT_CLASS}
            />
          </div>
        )}

        {mode !== 'reset' && (
          <div>
            <label htmlFor="auth-email" className="block text-xs font-medium text-[#475569] mb-1">
              Adresse e-mail
            </label>
            <input
              id="auth-email"
              type="email"
              autoComplete="email"
              inputMode="email"
              value={email}
              disabled={busy}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="eleve@lycee.ci"
              className={INPUT_CLASS}
            />
          </div>
        )}

        {mode !== 'forgot' && (
          <div>
            <div className="flex items-center justify-between mb-1">
              <label htmlFor="auth-password" className="block text-xs font-medium text-[#475569]">
                {mode === 'reset' ? 'Nouveau mot de passe' : 'Mot de passe'} (6 caractères min.)
              </label>
              {mode === 'signin' && (
                <button
                  type="button"
                  onClick={() => switchMode('forgot')}
                  className="text-[11px] font-semibold text-[#15803D] hover:underline"
                >
                  Oublié ?
                </button>
              )}
            </div>
            <input
              id="auth-password"
              type="password"
              autoComplete={mode === 'signin' ? 'current-password' : 'new-password'}
              value={password}
              disabled={busy}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="••••••"
              className={INPUT_CLASS}
            />
          </div>
        )}

        {error && (
          <div role="alert" className="p-3 bg-[#FEF2F2] border border-[#DC2626]/30 rounded-lg text-xs text-[#B91C1C] font-medium">
            {error}
          </div>
        )}
        {notice && (
          <div role="status" className="p-3 bg-[#F0FDF4] border border-[#15803D]/30 rounded-lg text-xs text-[#14532D] font-medium">
            {notice}
          </div>
        )}

        <button
          type="submit"
          disabled={busy || (mode === 'reset' && !isOnlineAccount)}
          className="w-full flex items-center justify-center gap-2 py-2.5 px-4 bg-[#15803D] hover:bg-[#166534] text-white text-sm font-semibold rounded-lg transition-colors cursor-pointer disabled:opacity-60 disabled:cursor-not-allowed"
        >
          {busy && <Loader2 className="w-4 h-4 animate-spin" aria-hidden />}
          {submitLabels[mode]}
        </button>
        {mode === 'reset' && !isOnlineAccount && (
          <p className="text-[11px] text-[#64748B] text-center">
            Ouvre ce formulaire depuis le lien reçu par e-mail.
          </p>
        )}
      </form>

      {(mode === 'signin' || mode === 'signup') && (
        <div className="space-y-2.5 pt-2 border-t border-[#E4E2DC]">
          <button
            type="button"
            onClick={handleDemoLogin}
            className="w-full py-2.5 px-4 bg-[#181C20] hover:bg-[#2C333A] text-white text-xs font-semibold rounded-lg transition-colors cursor-pointer"
          >
            Jouer en invité (progression locale, hors classement)
          </button>
          <button
            type="button"
            onClick={() => navigate('/')}
            className="w-full py-2 px-4 bg-[#FAF9F5] hover:bg-[#EDEAE2] text-[#475569] border border-[#D8D5CE] text-xs font-semibold rounded-lg transition-colors cursor-pointer"
          >
            Explorer sans compte
          </button>
        </div>
      )}

      <div className="text-center">
        {mode === 'signin' || mode === 'signup' ? (
          <button
            type="button"
            onClick={() => switchMode(mode === 'signin' ? 'signup' : 'signin')}
            className="text-xs font-semibold text-[#15803D] hover:underline"
          >
            {mode === 'signin' ? 'Pas encore de compte ? Inscris-toi' : 'Déjà inscrit ? Connecte-toi'}
          </button>
        ) : (
          <button
            type="button"
            onClick={() => switchMode('signin')}
            className="text-xs font-semibold text-[#15803D] hover:underline"
          >
            Retour à la connexion
          </button>
        )}
      </div>
    </div>
  );
};

const LEVELS = [
  'Terminale',
  'Première',
  'Seconde',
  'Troisième',
  'Quatrième',
  'Cinquième',
  'Sixième',
];
const LYCEE_SERIES = ['Série C', 'Série D', 'Série A1', 'Série A2'];
const SECONDE_SERIES = ['Série C', 'Série A'];

export const OnboardingPage: React.FC = () => {
  const [searchParams] = useSearchParams();
  const navigate = useNavigate();
  const { profile, completeOnboarding } = useAppState();

  const nextPath = searchParams.get('next') || '/';
  const [step, setStep] = useState(0);
  const [selectedLevel, setSelectedLevel] = useState('Terminale');
  const [selectedSerie, setSelectedSerie] = useState('Série C');
  const [selectedSubjects, setSelectedSubjects] = useState<string[]>([
    'maths',
    'physique',
  ]);
  const [name, setName] = useState(profile?.name || 'Kouamé Yao');
  const [school, setSchool] = useState(
    profile?.schoolName || 'Lycée Scientifique de Yamoussoukro'
  );

  const requiresSerie =
    selectedLevel === 'Terminale' ||
    selectedLevel === 'Première' ||
    selectedLevel === 'Seconde';
  const seriesList =
    selectedLevel === 'Seconde' ? SECONDE_SERIES : LYCEE_SERIES;

  const effectiveSlug = requiresSerie
    ? `${selectedLevel.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '')}-${selectedSerie
        .replace('Série ', '')
        .toLowerCase()}`
    : selectedLevel
        .toLowerCase()
        .normalize('NFD')
        .replace(/[\u0300-\u036f]/g, '');

  const availableSubjects = getSubjectsForLevel(effectiveSlug);

  const toggleSubject = (id: string) => {
    setSelectedSubjects((prev) => {
      if (prev.includes(id)) {
        return prev.length > 1 ? prev.filter((item) => item !== id) : prev;
      }
      return [...prev, id];
    });
  };

  const handleFinish = () => {
    completeOnboarding({
      name,
      levelId: effectiveSlug,
      subjects: selectedSubjects,
      schoolName: school,
    });
    navigate(nextPath);
  };

  return (
    <div className="max-w-lg mx-auto my-8 bg-white border border-[#E4E2DC] rounded-xl p-6 sm:p-8 space-y-6">
      <div className="flex items-center justify-between text-xs text-[#64748B]">
        <span className="font-semibold text-[#15803D]">
          Configuration Académique Officielle
        </span>
        <span className="font-mono tabular-nums">Étape {step + 1} / 3</span>
      </div>

      {step === 0 && (
        <div className="space-y-4">
          <h1 className="font-display text-xl font-bold text-[#181C20]">
            Quel est ton niveau et ta série ?
          </h1>
          <div className="grid grid-cols-2 gap-2">
            {LEVELS.map((lvl) => (
              <button
                key={lvl}
                type="button"
                onClick={() => setSelectedLevel(lvl)}
                className={`py-2.5 px-3 rounded-lg border text-xs font-semibold text-left flex items-center justify-between ${
                  selectedLevel === lvl
                    ? 'bg-[#ECFDF5] border-[#15803D] text-[#14532D]'
                    : 'bg-[#FAF9F5] border-[#E4E2DC] text-[#181C20]'
                }`}
              >
                <span>{lvl}</span>
                {selectedLevel === lvl && <Check className="w-3.5 h-3.5 text-[#15803D]" />}
              </button>
            ))}
          </div>

          {requiresSerie && (
            <div className="pt-2 space-y-2">
              <div className="text-xs font-medium text-[#475569]">
                Série scolaire :
              </div>
              <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
                {seriesList.map((ser) => (
                  <button
                    key={ser}
                    type="button"
                    onClick={() => setSelectedSerie(ser)}
                    className={`py-2 px-3 rounded-lg border text-xs font-semibold ${
                      selectedSerie === ser
                        ? 'bg-[#181C20] text-white border-[#181C20]'
                        : 'bg-white text-[#181C20] border-[#D8D5CE]'
                    }`}
                  >
                    {ser}
                  </button>
                ))}
              </div>
            </div>
          )}
        </div>
      )}

      {step === 1 && (
        <div className="space-y-4">
          <h1 className="font-display text-xl font-bold text-[#181C20]">
            Choisis tes matières prioritaires
          </h1>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
            {availableSubjects.map((sub) => {
              const selected = selectedSubjects.includes(sub.id);
              return (
                <button
                  key={sub.id}
                  type="button"
                  onClick={() => toggleSubject(sub.id)}
                  className={`py-2.5 px-3.5 rounded-lg border text-xs font-semibold text-left flex items-center justify-between ${
                    selected
                      ? 'bg-[#ECFDF5] border-[#15803D] text-[#14532D]'
                      : 'bg-[#FAF9F5] border-[#E4E2DC] text-[#181C20]'
                  }`}
                >
                  <span>{sub.name}</span>
                  {selected && <Check className="w-3.5 h-3.5 text-[#15803D]" />}
                </button>
              );
            })}
          </div>
        </div>
      )}

      {step === 2 && (
        <div className="space-y-4">
          <h1 className="font-display text-xl font-bold text-[#181C20]">
            Ton identité & ton établissement
          </h1>
          <div>
            <label
              htmlFor="onb-name"
              className="block text-xs font-medium text-[#475569] mb-1"
            >
              Ton prénom ou pseudo
            </label>
            <input
              id="onb-name"
              type="text"
              value={name}
              onChange={(e) => setName(e.target.value)}
              className="w-full px-3.5 py-2.5 bg-[#FAF9F5] border border-[#D8D5CE] rounded-lg text-sm text-[#181C20]"
            />
          </div>
          <div>
            <label
              htmlFor="onb-school"
              className="block text-xs font-medium text-[#475569] mb-1"
            >
              Ton lycée ou collège (pour la Coupe Nationale)
            </label>
            <input
              id="onb-school"
              type="text"
              value={school}
              onChange={(e) => setSchool(e.target.value)}
              placeholder="Ex. Lycée Scientifique de Yamoussoukro"
              className="w-full px-3.5 py-2.5 bg-[#FAF9F5] border border-[#D8D5CE] rounded-lg text-sm text-[#181C20]"
            />
          </div>
        </div>
      )}

      <div className="flex items-center justify-between pt-4 border-t border-[#E4E2DC]">
        {step > 0 ? (
          <button
            type="button"
            onClick={() => setStep((s) => s - 1)}
            className="inline-flex items-center gap-1.5 px-4 py-2 text-xs font-semibold text-[#475569] hover:text-[#181C20]"
          >
            <ArrowLeft className="w-3.5 h-3.5" />
            <span>Retour</span>
          </button>
        ) : (
          <div />
        )}

        {step < 2 ? (
          <button
            type="button"
            onClick={() => setStep((s) => s + 1)}
            className="inline-flex items-center gap-1.5 px-5 py-2.5 bg-[#15803D] text-white text-xs font-semibold rounded-lg"
          >
            <span>Continuer</span>
            <ArrowRight className="w-3.5 h-3.5" />
          </button>
        ) : (
          <button
            type="button"
            onClick={handleFinish}
            className="inline-flex items-center gap-1.5 px-5 py-2.5 bg-[#15803D] text-white text-xs font-semibold rounded-lg"
          >
            <span>Terminer & Entrer dans l'Arène</span>
            <ArrowRight className="w-3.5 h-3.5" />
          </button>
        )}
      </div>
    </div>
  );
};
