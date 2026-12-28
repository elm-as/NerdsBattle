import React, { lazy, Suspense, useEffect } from 'react';
import {
  BrowserRouter,
  Routes,
  Route,
  useLocation,
  useNavigate,
} from 'react-router-dom';
import { AppStateProvider, useAppState } from './context/AppStateContext';
import { resolveRouteRedirect } from './logic/elo';
import { getSupabase, hasPendingAuthRedirect } from './lib/supabaseClient';
import { AppShell } from './components/AppShell';
import { ErrorBoundary } from './components/ErrorBoundary';
import { HomePage } from './pages/HomePage';
import { NativeBridge } from './components/NativeBridge';

// L'accueil arrive tout de suite ; les autres écrans (et les formules KaTeX) suivent.
const BattlePage = lazy(() => import('./pages/BattlePage').then((m) => ({ default: m.BattlePage })));
const ChallengePage = lazy(() => import('./pages/ChallengePage').then((m) => ({ default: m.ChallengePage })));
const CoursesPage = lazy(() => import('./pages/CoursesPage').then((m) => ({ default: m.CoursesPage })));
const CourseDetailPage = lazy(() => import('./pages/CourseDetailPage').then((m) => ({ default: m.CourseDetailPage })));
const LeaderboardPage = lazy(() => import('./pages/LeaderboardPage').then((m) => ({ default: m.LeaderboardPage })));
const ProfilePage = lazy(() => import('./pages/ProfilePage').then((m) => ({ default: m.ProfilePage })));
const SignInPage = lazy(() => import('./pages/AuthPages').then((m) => ({ default: m.SignInPage })));
const OnboardingPage = lazy(() => import('./pages/AuthPages').then((m) => ({ default: m.OnboardingPage })));
const ReturnToAppPage = lazy(() => import('./pages/ReturnToAppPage').then((m) => ({ default: m.ReturnToAppPage })));
const PrivacyPage = lazy(() => import('./pages/PrivacyPage').then((m) => ({ default: m.PrivacyPage })));
const TermsPage = lazy(() => import('./pages/TermsPage').then((m) => ({ default: m.TermsPage })));

/** Écrans principaux chargés à l'avance : l'élève peut perdre le réseau entre deux écrans. */
function preloadMainPages() {
  void import('./pages/BattlePage').catch(() => {});
  void import('./pages/CoursesPage').catch(() => {});
  void import('./pages/CourseDetailPage').catch(() => {});
  void import('./pages/LeaderboardPage').catch(() => {});
  void import('./pages/ProfilePage').catch(() => {});
  void import('./pages/AuthPages').catch(() => {});
}

const PageLoading: React.FC = () => (
  <div className="space-y-3" role="status" aria-label="Chargement">
    <div className="h-10 w-40 rounded-full bg-white animate-pulse" />
    <div className="h-56 rounded-[28px] bg-white animate-pulse" />
    <div className="h-24 rounded-[24px] bg-white animate-pulse" />
  </div>
);

const RouteGuard: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const location = useLocation();
  const navigate = useNavigate();
  const { isAuthenticated, profile, authReady, isOnlineAccount } = useAppState();

  useEffect(() => {
    // Attendre la restauration de session et l'échange du code OAuth (sinon il serait perdu).
    if (!authReady || hasPendingAuthRedirect()) return;
    // Page de passage vers l'app native : aucune redirection.
    if (location.pathname === '/retour-app' || location.pathname === '/confidentialite' || location.pathname === '/conditions') return;
    // Déconnecté : l'accueil n'a rien à montrer, on propose de se connecter ou de jouer sans compte.
    if (!isAuthenticated && location.pathname === '/') {
      navigate('/sign-in', { replace: true });
      return;
    }
    const redirectTarget = resolveRouteRedirect({
      isAuthenticated,
      isProfileCompleted: Boolean(profile?.isProfileCompleted),
      pathname: location.pathname,
      search: location.search,
      isGuest: getSupabase() !== null && !isOnlineAccount,
    });
    if (redirectTarget && redirectTarget !== `${location.pathname}${location.search}`) {
      navigate(redirectTarget, { replace: true });
    }
  }, [isAuthenticated, profile, authReady, isOnlineAccount, location.pathname, location.search, navigate]);

  return <>{children}</>;
};

export const App: React.FC = () => {
  useEffect(() => {
    const timer = setTimeout(preloadMainPages, 2500);
    return () => clearTimeout(timer);
  }, []);
  return (
    <ErrorBoundary>
    <AppStateProvider>
      <BrowserRouter>
        <NativeBridge />
        <RouteGuard>
          <AppShell>
            <Suspense fallback={<PageLoading />}>
            <Routes>
              <Route path="/" element={<HomePage />} />
              <Route path="/battle" element={<BattlePage />} />
              <Route path="/defi/:code" element={<ChallengePage />} />
              <Route path="/courses" element={<CoursesPage />} />
              <Route path="/courses/:slug" element={<CourseDetailPage />} />
              <Route path="/leaderboard" element={<LeaderboardPage />} />
              <Route path="/profile" element={<ProfilePage />} />
              <Route path="/sign-in" element={<SignInPage />} />
              <Route path="/onboarding" element={<OnboardingPage />} />
              <Route path="/confidentialite" element={<PrivacyPage />} />
              <Route path="/conditions" element={<TermsPage />} />
              <Route path="/retour-app" element={<ReturnToAppPage />} />
              <Route path="*" element={<HomePage />} />
            </Routes>
            </Suspense>
          </AppShell>
        </RouteGuard>
      </BrowserRouter>
    </AppStateProvider>
    </ErrorBoundary>
  );
};

export default App;
