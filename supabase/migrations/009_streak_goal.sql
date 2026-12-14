-- 009 : objectif de série choisi par l'élève (3, 5 ou 7 jours par semaine),
-- rangé dans retention_data pour suivre l'élève sur tous ses appareils.

CREATE OR REPLACE FUNCTION public.set_streak_goal(p_goal integer)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;
  IF p_goal NOT IN (3, 5, 7) THEN
    RAISE EXCEPTION 'Objectif invalide';
  END IF;

  PERFORM set_config('app.trusted_rpc', 'true', true);

  UPDATE public.profiles
  SET retention_data = jsonb_set(COALESCE(retention_data, '{}'::jsonb), '{streakGoal}', to_jsonb(p_goal)),
      updated_at = now()
  WHERE id = v_user_id;

  RETURN jsonb_build_object('streak_goal', p_goal);
END;
$$;

REVOKE ALL ON FUNCTION public.set_streak_goal(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_streak_goal(integer) TO authenticated;
