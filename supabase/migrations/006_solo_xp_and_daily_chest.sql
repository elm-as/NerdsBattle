-- 006 : XP d'entraînement et coffre du jour enregistrés par le serveur, avec des limites.
--
-- Hors duel classé (solo, contre un bot, entre amis), les réponses sont vérifiées sur
-- l'appareil : le serveur ne peut pas prouver le score. On limite donc ce que ça rapporte :
--   - 20 parties d'entraînement récompensées par jour au plus ;
--   - 20 secondes au moins entre deux parties ;
--   - 20 questions au plus par partie (déjà le cas).
-- Le coffre du jour donne 75 XP fixes (le montant n'est plus choisi par l'app) et demande
-- 3 parties enregistrées aujourd'hui.

CREATE OR REPLACE FUNCTION public.submit_solo_quiz_result(
  p_course_id text,
  p_subject_id text,
  p_correct integer,
  p_total integer
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_profile public.profiles%ROWTYPE;
  v_safe_total integer := GREATEST(1, LEAST(20, COALESCE(p_total, 5)));
  v_safe_correct integer := GREATEST(0, LEAST(v_safe_total, COALESCE(p_correct, 0)));
  v_xp integer;
  v_subject text := lower(COALESCE(NULLIF(trim(p_subject_id), ''), 'maths'));
  v_today_count integer;
  v_last timestamptz;
  v_new_xp integer;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;

  -- Verrou sur le profil : deux envois simultanés ne contournent pas les limites.
  SELECT * INTO v_profile FROM public.profiles WHERE id = v_user_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profil introuvable';
  END IF;

  SELECT count(*), max(played_at) INTO v_today_count, v_last
  FROM public.quiz_history
  WHERE user_id = v_user_id
    AND NOT ranked
    AND played_at >= date_trunc('day', now());

  IF v_today_count >= 20 THEN
    RETURN jsonb_build_object('xp_gained', 0, 'limited', 'daily', 'new_total_xp', v_profile.total_xp);
  END IF;
  IF v_last IS NOT NULL AND now() - v_last < interval '20 seconds' THEN
    RETURN jsonb_build_object('xp_gained', 0, 'limited', 'too_fast', 'new_total_xp', v_profile.total_xp);
  END IF;

  v_xp := v_safe_correct * 20 + 10;

  PERFORM set_config('app.trusted_rpc', 'true', true);

  UPDATE public.profiles
  SET total_xp = LEAST(9999999, COALESCE(total_xp, 0) + v_xp),
      updated_at = now()
  WHERE id = v_user_id
  RETURNING total_xp INTO v_new_xp;

  INSERT INTO public.quiz_history
    (user_id, course_id, subject_id, level_id, mode, ranked, score, accuracy, correct, total, elo_change, new_elo)
  VALUES (
    v_user_id,
    left(COALESCE(NULLIF(trim(p_course_id), ''), 'solo_drill'), 120),
    v_subject,
    COALESCE(v_profile.level_id, 'terminale-c'),
    'solo',
    false,
    v_safe_correct,
    v_safe_correct::real / v_safe_total,
    v_safe_correct,
    v_safe_total,
    0,
    COALESCE(v_profile.elo, 400)
  );

  INSERT INTO public.subject_xp (user_id, subject_id, xp)
  VALUES (v_user_id, v_subject, v_xp)
  ON CONFLICT (user_id, subject_id) DO UPDATE SET xp = public.subject_xp.xp + v_xp, updated_at = now();

  RETURN jsonb_build_object('xp_gained', v_xp, 'correct', v_safe_correct, 'new_total_xp', v_new_xp);
END;
$$;

-- p_bonus_xp est gardé pour ne pas casser d'anciens appels, mais il est ignoré.
CREATE OR REPLACE FUNCTION public.claim_daily_chest_xp(p_bonus_xp integer DEFAULT 75)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_chest_xp constant integer := 75;
  v_today text := to_char(now()::date, 'YYYY-MM-DD');
  v_profile public.profiles%ROWTYPE;
  v_games integer;
  v_new_xp integer;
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

  PERFORM set_config('app.trusted_rpc', 'true', true);

  UPDATE public.profiles
  SET total_xp = LEAST(9999999, COALESCE(total_xp, 0) + v_chest_xp),
      retention_data = jsonb_set(COALESCE(retention_data, '{}'::jsonb), '{lastChestDate}', to_jsonb(v_today)),
      updated_at = now()
  WHERE id = v_user_id
  RETURNING total_xp INTO v_new_xp;

  RETURN jsonb_build_object('claimed', true, 'xp_awarded', v_chest_xp, 'new_total_xp', v_new_xp);
END;
$$;

REVOKE ALL ON FUNCTION public.submit_solo_quiz_result(text, text, integer, integer) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.claim_daily_chest_xp(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.submit_solo_quiz_result(text, text, integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.claim_daily_chest_xp(integer) TO authenticated;
