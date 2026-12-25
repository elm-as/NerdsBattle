-- 016 : salles de duel en lecture seule pour l'app.
--
-- Avant : un joueur connecté pouvait modifier sa salle directement par l'API
-- (host_score, guest_score, winner_id...) puis faire valider le duel et gagner de l'Elo.
-- Il pouvait aussi lire host_answers et guest_answers, donc savoir en direct quelles
-- réponses de l'adversaire étaient justes.
-- Après : seules les fonctions serveur écrivent, et l'app ne lit que les colonnes utiles.

DROP POLICY IF EXISTS "rooms: insert" ON public.game_rooms;
DROP POLICY IF EXISTS "rooms: update" ON public.game_rooms;
DROP POLICY IF EXISTS "rooms: delete" ON public.game_rooms;

REVOKE ALL ON public.game_rooms FROM anon, authenticated;
GRANT SELECT (
  id, mode, subject_id, level_id, status,
  host_id, host_name, host_elo, host_score,
  guest_id, guest_name, guest_elo, guest_score,
  winner_id, created_at, started_at, finished_at
) ON public.game_rooms TO authenticated;

-- Tables de l'ancienne app, plus utilisées. direct_challenges acceptait même des
-- lectures et des écritures sans compte.
REVOKE ALL ON public.direct_challenges, public.friend_challenges FROM anon, authenticated;

-- Permettait à un participant de retirer de nouvelles questions en plein duel.
-- L'app ne l'appelle pas : les questions sont tirées à la création de la salle.
REVOKE ALL ON FUNCTION public.setup_battle_room_questions(uuid, jsonb) FROM PUBLIC, anon, authenticated;
