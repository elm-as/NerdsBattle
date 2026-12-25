-- 015 : défi par lien.
--
-- Un élève joue 5 questions, envoie le lien, et ses amis jouent les mêmes questions
-- quand ils veulent, même sans compte. Remplace l'ancien « salon entre amis », qui
-- n'existait que dans l'app : chacun jouait en réalité contre un adversaire automatique.
--
-- Les tables sont fermées à l'API : tout passe par les fonctions ci-dessous.
-- Les bonnes réponses ne sortent qu'après la réponse du joueur.
-- Un défi ne change jamais l'Elo.

CREATE TABLE IF NOT EXISTS public.challenges (
  code text PRIMARY KEY CHECK (code ~ '^[A-HJKMNP-Z2-9]{6}$'),
  creator_id uuid NOT NULL REFERENCES auth.users (id) ON DELETE CASCADE,
  subject_id text NOT NULL,
  level_id text NOT NULL,
  questions jsonb NOT NULL,
  secrets jsonb NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL DEFAULT now() + interval '14 days'
);

CREATE INDEX IF NOT EXISTS challenges_creator_idx ON public.challenges (creator_id, created_at DESC);

CREATE TABLE IF NOT EXISTS public.challenge_attempts (
  -- L'identifiant sert de jeton au joueur sans compte : il n'est jamais montré aux autres.
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL REFERENCES public.challenges (code) ON DELETE CASCADE,
  player_id uuid REFERENCES auth.users (id) ON DELETE CASCADE,
  player_name text NOT NULL CHECK (char_length(player_name) BETWEEN 1 AND 24),
  is_creator boolean NOT NULL DEFAULT false,
  answers jsonb NOT NULL DEFAULT '[]'::jsonb,
  score integer NOT NULL DEFAULT 0,
  started_at timestamptz NOT NULL DEFAULT now(),
  finished_at timestamptz
);

CREATE INDEX IF NOT EXISTS challenge_attempts_code_idx ON public.challenge_attempts (code);
CREATE UNIQUE INDEX IF NOT EXISTS challenge_attempts_player_idx
  ON public.challenge_attempts (code, player_id) WHERE player_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS challenge_attempts_player_id_idx ON public.challenge_attempts (player_id);

ALTER TABLE public.challenges ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.challenge_attempts ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.challenges, public.challenge_attempts FROM PUBLIC, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Outils internes
-- ---------------------------------------------------------------------------

/** Prénom affiché aux autres : premier mot, 24 caractères, sans chevrons ni caractères de contrôle. */
CREATE OR REPLACE FUNCTION public.challenge_display_name(p_name text)
RETURNS text LANGUAGE sql IMMUTABLE SET search_path = public
AS $$
  SELECT COALESCE(
    NULLIF(left(split_part(trim(regexp_replace(COALESCE(p_name, ''), '[[:cntrl:]<>]', '', 'g')), ' ', 1), 24), ''),
    'Élève'
  );
$$;

/** Tentative de celui qui appelle : par son compte, sinon par son jeton. */
CREATE OR REPLACE FUNCTION public.find_challenge_attempt(p_code text, p_attempt_id uuid)
RETURNS public.challenge_attempts LANGUAGE sql STABLE SET search_path = public
AS $$
  SELECT a FROM public.challenge_attempts a
  WHERE a.code = p_code
    AND (
      (auth.uid() IS NOT NULL AND a.player_id = auth.uid())
      OR (a.player_id IS NULL AND a.id = p_attempt_id)
    )
  ORDER BY (a.player_id IS NOT NULL) DESC
  LIMIT 1;
$$;

