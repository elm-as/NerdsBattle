-- 018 : les bonnes réponses ne sont plus lisibles par l'API.
--
-- À appliquer APRÈS la mise en ligne de l'app qui utilise la 017 : l'ancienne version lit
-- courses.questions et n'afficherait plus aucun cours.

-- L'app lit les cours sans la colonne questions, et n'écrit jamais dedans.
REVOKE ALL ON public.courses, public.generated_questions FROM PUBLIC, anon, authenticated;
GRANT SELECT (id, subject_id, level_id, slug, title, summary, lesson, estimated_minutes)
  ON public.courses TO anon, authenticated;

-- Ces fonctions donnaient la bonne réponse de n'importe quelle question, même en plein duel,
-- ou acceptaient un score annoncé par l'app. start_quiz et answer_quiz les remplacent.
REVOKE ALL ON FUNCTION
  public.validate_course_question_answer(text, integer, integer),
  public.get_public_course_questions(text, text, text, integer),
  public.submit_solo_quiz_result(text, text, integer, integer)
FROM PUBLIC, anon, authenticated;

-- Anciennes fonctions de ménage et d'XP, créées avant les migrations de ce dépôt : n'importe
-- qui pouvait les lancer avec la clé publique. L'app ne s'en sert pas.
DO $$
DECLARE
  f regprocedure;
BEGIN
  FOR f IN
    SELECT p.oid::regprocedure FROM pg_proc p
    WHERE p.pronamespace = 'public'::regnamespace
      AND p.proname IN ('archive_finished_room', 'cleanup_old_rooms', 'trim_old_rooms',
                        'recalculate_subject_xp', 'refresh_cached_stats', 'update_subject_xp')
  LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
  END LOOP;
END $$;
