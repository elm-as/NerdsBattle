# NerdsBattle

Réviser en duel, de la 6e à la Terminale. Cinq questions du programme ivoirien, les mêmes pour toi et ton adversaire, corrigées et expliquées tout de suite.

**Site** : https://nerdsbattle.netlify.app

![Accueil sur ordinateur](docs/captures/bureau-accueil.png)

## Sur téléphone

| Accueil | Duel | Correction |
|---|---|---|
| <img src="docs/play-store/captures/01-accueil.png" width="240" alt="Accueil avec les trois duels du jour et Delaty"> | <img src="docs/play-store/captures/02-duel.png" width="240" alt="Question de maths avec quatre réponses et le temps restant"> | <img src="docs/play-store/captures/04-correction.png" width="240" alt="Bonne réponse avec son explication"> |

| Ligue | Podium | Cours | Leçon |
|---|---|---|---|
| <img src="docs/play-store/captures/03-ligue.png" width="190" alt="Place dans la ligue de la semaine"> | <img src="docs/play-store/captures/06-podium.png" width="190" alt="Podium et classement du groupe"> | <img src="docs/play-store/captures/05-cours.png" width="190" alt="Liste des chapitres par matière"> | <img src="docs/play-store/captures/07-lecon.png" width="190" alt="Leçon avec formules"> |

## Sur ordinateur

| Ligue de la semaine | Leçon |
|---|---|
| ![Ligue sur ordinateur](docs/captures/bureau-ligue.png) | ![Leçon sur ordinateur](docs/captures/bureau-cours.png) |

Les cours affichés sont ceux du site. Les élèves, les scores et la question du duel sont des exemples.

## Ce que fait l'app

- **Duel classé** : un adversaire de la même classe et de la même série, au plus près de ton Elo. Si personne n'est là, Delaty joue contre toi, sans effet sur l'Elo.
- **Entraînement** : 5 questions sur une matière ou un chapitre, sans risque pour l'Elo.
- **Défi par lien** (`/defi/CODE`) : tu joues, tes amis jouent les mêmes questions quand ils veulent, même sans compte.
- **Cours** : chapitres par classe et par matière, avec formules, et un quiz au bout de chaque leçon.
- **Ligue de la semaine** : l'Elo gagné depuis lundi, contre des élèves de ta classe. Classements entre amis et entre lycées à côté.
- **Série** : l'élève choisit son objectif de jours par semaine.
- **Amis** : demandes, retrait et blocage.

On peut jouer sans compte. Un compte garde la progression et donne accès aux classements.

## Technique

| Partie | Choix |
|---|---|
| Interface | React 19, TypeScript, React Router 7, Tailwind CSS 4, Vite 6 |
| Formules | KaTeX |
| Serveur | Supabase : Postgres, authentification, temps réel, Edge Functions |
| App Android | Capacitor 8 |
| Paiement du pass sans publicité | SasPay |
| Hébergement du site | Netlify |

**Le serveur est l'arbitre.** Il garde les bonnes réponses, corrige chaque question et calcule l'Elo. Le téléphone ne reçoit la solution qu'après avoir répondu.

```
src/pages        un fichier par écran
src/components   composants partagés (navigation, tiroirs, formules, Delaty)
src/context      état de l'app
src/data         échanges avec Supabase
src/logic        règles du jeu et leurs tests
supabase         migrations, Edge Functions et tests de la base
android          projet Android (Capacitor)
docs             fiche Play Store, captures, plan de promotion
```

## Lancer le projet

```bash
npm install
cp .env.example .env    # puis renseigner l'adresse et la clé publique Supabase
npm run dev             # http://localhost:3000
```

Seule la clé publique (`anon`) va dans `.env`. Les clés secrètes (SasPay, `service_role`) restent dans les secrets de Supabase.

## Vérifier

```bash
npm run lint       # types
npm test           # règles du jeu
npm run test:db    # migrations rejouées dans un Postgres local
npm run build      # version de production, dans dist/
```

Contrôle en lecture seule du serveur en ligne : `node --env-file=.env scripts/check-answers-closed.mjs`

## Construire l'app Android

```bash
npm run build
npx cap sync android
npx cap open android
```

Les migrations sont décrites dans [`supabase/README.md`](supabase/README.md) et la publication dans [`docs/play-store/fiche.md`](docs/play-store/fiche.md).
