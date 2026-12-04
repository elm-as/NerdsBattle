import React, { useState } from 'react';
import { useSearchParams, useNavigate } from 'react-router-dom';
import { Check, ArrowRight, ArrowLeft } from 'lucide-react';
import { useAppState } from '../context/AppStateContext';
import { getSubjectsForLevel } from '../data/curriculum';

export const SignInPage: React.FC = () => {
  const [searchParams] = useSearchParams();
  const navigate = useNavigate();
  const { signInWithEmail, signUpWithEmail, signInDemoStudent } = useAppState();

  const initialMode = searchParams.get('mode') === 'signup' ? 'signup' : 'signin';
  const nextPath = searchParams.get('next') || '/';

  const [mode, setMode] = useState<'signin' | 'signup'>(initialMode);
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);

    if (mode === 'signup' && !name.trim()) {
      setError('Veuillez renseigner votre prénom ou pseudo.');
      return;
    }
    if (!email.trim() || !email.includes('@')) {
      setError('Veuillez renseigner une adresse e-mail valide.');
      return;
    }
    if (password.length < 6) {
      setError('Le mot de passe doit contenir au moins 6 caractères.');
      return;
    }

    if (mode === 'signin') {
      signInWithEmail(email, password);
      navigate(nextPath);
    } else {
      signUpWithEmail(name, email, password);
      navigate(`/onboarding?next=${encodeURIComponent(nextPath)}`);
    }
  };

  const handleDemoLogin = () => {
    signInDemoStudent();
    navigate(nextPath);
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
        <div className="text-xs font-semibold text-[#15803D]">
          NerdsBattle Académie
        </div>
        <h1 className="font-display text-2xl font-bold text-[#181C20]">
          {mode === 'signin' ? 'Reprends la partie' : "Rejoins l'Arène Académique"}
        </h1>
        <p className="text-xs text-[#475569]">
          Défie tes camarades, révise le programme officiel et représente ton établissement.
        </p>
      </div>

      <form onSubmit={handleSubmit} className="space-y-4">
        {mode === 'signup' && (
          <div>
            <label
              htmlFor="auth-name"
              className="block text-xs font-medium text-[#475569] mb-1"
            >
              Prénom ou pseudo (ex. Kouamé)
            </label>
            <input
              id="auth-name"
              type="text"
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="Kouamé Yao"
              className="w-full px-3.5 py-2.5 bg-[#FAF9F5] border border-[#D8D5CE] rounded-lg text-sm text-[#181C20] focus:outline-none focus:border-[#15803D]"
            />
          </div>
        )}

        <div>
          <label
            htmlFor="auth-email"
            className="block text-xs font-medium text-[#475569] mb-1"
          >
            Adresse e-mail
          </label>
          <input
            id="auth-email"
            type="email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            placeholder="eleve@lycee.ci"
            className="w-full px-3.5 py-2.5 bg-[#FAF9F5] border border-[#D8D5CE] rounded-lg text-sm text-[#181C20] focus:outline-none focus:border-[#15803D]"
          />
        </div>

        <div>
          <label
            htmlFor="auth-password"
            className="block text-xs font-medium text-[#475569] mb-1"
          >
            Mot de passe (6 caractères min.)
          </label>
          <input
            id="auth-password"
            type="password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            placeholder="••••••"
            className="w-full px-3.5 py-2.5 bg-[#FAF9F5] border border-[#D8D5CE] rounded-lg text-sm text-[#181C20] focus:outline-none focus:border-[#15803D]"
          />
        </div>

        {error && (
          <div className="p-3 bg-[#FEF2F2] border border-[#DC2626]/30 rounded-lg text-xs text-[#B91C1C] font-medium">
            {error}
          </div>
        )}

        <button
          type="submit"
          className="w-full py-2.5 px-4 bg-[#15803D] hover:bg-[#166534] text-white text-sm font-semibold rounded-lg transition-colors cursor-pointer"
        >
          {mode === 'signin' ? 'Se connecter' : 'Créer mon compte élève'}
        </button>
      </form>

      <div className="space-y-2.5 pt-2 border-t border-[#E4E2DC]">
        <button
          type="button"
          onClick={handleDemoLogin}
          className="w-full py-2.5 px-4 bg-[#181C20] hover:bg-[#2C333A] text-white text-xs font-semibold rounded-lg transition-colors cursor-pointer"
        >
          Connexion rapide (Profil Démo Terminale C)
        </button>
        <button
          type="button"
          onClick={() => navigate('/')}
          className="w-full py-2 px-4 bg-[#FAF9F5] hover:bg-[#EDEAE2] text-[#475569] border border-[#D8D5CE] text-xs font-semibold rounded-lg transition-colors cursor-pointer"
        >
          Explorer sans compte
        </button>
      </div>

      <div className="text-center">
        <button
          type="button"
          onClick={() => {
            setMode(mode === 'signin' ? 'signup' : 'signin');
            setError(null);
          }}
          className="text-xs font-semibold text-[#15803D] hover:underline"
        >
          {mode === 'signin'
            ? 'Pas encore de compte ? Inscris-toi'
            : 'Déjà inscrit ? Connecte-toi'}
        </button>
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
