import React from 'react';
import {
  Sigma,
  Atom,
  Dna,
  Scale,
  BookMarked,
  Globe2,
  Languages,
  ShieldCheck,
  Music,
  Dumbbell,
  BookOpen,
  Check,
} from 'lucide-react';
import { SubjectModel } from '../data/curriculum';

export function getSubjectIcon(subjectId: string) {
  switch (subjectId) {
    case 'maths':
      return Sigma;
    case 'physique':
      return Atom;
    case 'svt':
      return Dna;
    case 'philosophie':
      return Scale;
    case 'francais':
      return BookMarked;
    case 'histoire':
      return Globe2;
    case 'anglais':
    case 'espagnol':
    case 'allemand':
      return Languages;
    case 'edhc':
      return ShieldCheck;
    case 'education-musicale':
      return Music;
    case 'eps':
      return Dumbbell;
    default:
      return BookOpen;
  }
}

export function getSubjectTint(subjectId: string): {
  bg: string;
  border: string;
  iconBg: string;
  text: string;
} {
  switch (subjectId) {
    case 'maths':
      return {
        bg: 'bg-[#F0FDF4]',
        border: 'border-[#BBF7D0]',
        iconBg: 'bg-[#DCFCE7] text-[#15803D]',
        text: 'text-[#15803D]',
      };
    case 'physique':
      return {
        bg: 'bg-[#EFF6FF]',
        border: 'border-[#BFDBFE]',
        iconBg: 'bg-[#DBEAFE] text-[#1D4ED8]',
        text: 'text-[#1D4ED8]',
      };
    case 'svt':
      return {
        bg: 'bg-[#ECFDF5]',
        border: 'border-[#A7F3D0]',
        iconBg: 'bg-[#D1FAE5] text-[#047857]',
        text: 'text-[#047857]',
      };
    case 'philosophie':
      return {
        bg: 'bg-[#F5F3FF]',
        border: 'border-[#DDD6FE]',
        iconBg: 'bg-[#EDE9FE] text-[#6D28D9]',
        text: 'text-[#6D28D9]',
      };
    case 'francais':
      return {
        bg: 'bg-[#FFFBEB]',
        border: 'border-[#FDE68A]',
        iconBg: 'bg-[#FEF3C7] text-[#B45309]',
        text: 'text-[#B45309]',
      };
    case 'histoire':
      return {
        bg: 'bg-[#FFF7ED]',
        border: 'border-[#FED7AA]',
        iconBg: 'bg-[#FFEDD5] text-[#C2410C]',
        text: 'text-[#C2410C]',
      };
    case 'anglais':
      return {
        bg: 'bg-[#FDF2F8]',
        border: 'border-[#FBCFE8]',
        iconBg: 'bg-[#FCE7F3] text-[#BE185D]',
        text: 'text-[#BE185D]',
      };
    case 'edhc':
      return {
        bg: 'bg-[#F0FDFA]',
        border: 'border-[#99F6E4]',
        iconBg: 'bg-[#CCFBF1] text-[#0F766E]',
        text: 'text-[#0F766E]',
      };
    case 'espagnol':
      return {
        bg: 'bg-[#FFF7ED]',
        border: 'border-[#FDBA74]',
        iconBg: 'bg-[#FFEDD5] text-[#EA580C]',
        text: 'text-[#EA580C]',
      };
    case 'allemand':
      return {
        bg: 'bg-[#F8FAFC]',
        border: 'border-[#CBD5E1]',
        iconBg: 'bg-[#E2E8F0] text-[#334155]',
        text: 'text-[#334155]',
      };
    case 'education-musicale':
      return {
        bg: 'bg-[#FAF5FF]',
        border: 'border-[#E9D5FF]',
        iconBg: 'bg-[#F3E8FF] text-[#7E22CE]',
        text: 'text-[#7E22CE]',
      };
    case 'eps':
      return {
        bg: 'bg-[#F0F9FF]',
        border: 'border-[#BAE6FD]',
        iconBg: 'bg-[#E0F2FE] text-[#0369A1]',
        text: 'text-[#0369A1]',
      };
    default:
      return {
        bg: 'bg-[#FAF9F5]',
        border: 'border-[#E4E2DC]',
        iconBg: 'bg-[#F3F2EE] text-[#181C20]',
        text: 'text-[#525866]',
      };
  }
}

interface SubjectCardProps {
  subject: SubjectModel;
  isSelected?: boolean;
  subtitle?: string;
  badgeText?: string;
  onClick: () => void;
  testId?: string;
}

export const SubjectCard: React.FC<SubjectCardProps> = ({
  subject,
  isSelected = false,
  subtitle,
  badgeText,
  onClick,
  testId,
}) => {
  const Icon = getSubjectIcon(subject.id);
  const tint = getSubjectTint(subject.id);

  return (
    <button
      type="button"
      onClick={onClick}
      data-testid={testId ?? `subject-card-${subject.id}`}
      className={`group w-full text-left rounded-2xl p-3.5 border-2 transition-all cursor-pointer active:translate-y-[1px] flex flex-col justify-between gap-2.5 ${
        isSelected
          ? 'bg-[#181C20] border-[#181C20] text-white shadow-[0_3px_0_0_#0B0D0F]'
          : 'bg-white border-[#E4E2DC] hover:border-[#CBD5E1] text-[#111418] shadow-[0_3px_0_0_#E4E2DC]'
      }`}
    >
      <div className="flex items-start justify-between gap-2 w-full">
        <div
          className={`w-10 h-10 rounded-2xl flex items-center justify-center shrink-0 transition-transform group-hover:scale-105 ${
            isSelected ? 'bg-white/15 text-white' : tint.iconBg
          }`}
        >
          <Icon className="w-5 h-5 stroke-[2.2]" />
        </div>

        {isSelected ? (
          <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-lg bg-[#15803D] text-white text-[10px] font-bold uppercase tracking-wider whitespace-nowrap shrink-0">
            <Check className="w-3 h-3 stroke-[3]" />
            Actif
          </span>
        ) : badgeText ? (
          <span className="inline-flex items-center px-2 py-0.5 rounded-lg bg-[#FAF9F5] border border-[#E4E2DC] text-[10px] font-mono tabular-nums font-bold text-[#525866] whitespace-nowrap shrink-0">
            {badgeText}
          </span>
        ) : null}
      </div>

      <div className="min-w-0 w-full">
        <div
          className={`font-display font-extrabold text-sm sm:text-base leading-snug truncate ${
            isSelected ? 'text-white' : 'text-[#111418]'
          }`}
        >
          {subject.shortName}
        </div>
        {subtitle && (
          <div
            className={`text-[11px] truncate mt-0.5 ${
              isSelected ? 'text-[#9CA3AF]' : 'text-[#64748B]'
            }`}
          >
            {subtitle}
          </div>
        )}
      </div>
    </button>
  );
};