-- ---------------------------------------------------------------------------
-- Créer un défi (compte obligatoire)
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.create_challenge(p_subject_id text, p_level_id text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_profile record;
  v_subject text := lower(trim(COALESCE(p_subject_id, '')));
  v_level text := split_part(lower(trim(COALESCE(p_level_id, ''))), '-', 1);
  v_questions jsonb;
  v_secrets jsonb;
  v_alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  v_code text;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('error', 'login_required');
  END IF;
  SELECT name, is_banned INTO v_profile FROM public.profiles WHERE id = v_user_id;
  IF COALESCE(v_profile.is_banned, false) THEN
    RETURN jsonb_build_object('error', 'banned');
  END IF;

  -- Un seul appel à la fois par élève, sinon la limite du jour se contourne.
  PERFORM pg_advisory_xact_lock(hashtextextended('create_challenge:' || v_user_id::text, 0));
  IF (SELECT count(*) FROM public.challenges
      WHERE creator_id = v_user_id AND created_at > now() - interval '1 day') >= 30 THEN
    RETURN jsonb_build_object('error', 'too_many');
  END IF;

  -- Ménage au passage : les prénoms laissés sans compte sont effacés après 60 jours.
  UPDATE public.challenge_attempts SET player_name = 'Élève'
  WHERE player_id IS NULL AND player_name <> 'Élève' AND started_at < now() - interval '60 days';

  WITH picked AS (
    SELECT c.id AS course_id, c.subject_id, q.val AS q, q.ord
    FROM public.courses c
    CROSS JOIN LATERAL jsonb_array_elements(COALESCE(c.questions, '[]'::jsonb)) WITH ORDINALITY AS q(val, ord)
    WHERE lower(c.subject_id) = v_subject
      AND lower(split_part(c.level_id, '-', 1)) = v_level
      AND lower(COALESCE(q.val->>'type', 'mcq')) IN ('mcq', 'truefalse')
      AND trim(COALESCE(q.val->>'prompt', '')) <> ''
    ORDER BY random()
    LIMIT 5
  ), numbered AS (
    SELECT *, row_number() OVER () AS n FROM picked
  )
  SELECT
    jsonb_agg(jsonb_build_object(
      'id', course_id || '_' || ord,
      'subject', subject_id,
      'course_id', course_id,
      'prompt', q->>'prompt',
      'options', CASE WHEN lower(COALESCE(q->>'type', 'mcq')) = 'truefalse'
                      THEN '["Vrai","Faux"]'::jsonb ELSE COALESCE(q->'options', '[]'::jsonb) END
    ) ORDER BY n),
    jsonb_agg(jsonb_build_object(
      'correct_index', public.resolve_question_correct_index(q),
      'explanation', COALESCE(q->>'explanation', '')
    ) ORDER BY n)
  INTO v_questions, v_secrets
  FROM numbered;

  IF COALESCE(jsonb_array_length(v_questions), 0) < 5 THEN
    RETURN jsonb_build_object('error', 'no_questions');
  END IF;

  -- 31^6 codes possibles : une collision est rare, on retire simplement un autre code.
  FOR i IN 1..10 LOOP
    SELECT string_agg(substr(v_alphabet, 1 + floor(random() * length(v_alphabet))::int, 1), '')
    INTO v_code FROM generate_series(1, 6);
    INSERT INTO public.challenges (code, creator_id, subject_id, level_id, questions, secrets)
    VALUES (v_code, v_user_id, v_subject, v_level, v_questions, v_secrets)
    ON CONFLICT (code) DO NOTHING;
    EXIT WHEN FOUND;
    v_code := NULL;
  END LOOP;
  IF v_code IS NULL THEN
    RETURN jsonb_build_object('error', 'retry');
  END IF;

  INSERT INTO public.challenge_attempts (code, player_id, player_name, is_creator)
  VALUES (v_code, v_user_id, public.challenge_display_name(v_profile.name), true);

  RETURN jsonb_build_object('code', v_code);
END;
$$;

-- ---------------------------------------------------------------------------
-- Voir un défi : présentation, scores, et où j'en suis
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.get_challenge(p_code text, p_attempt_id uuid DEFAULT NULL)
RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_ch public.challenges;
  v_mine public.challenge_attempts;
BEGIN
  SELECT * INTO v_ch FROM public.challenges WHERE code = upper(trim(COALESCE(p_code, '')));
  IF v_ch.code IS NULL THEN
    RETURN jsonb_build_object('error', 'not_found');
  END IF;
  v_mine := public.find_challenge_attempt(v_ch.code, p_attempt_id);

  RETURN jsonb_build_object(
    'code', v_ch.code,
    'subject_id', v_ch.subject_id,
    'level_id', v_ch.level_id,
    'total', jsonb_array_length(v_ch.questions),
    'expired', v_ch.expires_at <= now(),
    'creator_name', (SELECT player_name FROM public.challenge_attempts WHERE code = v_ch.code AND is_creator),
    'creator_score', (SELECT score FROM public.challenge_attempts
                      WHERE code = v_ch.code AND is_creator AND finished_at IS NOT NULL),
    'players', COALESCE((
      SELECT jsonb_agg(jsonb_build_object(
        'name', t.player_name, 'score', t.score, 'is_creator', t.is_creator, 'is_me', t.id = v_mine.id
      ) ORDER BY t.score DESC, t.finished_at)
      FROM (
        SELECT * FROM public.challenge_attempts
        WHERE code = v_ch.code AND finished_at IS NOT NULL
        ORDER BY score DESC, finished_at LIMIT 20
      ) t
    ), '[]'::jsonb),
    'mine', CASE WHEN v_mine.id IS NULL THEN NULL ELSE jsonb_build_object(
      'is_creator', v_mine.is_creator,
      'score', v_mine.score,
      'finished', v_mine.finished_at IS NOT NULL
    ) END
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- Jouer : commencer (ou reprendre), puis répondre dans l'ordre
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.start_challenge(
  p_code text, p_player_name text DEFAULT NULL, p_attempt_id uuid DEFAULT NULL
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_ch public.challenges;
  v_mine public.challenge_attempts;
  v_name text := p_player_name;
BEGIN
  -- Verrou sur le défi : la limite de joueurs reste exacte.
  SELECT * INTO v_ch FROM public.challenges WHERE code = upper(trim(COALESCE(p_code, ''))) FOR UPDATE;
  IF v_ch.code IS NULL THEN
    RETURN jsonb_build_object('error', 'not_found');
  END IF;

  v_mine := public.find_challenge_attempt(v_ch.code, p_attempt_id);
  IF v_mine.id IS NULL THEN
    IF v_ch.expires_at <= now() THEN
      RETURN jsonb_build_object('error', 'expired');
    END IF;
    IF (SELECT count(*) FROM public.challenge_attempts WHERE code = v_ch.code) >= 200 THEN
      RETURN jsonb_build_object('error', 'full');
    END IF;
    IF v_user_id IS NOT NULL THEN
      SELECT name INTO v_name FROM public.profiles WHERE id = v_user_id;
    END IF;
    INSERT INTO public.challenge_attempts (code, player_id, player_name)
    VALUES (v_ch.code, v_user_id, public.challenge_display_name(v_name))
    RETURNING * INTO v_mine;
  END IF;

  RETURN jsonb_build_object(
    'attempt_id', v_mine.id,
    'is_creator', v_mine.is_creator,
    'answered', jsonb_array_length(v_mine.answers),
    'score', v_mine.score,
    'rival_score', CASE WHEN v_mine.is_creator THEN 0 ELSE (
      SELECT count(*) FROM public.challenge_attempts c
      CROSS JOIN LATERAL jsonb_array_elements(c.answers) WITH ORDINALITY AS a(val, ord)
      WHERE c.code = v_ch.code AND c.is_creator
        AND a.ord <= jsonb_array_length(v_mine.answers) AND (a.val->>'correct')::boolean
    ) END,
    'questions', v_ch.questions
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.answer_challenge(
  p_attempt_id uuid, p_question_index integer, p_selected_index integer
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_mine public.challenge_attempts;
  v_ch public.challenges;
  v_secret jsonb;
  v_answered integer;
  v_correct boolean;
  v_rival boolean;
BEGIN
  SELECT * INTO v_mine FROM public.challenge_attempts WHERE id = p_attempt_id FOR UPDATE;
  IF v_mine.id IS NULL OR (v_mine.player_id IS NOT NULL AND v_mine.player_id IS DISTINCT FROM auth.uid()) THEN
    RETURN jsonb_build_object('error', 'not_found');
  END IF;
  SELECT * INTO v_ch FROM public.challenges WHERE code = v_mine.code;

  v_answered := jsonb_array_length(v_mine.answers);
  IF p_question_index IS NULL OR p_question_index < 0 OR p_question_index > v_answered
     OR p_question_index >= jsonb_array_length(v_ch.secrets) THEN
    RETURN jsonb_build_object('error', 'bad_question');
  END IF;
  v_secret := v_ch.secrets->p_question_index;

  IF p_question_index < v_answered THEN
    -- Réponse renvoyée après une coupure de réseau : la première reste la bonne.
    v_correct := (v_mine.answers->p_question_index->>'correct')::boolean;
  ELSE
    v_correct := COALESCE(p_selected_index = (v_secret->>'correct_index')::integer, false);
    UPDATE public.challenge_attempts
    SET answers = answers || jsonb_build_array(jsonb_build_object('selected', p_selected_index, 'correct', v_correct)),
        score = score + v_correct::integer,
        finished_at = CASE WHEN v_answered + 1 >= jsonb_array_length(v_ch.secrets) THEN now() END
    WHERE id = v_mine.id
    RETURNING * INTO v_mine;
  END IF;

  IF NOT v_mine.is_creator THEN
    SELECT (answers->p_question_index->>'correct')::boolean INTO v_rival
    FROM public.challenge_attempts WHERE code = v_mine.code AND is_creator;
  END IF;

  RETURN jsonb_build_object(
    'is_correct', v_correct,
    'selected_index', (v_mine.answers->p_question_index->>'selected')::integer,
    'correct_index', (v_secret->>'correct_index')::integer,
    'explanation', v_secret->>'explanation',
    'rival_correct', v_rival,
    'score', v_mine.score,
    'finished', v_mine.finished_at IS NOT NULL
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- Droits
-- ---------------------------------------------------------------------------

REVOKE ALL ON FUNCTION
  public.challenge_display_name(text),
  public.find_challenge_attempt(text, uuid),
  public.create_challenge(text, text),
  public.get_challenge(text, uuid),
  public.start_challenge(text, text, uuid),
  public.answer_challenge(uuid, integer, integer)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.create_challenge(text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION
  public.get_challenge(text, uuid),
  public.start_challenge(text, text, uuid),
  public.answer_challenge(uuid, integer, integer)
TO anon, authenticated;

-- ---------------------------------------------------------------------------
-- Suivi du bouche-à-oreille (tableau de bord Supabase uniquement)
-- ---------------------------------------------------------------------------

CREATE OR REPLACE VIEW public.challenge_funnel WITH (security_invoker = true) AS
SELECT
  date_trunc('week', c.created_at)::date AS semaine,
  count(DISTINCT c.code) AS defis_crees,
  count(DISTINCT c.code) FILTER (WHERE a.is_creator AND a.finished_at IS NOT NULL) AS defis_prets_a_partager,
  count(a.id) FILTER (WHERE NOT a.is_creator) AS amis_venus,
  count(a.id) FILTER (WHERE NOT a.is_creator AND a.finished_at IS NOT NULL) AS amis_ayant_fini,
  count(a.id) FILTER (WHERE NOT a.is_creator AND a.player_id IS NOT NULL) AS amis_avec_compte
FROM public.challenges c
LEFT JOIN public.challenge_attempts a ON a.code = c.code
GROUP BY 1 ORDER BY 1 DESC;

REVOKE ALL ON public.challenge_funnel FROM PUBLIC, anon, authenticated;
