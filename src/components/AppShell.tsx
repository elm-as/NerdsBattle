import React, { useEffect, useState } from 'react';
import { NavLink, useLocation, useNavigationType } from 'react-router-dom';
import { BookOpen, Home, Trophy, User } from 'lucide-react';
import { haptic } from '../lib/haptics';
import { Delaty } from './Delaty';
import { ErrorBoundary } from './ErrorBoundary';
import { OfflineScreen } from './OfflineScreen';

const NAV_ITEMS = [
  { to: '/', label: 'Accueil', icon: Home, exact: true },
  { to: '/courses', label: 'Cours', icon: BookOpen, exact: false },
  { to: '/leaderboard', label: 'Ligue', icon: Trophy, exact: false },
  { to: '/profile', label: 'Profil', icon: User, exact: false },
];

/** Écrans plein cadre : duel, défi, connexion, configuration du compte. */
const FOCUS_ROUTES = ['/battle', '/defi/', '/onboarding', '/sign-in', '/retour-app'];

const TITLES: Array<[string, string]> = [
  ['/courses', 'Cours'],
  ['/leaderboard', 'Ligue'],
  ['/profile', 'Profil'],
  ['/battle', 'Duel'],
  ['/defi/', 'Défi'],
  ['/sign-in', 'Connexion'],
  ['/onboarding', 'Bienvenue'],
  ['/confidentialite', 'Confidentialité'],
  ['/conditions', 'Conditions d’utilisation'],
];
const BASE_TITLE = 'NerdsBattle : duels de révision';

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

/** Barre en bas sur téléphone et tablette, colonne à gauche sur ordinateur ou téléphone couché. */
const MainNav: React.FC<{ pathname: string }> = ({ pathname }) => (
  <nav
    aria-label="Navigation principale"
    className="nb-nav fixed z-30 bg-white select-none inset-x-0 bottom-0 rounded-t-3xl px-2 pb-[var(--safe-bottom)] shadow-[0_-8px_24px_rgba(23,20,42,0.06)] rail:inset-y-0 rail:right-auto rail:w-[calc(80px+var(--safe-left))] rail:rounded-none rail:shadow-none rail:pl-[calc(8px+var(--safe-left))] rail:pt-[calc(var(--safe-top)+8px)] rail:overflow-y-auto wide:w-56 wide:px-4 wide:pt-6"
  >
    <div className="hidden wide:flex items-center gap-2 px-2 pb-6 font-display font-extrabold text-xl text-brand">
      <Delaty size={40} /> NerdsBattle
    </div>
    <ul className="mx-auto max-w-[600px] h-[76px] grid grid-cols-4 items-center rail:h-auto rail:grid-cols-1 rail:gap-1 wide:gap-1.5">
      {NAV_ITEMS.map(({ to, label, icon: Icon, exact }) => {
        const isActive = exact ? pathname === to : pathname.startsWith(to);
        return (
          <li key={to}>
            <NavLink
              to={to}
              onClick={() => haptic('light')}
              aria-current={isActive ? 'page' : undefined}
              className={`min-h-[56px] flex flex-col items-center justify-center gap-1 rounded-2xl text-xs active:scale-95 transition-[transform,background-color] wide:min-h-12 wide:flex-row wide:justify-start wide:gap-3 wide:px-3.5 wide:text-[15px] ${
                isActive ? 'text-brand font-bold rail:bg-brand-soft' : 'text-muted font-medium rail:hover:bg-paper'
              }`}
            >
              <Icon
                aria-hidden
                className="w-6 h-6 shrink-0"
                strokeWidth={isActive ? 2 : 1.8}
                fill={isActive ? 'currentColor' : 'none'}
                fillOpacity={isActive ? 0.18 : 0}
              />
              {label}
            </NavLink>
          </li>
        );
      })}
    </ul>
  </nav>
);

export const AppShell: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const { pathname } = useLocation();
  const [online, recheck] = useOnline();
  const hideNav = FOCUS_ROUTES.some((route) => pathname.startsWith(route));

  // Nouvel écran : on repart du haut. Avec « retour », le navigateur remet la position d'avant.
  const navigationType = useNavigationType();
  useEffect(() => {
    if (navigationType !== 'POP') window.scrollTo(0, 0);
  }, [pathname, navigationType]);

  useEffect(() => {
    const title = TITLES.find(([route]) => pathname.startsWith(route))?.[1];
    document.title = title ? `${title} · NerdsBattle` : BASE_TITLE;
  }, [pathname]);

  return (
    <div className={`min-h-dvh ${hideNav ? '' : 'rail:pl-[calc(80px+var(--safe-left))] wide:pl-56'}`}>
      {!hideNav && (
        <a
          href="#contenu"
          className="sr-only focus:not-sr-only focus:fixed focus:top-3 focus:left-3 focus:z-50 focus:px-4 focus:py-3 focus:rounded-2xl focus:bg-ink focus:text-white focus:font-bold"
        >
          Aller au contenu
        </a>
      )}
      <main
        id="contenu"
        tabIndex={-1}
        className={`w-full mx-auto outline-none pt-[calc(var(--safe-top)+24px)] pl-[calc(var(--safe-left)+16px)] pr-[calc(var(--safe-right)+16px)] sm:px-6 lg:px-8 lg:pt-8 ${
          hideNav
            ? 'max-w-3xl pb-[calc(var(--safe-bottom)+32px)]'
            : 'max-w-[720px] lg:max-w-6xl pb-[calc(var(--safe-bottom)+112px)] rail:pb-[calc(var(--safe-bottom)+32px)]'
        }`}
      >
        {!online && !hideNav ? (
          <OfflineScreen onRetry={recheck} />
        ) : (
          <div key={pathname} className="nb-rise">
            <ErrorBoundary>{children}</ErrorBoundary>
          </div>
        )}
      </main>
      {!hideNav && <MainNav pathname={pathname} />}
    </div>
  );
};
