-- 002 : duel équitable (fin de partie, réponses hors délai) et amis (blocage, présence).
--
-- Corrige trois faiblesses de la migration 001 :
--   1. finish_battle_match pouvait être appelé par un joueur avant que l'autre ait fini :
--      le duel était alors clos avec un score adverse incomplet.
--      Désormais le serveur refuse de clore tant que les deux joueurs n'ont pas répondu à
--      toutes les questions, sauf si le temps maximal du duel est écoulé ou en cas de forfait.
--   2. submit_battle_answer acceptait une réponse sur une salle terminée ou annulée.
--   3. submit_battle_answer acceptait une réponse après le temps maximal du duel.
--
-- Temps maximal d'un duel : 25 s par question (15 s de réponse + 10 s de lecture de la
-- correction), plus 20 s de marge réseau.

CREATE OR REPLACE FUNCTION public.battle_deadline(p_room public.game_rooms)
RETURNS TIMESTAMPTZ
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT COALESCE(p_room.started_at, p_room.round_started_at, p_room.created_at)
         + make_interval(secs => GREATEST(1, COALESCE(jsonb_array_length(p_room.questions), 5)) * 25 + 20);
$$;

-- Garde appelée en tête des deux fonctions : renvoie NULL si la réponse est acceptable,
-- sinon un objet d'erreur à renvoyer tel quel.
CREATE OR REPLACE FUNCTION public.battle_answer_guard(p_room public.game_rooms)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
  IF p_room.status <> 'playing' OR COALESCE(p_room.results_committed, FALSE) THEN
    RETURN jsonb_build_object('error', 'Duel terminé', 'closed', true, 'is_correct', false, 'points', 0,
      'host_score', p_room.host_score, 'guest_score', p_room.guest_score);
  END IF;
  IF now() > public.battle_deadline(p_room) THEN
    RETURN jsonb_build_object('error', 'Temps du duel écoulé', 'late', true, 'is_correct', false, 'points', 0,
      'host_score', p_room.host_score, 'guest_score', p_room.guest_score);
  END IF;
  RETURN NULL;
END;
$$;

-- On renomme l'implémentation de 001 et on l'enveloppe : le calcul Elo et XP reste identique.
DO $$
BEGIN
  IF to_regprocedure('public.finish_battle_match_commit(uuid)') IS NULL THEN
    ALTER FUNCTION public.finish_battle_match(UUID) RENAME TO finish_battle_match_commit;
  END IF;
  IF to_regprocedure('public.submit_battle_answer_unchecked(uuid,integer,integer)') IS NULL THEN
    ALTER FUNCTION public.submit_battle_answer(UUID, INTEGER, INTEGER) RENAME TO submit_battle_answer_unchecked;
  END IF;
END $$;

-- Les versions internes ne doivent plus être appelables par le client.
REVOKE ALL ON FUNCTION public.finish_battle_match_commit(UUID) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.submit_battle_answer_unchecked(UUID, INTEGER, INTEGER) FROM PUBLIC, anon, authenticated;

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
  v_room public.game_rooms;
  v_guard JSONB;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;

  SELECT * INTO v_room FROM public.game_rooms WHERE id = p_room_id;
  IF v_room.id IS NULL THEN
    RETURN jsonb_build_object('error', 'Room introuvable', 'is_correct', false, 'points', 0);
  END IF;
  IF v_user_id <> v_room.host_id AND v_user_id IS DISTINCT FROM v_room.guest_id THEN
    RAISE EXCEPTION 'Utilisateur non participant à cette room';
  END IF;

  v_guard := public.battle_answer_guard(v_room);
  IF v_guard IS NOT NULL THEN
    RETURN v_guard;
  END IF;

  RETURN public.submit_battle_answer_unchecked(p_room_id, p_question_index, p_selected_index);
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
  v_room public.game_rooms;
  v_total INTEGER;
  v_host_done BOOLEAN;
  v_guest_done BOOLEAN;
  v_forced BOOLEAN := COALESCE(current_setting('app.force_finish', true), '') = 'true';
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentification requise';
  END IF;

  SELECT * INTO v_room FROM public.game_rooms WHERE id = p_room_id FOR UPDATE;
  IF v_room.id IS NULL THEN
    RAISE EXCEPTION 'Room introuvable';
  END IF;
  IF v_user_id <> v_room.host_id AND v_user_id IS DISTINCT FROM v_room.guest_id THEN
    RAISE EXCEPTION 'Accès refusé';
  END IF;

  IF NOT COALESCE(v_room.results_committed, FALSE) AND NOT v_forced THEN
    v_total := GREATEST(1, COALESCE(jsonb_array_length(v_room.questions), 5));
    v_host_done := (SELECT count(*) FROM jsonb_object_keys(COALESCE(v_room.host_answers, '{}'::jsonb))) >= v_total;
    v_guest_done := v_room.guest_id IS NOT NULL
      AND (SELECT count(*) FROM jsonb_object_keys(COALESCE(v_room.guest_answers, '{}'::jsonb))) >= v_total;

    IF NOT (v_host_done AND v_guest_done) AND now() <= public.battle_deadline(v_room) THEN
      -- Trop tôt : rien n'est enregistré, le client réessaie un peu plus tard.
      RETURN jsonb_build_object(
        'pending', true,
        'host_done', v_host_done,
        'guest_done', v_guest_done,
        'host_score', v_room.host_score,
        'guest_score', v_room.guest_score,
        'retry_after_ms', LEAST(5000, GREATEST(1000,
          (EXTRACT(EPOCH FROM (public.battle_deadline(v_room) - now())) * 1000)::INTEGER))
      );
    END IF;
  END IF;

  RETURN public.finish_battle_match_commit(p_room_id);
