# NerdsBattle : Arène Scolaire & Duels Académiques

Application web éducative et compétitive (inspirée de l'architecture tactique de Chess.com) dédiée aux élèves du secondaire (de la **6ème** à la **Terminale C, D, A1, A2**).

## Fonctionnalités Clés

- **Arène Tactique (Style Chess.com)** :
  - **Duel Classé 1v1** : adversaire de la même classe et de la même série, au plus près de ton Elo (sinon Delaty, sans Elo), pendule numérique (`JetBrains Mono tabular-nums`) et calcul Elo officiel (`K = 32`).
  - **Entraînement Solo** : Série rapide de 5 questions officielles avec explications détaillées et formules mathématiques **KaTeX**.
  - **Défi Entre Amis** : Défi par lien (`/defi/CODE`) : l'élève joue 5 questions, ses amis jouent les mêmes quand ils veulent, sans compte.
  - **Problème Tactique du Jour** : Exercice interactif directement jouable depuis le tableau de bord.
- **Bibliothèque de Fiches de Cours (`/courses`)** :
  - Synthèses officielles du programme (Mathématiques, Physique-Chimie, SVT, Français, Philosophie, Histoire-Géo, Anglais).
  - Formules clés rendues en **LaTeX / KaTeX**, exemples résolus pas-à-pas et lancement direct d'un entraînement ciblé.
- **Classements Nationaux (`/leaderboard`)** :
  - Classement individuel Elo avec écussons héraldiques (Bronze, Argent, Or, Platine, Diamant, Maître).
  - **Coupe des Lycées** : Classement inter-établissements agrégé par moyenne Elo et volume d'élèves actifs.
- **Profil Académique & Certification (`/profile`)** :
  - Bilan analytique par matière, historique des duels et gestion des rivaux/amis.

## Stack Technique

- **Frontend** : React 19, TypeScript, React Router 7, Tailwind CSS v4, Lucide Icons
- **Rendu Scientifique** : KaTeX (`katex`)
- **Tests** : `npm test` (logique) et `npm run test:db` (migrations rejouées dans un Postgres local : réponses fermées, duel complet)
- **Contrôle du serveur en ligne** : `node --env-file=.env scripts/check-answers-closed.mjs` (lecture seule)
- **Build & Serveur** : Vite 6 (port `3000`)
