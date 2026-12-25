# Promotion de NerdsBattle : plan jusqu'au BAC 2027

Point de départ (25 décembre 2026) : 942 cours, 10 802 questions, 3 comptes, aucun duel terminé entre deux élèves. Le contenu est prêt. Il manque des élèves, et surtout une raison d'en amener un autre.

Dates à viser (presse ivoirienne, à confirmer auprès de la DECO) : écrits du BAC du 14 au 18 juin 2027, écrits du BEPC du 5 au 9 juillet 2027.

## La règle

Un lycée plein vaut mieux que cent lycées avec un élève. Les classements, la ligue et les duels ne vivent que si les élèves se connaissent. On remplit une classe, puis son lycée, puis le lycée d'à côté.

## Étape 1 : du 26 décembre au 10 janvier, se préparer

- [ ] Mettre en ligne le défi par lien (migrations 015 et 016, puis le site).
- [ ] Compte Play Console personnel créé après le 13 novembre 2023 : Google exige 12 testeurs inscrits pendant 14 jours de suite avant la publication. Prendre 20 élèves ou proches, pour garder de la marge.
- [ ] Régler le pass sans publicité dans l'app Android (voir « Risques »).
- [ ] Choisir 2 ou 3 lycées où tu connais quelqu'un : ancien lycée, petit frère, professeur, délégué.

## Étape 2 : du 11 janvier au 14 février, une classe à la fois

- Un ambassadeur par classe (délégué ou bon élève). Son rôle : lancer un défi par jour dans le groupe WhatsApp de la classe.
- En échange : le pass sans publicité et son nom sur l'affiche du lycée. Pas d'argent au nombre d'inscrits, sinon tu récoltes de faux comptes.
- Aller sur place une fois. Dix minutes à la récréation, un QR code, un défi en direct. C'est là que tu verras ce qui bloque.
- Objectif : 3 classes, 30 élèves actifs par semaine. Tant que ce n'est pas atteint, ne pas dépenser en publicité.

## Étape 3 : du 15 février au 31 mars, la Coupe des lycées

- 4 à 8 lycées, deux semaines, une matière par jour.
- Compter la participation et la progression, pas seulement les victoires, pour que toutes les classes aient une chance.
- Lot simple et visible : trophée, fournitures, photo de la classe gagnante sur la page. Demander à une librairie ou une papeterie de l'offrir.
- Prévenir la direction avant. Un professeur qui relaie vaut plus que dix affiches.

## Étape 4 : d'avril à juillet, BAC puis BEPC

- Une série « 30 jours pour le BAC » : un défi public par jour, par série (A, C, D), publié à heure fixe.
- C'est le moment où une petite publicité payante peut avoir du sens, parce que l'élève cherche déjà à réviser. Commencer petit et arrêter ce qui ne ramène pas d'élèves qui reviennent.

## Ce que tu publies

TikTok et WhatsApp d'abord. Trois formats, faciles à répéter :

1. **« 90 % des Terminale C ratent cette question »** : la question à l'écran, 5 secondes, la réponse expliquée, « le défi complet est en lien ». N'annonce un pourcentage que s'il est vrai, d'après les réponses reçues.
2. **Duel filmé** : deux élèves, un téléphone chacun, la réaction au résultat. Accord écrit des parents pour filmer un mineur.
3. **L'erreur du jour** : une faute fréquente au BAC, corrigée en 20 secondes.

Trois vidéos par semaine pendant deux mois valent mieux que vingt en une semaine.

## Messages prêts à envoyer

**Groupe de classe**
> J'ai fait 4/5 en maths sur ce défi. Qui fait mieux ? 5 questions, 2 minutes, pas besoin de compte : [lien]

**Ambassadeur**
> Salut, je lance NerdsBattle, une app de révision en duel faite en Côte d'Ivoire. Je cherche un élève par classe pour lancer un défi par jour dans le groupe pendant deux semaines. Tu as le pass sans pub, et tu me dis franchement ce qui ne va pas. Partant ?

**Professeur**
> Bonjour, je développe NerdsBattle, une application gratuite de révision sur le programme ivoirien, de la 6e à la Terminale. Accepteriez-vous de relire cinq questions de votre matière et de me dire si elles conviennent à vos élèves ? Si oui, je vous prépare un défi sur le chapitre de votre choix.

**Testeur Play Store**
> Tu peux m'aider à publier mon app ? Il faut l'installer avec ce lien et la garder 14 jours. Joue de temps en temps et envoie-moi ce qui t'énerve : [lien]

## Les chiffres à suivre, chaque lundi

Dans Supabase, éditeur SQL :

```sql
select * from challenge_funnel;
```

| Question | Calcul | Si c'est bas |
|---|---|---|
| Les élèves partagent-ils ? | défis prêts / élèves actifs | rendre le défi plus visible après un duel |
| Le lien fait-il jouer ? | amis venus / défis prêts | changer le message envoyé |
| Le jeu accroche-t-il ? | amis ayant fini / amis venus | questions trop dures, réseau trop lent |
| Restent-ils ? | élèves revenus 7 jours après | tout arrêter et parler à 5 élèves |

Le dernier compte le plus. Si moins d'un élève sur cinq revient après une semaine, plus de promotion ne fera qu'user ton public. (Un sur cinq est un repère de départ, à ajuster avec tes propres chiffres.)

## Risques à régler

- **Pass payé par SasPay dans l'app Android.** Google demande sa propre facturation pour les achats numériques, dont le retrait des publicités, sauf exceptions par pays. Le plus sûr pour la première version : retirer l'achat de l'app Android et le garder sur le site, sans lien ni mention du site dans l'app.
- **« Adversaires choisis selon ton Elo »** dans la fiche Play Store : faux aujourd'hui. Le serveur associe le premier joueur en attente dans la même matière, sans regarder l'Elo ni la classe. Corriger le serveur ou la phrase avant de publier.
- **Public mineur.** Pas de liste d'élèves, pas de messages privés aux inconnus, accord des parents pour toute image.

## Sources

- Tests obligatoires : https://support.google.com/googleplay/android-developer/answer/14151465
- Règle de paiement : https://support.google.com/googleplay/android-developer/answer/10281818
- Dates du BAC et du BEPC : https://journaldabidjan.com/examens-scolaires-2027-en-cote-divoire-le-bac-se-tiendra-avant-le-bepc-voici-le-calendrier-officiel/ et https://ouestin.com/actualite/2026/10/25/le-calendrier-du-bepc-2027-cote-d-ivoire/