END;
$$;

-- Forfait : clôture immédiate autorisée (on contourne l'attente de l'adversaire).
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
  IF v_user_id <> v_room.host_id AND v_user_id IS DISTINCT FROM v_room.guest_id THEN
    RAISE EXCEPTION 'Non autorisé';
  END IF;

  IF v_room.status = 'waiting' THEN
    UPDATE public.game_rooms SET status = 'cancelled', updated_at = now() WHERE id = p_room_id;
    RETURN jsonb_build_object('cancelled', true, 'penalty', false);
  END IF;

  IF COALESCE(v_room.results_committed, FALSE) IS TRUE OR v_room.status <> 'playing' THEN
    RETURN jsonb_build_object('already_committed', true);
  END IF;

  IF v_user_id = v_room.host_id THEN
    UPDATE public.game_rooms SET host_score = 0, guest_score = GREATEST(guest_score, 1) WHERE id = p_room_id;
  ELSE
    UPDATE public.game_rooms SET guest_score = 0, host_score = GREATEST(host_score, 1) WHERE id = p_room_id;
  END IF;

  PERFORM set_config('app.force_finish', 'true', true);
  RETURN public.finish_battle_match_commit(p_room_id);
END;
$$;

GRANT EXECUTE ON FUNCTION public.submit_battle_answer(UUID, INTEGER, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION public.finish_battle_match(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.forfeit_battle_match(UUID) TO authenticated;
REVOKE ALL ON FUNCTION public.battle_answer_guard(public.game_rooms) FROM PUBLIC, anon, authenticated;

-- ─── Amis : qui a bloqué qui, et présence « en ligne » ────────────────────────

ALTER TABLE public.friendships ADD COLUMN IF NOT EXISTS blocked_by UUID REFERENCES auth.users(id) ON DELETE CASCADE;

CREATE OR REPLACE FUNCTION public.stamp_friendship_blocker()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.status = 'blocked' AND (TG_OP = 'INSERT' OR OLD.status IS DISTINCT FROM 'blocked') THEN
    NEW.blocked_by := auth.uid();
  ELSIF NEW.status <> 'blocked' THEN
    NEW.blocked_by := NULL;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS stamp_friendship_blocker ON public.friendships;
CREATE TRIGGER stamp_friendship_blocker
  BEFORE INSERT OR UPDATE ON public.friendships
  FOR EACH ROW EXECUTE FUNCTION public.stamp_friendship_blocker();

-- Un élève bloqué ne peut ni lever le blocage (suppression) ni le modifier.
DROP POLICY IF EXISTS "friendships: participant delete" ON public.friendships;
CREATE POLICY "friendships: participant delete"
  ON public.friendships FOR DELETE
  USING (
    (auth.uid() = user_id OR auth.uid() = friend_id)
    AND (status <> 'blocked' OR blocked_by IS NULL OR blocked_by = auth.uid())
  );

DROP POLICY IF EXISTS "friendships: recipient accept or decline" ON public.friendships;
CREATE POLICY "friendships: recipient accept or decline"
  ON public.friendships FOR UPDATE
  USING (
    (auth.uid() = friend_id OR auth.uid() = user_id)
    AND (status <> 'blocked' OR blocked_by IS NULL OR blocked_by = auth.uid())
  )
  WITH CHECK (
    (auth.uid() = friend_id AND status IN ('accepted', 'declined', 'blocked'))
    OR (auth.uid() = user_id AND status = 'blocked')
  );

ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS last_seen_at TIMESTAMPTZ;

CREATE OR REPLACE FUNCTION public.touch_last_seen()
RETURNS VOID
LANGUAGE sql
SECURITY DEFINER
SET search_path = public, auth
AS $$
  UPDATE public.profiles SET last_seen_at = now() WHERE id = auth.uid();
$$;

GRANT EXECUTE ON FUNCTION public.touch_last_seen() TO authenticated;

-- ─── Photos de profil : bucket public `avatars`, chaque élève n'écrit que dans son dossier ──

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('avatars', 'avatars', true, 1048576, ARRAY['image/jpeg', 'image/png', 'image/webp'])
ON CONFLICT (id) DO UPDATE
  SET public = true,
      file_size_limit = EXCLUDED.file_size_limit,
      allowed_mime_types = EXCLUDED.allowed_mime_types;

DROP POLICY IF EXISTS "avatars: public read" ON storage.objects;
CREATE POLICY "avatars: public read"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'avatars');

DROP POLICY IF EXISTS "avatars: own folder insert" ON storage.objects;
CREATE POLICY "avatars: own folder insert"
  ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'avatars' AND (storage.foldername(name))[1] = auth.uid()::TEXT);

DROP POLICY IF EXISTS "avatars: own folder update" ON storage.objects;
CREATE POLICY "avatars: own folder update"
  ON storage.objects FOR UPDATE TO authenticated
  USING (bucket_id = 'avatars' AND (storage.foldername(name))[1] = auth.uid()::TEXT);

DROP POLICY IF EXISTS "avatars: own folder delete" ON storage.objects;
CREATE POLICY "avatars: own folder delete"
  ON storage.objects FOR DELETE TO authenticated
  USING (bucket_id = 'avatars' AND (storage.foldername(name))[1] = auth.uid()::TEXT);
