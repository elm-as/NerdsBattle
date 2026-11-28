-- =============================================================================
-- NERDSBATTLE — MIGRATION 001 : SÉCURITÉ, ANTI-TRICHE, MATCHMAKING & RLS
-- =============================================================================
-- Remédiation P0 (Audit SEC-01 à SEC-10) :
--   1. Protection des colonnes sensibles de `profiles` contre les updates client
--   2. Durcissement RLS sur `friendships`, `level_upgrade_requests`, `courses`,
--      `generated_questions` et `quiz_history`
--   3. Matchmaking serveur atomique (`create_or_join_ranked_room`)
--   4. Validation serveur chronométrée & anti-doublon (`submit_battle_answer`)
--   5. Calcul Elo / XP / Victoires atomique côté serveur (`finish_battle_match`
--      & `forfeit_battle_match`) + RPC `submit_solo_quiz` & `claim_daily_chest`
--   6. Agrégation serveur du classement des lycées (`get_top_schools`)
-- =============================================================================

-- ─── 1. COLONNES & TABLES COMPLÉMENTAIRES IDEMPOTENTES ──────────────────────

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS is_premium BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS retention_data JSONB NOT NULL DEFAULT '{}'::jsonb,
  ADD COLUMN IF NOT EXISTS is_banned BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS ban_reason TEXT,
  ADD COLUMN IF NOT EXISTS is_admin BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS suspicious_flags_count INTEGER NOT NULL DEFAULT 0;

ALTER TABLE public.game_rooms
  ADD COLUMN IF NOT EXISTS host_answers JSONB NOT NULL DEFAULT '{}'::jsonb,
  ADD COLUMN IF NOT EXISTS guest_answers JSONB NOT NULL DEFAULT '{}'::jsonb,
  ADD COLUMN IF NOT EXISTS round_started_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS results_committed BOOLEAN NOT NULL DEFAULT FALSE;

CREATE TABLE IF NOT EXISTS public.level_upgrade_requests (
  id             TEXT PRIMARY KEY,
  user_id        UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  current_level  TEXT NOT NULL,
  target_level   TEXT NOT NULL,
  document_name  TEXT NOT NULL,
  school_name    TEXT NOT NULL,
  annual_average NUMERIC(4, 2) NOT NULL CHECK (annual_average >= 0 AND annual_average <= 20),
  status         TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  submitted_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  reviewed_at    TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_level_upgrade_requests_user
  ON public.level_upgrade_requests(user_id, status);

-- Garantit l'index unique sur `subject_xp(user_id, subject_id)` avant les RPC `ON CONFLICT`
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_index i
    JOIN pg_class c ON c.oid = i.indrelid
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public'
      AND c.relname = 'subject_xp'
      AND i.indisunique
      AND pg_get_indexdef(i.indexrelid) ILIKE '%(user_id, subject_id)%'
  ) THEN
    WITH ranked AS (
      SELECT
        id,
        SUM(xp) OVER (PARTITION BY user_id, subject_id) AS merged_xp,
        ROW_NUMBER() OVER (PARTITION BY user_id, subject_id ORDER BY updated_at DESC, id) AS rn
      FROM public.subject_xp
    ),
    updated AS (
      UPDATE public.subject_xp s
      SET xp = r.merged_xp, updated_at = now()
      FROM ranked r
      WHERE s.id = r.id AND r.rn = 1
      RETURNING s.id
    )
    DELETE FROM public.subject_xp s
    USING ranked r
    WHERE s.id = r.id
      AND r.rn > 1
      AND NOT EXISTS (SELECT 1 FROM updated u WHERE u.id = s.id);

    CREATE UNIQUE INDEX IF NOT EXISTS idx_subject_xp_user_subject_unique
      ON public.subject_xp (user_id, subject_id);
  END IF;
END
$$;

-- Verrouille `game_room_secrets` : aucune lecture/écriture directe depuis `anon` ou `authenticated`
ALTER TABLE public.game_room_secrets ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.game_room_secrets FROM anon, authenticated;

-- ─── 2. PROTECTION DES COLONNES SENSIBLES DE `profiles` (SEC-02, SEC-05) ─────

CREATE OR REPLACE FUNCTION public.protect_sensitive_profile_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_trusted TEXT := current_setting('app.trusted_rpc', true);
  v_jwt_role TEXT := COALESCE(current_setting('request.jwt.claim.role', true), '');
BEGIN
  -- Autorise les mises à jour issues de RPC SECURITY DEFINER certifiées ou du service_role
  IF v_trusted = 'true'
     OR v_jwt_role = 'service_role'
     OR current_user IN ('postgres', 'supabase_admin', 'supabase_auth_admin') THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    IF COALESCE(NEW.elo, 400) <> 400
       OR COALESCE(NEW.total_xp, 0) <> 0
       OR COALESCE(NEW.wins, 0) <> 0
       OR COALESCE(NEW.losses, 0) <> 0
       OR COALESCE(NEW.win_streak, 0) <> 0
       OR COALESCE(NEW.is_premium, false) IS TRUE
       OR COALESCE(NEW.is_admin, false) IS TRUE
       OR COALESCE(NEW.is_banned, false) IS TRUE THEN
      RAISE EXCEPTION 'Modification directe de champs protégés interdite à la création.';
    END IF;
    RETURN NEW;
  END IF;

  IF TG_OP = 'UPDATE' THEN
    IF NEW.elo IS DISTINCT FROM OLD.elo
       OR NEW.elo_rank IS DISTINCT FROM OLD.elo_rank
       OR NEW.elo_division IS DISTINCT FROM OLD.elo_division
       OR NEW.wins IS DISTINCT FROM OLD.wins
       OR NEW.losses IS DISTINCT FROM OLD.losses
       OR NEW.win_streak IS DISTINCT FROM OLD.win_streak
       OR NEW.total_xp IS DISTINCT FROM OLD.total_xp
       OR NEW.streak_count IS DISTINCT FROM OLD.streak_count
       OR NEW.streak_last IS DISTINCT FROM OLD.streak_last
       OR NEW.is_premium IS DISTINCT FROM OLD.is_premium
       OR NEW.is_admin IS DISTINCT FROM OLD.is_admin
       OR NEW.is_banned IS DISTINCT FROM OLD.is_banned
       OR NEW.ban_reason IS DISTINCT FROM OLD.ban_reason
       OR NEW.suspicious_flags_count IS DISTINCT FROM OLD.suspicious_flags_count THEN
      RAISE EXCEPTION 'Les statistiques compétitives, le rang Elo, le statut Premium et la modération ne peuvent être modifiés que par le serveur.';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_protect_sensitive_profile_columns ON public.profiles;
