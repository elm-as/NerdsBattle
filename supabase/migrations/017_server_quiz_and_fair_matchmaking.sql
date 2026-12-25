-- 017 : quiz arbitrés par le serveur, choix mélangés, duels entre élèves de la même classe.
--
-- Avant : l'app téléchargeait toutes les questions avec leurs réponses, pour l'entraînement
-- et le duel contre Delaty. Les choix gardaient l'ordre de la base (bonne réponse en 2e
-- position dans 47 % des cas), et un élève de 6e pouvait affronter un Terminale.
-- Après : chaque partie est tirée et corrigée ici, les choix sont mélangés à chaque tirage,
-- et un duel classé n'oppose que des élèves de la même classe et de la même série.
--
-- Cette migration n'enlève rien : l'ancienne version de l'app continue de marcher.
-- La 018 ferme la lecture des réponses, une fois la nouvelle version en ligne.

-- ---------------------------------------------------------------------------
-- Mélange des choix
-- ---------------------------------------------------------------------------

/**
 * Ordre d'affichage des choix, par exemple [2,0,3,1].
 * L'ordre d'origine est gardé pour « Vrai / Faux » et quand l'explication cite un choix par
 * sa place (« l'option B », « la réponse 2 ») ou qu'un choix en cite d'autres (« A et B »).
 */
CREATE OR REPLACE FUNCTION public.question_option_order(p_question jsonb)
RETURNS jsonb LANGUAGE sql VOLATILE SET search_path = public
AS $$
  WITH options AS (
    SELECT o.val, o.ord::integer - 1 AS i
    FROM jsonb_array_elements_text(
      CASE WHEN lower(COALESCE(p_question->>'type', 'mcq')) = 'truefalse' THEN '["Vrai","Faux"]'::jsonb
           ELSE COALESCE(p_question->'options', '[]'::jsonb) END
    ) WITH ORDINALITY AS o(val, ord)
  ), fixed AS (
    SELECT lower(COALESCE(p_question->>'type', 'mcq')) = 'truefalse'
        OR COALESCE(p_question->>'explanation', '')
             ~* '\m(options?|réponses?|propositions?|choix|answers?|choices?)\s+(correcte\s+)?(est\s+)?(la\s+)?["''«(]?\s*([A-E]|[0-4])\M'
        OR EXISTS (SELECT 1 FROM options WHERE val ~ '^\s*[A-D]\s+(et|ou|and|or)\s+[A-D]\s*\.?\s*$') AS yes
  )
  SELECT COALESCE(
    jsonb_agg(options.i ORDER BY CASE WHEN fixed.yes THEN options.i::double precision ELSE random() END),
    '[]'::jsonb
  )
  FROM options, fixed;
$$;

/** Question prête à envoyer : choix dans l'ordre donné, et place de la bonne réponse. */
CREATE OR REPLACE FUNCTION public.arrange_question(p_question jsonb, p_order jsonb)
RETURNS jsonb LANGUAGE sql STABLE SET search_path = public
AS $$
  SELECT jsonb_build_object(
    'options', jsonb_agg(
      CASE WHEN lower(COALESCE(p_question->>'type', 'mcq')) = 'truefalse'
           THEN '["Vrai","Faux"]'::jsonb->(o.val)::integer
           ELSE p_question->'options'->(o.val)::integer END
      ORDER BY o.ord),
    'correct_index', max(CASE WHEN o.val::integer = public.resolve_question_correct_index(p_question)
                              THEN o.ord::integer - 1 END)
  )
  FROM jsonb_array_elements_text(p_order) WITH ORDINALITY AS o(val, ord);
$$;

