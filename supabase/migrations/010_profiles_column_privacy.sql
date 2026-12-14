-- Confidentialité des profils.
-- Avant : anon et authenticated pouvaient lire toutes les colonnes de tous les profils
-- (ville, données de rétention, drapeaux de triche, motif de bannissement, premium...).
-- Après : seules les colonnes affichées publiquement (classement, recherche d'amis) sont lisibles.
-- Le profil complet du compte connecté se lit par get_my_profile().

REVOKE ALL ON public.profiles FROM anon;
REVOKE SELECT ON public.profiles FROM authenticated;

GRANT SELECT (
  id, name, player_tag, avatar_url, avatar_seed, level_id, school_name, country,
  elo, elo_rank, elo_division, total_xp, wins, losses, win_streak, is_banned
) ON public.profiles TO anon;

GRANT SELECT (
  id, name, player_tag, avatar_url, avatar_seed, level_id, school_name, country,
  elo, elo_rank, elo_division, total_xp, wins, losses, win_streak, is_banned, last_seen_at
) ON public.profiles TO authenticated;

CREATE OR REPLACE FUNCTION public.get_my_profile()
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT to_jsonb(p) - 'ban_reason' - 'suspicious_flags_count' - 'is_admin'
  FROM public.profiles p
  WHERE p.id = auth.uid();
$$;

REVOKE ALL ON FUNCTION public.get_my_profile() FROM public, anon;
GRANT EXECUTE ON FUNCTION public.get_my_profile() TO authenticated;
