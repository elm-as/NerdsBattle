-- 007 : fermer les fonctions de l'ancienne app Flutter.
--
-- Aucune n'est utilisée par l'app web. Deux posaient problème :
--   - validate_battle_answer faisait confiance au temps restant envoyé par l'appareil ;
--   - get_quiz_questions renvoyait des questions de cours sans passer par les protections
--     de get_public_course_questions.
-- Les autres (salons entre amis, validation de réponse, statistiques) sont remplacées par
-- les fonctions de 001 à 006. Elles restent en base, utilisables par le service_role.

REVOKE ALL ON FUNCTION public.validate_battle_answer(uuid, text, integer, text, integer) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.get_quiz_questions(text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.validate_answer(text, text, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.create_friend_battle_room(text, text, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.join_friend_battle_room(text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.get_user_stats(uuid) FROM PUBLIC, anon, authenticated;
