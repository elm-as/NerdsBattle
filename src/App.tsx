import React, { useEffect } from 'react';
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
import { HomePage } from './pages/HomePage';
import { BattlePage } from './pages/BattlePage';
import { ChallengePage } from './pages/ChallengePage';
import { CoursesPage } from './pages/CoursesPage';
import { CourseDetailPage } from './pages/CourseDetailPage';
import { LeaderboardPage } from './pages/LeaderboardPage';
import { ProfilePage } from './pages/ProfilePage';
import { SignInPage, OnboardingPage } from './pages/AuthPages';
import { ReturnToAppPage } from './pages/ReturnToAppPage';
import { PrivacyPage } from './pages/PrivacyPage';
import { TermsPage } from './pages/TermsPage';
import { NativeBridge } from './components/NativeBridge';

const RouteGuard: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const location = useLocation();
  const navigate = useNavigate();
  const { isAuthenticated, profile, authReady, isOnlineAccount } = useAppState();

  useEffect(() => {
    // Attendre la restauration de session et l'échange du code OAuth (sinon il serait perdu).
    if (!authReady || hasPendingAuthRedirect()) return;
    // Page de passage vers l'app native : aucune redirection.
    if (location.pathname === '/retour-app' || location.pathname === '/confidentialite' || location.pathname === '/conditions') return;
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
  return (
    <AppStateProvider>
      <BrowserRouter>
        <NativeBridge />
        <RouteGuard>
          <AppShell>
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
          </AppShell>
        </RouteGuard>
      </BrowserRouter>
    </AppStateProvider>
  );
};

export default App;
