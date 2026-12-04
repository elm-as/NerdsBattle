-- 003 : missions du jour arbitrées par le serveur.
--
-- Remplace le brouillon 20261105_daily_missions.sql, qui avait deux failles :
--   1. les fonctions prenaient l'identifiant du joueur en paramètre (n'importe qui pouvait
--      agir sur le compte d'un autre) ;
--   2. un élève pouvait modifier lui-même sa progression puis réclamer l'Elo.
--
-- Ici :
--   - l'élève lit ses missions mais ne peut ni en créer, ni les modifier, ni les supprimer ;
--   - les missions sont tirées par le serveur selon la classe enregistrée dans le profil ;
--   - la progression avance uniquement quand un duel classé en ligne est clos par le serveur
--     (déclencheur sur game_rooms.results_committed) ;
--   - la récompense est créditée une seule fois, pour l'utilisateur connecté.

CREATE TABLE IF NOT EXISTS public.daily_missions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  mission_date date NOT NULL DEFAULT CURRENT_DATE,
  mission_key text NOT NULL,
  subject_id text NOT NULL,
  level_id text NOT NULL,
  challenge_type text NOT NULL
    CHECK (challenge_type IN ('win_subject_duel', 'high_precision_duel', 'play_ranked_duels')),
  target_count integer NOT NULL DEFAULT 1 CHECK (target_count > 0),
  current_progress integer NOT NULL DEFAULT 0 CHECK (current_progress >= 0),
  elo_reward integer NOT NULL CHECK (elo_reward BETWEEN 0 AND 30),
  xp_reward integer NOT NULL CHECK (xp_reward BETWEEN 0 AND 100),
  is_completed boolean NOT NULL DEFAULT false,
  is_claimed boolean NOT NULL DEFAULT false,
  claimed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, mission_date, mission_key)
);

CREATE INDEX IF NOT EXISTS idx_daily_missions_user_date
  ON public.daily_missions (user_id, mission_date);

ALTER TABLE public.daily_missions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can update own daily missions" ON public.daily_missions;
DROP POLICY IF EXISTS "Users can view own daily missions" ON public.daily_missions;
DROP POLICY IF EXISTS "daily_missions: own read" ON public.daily_missions;
CREATE POLICY "daily_missions: own read"
  ON public.daily_missions FOR SELECT TO authenticated
  USING (auth.uid() = user_id);

-- Aucune écriture directe depuis l'app : tout passe par les fonctions ci-dessous.
REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON public.daily_missions FROM PUBLIC, anon, authenticated;

-- Anciennes signatures du brouillon, si elles ont été créées à la main.
DROP FUNCTION IF EXISTS public.get_or_assign_daily_missions(uuid, text);
DROP FUNCTION IF EXISTS public.claim_daily_mission_elo(uuid, text);

-- ─── Tirage des missions du jour ──────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.get_or_assign_daily_missions()
RETURNS SETOF public.daily_missions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_today date := CURRENT_DATE;
  v_level text;
  v_base text;
  v_subjects text[];
  v_n integer;
  v_seed bigint;
  v_i1 integer;
  v_i2 integer;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.daily_missions WHERE user_id = v_user_id AND mission_date = v_today) THEN
    SELECT COALESCE(NULLIF(trim(level_id), ''), 'terminale-c') INTO v_level
    FROM public.profiles WHERE id = v_user_id;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'Profil introuvable';
    END IF;

    v_base := split_part(lower(v_level), '-', 1);
    IF v_base IN ('sixieme', 'cinquieme', 'quatrieme', 'troisieme') THEN
      v_subjects := ARRAY['maths', 'francais', 'svt', 'physique', 'histoire', 'anglais'];
    ELSIF v_base IN ('premiere', 'terminale') THEN
      v_subjects := ARRAY['maths', 'physique', 'svt', 'philosophie', 'francais', 'histoire', 'anglais'];
    ELSE
      v_subjects := ARRAY['maths', 'physique', 'svt', 'francais', 'histoire', 'anglais'];
    END IF;

    -- Tirage propre à chaque élève et à chaque jour, deux matières différentes.
    v_n := array_length(v_subjects, 1);
    v_seed := abs(('x' || substr(md5(v_user_id::text || ':' || v_today::text), 1, 8))::bit(32)::int::bigint);
    v_i1 := (v_seed % v_n)::integer;
    v_i2 := ((v_i1 + 1 + (v_seed / v_n) % (v_n - 1)) % v_n)::integer;

    INSERT INTO public.daily_missions
      (user_id, mission_date, mission_key, subject_id, level_id, challenge_type, target_count, elo_reward, xp_reward)
    VALUES
      (v_user_id, v_today, 'daily_win_subject',       v_subjects[v_i1 + 1], v_level, 'win_subject_duel',    1, 12, 40),
      (v_user_id, v_today, 'daily_precision_subject', v_subjects[v_i2 + 1], v_level, 'high_precision_duel', 1, 15, 50),
      (v_user_id, v_today, 'daily_ranked_marathon',   v_subjects[v_i1 + 1], v_level, 'play_ranked_duels',   2, 18, 60)
    ON CONFLICT (user_id, mission_date, mission_key) DO NOTHING;
  END IF;

  RETURN QUERY
  SELECT * FROM public.daily_missions
  WHERE user_id = v_user_id AND mission_date = v_today
  ORDER BY elo_reward ASC;