CREATE TRIGGER trg_protect_sensitive_profile_columns
  BEFORE INSERT OR UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.protect_sensitive_profile_columns();

-- ─── 3. DURCISSEMENT RLS (SEC-01, SEC-03, SEC-09) ────────────────────────────

-- 3.1 Friendships : seul le destinataire (friend_id) peut accepter/refuser ; interdiction de s'auto-accepter
ALTER TABLE public.friendships ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "friendships: participant update" ON public.friendships;
DROP POLICY IF EXISTS "friendships: user insert" ON public.friendships;
DROP POLICY IF EXISTS "friendships: participant delete" ON public.friendships;

CREATE POLICY "friendships: sender insert"
  ON public.friendships FOR INSERT
  WITH CHECK (
    auth.uid() = user_id
    AND user_id <> friend_id
    AND status = 'pending'
  );

CREATE POLICY "friendships: recipient accept or decline"
  ON public.friendships FOR UPDATE
  USING (auth.uid() = friend_id OR auth.uid() = user_id)
  WITH CHECK (
    (auth.uid() = friend_id AND status IN ('accepted', 'declined', 'blocked'))
    OR (auth.uid() = user_id AND status = 'blocked')
  );

CREATE POLICY "friendships: participant delete"
  ON public.friendships FOR DELETE
  USING (auth.uid() = user_id OR auth.uid() = friend_id);

-- 3.2 Level Upgrade Requests : l'élève ne soumet qu'au statut 'pending' et ne s'auto-valide jamais
ALTER TABLE public.level_upgrade_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "level_upgrade: own read" ON public.level_upgrade_requests;
DROP POLICY IF EXISTS "level_upgrade: own insert pending" ON public.level_upgrade_requests;

CREATE POLICY "level_upgrade: own read"
  ON public.level_upgrade_requests FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "level_upgrade: own insert pending"
  ON public.level_upgrade_requests FOR INSERT
  WITH CHECK (auth.uid() = user_id AND status = 'pending');

-- 3.3 Courses : supprimer la policy d'écriture publique ouverte (SEC-09)
ALTER TABLE public.courses ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "courses: public write" ON public.courses;
DROP POLICY IF EXISTS "courses: admin manage" ON public.courses;

CREATE POLICY "courses: admin manage"
  ON public.courses FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid() AND p.is_admin IS TRUE
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid() AND p.is_admin IS TRUE
    )
  );

-- 3.4 Quiz History : empêcher l'insertion de parties fabriquées hors RPC serveur
CREATE OR REPLACE FUNCTION public.guard_quiz_history_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_trusted TEXT := current_setting('app.trusted_rpc', true);
  v_jwt_role TEXT := COALESCE(current_setting('request.jwt.claim.role', true), '');
BEGIN
  IF v_trusted = 'true'
     OR v_jwt_role = 'service_role'
     OR current_user IN ('postgres', 'supabase_admin', 'supabase_auth_admin') THEN
    RETURN NEW;
  END IF;
  RAISE EXCEPTION 'Utilisez la RPC serveur submit_solo_quiz ou finish_battle_match pour enregistrer une partie.';
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_quiz_history_insert ON public.quiz_history;
CREATE TRIGGER trg_guard_quiz_history_insert
  BEFORE INSERT ON public.quiz_history
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_quiz_history_insert();

-- ─── 4. SÉLECTION SERVEUR DE QUESTIONS SANS RÉPONSES (SEC-01, SEC-04) ────────

-- Normalise une option/réponse issue de courses.questions (index entier ou texte) vers l'index entier
CREATE OR REPLACE FUNCTION public.resolve_question_correct_index(p_question JSONB)
RETURNS INTEGER
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
  v_type TEXT := lower(COALESCE(p_question->>'type', 'mcq'));
  v_raw TEXT := COALESCE(p_question->>'answer', '');
  v_options JSONB := COALESCE(p_question->'options', '[]'::jsonb);
  v_idx INTEGER;
  v_opt TEXT;
BEGIN
  IF v_type = 'truefalse' THEN
    IF lower(trim(v_raw)) IN ('true', 'vrai', '0') THEN
      RETURN 0;
    END IF;
    RETURN 1;
  END IF;

  IF trim(v_raw) ~ '^[0-9]+$' THEN
    v_idx := trim(v_raw)::INTEGER;
    IF v_idx >= 0 AND v_idx < jsonb_array_length(v_options) THEN
      RETURN v_idx;
    END IF;
  END IF;

  FOR v_idx IN 0 .. GREATEST(0, jsonb_array_length(v_options) - 1) LOOP
    v_opt := lower(trim(COALESCE(v_options->>v_idx, '')));
    IF v_opt = lower(trim(v_raw)) THEN
      RETURN v_idx;
    END IF;
  END LOOP;

  RETURN 0;
