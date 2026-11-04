# NerdsBattle — Application Mobile Académique (Flutter)

Application mobile éducative et compétitive de révisions scolaires (6ème à Terminale C, D, A1, A2) connectée à Supabase (`profiles`, `courses`, `quiz_history`, `subject_xp`, `friendships`, `level_upgrade_requests`).

## Identité Visuelle & Direction Technique
- **Academic Light Studio** : fond papier cahier chaud (`#F5F3EE`), cartes blanches nettes (`#FFFFFF`), encre ardoise haute lisibilité (`#1E242B`), accents émeraude, cobalt et ambre académique.
- **Zéro Emoji & Emblèmes Vectoriels** : utilisation exclusive des assets officiels de marque (`assets/images/app_logo.png`, `assets/images/student_emblem.png`), de blasons vectoriels peints sur mesure (`RankCrestBadge` avec sous-divisions romaines `III`, `II`, `I`) et d'icônes Material.
- **Typographie Tabulaire** : alignement strict des chiffres, scores, chronomètres et cotes Elo via `FontFeature.tabularFigures()`.
- **Rendu Mathématique & Scientifique** : support Markdown structuré et formules KaTeX (`flutter_math_fork`) avec mise à l'échelle adaptative anti-débordement.

## Lancer le projet
1. Copier `env.example.json` en `env.json` (non versionné) et renseigner `SUPABASE_URL` et `SUPABASE_ANON_KEY`.
2. Exécuter l'application :
   ```bash
   flutter run --dart-define-from-file=env.json
   ```
3. Lancer l'analyse statique et la suite de tests :
   ```bash
   flutter analyze
   flutter test
   ```

## Architecture par Domaine Métier (`ELMAS.md`)
- `lib/app/` : routage déclaratif `go_router` (`StatefulShellRoute`) et structure principale `MainScaffold`.
- `lib/config/` : configuration d'environnement Supabase.
- `lib/design_system/` : palette claire `AppPalette`, thème `AppTheme`, typographie tabulaire `AppTypography`, blasons vectoriels `BrandLogo` & `RankCrestBadge`, boutons physiques `PressableButton`, barre supérieure `DuoTopBar`, rendu Markdown/LaTeX `MathFormattedText`.
- `lib/home/` : hub d'arène `HomeScreen`, carte de duel `ArenaHeroCard` et sélecteur de matières filtré par niveau/série `ArenaSubjectSelector`.
- `lib/battle/` & `lib/quiz/` : moteur Elo adaptatif (`Bronze` à `Légende`, divisions `III`, `II`, `I`), matchmaking Realtime avec accusé de réception (`player_ack`), cartes de réponse multi-lignes `BattleOptionCard`, tiroir pédagogique `BattleResultDrawer`, persistance `BattleHistoryRepository`.
- `lib/subjects/` : registre officiel `SubjectsRegistry` (filtrage par classe et série C/D/A1/A2), bibliothèque de cours avec recherche instantanée `CoursesScreen`, fiches mémos détaillées `CourseDetailScreen`.
- `lib/leaderboard/` : classement individuel par ligue Elo et Coupe Nationale des Lycées (`SchoolLeaderboardView`).
- `lib/profile/` : statistiques de combat, niveau scolaire certifié avec dossier de passage en classe supérieure (`LevelUpgradeModal`), badges dynamiques et défis d'amis par salon privé.
- `lib/retention/` & `lib/monetization/` : suivi quotidien des duels, coffre de révision (+75 XP persistés sur le profil) et Pass Premium sans publicité.

## Contribution & Règles Qualité
Ce dépôt respecte strictement la charte `ELMAS.md` :
- **350 lignes maximum par fichier**, sans exception.
- **Séparation stricte** `ui/`, `logic/`, `data/` au sein de chaque domaine métier.
- **Zéro état global mutable statique** et **zéro code mort**.
