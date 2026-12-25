/**
 * Entraînement et duel contre Delaty : le serveur tire les questions, mélange les choix et
 * corrige (migration 017). La bonne réponse n'arrive qu'après celle de l'élève.
 */
import { callRpc, parseQuestions, type RpcResult } from './rpc';
import type { QuizQuestion } from './curriculum';

export type QuizError = 'too_many' | 'no_questions' | 'not_found' | 'bad_question' | 'network';

export interface QuizRun {
  sessionId: string;
  questions: QuizQuestion[];
}

export interface QuizVerdict {
  isCorrect: boolean;
  /** Première réponse reçue par le serveur, si l'app l'a renvoyée après une coupure. */
  selectedIndex: number;
  correctIndex: number;
  explanation: string;
  /** XP créditée par le serveur à la dernière réponse ; `null` avant, ou sans compte. */
  xpGained: number | null;
}

export const startQuiz = (params: {
  subjectId: string;
  levelId: string;
  courseId?: string | null;
}): Promise<RpcResult<QuizRun, QuizError>> =>
  callRpc(
    'start_quiz',
    { p_subject_id: params.subjectId, p_level_id: params.levelId, p_course_id: params.courseId ?? null },
    (d) => ({ sessionId: String(d.session_id), questions: parseQuestions(d.questions) })
  );

export const answerQuiz = (
  sessionId: string,
  questionIndex: number,
  selectedIndex: number
): Promise<RpcResult<QuizVerdict, QuizError>> =>
  callRpc(
    'answer_quiz',
    { p_session_id: sessionId, p_question_index: questionIndex, p_selected_index: selectedIndex },
    (d) => ({
      isCorrect: d.is_correct === true,
      selectedIndex: Number(d.selected_index ?? -1),
      correctIndex: Number(d.correct_index ?? -1),
      explanation: String(d.explanation ?? ''),
      xpGained: d.reward ? Number((d.reward as { xp_gained?: number }).xp_gained ?? 0) : null,
    })
  );
