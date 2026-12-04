-- =============================================================================
-- NerdsBattle — Système de Missions Académiques Quotidiennes (Supabase RPC)
-- Assigne 3 défis académiques uniques par jour selon la classe/série de l'élève
-- et crédite des points Elo + XP à la complétion.
-- =============================================================================

CREATE TABLE IF NOT EXISTS public.daily_missions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  mission_date date NOT NULL DEFAULT CURRENT_DATE,
  mission_key text NOT NULL,
  title text NOT NULL,
  description text NOT NULL,
  subject_id text NOT NULL,
  level_id text NOT NULL,
  challenge_type text NOT NULL CHECK (challenge_type IN ('win_subject_duel', 'high_precision_duel', 'play_ranked_duels')),
  target_count integer NOT NULL DEFAULT 1 CHECK (target_count > 0),
  current_progress integer NOT NULL DEFAULT 0 CHECK (current_progress >= 0),
  elo_reward integer NOT NULL DEFAULT 12 CHECK (elo_reward > 0),
  xp_reward integer NOT NULL DEFAULT 40 CHECK (xp_reward >= 0),
  is_completed boolean NOT NULL DEFAULT false,
  is_claimed boolean NOT NULL DEFAULT false,
  claimed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, mission_date, mission_key)
);

CREATE INDEX IF NOT EXISTS idx_daily_missions_user_date
  ON public.daily_missions (user_id, mission_date);

ALTER TABLE public.daily_missions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own daily missions" ON public.daily_missions;
CREATE POLICY "Users can view own daily missions"
  ON public.daily_missions
  FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update own daily missions" ON public.daily_missions;
CREATE POLICY "Users can update own daily missions"
  ON public.daily_missions
  FOR UPDATE
  USING (auth.uid() = user_id);

-- =============================================================================
-- 1. RPC: get_or_assign_daily_missions(p_user_id, p_level_id)
-- Génère de façon déterministe 3 défis académiques adaptés au niveau de l'élève
-- =============================================================================
CREATE OR REPLACE FUNCTION public.get_or_assign_daily_missions(
  p_user_id uuid,
  p_level_id text DEFAULT 'terminale-c'
)
RETURNS SETOF public.daily_missions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_today date := CURRENT_DATE;
  v_existing_count integer;
  v_base_level text;
  v_subjects text[];
  v_sub_1 text;
  v_sub_2 text;
  v_day_seed integer;
BEGIN
  SELECT count(*) INTO v_existing_count
  FROM public.daily_missions
  WHERE user_id = p_user_id AND mission_date = v_today;

  IF v_existing_count > 0 THEN
    RETURN QUERY
    SELECT *
    FROM public.daily_missions
    WHERE user_id = p_user_id AND mission_date = v_today
    ORDER BY created_at ASC;
    RETURN;
  END IF;

  v_base_level := split_part(lower(coalesce(p_level_id, 'terminale-c')), '-', 1);

  IF v_base_level IN ('sixieme', 'cinquieme', 'quatrieme', 'troisieme') THEN
    v_subjects := ARRAY['maths', 'francais', 'svt', 'physique', 'histoire', 'anglais', 'edhc'];
  ELSIF v_base_level IN ('premiere', 'terminale') THEN
    v_subjects := ARRAY['maths', 'physique', 'svt', 'philosophie', 'francais', 'histoire', 'anglais'];
  ELSE
    v_subjects := ARRAY['maths', 'physique', 'svt', 'francais', 'histoire', 'anglais'];
  END IF;

  v_day_seed := extract(doy FROM v_today)::integer;
  v_sub_1 := v_subjects[1 + (v_day_seed % array_length(v_subjects, 1))];
  v_sub_2 := v_subjects[1 + ((v_day_seed + 2) % array_length(v_subjects, 1))];

  INSERT INTO public.daily_missions (
    user_id, mission_date, mission_key, title, description,
    subject_id, level_id, challenge_type, target_count, current_progress, elo_reward, xp_reward
  ) VALUES
  (
    p_user_id,
    v_today,
    'daily_win_subject',
    'Victoire en ' || initcap(v_sub_1),
    'Remporte 1 duel en ' || initcap(v_sub_1),
    v_sub_1,
    coalesce(p_level_id, 'terminale-c'),
    'win_subject_duel',
    1,
    0,
    12,
    40
  ),
  (
    p_user_id,
    v_today,
    'daily_precision_subject',
    'Précision ≥ 80% en ' || initcap(v_sub_2),
    'Obtiens au moins 80% de bonnes réponses en ' || initcap(v_sub_2),
    v_sub_2,
    coalesce(p_level_id, 'terminale-c'),
    'high_precision_duel',
    1,
    0,
    15,
    50
  ),
  (
    p_user_id,
    v_today,
    'daily_ranked_marathon',
    'Série de 2 duels classés',
    'Termine 2 duels classés dans ta classe',
    v_sub_1,
    coalesce(p_level_id, 'terminale-c'),
    'play_ranked_duels',
    2,
    0,
    18,
    60
  )
  ON CONFLICT (user_id, mission_date, mission_key) DO NOTHING;

  RETURN QUERY
  SELECT *
  FROM public.daily_missions
  WHERE user_id = p_user_id AND mission_date = v_today
  ORDER BY created_at ASC;
END;
$$;

-- =============================================================================
-- 2. RPC: claim_daily_mission_elo(p_user_id, p_mission_key)
-- Vérifie la complétion du défi et crédite les points Elo + XP sur public.profiles
-- =============================================================================
CREATE OR REPLACE FUNCTION public.claim_daily_mission_elo(
  p_user_id uuid,
  p_mission_key text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_mission public.daily_missions%ROWTYPE;
  v_new_elo integer;
  v_new_xp integer;
BEGIN
  SELECT * INTO v_mission
  FROM public.daily_missions
  WHERE user_id = p_user_id
    AND mission_date = CURRENT_DATE
    AND mission_key = p_mission_key
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Mission quotidienne introuvable.';
  END IF;

  IF v_mission.current_progress < v_mission.target_count AND NOT v_mission.is_completed THEN
    RAISE EXCEPTION 'Mission non terminée (%/%).', v_mission.current_progress, v_mission.target_count;
  END IF;

  IF v_mission.is_claimed THEN
    RAISE EXCEPTION 'Récompense Elo déjà réclamée.';
  END IF;

  UPDATE public.daily_missions
  SET is_completed = true,
      is_claimed = true,
      claimed_at = now()
  WHERE id = v_mission.id;

  UPDATE public.profiles
  SET elo = GREATEST(100, coalesce(elo, 400) + v_mission.elo_reward),
      total_xp = coalesce(total_xp, 0) + v_mission.xp_reward,
      updated_at = now()
  WHERE id = p_user_id
  RETURNING elo, total_xp INTO v_new_elo, v_new_xp;

  RETURN jsonb_build_object(
    'success', true,
    'mission_key', v_mission.mission_key,
    'elo_reward', v_mission.elo_reward,
    'xp_reward', v_mission.xp_reward,
    'new_elo', coalesce(v_new_elo, 400 + v_mission.elo_reward),
    'new_xp', coalesce(v_new_xp, v_mission.xp_reward)
  );
END;
$$;
