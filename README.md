# NerdsBattle — app mobile (Flutter)

Portage natif de NerdsBattle (révisions en duel, Supabase). Android et iOS uniquement.

## Pourquoi Flutter
Rendu natif fluide sur des téléphones d'entrée de gamme, un seul code pour Android et iOS,
et seulement 3 dépendances (`flutter_riverpod`, `go_router`, `supabase_flutter`).

## Lancer
1. Copier `env.example.json` en `env.json` (non versionné) et renseigner les clés Supabase.
2. `flutter run --dart-define-from-file=env.json`

## Structure (par domaine)
- `lib/app/` : routage `go_router` (`StatefulShellRoute`) et shell de navigation `MainScaffold`
- `lib/config/` : environnement Supabase et clés
- `lib/design_system/` : palette sombre échiquier, typographie (Archivo & JetBrainsMono), bouton physique `PressableButton`, damier peint `BoardPattern`
- `lib/home/` : tableau de bord élève (série 🔥, XP, duel rapide, raccourcis matières)
- `lib/play/` : modes de jeu (Duel classé 1v1, Entraînement solo, Défi d'ami avec salon privé et code à partager)
- `lib/quiz/` & `lib/battle/` : questions Supabase avec fallback local, moteur de duel temps réel (WebSockets), matchmaking dynamique, système Elo à rareté progressive (Novice K=40 jusqu'à Grand Maître K=10, déflation du gain au sommet), timer 15s et écran de match
- `lib/subjects/` : registre des matières officielles, syllabus et fiches de révision de cours
- `lib/leaderboard/` : classement national et podium des meilleurs élèves par Elo
- `lib/retention/` : engagement quotidien, Question du Jour, coffre de révision (3 duels), série de flammes 🔥 et gel de streak
- `lib/monetization/` : spots publicitaires kid-friendly de 5s (fréquence 1/3 duels) et Pass Premium à vie (paiement unique)
- `lib/profile/` : identité joueur, statut Premium, badges, séries et déconnexion

Conventions : fichiers en `snake_case`, séparation stricte data/logic/ui, 350 lignes max par fichier.
Test suite : 34 tests unitaires et widgets validés à 100%.