END;
$$;

-- Sélectionne côté serveur N questions sanitizées (sans `answer`) et prépare les secrets de room
CREATE OR REPLACE FUNCTION public.populate_room_questions_from_server(
  p_room_id UUID,
  p_subject_id TEXT DEFAULT NULL,
  p_level_id TEXT DEFAULT NULL,
  p_limit INTEGER DEFAULT 5
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_base_level TEXT := split_part(lower(COALESCE(trim(p_level_id), '')), '-', 1);
  v_subject TEXT := CASE
    WHEN p_subject_id IS NULL OR trim(p_subject_id) IN ('', 'tous') THEN NULL
    ELSE lower(trim(p_subject_id))
  END;
  v_sanitized JSONB := '[]'::jsonb;
  v_secrets JSONB := '[]'::jsonb;
  v_row RECORD;
  v_idx INTEGER := 0;
  v_qid TEXT;
  v_type TEXT;
  v_options JSONB;
  v_correct_index INTEGER;
BEGIN
  FOR v_row IN
    SELECT
      c.id AS course_id,
      c.subject_id,
      c.level_id,
      q.val AS q
    FROM public.courses c
    CROSS JOIN LATERAL jsonb_array_elements(COALESCE(c.questions, '[]'::jsonb)) AS q(val)
    WHERE (v_subject IS NULL OR lower(c.subject_id) = v_subject)
      AND (v_base_level = '' OR lower(split_part(c.level_id, '-', 1)) = v_base_level)
      AND lower(COALESCE(q.val->>'type', 'mcq')) IN ('mcq', 'truefalse')
      AND COALESCE(trim(q.val->>'prompt'), '') <> ''
    ORDER BY random()
    LIMIT GREATEST(1, LEAST(10, COALESCE(p_limit, 5)))
  LOOP
    v_qid := COALESCE(NULLIF(v_row.q->>'id', ''), v_row.course_id || '_' || v_idx::TEXT);
    v_type := lower(COALESCE(v_row.q->>'type', 'mcq'));
    v_options := CASE
      WHEN v_type = 'truefalse' THEN '["Vrai","Faux"]'::jsonb
      ELSE COALESCE(v_row.q->'options', '[]'::jsonb)
    END;
    v_correct_index := public.resolve_question_correct_index(v_row.q);

    v_sanitized := v_sanitized || jsonb_build_object(
      'id', v_qid,
      'subject', v_row.subject_id,
      'prompt', v_row.q->>'prompt',
      'options', v_options,
      'type', v_type,
      'course_id', v_row.course_id
    );

    v_secrets := v_secrets || jsonb_build_object(
      'id', v_qid,
      'index', v_idx,
      'correct_index', v_correct_index,
      'answer', v_row.q->>'answer',
      'explanation', COALESCE(v_row.q->>'explanation', '')
    );
    v_idx := v_idx + 1;
  END LOOP;

  IF jsonb_array_length(v_secrets) > 0 THEN
    INSERT INTO public.game_room_secrets (room_id, answers)
    VALUES (p_room_id, v_secrets)
    ON CONFLICT (room_id) DO UPDATE SET answers = EXCLUDED.answers;

    UPDATE public.game_rooms
    SET questions = v_sanitized,
        round_started_at = COALESCE(round_started_at, now())
    WHERE id = p_room_id;
  END IF;

  RETURN v_sanitized;
END;
$$;

-- Restreint setup_battle_room_questions aux seuls participants de la room
CREATE OR REPLACE FUNCTION public.setup_battle_room_questions(
  p_room_id UUID,
  p_questions JSONB DEFAULT '[]'::jsonb
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_room RECORD;
  v_sanitized JSONB := '[]'::jsonb;
  v_secrets JSONB := '[]'::jsonb;
  v_q JSONB;
  v_qid TEXT;
  v_idx INTEGER := 0;
  v_existing_questions JSONB;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;

  SELECT * INTO v_room FROM public.game_rooms WHERE id = p_room_id FOR UPDATE;
  IF v_room.id IS NULL THEN
    RAISE EXCEPTION 'Room introuvable';
  END IF;

  IF v_user_id <> v_room.host_id AND v_user_id <> v_room.guest_id THEN
    RAISE EXCEPTION 'Non autorisé pour cette room';
  END IF;

  -- Priorité absolue à la sélection côté serveur depuis public.courses
  v_existing_questions := public.populate_room_questions_from_server(
    p_room_id,
    v_room.subject_id,
    v_room.level_id,
    5
  );

  IF jsonb_array_length(v_existing_questions) > 0 THEN
    UPDATE public.game_rooms
    SET status = 'playing',
        started_at = COALESCE(started_at, now()),
        round_started_at = COALESCE(round_started_at, now())
    WHERE id = p_room_id;
    RETURN TRUE;
  END IF;

  -- Fallback uniquement si aucune question SQL en base pour ce filtre
  FOR v_q IN SELECT value FROM jsonb_array_elements(COALESCE(p_questions, '[]'::jsonb)) LOOP
    v_qid := COALESCE(v_q->>'id', gen_random_uuid()::TEXT);
    v_sanitized := v_sanitized || jsonb_build_object(
      'id', v_qid,
      'prompt', COALESCE(v_q->>'prompt', v_q->>'question', ''),
      'options', COALESCE(v_q->'options', '[]'::jsonb),
      'type', COALESCE(v_q->>'type', 'mcq'),
      'subject', v_q->>'subject'
    );
    v_secrets := v_secrets || jsonb_build_object(
      'id', v_qid,
      'index', v_idx,
      'correct_index', public.resolve_question_correct_index(v_q),
      'answer', COALESCE(v_q->>'answer', v_q->>'correct_index'),
      'explanation', COALESCE(v_q->>'explanation', '')
    );
    v_idx := v_idx + 1;
  END LOOP;

  INSERT INTO public.game_room_secrets (room_id, answers)
  VALUES (p_room_id, v_secrets)
  ON CONFLICT (room_id) DO UPDATE SET answers = EXCLUDED.answers;

  UPDATE public.game_rooms
  SET questions = v_sanitized,
      status = 'playing',
      started_at = COALESCE(started_at, now()),
      round_started_at = COALESCE(round_started_at, now())
  WHERE id = p_room_id;

  RETURN TRUE;
END;
$$;

-- Matchmaking atomique côté serveur : évite le salon partagé unique et les collisions (SEC-04)
CREATE OR REPLACE FUNCTION public.create_or_join_ranked_room(
  p_subject_id TEXT DEFAULT NULL,
  p_level_id TEXT DEFAULT 'terminale-d',
  p_mode TEXT DEFAULT '1v1'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_profile RECORD;
  v_room RECORD;
  v_norm_subject TEXT := CASE
    WHEN p_subject_id IS NULL OR trim(p_subject_id) IN ('', 'tous') THEN NULL
    ELSE lower(trim(p_subject_id))
  END;
  v_questions JSONB := '[]'::jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise pour le matchmaking.';
  END IF;

  SELECT * INTO v_profile FROM public.profiles WHERE id = v_user_id;
  IF COALESCE(v_profile.is_banned, FALSE) IS TRUE THEN
    RAISE EXCEPTION 'Compte suspendu par la modération.';
  END IF;

  -- Clôture les salles en attente obsolètes (> 2 minutes) sans DELETE (évite FK 23503)
  UPDATE public.game_rooms
  SET status = 'cancelled', updated_at = now()
  WHERE status = 'waiting'
    AND created_at < now() - interval '2 minutes';

  -- Annule une éventuelle ancienne salle waiting du même joueur
  UPDATE public.game_rooms
  SET status = 'cancelled', updated_at = now()
  WHERE host_id = v_user_id
    AND status = 'waiting';

  -- Recherche atomique d'une salle ouverte compatible avec SKIP LOCKED
  SELECT * INTO v_room
  FROM public.game_rooms
  WHERE status = 'waiting'
    AND guest_id IS NULL
    AND host_id <> v_user_id
    AND mode = COALESCE(p_mode, '1v1')
    AND (v_norm_subject IS NULL OR subject_id IS NULL OR lower(subject_id) = v_norm_subject)
  ORDER BY created_at ASC
  FOR UPDATE SKIP LOCKED
  LIMIT 1;

  IF v_room.id IS NOT NULL THEN
    UPDATE public.game_rooms
    SET guest_id = v_user_id,
        guest_name = COALESCE(v_profile.name, 'Joueur'),
        guest_avatar = v_profile.avatar_url,
        guest_avatar_seed = v_profile.avatar_seed,
        guest_elo = COALESCE(v_profile.elo, 400),
        guest_xp = COALESCE(v_profile.total_xp, 0),
        status = 'playing',
        started_at = COALESCE(started_at, now()),
        round_started_at = now()
    WHERE id = v_room.id
    RETURNING * INTO v_room;

    IF v_room.questions IS NULL OR jsonb_array_length(v_room.questions) = 0 THEN
      v_questions := public.populate_room_questions_from_server(
        v_room.id,
        COALESCE(v_room.subject_id, v_norm_subject),
        COALESCE(v_room.level_id, p_level_id),
        5
      );
    ELSE
      v_questions := v_room.questions;
    END IF;

    RETURN jsonb_build_object(
      'room_id', v_room.id,
      'role', 'guest',
      'status', 'playing',
      'opponent_id', v_room.host_id,
      'opponent_name', COALESCE(v_room.host_name, 'Adversaire'),
      'opponent_elo', COALESCE(v_room.host_elo, 400),
      'questions', v_questions
    );
  END IF;

  INSERT INTO public.game_rooms (
    mode, subject_id, level_id, status,
    host_id, host_name, host_avatar, host_avatar_seed, host_elo, host_xp
  )
  VALUES (
    COALESCE(p_mode, '1v1'),
    v_norm_subject,
    COALESCE(NULLIF(trim(p_level_id), ''), COALESCE(v_profile.level_id, 'terminale-d')),
    'waiting',
    v_user_id,
    COALESCE(v_profile.name, 'Joueur'),
    v_profile.avatar_url,
    v_profile.avatar_seed,
    COALESCE(v_profile.elo, 400),
    COALESCE(v_profile.total_xp, 0)
  )
  RETURNING * INTO v_room;

  v_questions := public.populate_room_questions_from_server(
    v_room.id,
    v_norm_subject,
    v_room.level_id,
    5
  );

  RETURN jsonb_build_object(
    'room_id', v_room.id,
    'role', 'host',
    'status', 'waiting',
    'questions', v_questions
  );
END;
$$;

-- ─── 5. VALIDATION AUTORITAIRE CHRONOMÉTRÉE SERVEUR (SEC-01, SEC-06) ──────────

CREATE OR REPLACE FUNCTION public.submit_battle_answer(
  p_room_id UUID,
  p_question_index INTEGER,
  p_selected_index INTEGER
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_room RECORD;
  v_secrets JSONB;
  v_q_secret JSONB;
  v_is_host BOOLEAN;
  v_user_answers JSONB;
  v_key TEXT := p_question_index::TEXT;
  v_correct_index INTEGER;
  v_is_correct BOOLEAN := FALSE;
  v_points INTEGER := 0;
  v_elapsed_sec DOUBLE PRECISION;
  v_time_left INTEGER;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;

  SELECT * INTO v_room FROM public.game_rooms WHERE id = p_room_id FOR UPDATE;
  IF v_room.id IS NULL THEN
    RETURN jsonb_build_object('error', 'Room introuvable', 'is_correct', false, 'points', 0);
  END IF;

  v_is_host := (v_user_id = v_room.host_id);
  IF NOT v_is_host AND v_user_id <> v_room.guest_id THEN
    RAISE EXCEPTION 'Utilisateur non participant à cette room';
  END IF;

  v_user_answers := CASE WHEN v_is_host THEN COALESCE(v_room.host_answers, '{}'::jsonb)
                         ELSE COALESCE(v_room.guest_answers, '{}'::jsonb) END;

  -- Protection anti-rejeu / anti-doublon par index de question (SEC-06)
  IF v_user_answers ? v_key THEN
    RETURN jsonb_build_object(
      'error', 'Réponse déjà enregistrée pour cette question',
      'duplicate', true,
      'is_correct', false,
      'points', 0,
      'host_score', v_room.host_score,
      'guest_score', v_room.guest_score
    );
  END IF;

  SELECT answers INTO v_secrets FROM public.game_room_secrets WHERE room_id = p_room_id;
  IF v_secrets IS NULL OR p_question_index < 0 OR p_question_index >= jsonb_array_length(v_secrets) THEN
    RETURN jsonb_build_object('error', 'Question introuvable', 'is_correct', false, 'points', 0);
  END IF;

  v_q_secret := v_secrets->p_question_index;
  v_correct_index := COALESCE((v_q_secret->>'correct_index')::INTEGER, 0);
  v_is_correct := (p_selected_index = v_correct_index);

  -- Calcul du temps restant basé sur l'horloge PostgreSQL, jamais sur le client
  v_elapsed_sec := EXTRACT(EPOCH FROM (now() - COALESCE(v_room.round_started_at, v_room.started_at, v_room.created_at)));
  v_time_left := GREATEST(0, LEAST(15, FLOOR(15 - GREATEST(0, v_elapsed_sec - (p_question_index * 2)))));

  IF v_is_correct THEN
    v_points := 1;
  END IF;

  v_user_answers := jsonb_set(
    v_user_answers,
    ARRAY[v_key],
    jsonb_build_object(
      'selected', p_selected_index,
      'correct', v_is_correct,
      'answered_at', now()
    )
  );

  IF v_is_host THEN
    UPDATE public.game_rooms
    SET host_score = host_score + v_points,
        host_answers = v_user_answers
    WHERE id = p_room_id
    RETURNING * INTO v_room;
  ELSE
    UPDATE public.game_rooms
    SET guest_score = guest_score + v_points,
        guest_answers = v_user_answers
    WHERE id = p_room_id
    RETURNING * INTO v_room;
  END IF;

  RETURN jsonb_build_object(
    'is_correct', v_is_correct,
    'correct_index', v_correct_index,
    'explanation', COALESCE(v_q_secret->>'explanation', ''),
    'points', v_points,
    'server_time_left', v_time_left,
    'host_score', v_room.host_score,
    'guest_score', v_room.guest_score
  );
END;
$$;

-- Lecture publique des questions d'entraînement sans révéler la bonne réponse (SEC-01)
CREATE OR REPLACE FUNCTION public.get_public_course_questions(
  p_subject_id TEXT DEFAULT NULL,
  p_level_id TEXT DEFAULT NULL,
  p_course_slug TEXT DEFAULT NULL,
  p_limit INTEGER DEFAULT 5
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_base_level TEXT := split_part(lower(COALESCE(trim(p_level_id), '')), '-', 1);
  v_subject TEXT := CASE
    WHEN p_subject_id IS NULL OR trim(p_subject_id) IN ('', 'tous') THEN NULL
    ELSE lower(trim(p_subject_id))
  END;
  v_result JSONB := '[]'::jsonb;
  v_row RECORD;
  v_type TEXT;
BEGIN
  FOR v_row IN
    SELECT
      c.id AS course_id,
      c.subject_id,
      q.val AS q,
      q.ord::INTEGER - 1 AS question_index
    FROM public.courses c
    CROSS JOIN LATERAL jsonb_array_elements(COALESCE(c.questions, '[]'::jsonb)) WITH ORDINALITY AS q(val, ord)
    WHERE (p_course_slug IS NULL OR trim(p_course_slug) = '' OR c.slug = trim(p_course_slug) OR c.id = trim(p_course_slug))
      AND (v_subject IS NULL OR lower(c.subject_id) = v_subject)
      AND (v_base_level = '' OR lower(split_part(c.level_id, '-', 1)) = v_base_level)
      AND lower(COALESCE(q.val->>'type', 'mcq')) IN ('mcq', 'truefalse')
      AND COALESCE(trim(q.val->>'prompt'), '') <> ''
    ORDER BY CASE WHEN p_course_slug IS NOT NULL AND trim(p_course_slug) <> '' THEN q.ord ELSE random() END
    LIMIT GREATEST(1, LEAST(20, COALESCE(p_limit, 5)))
  LOOP
    v_type := lower(COALESCE(v_row.q->>'type', 'mcq'));
    v_result := v_result || jsonb_build_object(
      'id', COALESCE(NULLIF(v_row.q->>'id', ''), v_row.course_id || '_' || v_row.question_index::TEXT),
      'course_id', v_row.course_id,
      'question_index', v_row.question_index,
      'subject', v_row.subject_id,
      'prompt', v_row.q->>'prompt',
      'options', CASE
        WHEN v_type = 'truefalse' THEN '["Vrai","Faux"]'::jsonb
        ELSE COALESCE(v_row.q->'options', '[]'::jsonb)
      END
    );
  END LOOP;

  RETURN v_result;
END;
$$;

-- ─── 6. FINALISATION ATOMIQUE ELO/XP/STATS & FORFAIT (SEC-02, SEC-06, SEC-07) ─

CREATE OR REPLACE FUNCTION public.compute_elo_delta(
  p_player_elo INTEGER,
  p_opponent_elo INTEGER,
  p_actual_score DOUBLE PRECISION
)
RETURNS INTEGER
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
  v_k INTEGER;
  v_diff INTEGER;
  v_expected DOUBLE PRECISION;
  v_delta INTEGER;
BEGIN
  IF p_player_elo < 1200 THEN v_k := 40;
  ELSIF p_player_elo < 1500 THEN v_k := 32;
  ELSIF p_player_elo < 1800 THEN v_k := 24;
  ELSIF p_player_elo < 2100 THEN v_k := 16;
  ELSE v_k := 10;
  END IF;

  v_diff := GREATEST(-400, LEAST(400, p_opponent_elo - p_player_elo));
  v_expected := 1.0 / (1.0 + power(10.0, v_diff / 400.0));
  v_delta := ROUND(v_k * (p_actual_score - v_expected))::INTEGER;

  IF p_actual_score = 1.0 THEN
    v_delta := GREATEST(CASE WHEN p_player_elo < 1500 THEN 3 WHEN p_player_elo < 1800 THEN 2 ELSE 1 END, v_delta);
  ELSIF p_actual_score = 0.0 THEN
    v_delta := LEAST(-2, v_delta);
  END IF;

  RETURN GREATEST(-36, LEAST(36, v_delta));
END;
$$;

CREATE OR REPLACE FUNCTION public.resolve_elo_rank(p_elo INTEGER)
RETURNS TEXT
LANGUAGE plpgsql
IMMUTABLE
AS $$
BEGIN
  IF p_elo < 1200 THEN RETURN 'bronze';
  ELSIF p_elo < 1500 THEN RETURN 'silver';
  ELSIF p_elo < 1800 THEN RETURN 'gold';
  ELSIF p_elo < 2100 THEN RETURN 'platinum';
  ELSIF p_elo < 2400 THEN RETURN 'diamond';
  ELSE RETURN 'legend';
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.resolve_elo_division(p_elo INTEGER)
RETURNS TEXT
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
  v_sub INTEGER;
BEGIN
  IF p_elo >= 2400 THEN RETURN '';
  END IF;
  v_sub := LEAST(2399, GREATEST(0, COALESCE(p_elo, 400))) % 300;
  IF v_sub < 100 THEN RETURN 'III';
  ELSIF v_sub < 200 THEN RETURN 'II';
  ELSE RETURN 'I';
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.finish_battle_match(p_room_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_room RECORD;
  v_host RECORD;
  v_guest RECORD;
  v_is_ranked BOOLEAN;
  v_host_actual DOUBLE PRECISION;
  v_guest_actual DOUBLE PRECISION;
  v_host_delta INTEGER := 0;
  v_guest_delta INTEGER := 0;
  v_host_new_elo INTEGER;
  v_guest_new_elo INTEGER;
  v_host_xp INTEGER;
  v_guest_xp INTEGER;
  v_total_q INTEGER;
  v_winner_id UUID;
  v_subject TEXT;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;

  SELECT * INTO v_room FROM public.game_rooms WHERE id = p_room_id FOR UPDATE;
  IF v_room.id IS NULL THEN
    RAISE EXCEPTION 'Room introuvable';
  END IF;
  IF v_user_id <> v_room.host_id AND v_user_id <> v_room.guest_id THEN
    RAISE EXCEPTION 'Accès refusé';
  END IF;

  -- Idempotence stricte : empêche tout double crédit
  IF COALESCE(v_room.results_committed, FALSE) IS TRUE THEN
    RETURN jsonb_build_object(
      'already_committed', true,
      'winner_id', v_room.winner_id,
      'host_score', v_room.host_score,
      'guest_score', v_room.guest_score
    );
  END IF;

  PERFORM set_config('app.trusted_rpc', 'true', true);

  v_is_ranked := (v_room.mode IN ('1v1', '2v2', 'blitz'));
  v_subject := COALESCE(NULLIF(v_room.subject_id, ''), 'maths');
  v_total_q := GREATEST(1, COALESCE(jsonb_array_length(v_room.questions), 5));

  IF v_room.host_score > v_room.guest_score THEN
    v_winner_id := v_room.host_id;
    v_host_actual := 1.0;
    v_guest_actual := 0.0;
  ELSIF v_room.guest_score > v_room.host_score THEN
    v_winner_id := v_room.guest_id;
    v_host_actual := 0.0;
    v_guest_actual := 1.0;
  ELSE
    v_winner_id := NULL;
    v_host_actual := 0.5;
    v_guest_actual := 0.5;
  END IF;

  SELECT * INTO v_host FROM public.profiles WHERE id = v_room.host_id;
  v_host_xp := v_room.host_score * 20 + CASE WHEN v_host_actual = 1.0 THEN 50 ELSE 10 END;

  IF v_room.guest_id IS NOT NULL THEN
    SELECT * INTO v_guest FROM public.profiles WHERE id = v_room.guest_id;
  END IF;

  IF v_is_ranked AND v_guest.id IS NOT NULL THEN
    v_host_delta := public.compute_elo_delta(COALESCE(v_host.elo, 400), COALESCE(v_guest.elo, 400), v_host_actual);
    v_guest_delta := public.compute_elo_delta(COALESCE(v_guest.elo, 400), COALESCE(v_host.elo, 400), v_guest_actual);
  END IF;

  v_host_new_elo := GREATEST(200, COALESCE(v_host.elo, 400) + v_host_delta);

  UPDATE public.profiles
  SET elo = v_host_new_elo,
      elo_rank = public.resolve_elo_rank(v_host_new_elo),
      elo_division = public.resolve_elo_division(v_host_new_elo),
      wins = COALESCE(wins, 0) + CASE WHEN v_host_actual = 1.0 THEN 1 ELSE 0 END,
      losses = COALESCE(losses, 0) + CASE WHEN v_host_actual = 0.0 THEN 1 ELSE 0 END,
      win_streak = CASE WHEN v_host_actual = 1.0 THEN COALESCE(win_streak, 0) + 1 ELSE 0 END,
      total_xp = LEAST(9999999, COALESCE(total_xp, 0) + v_host_xp),
      updated_at = now()
  WHERE id = v_host.id;

  INSERT INTO public.quiz_history (user_id, course_id, subject_id, level_id, mode, ranked, score, accuracy, correct, total, elo_change, new_elo)
  VALUES (
    v_host.id, p_room_id::TEXT, v_subject, COALESCE(v_host.level_id, v_room.level_id),
    '1v1', v_is_ranked, v_room.host_score,
    LEAST(1.0, GREATEST(0.0, v_room.host_score::REAL / v_total_q)),
    v_room.host_score, v_total_q, v_host_delta, v_host_new_elo
  );

  INSERT INTO public.subject_xp (user_id, subject_id, xp)
  VALUES (v_host.id, v_subject, v_host_xp)
  ON CONFLICT (user_id, subject_id) DO UPDATE SET xp = public.subject_xp.xp + v_host_xp, updated_at = now();

  IF v_guest.id IS NOT NULL THEN
    v_guest_xp := v_room.guest_score * 20 + CASE WHEN v_guest_actual = 1.0 THEN 50 ELSE 10 END;
    v_guest_new_elo := GREATEST(200, COALESCE(v_guest.elo, 400) + v_guest_delta);

    UPDATE public.profiles
    SET elo = v_guest_new_elo,
        elo_rank = public.resolve_elo_rank(v_guest_new_elo),
        elo_division = public.resolve_elo_division(v_guest_new_elo),
        wins = COALESCE(wins, 0) + CASE WHEN v_guest_actual = 1.0 THEN 1 ELSE 0 END,
        losses = COALESCE(losses, 0) + CASE WHEN v_guest_actual = 0.0 THEN 1 ELSE 0 END,
        win_streak = CASE WHEN v_guest_actual = 1.0 THEN COALESCE(win_streak, 0) + 1 ELSE 0 END,
        total_xp = LEAST(9999999, COALESCE(total_xp, 0) + v_guest_xp),
        updated_at = now()
    WHERE id = v_guest.id;

    INSERT INTO public.quiz_history (user_id, course_id, subject_id, level_id, mode, ranked, score, accuracy, correct, total, elo_change, new_elo)
    VALUES (
      v_guest.id, p_room_id::TEXT, v_subject, COALESCE(v_guest.level_id, v_room.level_id),
      '1v1', v_is_ranked, v_room.guest_score,
      LEAST(1.0, GREATEST(0.0, v_room.guest_score::REAL / v_total_q)),
      v_room.guest_score, v_total_q, v_guest_delta, v_guest_new_elo
    );

    INSERT INTO public.subject_xp (user_id, subject_id, xp)
    VALUES (v_guest.id, v_subject, v_guest_xp)
    ON CONFLICT (user_id, subject_id) DO UPDATE SET xp = public.subject_xp.xp + v_guest_xp, updated_at = now();
  END IF;

  UPDATE public.game_rooms
  SET status = 'finished',
      finished_at = now(),
      winner_id = v_winner_id,
      results_committed = TRUE
  WHERE id = p_room_id;

  RETURN jsonb_build_object(
    'already_committed', false,
    'winner_id', v_winner_id,
    'host_score', v_room.host_score,
    'guest_score', v_room.guest_score,
    'host_elo_delta', v_host_delta,
    'guest_elo_delta', v_guest_delta
  );
END;
$$;

-- Forfait explicite en cas d'abandon volontaire pendant un duel actif (SEC-07)
CREATE OR REPLACE FUNCTION public.forfeit_battle_match(p_room_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_room RECORD;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;

  SELECT * INTO v_room FROM public.game_rooms WHERE id = p_room_id FOR UPDATE;
  IF v_room.id IS NULL THEN
    RETURN jsonb_build_object('cancelled', true);
  END IF;

  IF v_user_id <> v_room.host_id AND v_user_id <> v_room.guest_id THEN
    RAISE EXCEPTION 'Non autorisé';
  END IF;

  IF v_room.status = 'waiting' THEN
    UPDATE public.game_rooms
    SET status = 'cancelled', updated_at = now()
    WHERE id = p_room_id;
    RETURN jsonb_build_object('cancelled', true, 'penalty', false);
  END IF;

  IF COALESCE(v_room.results_committed, FALSE) IS TRUE THEN
    RETURN jsonb_build_object('already_committed', true);
  END IF;

  -- Attribue un score forfaitaire à l'adversaire puis finalise atomiquement
  IF v_user_id = v_room.host_id THEN
    UPDATE public.game_rooms
    SET host_score = 0,
        guest_score = GREATEST(guest_score, 1)
    WHERE id = p_room_id;
  ELSE
    UPDATE public.game_rooms
    SET guest_score = 0,
        host_score = GREATEST(host_score, 1)
    WHERE id = p_room_id;
  END IF;

  RETURN public.finish_battle_match(p_room_id);
END;
$$;

-- ─── 7. QUIZ SOLO, COFFRE QUOTIDIEN & CLASSEMENT LYCÉES SERVEUR (SEC-10) ──────

CREATE OR REPLACE FUNCTION public.submit_solo_quiz_result(
  p_course_id TEXT,
  p_subject_id TEXT,
  p_correct INTEGER,
  p_total INTEGER
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_profile RECORD;
  v_safe_total INTEGER := GREATEST(1, LEAST(20, COALESCE(p_total, 5)));
  v_safe_correct INTEGER := GREATEST(0, LEAST(v_safe_total, COALESCE(p_correct, 0)));
  v_xp INTEGER;
  v_subject TEXT := COALESCE(NULLIF(trim(p_subject_id), ''), 'maths');
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;

  PERFORM set_config('app.trusted_rpc', 'true', true);
  SELECT * INTO v_profile FROM public.profiles WHERE id = v_user_id;

  v_xp := v_safe_correct * 20 + 10;

  UPDATE public.profiles
  SET total_xp = LEAST(9999999, COALESCE(total_xp, 0) + v_xp),
      updated_at = now()
  WHERE id = v_user_id;

  INSERT INTO public.quiz_history (user_id, course_id, subject_id, level_id, mode, ranked, score, accuracy, correct, total, elo_change, new_elo)
  VALUES (
    v_user_id,
    COALESCE(NULLIF(trim(p_course_id), ''), 'solo_drill'),
    v_subject,
    COALESCE(v_profile.level_id, 'terminale-d'),
    'solo',
    FALSE,
    v_safe_correct,
    v_safe_correct::REAL / v_safe_total,
    v_safe_correct,
    v_safe_total,
    0,
    COALESCE(v_profile.elo, 400)
  );

  INSERT INTO public.subject_xp (user_id, subject_id, xp)
  VALUES (v_user_id, v_subject, v_xp)
  ON CONFLICT (user_id, subject_id) DO UPDATE SET xp = public.subject_xp.xp + v_xp, updated_at = now();

  RETURN jsonb_build_object('xp_gained', v_xp, 'correct', v_safe_correct);
END;
$$;

CREATE OR REPLACE FUNCTION public.claim_daily_chest_xp(p_bonus_xp INTEGER DEFAULT 35)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_safe_xp INTEGER := GREATEST(0, LEAST(100, COALESCE(p_bonus_xp, 35)));
  v_today TEXT := to_char((now() AT TIME ZONE 'UTC')::DATE, 'YYYY-MM-DD');
  v_profile RECORD;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;

  SELECT * INTO v_profile FROM public.profiles WHERE id = v_user_id FOR UPDATE;
  IF (v_profile.retention_data->>'lastChestDate') = v_today THEN
    RETURN jsonb_build_object('claimed', false, 'reason', 'Coffre déjà réclamé aujourd''hui');
  END IF;

  PERFORM set_config('app.trusted_rpc', 'true', true);

  UPDATE public.profiles
  SET total_xp = LEAST(9999999, COALESCE(total_xp, 0) + v_safe_xp),
      retention_data = jsonb_set(COALESCE(retention_data, '{}'::jsonb), '{lastChestDate}', to_jsonb(v_today)),
      updated_at = now()
  WHERE id = v_user_id;

  RETURN jsonb_build_object('claimed', true, 'xp_awarded', v_safe_xp);
END;
$$;

CREATE OR REPLACE FUNCTION public.get_top_schools(p_limit INTEGER DEFAULT 50)
RETURNS TABLE (
  school_name TEXT,
  city TEXT,
  total_points BIGINT,
  active_students BIGINT
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    trim(p.school_name) AS school_name,
    max(trim(p.city)) AS city,
    SUM((COALESCE(p.wins, 0) * 3 + COALESCE(p.losses, 0)))::BIGINT AS total_points,
    COUNT(DISTINCT p.id)::BIGINT AS active_students
  FROM public.profiles p
  WHERE p.school_name IS NOT NULL AND trim(p.school_name) <> ''
  GROUP BY trim(p.school_name)
  ORDER BY total_points DESC, active_students DESC
  LIMIT GREATEST(1, LEAST(100, COALESCE(p_limit, 50)));
$$;

-- Validation côté serveur d'une réponse Solo pour un quiz de cours (SEC-01)
CREATE OR REPLACE FUNCTION public.validate_course_question_answer(
  p_course_id TEXT,
  p_question_index INTEGER,
  p_selected_index INTEGER
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_questions JSONB;
  v_q JSONB;
  v_correct_index INTEGER;
  v_is_correct BOOLEAN := FALSE;
BEGIN
  SELECT questions INTO v_questions FROM public.courses WHERE id = p_course_id;
  IF v_questions IS NULL OR p_question_index < 0 OR p_question_index >= jsonb_array_length(v_questions) THEN
    RETURN jsonb_build_object('is_correct', false, 'correct_index', 0, 'explanation', '');
  END IF;

  v_q := v_questions->p_question_index;
  v_correct_index := public.resolve_question_correct_index(v_q);
  v_is_correct := (p_selected_index = v_correct_index);

  RETURN jsonb_build_object(
    'is_correct', v_is_correct,
    'correct_index', v_correct_index,
    'explanation', COALESCE(v_q->>'explanation', '')
  );
END;
$$;

-- ─── 8. PERMISSIONS D'EXÉCUTION DES RPCs ─────────────────────────────────────

GRANT EXECUTE ON FUNCTION public.create_or_join_ranked_room(TEXT, TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_battle_answer(UUID, INTEGER, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_public_course_questions(TEXT, TEXT, TEXT, INTEGER) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.validate_course_question_answer(TEXT, INTEGER, INTEGER) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.finish_battle_match(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.forfeit_battle_match(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_solo_quiz_result(TEXT, TEXT, INTEGER, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.claim_daily_chest_xp(INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_top_schools(INTEGER) TO anon, authenticated;
