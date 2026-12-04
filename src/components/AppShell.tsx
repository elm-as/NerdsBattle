import React, { useState } from 'react';
import { NavLink, useLocation } from 'react-router-dom';
import {
  Swords,
  BookOpen,
  Trophy,
  User,
  Flame,
  GraduationCap,
  ChevronDown,
} from 'lucide-react';
import { useAppState } from '../context/AppStateContext';
import { RankCrest } from './RankCrest';
import {
  FriendRoomModal,
  LevelUpgradeModal,
  RewardChestModal,
  PremiumPassModal,
} from './Modals';
import { AcademicLevelRules, EloCalculator } from '../logic/elo';

export const AppShell: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const { profile, retention, selectedSubjectId } = useAppState();
  const location = useLocation();

  const [friendModalOpen, setFriendModalOpen] = useState(false);
  const [upgradeModalOpen, setUpgradeModalOpen] = useState(false);
  const [chestModalOpen, setChestModalOpen] = useState(false);
  const [premiumModalOpen, setPremiumModalOpen] = useState(false);

  const navItems = [
    { to: '/', label: 'Arène', icon: Swords, exact: true },
    { to: '/courses', label: 'Cours', icon: BookOpen, exact: false },
    { to: '/leaderboard', label: 'Ligue', icon: Trophy, exact: false },
    { to: '/profile', label: 'Profil', icon: User, exact: false },
  ];

  const levelId = profile?.levelId ?? 'terminale-c';
  const levelLabel = AcademicLevelRules.formatLevelName(levelId);
  const elo = profile?.elo ?? EloCalculator.initialElo;

  return (
    <div className="w-full min-h-dvh bg-[#ECEAE2] flex flex-col items-center justify-start">
      {/* Cohesive Flutter Mobile-First App Shell Container */}
      <div className="w-full max-w-[600px] lg:max-w-4xl min-h-dvh bg-[#F6F5F0] flex flex-col shadow-[0_0_40px_rgba(0,0,0,0.08)] sm:border-x-2 sm:border-[#DDD9CE] relative">
        {/* Spacious Flutter AppBar — Never cramped or overlapping */}
        <header className="sticky top-0 z-30 bg-[#181C20] text-white px-4 sm:px-6 py-3.5 flex items-center justify-between gap-4 border-b-2 border-[#262B31] select-none shrink-0">
          {/* Left: Brand Logo + Stacked Title & Class Selector */}
          <div className="flex items-center gap-3 min-w-0">
            <NavLink to="/" className="shrink-0">
              <img
                src="/assets/images/app_logo.png"
                alt="Logo NerdsBattle"
                className="w-10 h-10 rounded-2xl object-contain bg-[#23282E] p-1 border border-[#343B44]"
              />
            </NavLink>

            <div className="min-w-0">
              <NavLink
                to="/"
                className="block font-display font-extrabold text-base sm:text-lg tracking-tight text-white leading-tight"
              >
                NerdsBattle
              </NavLink>
              <button
                type="button"
                onClick={() => setUpgradeModalOpen(true)}
                className="mt-0.5 inline-flex items-center gap-1 text-xs font-bold text-[#10B981] hover:text-[#34D399] transition-colors cursor-pointer"
                title="Changer de classe ou de série"
              >
                <GraduationCap className="w-3.5 h-3.5 shrink-0" />
                <span>{levelLabel}</span>
                <ChevronDown className="w-3 h-3 opacity-80 shrink-0" />
              </button>
            </div>
          </div>

          {/* Right: Spacious Status Badges (Daily Streak Flame + Elo Rating) */}
          <div className="flex items-center gap-2.5 shrink-0">
            {/* Daily Streak Flame Pill */}
            <button
              type="button"
              onClick={() => setChestModalOpen(true)}
              aria-label={`Série quotidienne : ${retention.streakDays} jours`}
              className="min-h-[42px] px-3.5 py-1.5 rounded-2xl bg-[#23282E] hover:bg-[#2C333B] border border-[#343B44] flex items-center gap-2 transition-colors cursor-pointer"
            >
              <Flame
                className={`w-4 h-4 ${
                  retention.streakDays > 0
                    ? 'fill-[#F59E0B] text-[#F59E0B]'
                    : 'text-[#9CA3AF]'
                }`}
              />
              <span className="font-mono tabular-nums font-extrabold text-sm text-white">
                {retention.streakDays}
              </span>
            </button>

            {/* Elo Rating Pill */}
            <NavLink
              to="/leaderboard"
              className="min-h-[42px] px-3.5 py-1.5 rounded-2xl bg-[#23282E] hover:bg-[#2C333B] border border-[#343B44] flex items-center gap-2 transition-colors"
            >
              <RankCrest elo={elo} size={22} showDivision={false} />
              <span className="font-mono tabular-nums font-extrabold text-sm text-white">
                {elo}
              </span>
            </NavLink>
          </div>
        </header>

        {/* Scrollable Mobile-First App Viewport with generous breathing room */}
        <main className="flex-1 w-full px-4 sm:px-6 pt-5 pb-28">
          {children}
        </main>

        {/* Flutter Material 3 Bottom NavigationBar */}
        <nav
          className="fixed bottom-0 z-30 w-full max-w-[600px] lg:max-w-4xl h-16 bg-white/95 backdrop-blur-md border-t-2 border-[#E4E2DC] grid grid-cols-4 items-center px-2 select-none"
          aria-label="Navigation principale"
        >
          {navItems.map((item) => {
            const Icon = item.icon;
            const isActive = item.exact
              ? location.pathname === item.to
              : location.pathname.startsWith(item.to);
            return (
              <NavLink
                key={item.to}
                to={item.to}
                className="min-h-[48px] flex flex-col items-center justify-center gap-0.5 group active:scale-95 transition-transform"
              >
                <div
                  className={`px-4 py-1 rounded-full flex items-center justify-center transition-colors ${
                    isActive
                      ? 'bg-[#15803D] text-white shadow-[0_2px_0_0_#0F5328]'
                      : 'text-[#64748B] group-hover:bg-[#F3F2EE] group-hover:text-[#111418]'
                  }`}
                >
                  <Icon className="w-4 h-4 stroke-[2.2]" />
                </div>
                <span
                  className={`text-[11px] tracking-tight ${
                    isActive
                      ? 'font-extrabold text-[#15803D]'
                      : 'font-semibold text-[#64748B]'
                  }`}
                >
                  {item.label}
                </span>
              </NavLink>
            );
          })}
        </nav>
      </div>

      {/* Modals */}
      <FriendRoomModal
        isOpen={friendModalOpen}
        onClose={() => setFriendModalOpen(false)}
        subjectId={selectedSubjectId}
      />
      <LevelUpgradeModal
        isOpen={upgradeModalOpen}
        onClose={() => setUpgradeModalOpen(false)}
      />
      <RewardChestModal
        isOpen={chestModalOpen}
        onClose={() => setChestModalOpen(false)}
      />
      <PremiumPassModal
        isOpen={premiumModalOpen}
        onClose={() => setPremiumModalOpen(false)}
      />
    </div>
  );
};