/** Tire au hasard des questions jouables, avec leurs choix déjà mélangés. */
CREATE OR REPLACE FUNCTION public.draw_questions(
  p_subject text, p_level text, p_course_id text, p_limit integer
)
RETURNS TABLE(n bigint, course_id text, subject_id text, chapter text, ord integer, question jsonb, opt_order jsonb)
LANGUAGE sql VOLATILE SET search_path = public
AS $$
  WITH picked AS MATERIALIZED (
    SELECT c.id AS course_id, c.subject_id, c.title, q.ord::integer AS ord, q.val
    FROM public.courses c
    CROSS JOIN LATERAL jsonb_array_elements(COALESCE(c.questions, '[]'::jsonb)) WITH ORDINALITY AS q(val, ord)
    WHERE (p_course_id IS NULL OR c.id = p_course_id)
      AND (p_course_id IS NOT NULL OR (
        (p_subject IS NULL OR lower(c.subject_id) = p_subject)
        AND (p_level = '' OR lower(split_part(c.level_id, '-', 1)) = p_level)))
      AND lower(COALESCE(q.val->>'type', 'mcq')) IN ('mcq', 'truefalse')
      AND trim(COALESCE(q.val->>'prompt', '')) <> ''
    ORDER BY random()
    LIMIT p_limit
  )
  SELECT row_number() OVER (), p.course_id, p.subject_id, p.title, p.ord, p.val, public.question_option_order(p.val)
  FROM picked p;
$$;

-- ---------------------------------------------------------------------------
-- Entraînement et duel contre Delaty
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.quiz_sessions (
  -- L'identifiant sert de jeton à l'élève sans compte.
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid REFERENCES auth.users (id) ON DELETE CASCADE,
  subject_id text NOT NULL,
  course_id text,
  -- Seulement des renvois vers les cours : [{course_id, ord, order, correct_index}]
  items jsonb NOT NULL,
  answers jsonb NOT NULL DEFAULT '[]'::jsonb,
  score integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now(),
  finished_at timestamptz
);

