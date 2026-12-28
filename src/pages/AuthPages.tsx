import { Delaty } from '../components/Delaty';
import { SubjectArt } from '../components/SubjectArt';
import { haptic } from '../lib/haptics';
import { STREAK_GOALS, StreakGoal, readStreakGoal, saveStreakGoal } from '../logic/streakGoal';
import { saveServerStreakGoal } from '../data/authRepository';
import React, { useState } from 'react';
import { useSearchParams, useNavigate } from 'react-router-dom';
import { Check, ArrowRight, ArrowLeft, Eye, EyeOff, Loader2 } from 'lucide-react';
import { handleArrowKeys } from '../lib/roving';
import { useAppState } from '../context/AppStateContext';
import { safeNextPath } from '../logic/elo';
import { getSubjectsForLevel } from '../data/curriculum';

type AuthMode = 'signin' | 'signup' | 'forgot' | 'reset';

const INPUT_CLASS =
  'w-full h-13 px-4 bg-paper border-2 border-paper rounded-2xl text-base text-ink outline-none focus:border-brand focus:bg-white disabled:opacity-60';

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
  const nextPath = safeNextPath(searchParams.get('next'));

  const [mode, setMode] = useState<AuthMode>(initialMode);
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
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
    // Connecté : App.tsx redirige dès que le profil du compte est chargé. Partir avant ferait
    // passer l'élève par la configuration et perdrait sa destination.
    let leaving = false;
    try {
      if (mode === 'signin') {
        const res = await signInWithEmail(email, password);
        if (!res.ok) return setError(res.error);
        leaving = true;
        if (modeParam === 'reset') navigate(`/sign-in?next=${encodeURIComponent(nextPath)}`, { replace: true });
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
        leaving = true;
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
      // En partance, le bouton reste occupé ; il se libère si le profil n'arrive pas.
      if (leaving) setTimeout(() => setBusy(false), 8000);
      else setBusy(false);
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

  const titles: Record<AuthMode, string> = {
    signin: 'Content de te revoir',
    signup: 'Crée ton compte',
    forgot: 'Mot de passe oublié',
    reset: 'Nouveau mot de passe',
  };
  const submitLabels: Record<AuthMode, string> = {
    signin: 'Se connecter',
    signup: 'Créer mon compte',
    forgot: 'Envoyer le lien',
    reset: 'Enregistrer le mot de passe',
  };

  return (
    <div className="max-w-md mx-auto min-h-[80dvh] flex flex-col justify-center gap-6 py-2">
      <div className="text-center space-y-3">
        <div className="mx-auto w-fit nb-float"><Delaty size={148} className="[@media(max-height:42rem)]:w-24 [@media(max-height:42rem)]:h-24" /></div>
        <div className="font-display font-extrabold text-brand tracking-tight">NerdsBattle</div>
        <h1 className="font-display font-extrabold text-3xl leading-tight">{titles[mode]}</h1>
        <p className="text-muted max-w-xs mx-auto">
          {mode === 'forgot'
            ? 'Indique ton e-mail : tu recevras un lien pour choisir un nouveau mot de passe.'
            : mode === 'reset'
            ? 'Choisis un nouveau mot de passe pour ton compte.'
            : 'Défie tes camarades sur le programme officiel, trois duels par jour.'}
        </p>
      </div>

      <div className="bg-white rounded-3xl p-5 space-y-4">
        {(mode === 'signin' || mode === 'signup') && (
          <>
            <button type="button" onClick={handleGoogle} disabled={busy} className="nb-btn nb-btn-ghost w-full border-2 border-line">
              <GoogleMark />
              Continuer avec Google
            </button>
            <div className="flex items-center gap-3 text-sm text-muted">
              <span className="h-px flex-1 bg-line" />
              ou avec ton e-mail
              <span className="h-px flex-1 bg-line" />
            </div>
          </>
        )}

        <form onSubmit={handleSubmit} className="space-y-3.5" noValidate>
          {mode === 'signup' && (
            <label className="block space-y-1.5">
              <span className="font-semibold text-sm">Prénom ou pseudo</span>
              <input type="text" autoComplete="nickname" value={name} disabled={busy} maxLength={40}
                onChange={(e) => setName(e.target.value)} placeholder="Ex. Awa" className={INPUT_CLASS} />
            </label>
          )}

          {mode !== 'reset' && (
            <label className="block space-y-1.5">
              <span className="font-semibold text-sm">Adresse e-mail</span>
              <input type="email" autoComplete="email" inputMode="email" value={email} disabled={busy}
                onChange={(e) => setEmail(e.target.value)} placeholder="eleve@lycee.ci" className={INPUT_CLASS} />
            </label>
          )}

          {mode !== 'forgot' && (
            <div className="space-y-1.5">
              <div className="flex items-center justify-between">
                <label htmlFor="auth-password" className="font-semibold text-sm">
                  {mode === 'reset' ? 'Nouveau mot de passe' : 'Mot de passe'}
                </label>
                {mode === 'signin' && (
                  <button type="button" onClick={() => switchMode('forgot')} className="min-h-11 -my-2 px-2 -mr-2 text-sm font-semibold text-brand cursor-pointer">
                    Oublié ?
                  </button>
                )}
              </div>
              <div className="relative">
                <input id="auth-password" type={showPassword ? 'text' : 'password'}
                  autoComplete={mode === 'signin' ? 'current-password' : 'new-password'}
                  autoCapitalize="none" spellCheck={false}
                  value={password} disabled={busy} onChange={(e) => setPassword(e.target.value)}
                  placeholder="6 caractères minimum" className={`${INPUT_CLASS} pr-14`} />
                <button type="button" onClick={() => setShowPassword((v) => !v)}
                  aria-label={showPassword ? 'Masquer le mot de passe' : 'Afficher le mot de passe'}
                  className="absolute right-1 top-1 w-11 h-11 rounded-xl flex items-center justify-center text-muted cursor-pointer">
                  {showPassword ? <EyeOff className="w-5 h-5" /> : <Eye className="w-5 h-5" />}
                </button>
              </div>
            </div>
          )}

          {error && (
            <div role="alert" className="p-3.5 rounded-2xl bg-coral-soft text-sm text-coral-ink font-medium">{error}</div>
          )}
          {notice && (
            <div role="status" className="p-3.5 rounded-2xl bg-brand-soft text-sm text-brand-dark font-medium">{notice}</div>
          )}

          <button type="submit" disabled={busy || (mode === 'reset' && !isOnlineAccount)} className="nb-btn nb-btn-primary w-full">
            {busy && <Loader2 className="w-5 h-5 animate-spin" aria-hidden />}
            {submitLabels[mode]}
          </button>
          {mode === 'reset' && !isOnlineAccount && (
            <p className="text-sm text-muted text-center">Ouvre ce formulaire depuis le lien reçu par e-mail.</p>
          )}
        </form>
      </div>

      <div className="space-y-3 text-center">
        {mode === 'signin' || mode === 'signup' ? (
          <>
            <button type="button" onClick={() => switchMode(mode === 'signin' ? 'signup' : 'signin')} className="font-semibold text-brand cursor-pointer">
              {mode === 'signin' ? 'Pas encore de compte ? Inscris-toi' : 'Déjà inscrit ? Connecte-toi'}
            </button>
            <button type="button" onClick={() => { signInDemoStudent(); navigate('/'); }} className="block mx-auto text-sm text-muted underline underline-offset-4 cursor-pointer">
              Essayer sans compte (progression sur ce téléphone, hors classement)
            </button>
          </>
        ) : (
          <button type="button" onClick={() => switchMode('signin')} className="font-semibold text-brand cursor-pointer">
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
  const { profile, completeOnboarding, isOnlineAccount } = useAppState();

  const nextPath = safeNextPath(searchParams.get('next'));
  const [step, setStep] = useState(0);
  const [selectedLevel, setSelectedLevel] = useState('Terminale');
  const [selectedSerie, setSelectedSerie] = useState('Série C');
  const [selectedSubjects, setSelectedSubjects] = useState<string[]>(['maths']);
  const [name, setName] = useState(profile?.name && profile.name !== 'Élève' ? profile.name : '');
  const [school, setSchool] = useState(
    profile?.schoolName && profile.schoolName !== 'Non renseigné' ? profile.schoolName : ''
  );
  const [goal, setGoal] = useState<StreakGoal>(readStreakGoal);
  const [nameError, setNameError] = useState(false);

  const requiresSerie = ['Terminale', 'Première', 'Seconde'].includes(selectedLevel);
  const seriesList = selectedLevel === 'Seconde' ? SECONDE_SERIES : LYCEE_SERIES;
  const strip = (t: string) => t.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');
  const effectiveSlug = requiresSerie
    ? `${strip(selectedLevel)}-${selectedSerie.replace('Série ', '').toLowerCase()}`
    : strip(selectedLevel);
  const availableSubjects = getSubjectsForLevel(effectiveSlug);

  const toggleSubject = (id: string) => {
    haptic('light');
    setSelectedSubjects((prev) =>
      prev.includes(id) ? (prev.length > 1 ? prev.filter((x) => x !== id) : prev) : [...prev, id]
    );
  };

  const TOTAL = 4;
  const next = () => {
    if (step === 2 && !name.trim()) {
      setNameError(true);
      haptic('medium');
      return;
    }
    haptic('light');
    setStep((s) => s + 1);
  };

  const finish = () => {
    saveStreakGoal(goal);
    if (isOnlineAccount) void saveServerStreakGoal(goal);
    completeOnboarding({
      name: name.trim(),
      levelId: effectiveSlug,
      subjects: selectedSubjects,
      schoolName: school.trim() || 'Non renseigné',
    });
    haptic('strong');
    navigate(nextPath);
  };

  const pill = (on: boolean) =>
    `min-h-14 px-4 rounded-[18px] border-2 text-left font-semibold flex items-center justify-between gap-2 cursor-pointer transition-colors ${
      on ? 'border-brand bg-brand-soft text-ink' : 'border-white bg-white text-ink'
    }`;

  return (
    <div className="max-w-lg mx-auto min-h-[80dvh] flex flex-col gap-6 pt-2">
      <div className="flex items-center gap-3">
        {step > 0 ? (
          <button
            type="button"
            onClick={() => setStep((s) => s - 1)}
            aria-label="Étape précédente"
            className="w-11 h-11 rounded-full bg-white flex items-center justify-center cursor-pointer shrink-0"
          >
            <ArrowLeft className="w-5 h-5" />
          </button>
        ) : (
          <span className="w-11 shrink-0" />
        )}
        <div className="flex-1 flex gap-1.5" role="progressbar" aria-valuemin={1} aria-valuemax={TOTAL} aria-valuenow={step + 1} aria-label="Progression">
          {Array.from({ length: TOTAL }, (_, i) => (
            <span key={i} className={`h-1.5 flex-1 rounded-full transition-colors ${i <= step ? 'bg-brand' : 'bg-line'}`} />
          ))}
        </div>
        <span className="w-11 shrink-0" aria-hidden />
      </div>

      <div key={step} className="flex-1 space-y-5 nb-rise">
        {step === 0 && (
          <>
            <div className="flex max-[260px]:flex-col items-center gap-4">
              <Delaty size={112} className="shrink-0 -my-2" />
              <p className="min-w-0 break-words font-semibold text-muted">Salut, moi c’est Delaty. On règle ton espace en 4 étapes.</p>
            </div>
            <h1 className="font-display font-extrabold text-3xl leading-tight">Tu es en quelle classe ?</h1>
            <div className="grid grid-cols-2 max-[260px]:grid-cols-1 gap-2">
              {LEVELS.map((lvl) => (
                <button key={lvl} type="button" onClick={() => { haptic('light'); setSelectedLevel(lvl); }} className={pill(selectedLevel === lvl)} aria-pressed={selectedLevel === lvl}>
                  {lvl}
                  {selectedLevel === lvl && <Check className="w-5 h-5 text-brand" />}
                </button>
              ))}
            </div>
            {requiresSerie && (
              <div className="space-y-2">
                <div className="font-semibold">Ta série</div>
                <div className="grid grid-cols-4 gap-2">
                  {seriesList.map((ser) => (
                    <button
                      key={ser}
                      type="button"
                      aria-pressed={selectedSerie === ser}
                      onClick={() => { haptic('light'); setSelectedSerie(ser); }}
                      className={`h-12 rounded-2xl font-bold cursor-pointer ${selectedSerie === ser ? 'bg-ink text-white' : 'bg-white text-ink'}`}
                    >
                      {ser.replace('Série ', '')}
                    </button>
                  ))}
                </div>
              </div>
            )}
          </>
        )}

        {step === 1 && (
          <>
            <h1 className="font-display font-extrabold text-3xl leading-tight">Tes matières à réviser</h1>
            <p className="text-muted">Choisis-en au moins une. Tu pourras changer plus tard.</p>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
              {availableSubjects.map((sub) => {
                const on = selectedSubjects.includes(sub.id);
                return (
                  <button key={sub.id} type="button" aria-pressed={on} onClick={() => toggleSubject(sub.id)} className={pill(on)}>
                    <span className="flex items-center gap-3">
                      <SubjectArt subjectId={sub.id} size={38} />
                      {sub.name}
                    </span>
                    {on && <Check className="w-5 h-5 text-brand" />}
                  </button>
                );
              })}
            </div>
          </>
        )}

        {step === 2 && (
          <>
            <h1 className="font-display font-extrabold text-3xl leading-tight">Comment on t’appelle ?</h1>
            <label className="block space-y-1.5">
              <span className="font-semibold">Prénom ou pseudo</span>
              <input
                type="text"
                value={name}
                maxLength={40}
                autoFocus
                onChange={(e) => { setName(e.target.value); setNameError(false); }}
                placeholder="Ex. Awa"
                aria-invalid={nameError}
                className={`w-full h-14 px-4 rounded-[18px] bg-white border-2 outline-none text-base ${nameError ? 'border-coral' : 'border-white focus:border-brand'}`}
              />
              {nameError && <span className="text-sm text-coral-ink">Indique un prénom ou un pseudo pour continuer.</span>}
            </label>
            <label className="block space-y-1.5">
              <span className="font-semibold">Ton établissement <span className="text-muted font-normal">(facultatif)</span></span>
              <input
                type="text"
                value={school}
                maxLength={80}
                onChange={(e) => setSchool(e.target.value)}
                placeholder="Ex. Lycée Classique d’Abidjan"
                className="w-full h-14 px-4 rounded-[18px] bg-white border-2 border-white focus:border-brand outline-none text-base"
              />
              <span className="text-sm text-muted">Il sert au classement des lycées.</span>
            </label>
          </>
        )}

        {step === 3 && (
          <>
            <h1 className="font-display font-extrabold text-3xl leading-tight">Ton rythme</h1>
            <p className="text-muted">Combien de jours par semaine veux-tu jouer ? C’est toi qui choisis, et tu peux changer quand tu veux.</p>
            <div className="space-y-2" role="radiogroup" aria-label="Objectif de la semaine" onKeyDown={handleArrowKeys}>
              {STREAK_GOALS.map((g) => (
                <button
                  key={g.days}
                  type="button"
                  role="radio"
                  aria-checked={goal === g.days}
                  tabIndex={goal === g.days ? 0 : -1}
                  onClick={() => { haptic('light'); setGoal(g.days); }}
                  className={`w-full ${pill(goal === g.days)}`}
                >
                  <span className="flex items-center gap-4">
                    <span className="font-display font-extrabold text-2xl w-12">{g.days} j</span>
                    <span>
                      <span className="block font-bold">{g.name}</span>
                      <span className="block text-sm text-muted font-normal">{g.desc}</span>
                    </span>
                  </span>
                  {goal === g.days && <Check className="w-5 h-5 text-brand" />}
                </button>
              ))}
            </div>
          </>
        )}
      </div>

      <button type="button" onClick={step < TOTAL - 1 ? next : finish} className="nb-btn nb-btn-primary w-full">
        {step < TOTAL - 1 ? 'Continuer' : 'C’est parti'}
        <ArrowRight className="w-5 h-5" />
      </button>
      {step === 0 && !isOnlineAccount && (
        <button
          type="button"
          onClick={() => navigate(`/sign-in?next=${encodeURIComponent(nextPath)}`)}
          className="h-11 -mt-3 font-bold text-brand cursor-pointer"
        >
          J’ai déjà un compte
        </button>
      )}
    </div>
  );
};
