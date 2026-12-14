-- Les questions d'un duel et leurs réponses viennent uniquement de public.courses.
-- Avant, si le serveur ne trouvait rien, il acceptait les questions envoyées par l'app,
-- ce qui permettait à un tricheur de choisir ses propres réponses.
-- p_questions est gardé pour ne pas casser les anciens clients, mais il est ignoré.
CREATE OR REPLACE FUNCTION public.setup_battle_room_questions(p_room_id uuid, p_questions jsonb DEFAULT '[]'::jsonb)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path = public
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_room RECORD;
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
  v_existing_questions := public.populate_room_questions_from_server(p_room_id, v_room.subject_id, v_room.level_id, 5);
  IF jsonb_array_length(v_existing_questions) = 0 THEN
    RAISE EXCEPTION 'Aucune question disponible pour cette matière';
  END IF;
  UPDATE public.game_rooms
  SET status = 'playing',
      started_at = COALESCE(started_at, now()),
      round_started_at = COALESCE(round_started_at, now())
  WHERE id = p_room_id;
  RETURN TRUE;
END;
$$;
