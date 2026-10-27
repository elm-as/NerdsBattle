# NerdsBattle — app mobile (Flutter)

Portage natif de NerdsBattle (révisions en duel, Supabase). Android et iOS uniquement.
UI/UX gamifiée et tactile inspirée des meilleures mécaniques de Duolingo (sentier d'apprentissage en serpentin, boutons 3D physiques, ligues compétitives, mascotte NerdOwi et banderoles de validation immédiate).

## Pourquoi Flutter
Rendu natif fluide sur des téléphones d'entrée de gamme, un seul code pour Android et iOS,
et seulement 3 dépendances (`flutter_riverpod`, `go_router`, `supabase_flutter`).

## Lancer
1. Copier `env.example.json` en `env.json` (non versionné) et renseigner les clés Supabase.
2. `flutter run --dart-define-from-file=env.json`

## Structure (par domaine)
- `lib/app/` : routage `go_router` (`StatefulShellRoute`) et barre de navigation tactile Duolingo `MainScaffold`
- `lib/config/` : environnement Supabase et clés
- `lib/design_system/` : palette vibrante Duolingo (`duoGreen`, `duoBlue`, `duoOrange`, `duoYellow`, `duoRed`, `duoPurple`), typographie (Archivo & JetBrainsMono), boutons 3D `PressableButton`, barre de statut `DuoTopBar`
- `lib/home/` : sentier d'apprentissage en serpentin `DuoPathWidget`, étapes 3D `DuoPathNode`, mascotte `DuoMascotCard` (NerdOwi)
- `lib/play/` : arène de combat avec cartes 3D épaisses (Duel classé 1v1, Entraînement solo, Salons privés entre amis)
- `lib/quiz/` & `lib/battle/` : barre de progression animée `BattleProgressBar`, cartes de choix 3D `BattleOptionCard`, tiroir de résultat immédiat `BattleResultDrawer`, moteur Elo adaptatif à rareté progressive (K=40 à K=10)
- `lib/subjects/` : registre des matières officielles, fiches de révision et guidebooks
- `lib/leaderboard/` : ligues Duolingo (Ligue Saphir, etc.), zone de promotion et podium 3D
- `lib/retention/` : engagement quotidien, coffre de révision (3 duels), série de flammes 🔥 et gel de streak
- `lib/monetization/` : spots publicitaires kid-friendly de 5s (fréquence 1/3 duels) et Pass Premium à vie (paiement unique)
- `lib/profile/` : profil élève, ligue, badges 3D débloqués, statistiques et statut VIP

Conventions : charte ELMAS.md respectée, séparation stricte data/logic/ui, 350 lignes max par fichier.
Test suite : 37 tests unitaires et widgets validés à 100%.
