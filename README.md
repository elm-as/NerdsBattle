# NerdsBattle — app mobile (Flutter)

Portage natif de NerdsBattle (révisions en duel, Supabase). Android et iOS uniquement.

## Pourquoi Flutter
Rendu natif fluide sur des téléphones d'entrée de gamme, un seul code pour Android et iOS,
et seulement 3 dépendances (`flutter_riverpod`, `go_router`, `supabase_flutter`).

## Lancer
1. Copier `env.example.json` en `env.json` (non versionné) et renseigner les clés Supabase.
2. `flutter run --dart-define-from-file=env.json`

## Structure (par domaine)
- `lib/app/` : routage
- `lib/config/` : environnement
- `lib/design_system/` : palette, typographie, thème, widgets de base
- `lib/auth/`, `lib/profile/`, `lib/home/` : chaque domaine se découpe en `data/` → `logic/` → `ui/`

Conventions : fichiers en `snake_case` (norme Dart), 350 lignes max par fichier.