CREATE INDEX IF NOT EXISTS quiz_sessions_created_idx ON public.quiz_sessions (created_at);
CREATE INDEX IF NOT EXISTS quiz_sessions_user_idx ON public.quiz_sessions (user_id, created_at DESC);
ALTER TABLE public.quiz_sessions ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.quiz_sessions FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.start_quiz(
  p_subject_id text, p_level_id text, p_course_id text DEFAULT NULL
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_subject text := NULLIF(lower(trim(COALESCE(p_subject_id, ''))), '');
  v_level text := split_part(lower(trim(COALESCE(p_level_id, ''))), '-', 1);
  v_course text := NULLIF(trim(COALESCE(p_course_id, '')), '');
  v_questions jsonb;
  v_items jsonb;
  v_id uuid;
BEGIN
  -- Une partie dure environ une minute : ces limites ne gênent pas un élève qui joue.
  IF v_user_id IS NOT NULL THEN
    IF (SELECT count(*) FROM public.quiz_sessions
        WHERE user_id = v_user_id AND created_at > now() - interval '1 hour') >= 80 THEN
      RETURN jsonb_build_object('error', 'too_many');
    END IF;
  ELSIF (SELECT count(*) FROM public.quiz_sessions
         WHERE user_id IS NULL AND created_at > now() - interval '10 minutes') >= 3000 THEN
    -- Sans compte, la limite est commune : une adresse IP est souvent partagée par tout un lycée.
    RETURN jsonb_build_object('error', 'too_many');
  END IF;

  -- Ménage au passage.
  DELETE FROM public.quiz_sessions WHERE id IN (
    SELECT id FROM public.quiz_sessions WHERE created_at < now() - interval '2 days' LIMIT 200
  );

  SELECT
    jsonb_agg(jsonb_build_object(
      'id', d.course_id || '_' || d.ord,
      'subject', d.subject_id,
      'course_id', d.course_id,
      'chapter', d.chapter,
      'prompt', d.question->>'prompt',
      'options', a.val->'options'
    ) ORDER BY d.n),
    jsonb_agg(jsonb_build_object(
      'course_id', d.course_id, 'ord', d.ord, 'correct_index', a.val->'correct_index'
    ) ORDER BY d.n)
  INTO v_questions, v_items
  FROM public.draw_questions(v_subject, v_level, v_course, 5) d
  CROSS JOIN LATERAL (SELECT public.arrange_question(d.question, d.opt_order) AS val) a;

  IF v_questions IS NULL THEN
    RETURN jsonb_build_object('error', 'no_questions');
  END IF;

  INSERT INTO public.quiz_sessions (user_id, subject_id, course_id, items)
  VALUES (v_user_id, COALESCE(v_questions->0->>'subject', v_subject, 'maths'), v_course, v_items)
  RETURNING id INTO v_id;

  RETURN jsonb_build_object('session_id', v_id, 'questions', v_questions);
END;
$$;

CREATE OR REPLACE FUNCTION public.answer_quiz(
  p_session_id uuid, p_question_index integer, p_selected_index integer
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_quiz public.quiz_sessions;
  v_item jsonb;
  v_answered integer;
  v_total integer;
  v_correct boolean;
  v_reward jsonb;
BEGIN
  SELECT * INTO v_quiz FROM public.quiz_sessions WHERE id = p_session_id FOR UPDATE;
  IF v_quiz.id IS NULL OR (v_quiz.user_id IS NOT NULL AND v_quiz.user_id IS DISTINCT FROM auth.uid()) THEN
    RETURN jsonb_build_object('error', 'not_found');
  END IF;

  v_answered := jsonb_array_length(v_quiz.answers);
  v_total := jsonb_array_length(v_quiz.items);
  IF p_question_index IS NULL OR p_question_index < 0 OR p_question_index > v_answered
     OR p_question_index >= v_total THEN
    RETURN jsonb_build_object('error', 'bad_question');
  END IF;
  v_item := v_quiz.items->p_question_index;

  IF p_question_index < v_answered THEN
    -- Réponse renvoyée après une coupure de réseau : la première reste la bonne.
    v_correct := (v_quiz.answers->p_question_index->>'correct')::boolean;
  ELSE
    v_correct := COALESCE(p_selected_index = (v_item->>'correct_index')::integer, false);
    UPDATE public.quiz_sessions
    SET answers = answers || jsonb_build_array(jsonb_build_object('selected', p_selected_index, 'correct', v_correct)),
        score = score + v_correct::integer,
        finished_at = CASE WHEN v_answered + 1 >= v_total THEN now() END
    WHERE id = v_quiz.id
    RETURNING * INTO v_quiz;

    -- Partie finie avec un compte : l'XP est calculée sur le score vérifié ici.
    IF v_quiz.finished_at IS NOT NULL AND v_quiz.user_id IS NOT NULL THEN
      v_reward := public.submit_solo_quiz_result(
        COALESCE(v_quiz.course_id, 'solo_drill'), v_quiz.subject_id, v_quiz.score, v_total);
    END IF;
  END IF;

  RETURN jsonb_build_object(
    'is_correct', v_correct,
    'selected_index', (v_quiz.answers->p_question_index->>'selected')::integer,
    'correct_index', (v_item->>'correct_index')::integer,
    'explanation', COALESCE((
      SELECT c.questions->((v_item->>'ord')::integer - 1)->>'explanation'
      FROM public.courses c WHERE c.id = v_item->>'course_id'), ''),
    'score', v_quiz.score,
    'finished', v_quiz.finished_at IS NOT NULL,
    'reward', v_reward
  );
END;
$$;

-- ---------------------------------------------------------------------------
-- Défi par lien : mêmes règles qu'en 015, choix mélangés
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

  SELECT
    jsonb_agg(jsonb_build_object(
      'id', d.course_id || '_' || d.ord,
      'subject', d.subject_id,
      'course_id', d.course_id,
      'chapter', d.chapter,
      'prompt', d.question->>'prompt',
      'options', a.val->'options'
    ) ORDER BY d.n),
    jsonb_agg(jsonb_build_object(
      'correct_index', a.val->'correct_index',
      'explanation', COALESCE(d.question->>'explanation', '')
    ) ORDER BY d.n)
  INTO v_questions, v_secrets
  FROM public.draw_questions(v_subject, v_level, NULL, 5) d
  CROSS JOIN LATERAL (SELECT public.arrange_question(d.question, d.opt_order) AS val) a;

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

/** Défi fini avec un compte : XP d'entraînement, calculée sur le score vérifié par le serveur. */
CREATE OR REPLACE FUNCTION public.reward_finished_challenge()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
BEGIN
  IF NEW.player_id = auth.uid() THEN
    PERFORM public.submit_solo_quiz_result(
      'defi', (SELECT subject_id FROM public.challenges WHERE code = NEW.code),
      NEW.score, jsonb_array_length(NEW.answers));
  END IF;
  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS reward_finished_challenge ON public.challenge_attempts;
CREATE TRIGGER reward_finished_challenge
  AFTER UPDATE OF finished_at ON public.challenge_attempts
  FOR EACH ROW WHEN (OLD.finished_at IS NULL AND NEW.finished_at IS NOT NULL AND NEW.player_id IS NOT NULL)
  EXECUTE FUNCTION public.reward_finished_challenge();

-- ---------------------------------------------------------------------------
-- Duel classé : questions mélangées, adversaire de la même classe et série
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.populate_room_questions_from_server(
  p_room_id uuid, p_subject_id text DEFAULT NULL, p_level_id text DEFAULT NULL, p_limit integer DEFAULT 5
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, auth
AS $$
DECLARE
  v_subject text := NULLIF(NULLIF(lower(trim(COALESCE(p_subject_id, ''))), ''), 'tous');
  v_level text := split_part(lower(trim(COALESCE(p_level_id, ''))), '-', 1);
  v_questions jsonb;
  v_secrets jsonb;
BEGIN
  -- Le chapitre reste caché : le connaître permettrait de chercher la réponse dans un quiz.
  SELECT
    jsonb_agg(jsonb_build_object(
      'id', 'q' || d.n,
      'subject', d.subject_id,
      'prompt', d.question->>'prompt',
      'options', a.val->'options',
      'type', lower(COALESCE(d.question->>'type', 'mcq'))
    ) ORDER BY d.n),
    jsonb_agg(jsonb_build_object(
      'id', d.course_id || '_' || d.ord,
      'index', d.n - 1,
      'correct_index', a.val->'correct_index',
      'explanation', COALESCE(d.question->>'explanation', '')
    ) ORDER BY d.n)
  INTO v_questions, v_secrets
  FROM public.draw_questions(v_subject, v_level, NULL, GREATEST(1, LEAST(10, COALESCE(p_limit, 5)))) d
  CROSS JOIN LATERAL (SELECT public.arrange_question(d.question, d.opt_order) AS val) a;

  IF v_questions IS NULL THEN
    RETURN '[]'::jsonb;
  END IF;

  INSERT INTO public.game_room_secrets (room_id, answers) VALUES (p_room_id, v_secrets)
  ON CONFLICT (room_id) DO UPDATE SET answers = EXCLUDED.answers;
  UPDATE public.game_rooms
  SET questions = v_questions, round_started_at = COALESCE(round_started_at, now())
  WHERE id = p_room_id;

  RETURN v_questions;
END;
$$;

CREATE OR REPLACE FUNCTION public.create_or_join_ranked_room(
  p_subject_id text DEFAULT NULL, p_level_id text DEFAULT 'terminale-d', p_mode text DEFAULT '1v1'
)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, auth
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_profile public.profiles;
  v_room public.game_rooms;
  v_subject text := NULLIF(NULLIF(lower(trim(COALESCE(p_subject_id, ''))), ''), 'tous');
  v_mode text := COALESCE(p_mode, '1v1');
  v_level text;
  v_elo integer;
  v_questions jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise pour le matchmaking.';
  END IF;
  SELECT * INTO v_profile FROM public.profiles WHERE id = v_user_id;
  IF v_profile.id IS NULL THEN
    RAISE EXCEPTION 'Profil introuvable';
  END IF;
  IF COALESCE(v_profile.is_banned, false) THEN
    RAISE EXCEPTION 'Compte suspendu par la modération.';
  END IF;

  -- La classe enregistrée sur le compte fait foi, pas celle envoyée par l'app.
  v_level := lower(trim(COALESCE(NULLIF(trim(v_profile.level_id), ''), NULLIF(trim(p_level_id), ''), 'terminale-d')));
  v_elo := COALESCE(v_profile.elo, 400);

  -- Deux élèves qui cherchent au même instant passent l'un après l'autre : sans ce verrou,
  -- chacun ouvrait sa salle sans voir l'autre.
  PERFORM pg_advisory_xact_lock(hashtextextended('ranked:' || v_mode || ':' || v_level || ':' || COALESCE(v_subject, '*'), 0));

  UPDATE public.game_rooms SET status = 'cancelled', updated_at = now()
  WHERE status = 'waiting' AND (host_id = v_user_id OR created_at < now() - interval '2 minutes');

  -- L'app qui a ouvert la salle attend 15 s puis abandonne : au-delà de 14 s, personne n'entre,
  -- sinon l'abandon compterait comme un forfait.
  SELECT * INTO v_room
  FROM public.game_rooms
  WHERE status = 'waiting'
    AND guest_id IS NULL
    AND host_id <> v_user_id
    AND mode = v_mode
    AND lower(level_id) = v_level
    AND lower(subject_id) IS NOT DISTINCT FROM v_subject
    AND created_at > now() - interval '14 seconds'
    AND jsonb_array_length(COALESCE(questions, '[]'::jsonb)) > 0
  ORDER BY abs(COALESCE(host_elo, 400) - v_elo), created_at
  FOR UPDATE SKIP LOCKED
  LIMIT 1;

  IF v_room.id IS NOT NULL THEN
    UPDATE public.game_rooms
    SET guest_id = v_user_id,
        guest_name = COALESCE(v_profile.name, 'Joueur'),
        guest_avatar = v_profile.avatar_url,
        guest_avatar_seed = v_profile.avatar_seed,
        guest_elo = v_elo,
        guest_xp = COALESCE(v_profile.total_xp, 0),
        status = 'playing',
        started_at = now(),
        round_started_at = now()
    WHERE id = v_room.id
    RETURNING * INTO v_room;

    RETURN jsonb_build_object(
      'room_id', v_room.id, 'role', 'guest', 'status', 'playing',
      'opponent_id', v_room.host_id,
      'opponent_name', COALESCE(v_room.host_name, 'Adversaire'),
      'opponent_elo', COALESCE(v_room.host_elo, 400),
      'questions', v_room.questions
    );
  END IF;

  INSERT INTO public.game_rooms (
    mode, subject_id, level_id, status, host_id, host_name, host_avatar, host_avatar_seed, host_elo, host_xp
  ) VALUES (
    v_mode, v_subject, v_level, 'waiting', v_user_id, COALESCE(v_profile.name, 'Joueur'),
    v_profile.avatar_url, v_profile.avatar_seed, v_elo, COALESCE(v_profile.total_xp, 0)
  ) RETURNING * INTO v_room;
  v_questions := public.populate_room_questions_from_server(v_room.id, v_subject, v_level, 5);

  RETURN jsonb_build_object('room_id', v_room.id, 'role', 'host', 'status', 'waiting', 'questions', v_questions);
END;
$$;

CREATE INDEX IF NOT EXISTS game_rooms_waiting_idx
  ON public.game_rooms (level_id, subject_id, created_at) WHERE status = 'waiting';

-- ---------------------------------------------------------------------------
-- Droits
-- ---------------------------------------------------------------------------

REVOKE ALL ON FUNCTION
  public.question_option_order(jsonb),
  public.arrange_question(jsonb, jsonb),
  public.draw_questions(text, text, text, integer),
  public.populate_room_questions_from_server(uuid, text, text, integer),
  public.reward_finished_challenge(),
  public.start_quiz(text, text, text),
  public.answer_quiz(uuid, integer, integer),
  public.create_challenge(text, text),
  public.create_or_join_ranked_room(text, text, text)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION
  public.start_quiz(text, text, text),
  public.answer_quiz(uuid, integer, integer)
TO anon, authenticated;
GRANT EXECUTE ON FUNCTION
  public.create_challenge(text, text),
  public.create_or_join_ranked_room(text, text, text)
TO authenticated;