END;
$$;

-- ─── Progression : uniquement quand le serveur clôt un duel classé ────────────

CREATE OR REPLACE FUNCTION public.advance_daily_missions_after_room()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_total integer;
  v_subject text;
  v_player uuid;
  v_score integer;
  v_answered integer;
  v_won boolean;
  v_precise boolean;
  v_played boolean;
BEGIN
  IF NEW.mode NOT IN ('1v1', '2v2', 'blitz') OR NEW.guest_id IS NULL THEN
    RETURN NEW;
  END IF;

  v_total := GREATEST(1, COALESCE(jsonb_array_length(NEW.questions), 5));
  v_subject := CASE lower(COALESCE(NULLIF(NEW.subject_id, ''), 'maths'))
                 WHEN 'histoire_geo' THEN 'histoire'
                 ELSE lower(COALESCE(NULLIF(NEW.subject_id, ''), 'maths'))
               END;

  FOREACH v_player IN ARRAY ARRAY[NEW.host_id, NEW.guest_id] LOOP
    IF v_player = NEW.host_id THEN
      v_score := COALESCE(NEW.host_score, 0);
      v_answered := (SELECT count(*) FROM jsonb_object_keys(COALESCE(NEW.host_answers, '{}'::jsonb)));
    ELSE
      v_score := COALESCE(NEW.guest_score, 0);
      v_answered := (SELECT count(*) FROM jsonb_object_keys(COALESCE(NEW.guest_answers, '{}'::jsonb)));
    END IF;

    v_won := NEW.winner_id = v_player;
    -- Un duel abandonné ne compte pas comme « joué » ; une victoire par forfait adverse, si.
    v_played := v_answered >= v_total OR v_won;
    v_precise := v_answered >= v_total AND v_score * 100 >= v_total * 80;

    UPDATE public.daily_missions m
    SET current_progress = LEAST(m.target_count, m.current_progress + 1),
        is_completed = (m.current_progress + 1) >= m.target_count
    WHERE m.user_id = v_player
      AND m.mission_date = CURRENT_DATE
      AND NOT m.is_completed
      AND (
        (m.challenge_type = 'win_subject_duel' AND v_won AND m.subject_id = v_subject)
        OR (m.challenge_type = 'high_precision_duel' AND v_precise AND m.subject_id = v_subject)
        OR (m.challenge_type = 'play_ranked_duels' AND v_played)
      );
  END LOOP;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS advance_daily_missions_after_room ON public.game_rooms;
CREATE TRIGGER advance_daily_missions_after_room
  AFTER UPDATE OF results_committed ON public.game_rooms
  FOR EACH ROW
  WHEN (NEW.results_committed IS TRUE AND OLD.results_committed IS DISTINCT FROM TRUE)
  EXECUTE FUNCTION public.advance_daily_missions_after_room();

-- ─── Récompense : une fois par mission, pour l'utilisateur connecté ──────────

CREATE OR REPLACE FUNCTION public.claim_daily_mission(p_mission_key text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_mission public.daily_missions%ROWTYPE;
  v_new_elo integer;
  v_new_xp integer;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;

  SELECT * INTO v_mission
  FROM public.daily_missions
  WHERE user_id = v_user_id AND mission_date = CURRENT_DATE AND mission_key = p_mission_key
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('status', 'not_found');
  END IF;
  IF v_mission.is_claimed THEN
    RETURN jsonb_build_object('status', 'already_claimed');
  END IF;
  IF NOT v_mission.is_completed THEN
    RETURN jsonb_build_object('status', 'incomplete',
      'progress', v_mission.current_progress, 'target', v_mission.target_count);
  END IF;

  UPDATE public.daily_missions
  SET is_claimed = true, claimed_at = now()
  WHERE id = v_mission.id;

  PERFORM set_config('app.trusted_rpc', 'true', true);

  UPDATE public.profiles
  SET elo = GREATEST(200, COALESCE(elo, 400) + v_mission.elo_reward),
      elo_rank = public.resolve_elo_rank(GREATEST(200, COALESCE(elo, 400) + v_mission.elo_reward)),
      elo_division = public.resolve_elo_division(GREATEST(200, COALESCE(elo, 400) + v_mission.elo_reward)),
      total_xp = LEAST(9999999, COALESCE(total_xp, 0) + v_mission.xp_reward),
      updated_at = now()
  WHERE id = v_user_id
  RETURNING elo, total_xp INTO v_new_elo, v_new_xp;

  RETURN jsonb_build_object(
    'status', 'claimed',
    'mission_key', v_mission.mission_key,
    'elo_reward', v_mission.elo_reward,
    'xp_reward', v_mission.xp_reward,
    'new_elo', v_new_elo,
    'new_xp', v_new_xp
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_or_assign_daily_missions() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.claim_daily_mission(text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.advance_daily_missions_after_room() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_or_assign_daily_missions() TO authenticated;
GRANT EXECUTE ON FUNCTION public.claim_daily_mission(text) TO authenticated;
