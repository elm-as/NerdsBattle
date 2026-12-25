# Migrations Supabase — NerdsBattle Mobile

Ce dossier versionne les migrations SQL de sécurité, anti-triche, matchmaking et RLS pour le backend partagé NerdsBattle.

## Migrations

| Fichier | Contenu |
| --- | --- |
| `001_security_and_anticheat_hardening.sql` | duel classé arbitré par le serveur, protection des colonnes sensibles du profil |
| `002_duel_fairness_and_friends.sql` | fin de duel équitable, blocage entre amis, présence, photos de profil |
| `003_daily_missions.sql` | missions du jour tirées, suivies et récompensées par le serveur |
| `004_lock_down_rpc.sql` | fonctions admin et compteurs fermés à l'API, XP par matière en écriture serveur seulement |
| `005_search_path_and_leaderboard_view.sql` | chemin de recherche fixe sur toutes les fonctions, vue `leaderboard` lue avec les droits du lecteur |
| `006_solo_xp_and_daily_chest.sql` | XP d'entraînement plafonnée (20 parties par jour, 20 s entre deux), coffre du jour à 75 XP fixes après 3 parties |
| `007_close_flutter_functions.sql` | fonctions de l'ancienne app Flutter fermées à l'API |
| `015_challenge_links.sql` | défi par lien, jouable sans compte ; suivi hebdomadaire dans la vue `challenge_funnel` |
| `016_lock_game_rooms.sql` | salles de duel en lecture seule pour l'app : un joueur ne peut plus écrire son score |
| `017_server_quiz_and_fair_matchmaking.sql` | quiz corrigés par le serveur, choix mélangés, duel classé entre élèves de la même classe et série, au plus près de l'Elo |
| `018_close_course_answers.sql` | bonnes réponses illisibles par l'API ; à appliquer après la mise en ligne du site qui utilise la 017 |

Depuis 004, une nouvelle fonction n'est plus appelable par l'app par défaut : chaque migration doit faire `GRANT EXECUTE ... TO authenticated` pour les fonctions que l'app utilise.

## Déploiement sur le projet Supabase distant

1. Vérifier le lien vers le projet (`npx supabase link --project-ref <project_ref>`).
2. Appliquer la migration :
   ```bash
   npx supabase db push
   ```
   Ou copier-coller le contenu de [`migrations/001_security_and_anticheat_hardening.sql`](migrations/001_security_and_anticheat_hardening.sql) dans **Supabase Dashboard → SQL Editor**.

## Dépannage : erreur `FATAL: 28P01: password authentication failed for user "postgres"`

Ce message dans le **SQL Editor** Supabase (ou lors d'un `db push`) signifie que le proxy SQL Studio / Supavisor n'est plus synchronisé avec le mot de passe Postgres (fréquent juste après réactivation d'un projet en pause, création récente ou changement de mot de passe contenant des caractères spéciaux) :

1. Vérifier dans **Project Settings → General** que le projet est bien actif (**Active**, non en pause).
2. Aller dans **Project Settings → Database → Database Password**, cliquer **Reset database password** et définir un mot de passe **uniquement alphanumérique** (lettres et chiffres, sans `@`, `#`, `?`, `&`, `/`).
3. Attendre **1 à 2 minutes** puis recharger la page du **SQL Editor** avant de relancer le script.
4. En alternative CLI (connexion directe port `5432`, hors pooler) :
   ```bash
   npx supabase link --project-ref <project_ref> -p "<NOUVEAU_MOT_DE_PASSE>"
   npx supabase db push
   ```

## Paiement du pass (SasPay)

Deux fonctions Edge : `premium-checkout` (crée la commande, prix fixé à 2 500 XOF côté serveur)
et `saspay-webhook` (vérifie la signature HMAC et active le pass via `mark_premium_order_paid`).

Secrets à renseigner dans Supabase (Edge Functions > Secrets) :
- `SASPAY_SECRET_KEY` : clé secrète de l'API SasPay ;
- `SASPAY_WEBHOOK_SECRET` : secret du webhook, donné par SasPay à l'enregistrement de l'URL ;
- `APP_URL` : adresse publique de l'app, seule destination de retour autorisée après paiement.

URL du webhook à déclarer chez SasPay : `https://<projet>.supabase.co/functions/v1/saspay-webhook`.
