import React, { useEffect, useState } from 'react';
import { NavLink, useLocation, useNavigate } from 'react-router-dom';
import { BookOpen, Home, Trophy, User } from 'lucide-react';
import { haptic } from '../lib/haptics';
import { OfflineScreen } from './OfflineScreen';

const NAV_ITEMS = [
  { to: '/', label: 'Accueil', icon: Home, exact: true },
  { to: '/courses', label: 'Cours', icon: BookOpen, exact: false },
  { to: '/leaderboard', label: 'Ligue', icon: Trophy, exact: false },
  { to: '/profile', label: 'Profil', icon: User, exact: false },
];

function useOnline(): [boolean, () => void] {
  const [online, setOnline] = useState(() => navigator.onLine);
  useEffect(() => {
    const up = () => setOnline(true);
    const down = () => setOnline(false);
    window.addEventListener('online', up);
    window.addEventListener('offline', down);
    return () => {
      window.removeEventListener('online', up);
      window.removeEventListener('offline', down);
    };
  }, []);
  return [online, () => setOnline(navigator.onLine)];
}

export const AppShell: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const location = useLocation();
  const navigate = useNavigate();
  const [online, recheck] = useOnline();
  const [dismissedOffline, setDismissedOffline] = useState(false);
  const inBattle = location.pathname.startsWith('/battle');
  // Pas de barre d'onglets pendant un duel, un défi ni pendant la configuration du compte.
  const hideNav = inBattle || location.pathname.startsWith('/defi/') || location.pathname.startsWith('/onboarding') || location.pathname.startsWith('/sign-in') || location.pathname.startsWith('/retour-app');

  useEffect(() => {
    if (online) setDismissedOffline(false);
  }, [online]);

  const showOffline = !online && !dismissedOffline && !inBattle;

  return (
    <div className="w-full min-h-dvh bg-shell flex justify-center">
      <div className="w-full max-w-[600px] lg:max-w-4xl min-h-dvh bg-paper flex flex-col relative">
        <main className={`flex-1 w-full px-4 sm:px-6 pt-6 ${hideNav ? 'pb-8' : 'pb-28'}`}>
          {showOffline ? (
            <OfflineScreen
              onRetry={recheck}
              onTrainOffline={() => {
                setDismissedOffline(true);
                navigate('/battle?mode=solo');
              }}
            />
          ) : (
            <div key={location.pathname} className="nb-rise">
              {children}
            </div>
          )}
        </main>

        {!hideNav && (
          <nav
            className="fixed bottom-0 z-30 w-full max-w-[600px] lg:max-w-4xl h-[76px] bg-white rounded-t-3xl grid grid-cols-4 items-center px-2 pb-[env(safe-area-inset-bottom)] select-none shadow-[0_-8px_24px_rgba(23,20,42,0.06)]"
            aria-label="Navigation principale"
          >
            {NAV_ITEMS.map((item) => {
              const Icon = item.icon;
              const isActive = item.exact
                ? location.pathname === item.to
                : location.pathname.startsWith(item.to);
              return (
                <NavLink
                  key={item.to}
                  to={item.to}
                  onClick={() => haptic('light')}
                  aria-current={isActive ? 'page' : undefined}
                  className={`min-h-[52px] flex flex-col items-center justify-center gap-1 text-[11px] active:scale-90 transition-transform ${
                    isActive ? 'text-brand font-bold' : 'text-muted font-medium'
                  }`}
                >
                  <Icon
                    className="w-6 h-6"
                    strokeWidth={isActive ? 2 : 1.8}
                    fill={isActive ? 'currentColor' : 'none'}
                    fillOpacity={isActive ? 0.18 : 0}
                  />
                  {item.label}
                </NavLink>
              );
            })}
          </nav>
        )}
      </div>
    </div>
  );
};
