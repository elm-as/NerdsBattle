-- 004 : fermer les fonctions et accès hérités de l'ancienne app.
--
-- Avant cette migration, n'importe qui (même sans compte) pouvait appeler par l'API :
--   - admin_ban_player, admin_reset_player_elo, create_tournament_admin,
--     get_admin_dashboard_metrics : aucune vérification du rôle admin ;
--   - increment_wins, increment_losses, record_friend_rivalry : modifier les stats de n'importe qui ;
--   - log_anticheat_incident : signaler n'importe quel joueur ;
--   - create_profile_manually, store_secure_questions, cleanup_ai_rate_limits.
-- Aucune n'est utilisée par l'app web. Elles restent disponibles pour le service_role
-- (tableau de bord Supabase, fonctions serveur).

DO $$
DECLARE
  f regprocedure;
BEGIN
  FOR f IN
    SELECT p.oid::regprocedure
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname IN (
        -- administration
        'admin_ban_player', 'admin_reset_player_elo', 'create_tournament_admin',
        'get_admin_dashboard_metrics',
        -- compteurs et signalements
        'increment_wins', 'increment_losses', 'record_friend_rivalry', 'log_anticheat_incident',
        -- maintenance et écriture de données
        'create_profile_manually', 'store_secure_questions', 'cleanup_ai_rate_limits',
        -- appelées seulement par d'autres fonctions serveur
        'populate_room_questions_from_server', 'battle_deadline',
        -- fonctions de déclencheur : jamais appelées directement
        'handle_new_user', 'protect_sensitive_profile_columns', 'guard_quiz_history_insert',
        'update_room_player_data', 'rls_auto_enable'
      )
  LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
  END LOOP;

  -- Fonctions de jeu : réservées aux comptes connectés.
  FOR f IN
    SELECT p.oid::regprocedure
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname IN (
        'create_or_join_ranked_room', 'submit_battle_answer', 'finish_battle_match',
        'forfeit_battle_match', 'setup_battle_room_questions', 'touch_last_seen',
        'claim_daily_chest_xp', 'submit_solo_quiz_result', 'delete_user_account',
        'validate_course_question_answer',
        -- anciennes fonctions de l'app Flutter
        'create_friend_battle_room', 'join_friend_battle_room', 'validate_answer',
        'validate_battle_answer', 'get_quiz_questions', 'get_user_stats'
      )
  LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated', f);
  END LOOP;
END $$;

-- Les nouvelles fonctions ne sont plus appelables par défaut : chaque migration
-- accorde explicitement EXECUTE à authenticated quand l'app en a besoin.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC, anon, authenticated;

-- XP par matière : écrite uniquement par le serveur en fin de duel.
-- L'ancienne règle « own manage » laissait un élève fixer lui-même son XP.
DROP POLICY IF EXISTS "subject_xp: own manage" ON public.subject_xp;
REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON public.subject_xp FROM PUBLIC, anon, authenticated;

-- Classements : lus avec les droits de celui qui consulte (profils et XP par matière
-- sont déjà publics en lecture). La vue `leaderboard` garde son mode actuel : elle somme
-- quiz_history, qui n'est lisible que par son propriétaire.
ALTER VIEW public.leaderboard_by_subject SET (security_invoker = true);
ALTER VIEW public.leaderboard_schools SET (security_invoker = true);
