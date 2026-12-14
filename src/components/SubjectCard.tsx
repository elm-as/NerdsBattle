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
        bg: 'bg-[#F4F1FF]',
        border: 'border-[#DCD3FF]',
        iconBg: 'bg-[#ECE8FF] text-[#5B3DF5]',
        text: 'text-[#5B3DF5]',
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
        bg: 'bg-[#ECE8FF]',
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
        border: 'border-[#D4D1E0]',
        iconBg: 'bg-[#E2E8F0] text-[#4A4660]',
        text: 'text-[#4A4660]',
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
        bg: 'bg-[#F7F6FB]',
        border: 'border-[#E6E4EE]',
        iconBg: 'bg-[#ECEBF2] text-[#17142A]',
        text: 'text-[#6A6680]',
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
          ? 'bg-[#17142A] border-[#17142A] text-white'
          : 'bg-white border-[#E6E4EE] hover:border-[#D4D1E0] text-[#17142A]'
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
          <span className="inline-flex items-center gap-1 px-2 py-0.5 rounded-lg bg-[#5B3DF5] text-white text-[10px] font-bold uppercase tracking-wider whitespace-nowrap shrink-0">
            <Check className="w-3 h-3 stroke-[3]" />
            Actif
          </span>
        ) : badgeText ? (
          <span className="inline-flex items-center px-2 py-0.5 rounded-lg bg-[#F7F6FB] border border-[#E6E4EE] text-[10px] font-mono tabular-nums font-bold text-[#6A6680] whitespace-nowrap shrink-0">
            {badgeText}
          </span>
        ) : null}
      </div>

      <div className="min-w-0 w-full">
        <div
          className={`font-display font-extrabold text-sm sm:text-base leading-snug truncate ${
            isSelected ? 'text-white' : 'text-[#17142A]'
          }`}
        >
          {subject.shortName}
        </div>
        {subtitle && (
          <div
            className={`text-[11px] truncate mt-0.5 ${
              isSelected ? 'text-[#9CA3AF]' : 'text-[#6A6680]'
            }`}
          >
            {subtitle}
          </div>
        )}
      </div>
    </button>
  );
};
