-- 008 : capsule du jour à récompense variable et ligue de la semaine.
--
-- Capsule : le serveur tire la récompense, l'app ne choisit rien.
--   commune 60 % (50 XP), peu commune 27 % (80 XP), rare 10 % (150 XP), légendaire 3 % (300 XP).
--   Toujours 3 parties aujourd'hui exigées, une capsule par jour.
--
-- Ligue : 12 élèves de la même classe, les plus proches en Elo, classés sur l'Elo gagné
-- depuis lundi (duels classés uniquement). Tout le monde repart à zéro chaque lundi,
-- donc la place reste gagnable même pour un élève faible.

CREATE OR REPLACE FUNCTION public.claim_daily_chest_xp(p_bonus_xp integer DEFAULT 75)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_today text := to_char(now()::date, 'YYYY-MM-DD');
  v_profile public.profiles%ROWTYPE;
  v_games integer;
  v_new_xp integer;
  v_roll double precision := random();
  v_xp integer;
  v_rarity text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;

  SELECT * INTO v_profile FROM public.profiles WHERE id = v_user_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profil introuvable';
  END IF;

  IF (v_profile.retention_data->>'lastChestDate') = v_today THEN
    RETURN jsonb_build_object('claimed', false, 'reason', 'already_claimed', 'new_total_xp', v_profile.total_xp);
  END IF;

  SELECT count(*) INTO v_games
  FROM public.quiz_history
  WHERE user_id = v_user_id AND played_at >= date_trunc('day', now());

  IF v_games < 3 THEN
    RETURN jsonb_build_object('claimed', false, 'reason', 'not_enough_games', 'games', v_games,
      'new_total_xp', v_profile.total_xp);
  END IF;

  IF v_roll < 0.03 THEN
    v_xp := 300; v_rarity := 'legendary';
  ELSIF v_roll < 0.13 THEN
    v_xp := 150; v_rarity := 'rare';
  ELSIF v_roll < 0.40 THEN
    v_xp := 80; v_rarity := 'uncommon';
  ELSE
    v_xp := 50; v_rarity := 'common';
  END IF;

  PERFORM set_config('app.trusted_rpc', 'true', true);

  UPDATE public.profiles
  SET total_xp = LEAST(9999999, COALESCE(total_xp, 0) + v_xp),
      retention_data = jsonb_set(COALESCE(retention_data, '{}'::jsonb), '{lastChestDate}', to_jsonb(v_today)),
      updated_at = now()
  WHERE id = v_user_id
  RETURNING total_xp INTO v_new_xp;

  RETURN jsonb_build_object('claimed', true, 'xp_awarded', v_xp, 'rarity', v_rarity, 'new_total_xp', v_new_xp);
END;
$$;

CREATE INDEX IF NOT EXISTS quiz_history_ranked_week_idx
  ON public.quiz_history (played_at, user_id)
  WHERE ranked;

CREATE OR REPLACE FUNCTION public.get_weekly_league()
RETURNS TABLE (
  id uuid,
  name text,
  avatar_url text,
  elo integer,
  weekly_gain integer,
  is_me boolean,
  week_ends_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, auth
AS $$
#variable_conflict use_column
DECLARE
  v_user_id uuid := auth.uid();
  v_level text;
  v_elo integer;
  v_week_start timestamptz := date_trunc('week', now());
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;

  SELECT p.level_id, p.elo INTO v_level, v_elo FROM public.profiles p WHERE p.id = v_user_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profil introuvable';
  END IF;

  RETURN QUERY
  WITH members AS (
    SELECT p.id, p.name, p.avatar_url, p.elo
    FROM public.profiles p
    WHERE p.level_id = v_level
    ORDER BY (p.id = v_user_id) DESC, abs(COALESCE(p.elo, 400) - COALESCE(v_elo, 400)), p.id
    LIMIT 12
  )
  SELECT m.id,
         m.name::text,
         m.avatar_url::text,
         COALESCE(m.elo, 400)::integer,
         COALESCE((
           SELECT sum(q.elo_change)
           FROM public.quiz_history q
           WHERE q.user_id = m.id AND q.ranked AND q.played_at >= v_week_start
         ), 0)::integer AS weekly_gain,
         (m.id = v_user_id) AS is_me,
         v_week_start + interval '7 days' AS week_ends_at
  FROM members m
  ORDER BY weekly_gain DESC, m.elo DESC;
END;
$$;

REVOKE ALL ON FUNCTION public.get_weekly_league() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_weekly_league() TO authenticated;
