-- 005 : chemin de recherche fixe et vue `leaderboard` sans contournement des droits.
--
-- 1. Les fonctions sans search_path fixe résolvent les noms selon la session qui les appelle.
--    Pour une fonction SECURITY DEFINER, c'est une porte d'entrée classique : on fige le chemin
--    sur celui qu'elles utilisent déjà en pratique (public, extensions).
-- 2. La vue `leaderboard` tournait avec les droits de son créateur pour sommer quiz_history,
--    que chaque élève ne peut lire que pour lui-même. Elle prend désormais l'XP du profil,
--    déjà public, et se lit avec les droits du lecteur.

DO $$
DECLARE
  f regprocedure;
BEGIN
  FOR f IN
    SELECT p.oid::regprocedure
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    LEFT JOIN pg_depend d ON d.objid = p.oid AND d.deptype = 'e'
    WHERE n.nspname = 'public'
      AND d.objid IS NULL
      AND NOT EXISTS (
        SELECT 1 FROM unnest(COALESCE(p.proconfig, '{}')) c WHERE c LIKE 'search_path=%'
      )
  LOOP
    EXECUTE format('ALTER FUNCTION %s SET search_path = public, extensions', f);
  END LOOP;
END $$;

CREATE OR REPLACE VIEW public.leaderboard AS
SELECT p.id,
       p.name,
       p.player_tag,
       p.avatar_url,
       p.avatar_seed,
       p.level_id,
       p.school_name,
       p.country,
       p.elo,
       p.elo_rank,
       p.elo_division,
       COALESCE(p.total_xp, 0)::bigint AS total_xp,
       p.wins,
       p.losses,
       p.win_streak,
       CASE
         WHEN (p.wins + p.losses) > 0
           THEN round(p.wins::numeric / (p.wins + p.losses)::numeric * 100::numeric, 1)
         ELSE 0::numeric
       END AS win_rate,
       rank() OVER (ORDER BY p.elo DESC) AS rank
FROM public.profiles p;

ALTER VIEW public.leaderboard SET (security_invoker = true);
