# RAPPORT D'AUDIT TECHNIQUE GLOBAL & CONFORMITÉ ELMASCORE — NERDSBATTLE

**Date d'évaluation** : 13 Novembre 2026  
**Projet** : NerdsBattle (`nerdsbattle_app`)  
**Version analysée** : 1.0.0+1  
**Auditeur Principal** : Lead Audit Synthesis Worker (Teamwork Forensic Architecture & Security Taskforce)  
**Norme de référence** : Charte de développement ElmasCore (`ELMAS.md` — *"From Data to Systems"*)  
**Statut de l'audit** : Audit exhaustif en lecture seule stricte (Code source intact, intégrité absolue de `lib/` et `test/`)  
**Exigences couvertes** : R1 (Produit & UI/UX), R2 (Architecture & Qualité de Code), R3 (Backend Supabase & Sécurité Anticheat), R4 (Rapport Exhaustif & Plan d'Action)

---

## 1. Informations Générales et Périmètre de l'Audit

### 1.1 Contexte Général du Projet
NerdsBattle est une application mobile et multiplateforme développée en Flutter / Dart, destinée à l'apprentissage interactif et à la compétition académique pour les élèves du secondaire (du collège à la Terminale). L'application propose des fiches de cours structurées avec rendu d'équations mathématiques et formules scientifiques (KaTeX LaTeX), des quiz d'entraînement solo, des défis quotidiens, un classement national par élève et par lycée, ainsi qu'un mode de jeu compétitif en direct (duels multijoueurs 1v1 avec calcul de cote Elo, paliers de ligue et séries de victoires).

### 1.2 Stack Technique et Environnement
- **Frontend / Client** : Flutter 3.x / Dart 3.x, architecture réactive basée sur Flutter Riverpod (StateNotifier / NotifierProvider).
- **Rendu Typographique & Graphique** : Polices vectorielles locales (*Archivo*, *JetBrains Mono* avec chiffres tabulaires `FontFeature.tabularFigures()`), moteur de formules LaTeX via `flutter_math_fork`, canvas 2D vectoriel pour les écussons de ligue (`RankCrestBadge`) et le logo (`BrandLogo`).
- **Backend / Infrastructure** : Supabase Cloud (PostgreSQL, Supabase Auth, Supabase Storage, Supabase Realtime broadcast channels pour les duels multijoueurs).
- **Monétisation & Rétention** : Pass Premium VIP à vie (exemption publicitaire, multi-comptes, surclassement académique), réseau publicitaire kid-safe simulé, système de flammes quotidiennes (*streaks*) et coffres de récompense.

### 1.3 Périmètre d'Investigation
L'audit a couvert l'exhaustivité des 94 fichiers Dart composant le projet :
- `lib/` (78 fichiers, 12 805 lignes de code) : architecture globale, couches UI, Logique métier, Accès aux données, design system et configurations.
- `test/` (16 fichiers, 1 080 lignes de code) : 11 fichiers de tests unitaires (`test/unit/`), 3 fichiers de tests widget (`test/widget/`).
- Fichiers de configuration et gouvernance : `pubspec.yaml`, `analysis_options.yaml`, `ELMAS.md`, variables d'environnement.

---

## 2. Synthèse Exécutive & Tableau de Bord Global

### 2.1 Synthèse de la Posture Globale
L'application NerdsBattle démontre un niveau exceptionnel d'adhésion visuelle et ergonomique aux principes de la charte **ELMAS.md** : une identité *Academic Light Studio* soignée, un respect à 100% de la règle du **Zéro Emoji**, des boutons tactiles physiques à retour haptique et un rendu scientifique d'une grande précision.

Cependant, l'audit technique révèle une **dichotomie critique** entre la maturité du design frontend et la vulnérabilité fondamentale de l'architecture backend et réseau :
1. **Sécurité et Anticheat (Poste Critique)** : L'application repose actuellement sur un paradigme de « confiance aveugle accordée au client » (*Client-Trusted*). La bonne réponse est divulguée en clair dans le payload réseau avant la soumission de l'élève, et le client mobile met à jour directement sa cote Elo, ses victoires et son statut Premium dans la base de données Supabase.
2. **Matchmaking Multijoueur (Poste Critique)** : Le mode duel 1v1 est conceptuellement rompu par un tirage aléatoire local désynchronisé des questions et une convergence de tous les duels vers un salon Realtime public unique (`ranked_lobby`), générant des collisions et des parties asynchrones faussées.
3. **Architecture Logicielle (Poste Majeur)** : Le composant `duo_top_bar.dart` atteint le plafond strict des 350 lignes d'ELMAS.md (350 lignes réelles, 351 avec terminaison), tandis que la table `profiles` fait l'objet d'un *Shotgun Surgery* massif à travers 8 fichiers et 7 domaines fonctionnels.
4. **Ergonomie et Cas Limites (Poste Majeur)** : Un bug critique fait disparaître tous les élèves du classement si une ligue compte moins de 3 joueurs, les écrans de fin de duel ne comportent aucun carnet d'erreurs pédagogique, et l'application manque de contraintes de largeur maximale (`maxWidth`) sur tablettes et écrans larges.

---

### 2.2 Matrice de Criticité des 36 Constats

| Niveau de Sévérité | Définition Normative | UI / UX (R1) | Architecture (R2) | Backend & Sécurité (R3) | Anticheat & Matchmaking (R3) | TOTAL |
|:---|---|:---:|:---:|:---:|:---:|:---:|
| **Critique (P0)** | Failles de sécurité majeures, triche triviale, perte/corruption de données, rupture de gameplay | 2 | 2 | 1 | 4 | **9** |
| **Majeur (P1)** | Non-conformités ELMAS.md directes, dette technique sévère, blocages UX, absence d'IaC | 7 | 7 | 2 | 2 | **18** |
| **Mineur (P2)** | Défauts ergonomiques cosmétiques, optimisations de requêtes, couplages résiduels | 3 | 3 | 1 | 0 | **7** |
| **Suggestion (P3)** | Améliorations de confort, enrichissements pédagogiques, documentation préventive | 1 | 0 | 1 | 0 | **2** |
| **TOTAL** | **36 constats documentés avec fichier, ligne et remédiation** | **13** | **12** | **5** | **6** | **36** |

---

### 2.3 Notation Synthétique par Domaine d'Audit

| Domaine d'Audit | Note / 10 | Statut | Synthèse de l'Évaluation |
|---|:---:|:---:|---|
| **Identité Visuelle & ELMAS.md** | **9.5 / 10** | **Remarquable** | Respect total du Zéro Emoji, palette scolaire élégante, typographie tabulaire rigoureuse, composants physiques tangibles. |
| **Ergonomie & Expérience Utilisateur** | **6.5 / 10** | **À consolider** | Manque d'adaptabilité responsive (<360dp et >640dp), rupture de la boucle pédagogique post-match (zéro révision d'erreurs). |
| **Architecture Logicielle & Découpage** | **6.0 / 10** | **Vigilance** | Limite des 350 lignes atteinte sur `duo_top_bar`, *Shotgun Surgery* sur `profiles`, inversion des couches dans les repositories. |
| **Robustesse du Code & Gestion d'Erreurs** | **5.5 / 10** | **Défavorable** | 18 blocs `catch (_)` étouffant les erreurs réseau, absence d'infrastructure de mock dans les tests automatisés. |
| **Backend Supabase & Gouvernance** | **4.0 / 10** | **Insuffisant** | Aucune migration SQL versionnée sous Git, permissions client excessives, risques IDOR sur les tables sociales. |
| **Système Anticheat & Matchmaking** | **1.5 / 10** | **Critique** | Fuite de la réponse en mémoire, calcul Elo/score 100% client, lobby Realtime collisionnel, rage-quit immunisé. |
| **NOTE GLOBALE PONDÉRÉE** | **5.5 / 10** | **Action requise** | **Frontend d'excellence pénalisé par une infrastructure backend client-dépendante non sécurisée.** |

---

### 2.4 Tableau Récapitulatif Exhaustif des 36 Constats

| ID | Domaine | Sévérité | Fichier & Lignes Clés | Résumé du Problème | Impact Système / Produit |
|:---:|:---:|:---:|---|---|---|
| **UI-01** | UI/UX | **Critique** | `lib/leaderboard/ui/leaderboard_screen.dart:113-117` | Disparition des joueurs au classement si la ligue a < 3 participants | Écran vide trompeur pour l'élève |
| **UI-02** | UI/UX | **Critique** | `lib/battle/logic/battle_providers.dart:82-87, 294-304` | Désynchronisation asynchrone et perte de scores adverses en duel | Résultats de duel faussés et injustes |
| **UI-03** | UI/UX | **Majeur** | `lib/design_system/widgets/duo_top_bar.dart:33-46` | Risque de débordement `RenderFlex overflow` sur écrans étroits (< 360dp) | Bande hachurée jaune/noire sur l'accueil |
| **UI-04** | UI/UX | **Majeur** | `lib/profile/ui/profile_stats_card.dart:93-109` | `Row` non contrainte des statistiques de duel avec grand texte | Débordement d'affichage sur profil |
| **UI-05** | UI/UX | **Majeur** | `lib/battle/ui/battle_finished_view.dart:156-167` | Absence de révision des fautes post-match (« Carnet d'erreurs ») | Rupture de la boucle d'apprentissage |
| **UI-06** | UI/UX | **Majeur** | `lib/auth/ui/onboarding_screen.dart:139-181` | Absence d'interception du bouton retour système (`PopScope`) | Perte accidentelle des choix d'onboarding |
| **UI-07** | UI/UX | **Majeur** | `lib/auth/ui/sign_in_screen.dart:180-280` | Absence de procédure de réinitialisation de mot de passe | Abandon de compte en cas d'oubli |
| **UI-08** | UI/UX | **Majeur** | Multiples écrans (`HomeScreen`, `SignInScreen`, `CoursesScreen`) | Absence de contrainte `maxWidth` sur tablettes et écrans larges Web | Interfaces démesurément étirées |
| **UI-09** | UI/UX | **Majeur** | `lib/subjects/ui/courses_screen.dart:93-104` | Masquage silencieux des erreurs réseau et absence de bouton Réessayer | Utilisateur bloqué sans recours |
| **UI-10** | UI/UX | **Mineur** | `lib/battle/ui/battle_screen.dart:115-128` | Démarrage abrupt du duel sans écran de face-off ni compte à rebours | Surprise et pénalité de temps au round 1 |
| **UI-11** | UI/UX | **Mineur** | `lib/profile/ui/level_upgrade_modal.dart:231-252` | Colonnes non flexibles dans le comparateur de niveau | Risque de collision textuelle |
| **UI-12** | UI/UX | **Mineur** | `lib/leaderboard/ui/school_leaderboard_view.dart:182` | Application hétérogène de la police tabulaire sur des scores et rangs | Déviation mineure d'ELMAS.md §5 |
| **UI-13** | UI/UX | **Suggestion** | `lib/subjects/ui/course_path_card.dart:121-221` | Absence d'indicateurs visuels de complétion sur les nœuds de cours | Progression académique peu valorisée |
| **ARCH-01** | Architecture | **Majeur** | `lib/design_system/widgets/duo_top_bar.dart:1-350` | Plafond strict des 350 lignes atteint et 4 responsabilités mélangées | Dépassement imminent d'ELMAS.md §2 |
| **ARCH-02** | Architecture | **Critique** | 8 fichiers à travers 7 domaines (`auth`, `battle`, `leaderboard`, etc.) | *Shotgun Surgery* massif sur la table Supabase `profiles` | Fragilité extrême aux évolutions de schéma |
| **ARCH-03** | Architecture | **Critique** | `battle_history_repository.dart:4, 28` & `auth_repository.dart:3` | Inversion du flux de dépendances : la couche `data` importe `logic` | Logique métier polluant l'accès aux données |
| **ARCH-04** | Architecture | **Majeur** | `lib/subjects/` (absence de `logic/`) | Absence de couche logique et contournement de Riverpod | Impossibilité de gérer le cache des cours |
| **ARCH-05** | Architecture | **Majeur** | `lib/design_system/widgets/` (`kid_ad_dialog`, `premium_pass_modal`) | Pollution du design system par des modales et règles métier | Couplage fort du design system |
| **ARCH-06** | Architecture | **Majeur** | `lib/design_system/widgets/math_formatted_text.dart:48-142` | Rupture du SLA et complexité cyclomatique dans le parser Markdown/TeX | Code spaghetti proscrit par ELMAS.md §3 |
| **ARCH-07** | Architecture | **Majeur** | 18 occurrences dans `lib/**/data/` et notifiers | Étouffement systématique des exceptions par `catch (_)` sans log | Débogage aveugle en production |
| **ARCH-08** | Architecture | **Majeur** | `lib/battle/logic/battle_providers.dart:22-33` | Rupture de l'injection de dépendances dans `BattleNotifier` | Tests de combat impossibles à isoler |
| **ARCH-09** | Architecture | **Majeur** | `lib/battle/ui/battle_screen.dart:87-103` | Fuite de l'orchestration de fin de partie dans la couche UI | Effets de bord perdus si l'UI est quittée |
| **ARCH-10** | Architecture | **Mineur** | `lib/play/ui/friend_room_dialog.dart:1-250` | Fragmentation structurelle avec le répertoire orphelin `lib/play/` | Violation de colocalisation de domaine |
| **ARCH-11** | Architecture | **Mineur** | `lib/subjects/data/subject_model.dart:1, 13, 14` | Fuite de concepts visuels UI (`Color`, `IconData`) dans les entités data | Couplage de la data avec Flutter UI |
| **ARCH-12** | Architecture | **Majeur** | `pubspec.yaml` et arborescence `test/` | Absence de bibliothèques de mock et 0 test d'écran complet | Risque élevé de régressions silencieuses |
| **SEC-01** | Anticheat | **Critique** | `questions_repository.dart:83-88`, `quiz_question.dart:13-21` | Fuite de la bonne réponse et de l'explication dans le payload réseau | Triche triviale à 100% de réussite |
| **SEC-02** | Sécurité | **Critique** | `elo_calculator.dart:85-112`, `battle_history_repository.dart:42-60` | Calcul Elo local et mise à jour directe non restreinte de `profiles` | Falsification du classement national |
| **SEC-03** | Sécurité | **Critique** | `battle_providers.dart:239-245`, `battle_history_repository.dart:70-83`| Score calculé en mémoire et inséré sans contrôle dans `quiz_history` | Injection de faux historiques parfaits |
| **SEC-04** | Matchmaking | **Critique** | `realtime_battle_service.dart:55-83`, `battle_providers.dart:123-165`| Désynchronisation des questions en 1v1 et canal unique `ranked_lobby` | Matchmaking rompu et collisions Realtime |
| **SEC-05** | Sécurité | **Critique** | `monetization_repository.dart:33-47`, `monetization_providers.dart:83` | Élévation de privilèges : activation gratuite du Pass Premium à vie | Contournement total du modèle économique |
| **SEC-06** | Anticheat | **Majeur** | `battle_providers.dart:223-230`, `battle_state.dart:24` | Minuterie locale de 15s sans référence temporelle serveur | Vulnérabilité aux pauses et speed-hacks |
| **SEC-07** | Anticheat | **Majeur** | `battle_providers.dart:321-326`, `battle_screen.dart:74-77` | Sortie de duel sans aucune pénalité Elo ni défaite comptabilisée | Rage-quit immunisé et win-trading aisé |
| **SEC-08** | Backend | **Majeur** | Racine du projet (absence de dossier `supabase/`) | Absence de migrations SQL, schémas et politiques RLS sous Git | Dérive de configuration et perte de traçabilité |
| **SEC-09** | Backend | **Majeur** | `friendships_repository.dart:180-194`, `level_upgrade_repository.dart:103`| Vulnérabilité IDOR sur relations sociales et demandes académiques | Altération non autorisée de données tierces |
| **SEC-10** | Backend | **Mineur** | `leaderboard_repository.dart:46-50` | Scan complet et agrégation en mémoire de `profiles` (Lycées) | Risque de DoS et saturation de mémoire client |
| **SEC-11** | Backend | **Suggestion** | `lib/config/app_environment.dart:5-15`, `env.example.json` | Étanchéité de l'usage strict de la clé `anon` vs `service_role` | Prévention d'exposition accidentelle de secret |

---

## 3. Section 1 : Audit Produit, Ergonomie et Expérience Utilisateur (UI/UX) — Exigence R1

### 3.1 Évaluation d'Alignement avec la Charte ELMAS.md
L'audit approfondi de la surface graphique démontre une excellente fidélité aux principes fondateurs d'ELMAS.md :
1. **Identité Visuelle Academic Light Studio (ELMAS.md §5)** :
   - L'application rejette catégoriquement les templates SaaS préconçus aux dégradés indigo/violet artificiels et aux cartes blanches floues.
   - Elle instaure un univers esthétique singulier et ancré dans le monde éducatif francophone et ivoirien : fond papier chaud `#F5F3EE` (`AppPalette.canvasBackground`), ardoise profonde `#1E242B` (`AppPalette.textPrimary`), cartes à bordure opaque `#FFFFFF` avec lèvre inférieure 3D de 4px (`TactileCard`, `PressableButton`, `BattleOptionCard`).
2. **Règle du Zéro Emoji (ELMAS.md §5)** :
   - Un scan rigoureux par expression régulière Unicode (`[\U00010000-\U0010ffff]` et `[\u2600-\u27BF]`) sur l'ensemble des fichiers du projet confirme un **taux de conformité de 100% (0 emoji)**.
   - Tous les symboles de ligue, trophées, flammes de série et indicateurs d'état sont dessinés par le moteur vectoriel Flutter : composant `RankCrestBadge` (CustomPainter avec géométrie vectorielle par division), `BrandLogo` personnalisé et icônes Material soigneusement sélectionnées.
3. **Typographie Tabulaire et Chiffres Alignés (ELMAS.md §5)** :
   - Deux familles typographiques sans dépendance réseau externe sont embarquées : *Archivo* pour les titres et labels, et *JetBrains Mono* pour les valeurs mathématiques, chronomètres, cotes Elo et identifiants.
   - L'activation de `fontFeatures: [FontFeature.tabularFigures()]` est appliquée sur les chronomètres de duel et les compteurs XP, garantissant une stabilité visuelle sans sautillement lors des décomptes rapides.
4. **Ergonomie Tactile & Rendu Pédagogique** :
   - Composants interactifs physiques tangibles restituant une sensation de clic mécanique avec retour haptique actif (`HapticFeedback.lightImpact()`).
   - Moteur de rendu mathématique LaTeX de haut niveau basé sur KaTeX (`MathFormattedText`), intégrant un composant graphique vectoriel cartésien (`MathGraphCard`) évitant tout débordement de formule.

---

### 3.2 Fiches Détaillées des 13 Constats UI/UX

#### UI-01 — Disparition totale des élèves au classement si la ligue compte moins de 3 participants
- **Sévérité** : `Critique`
- **Fichier & Lignes** : `lib/leaderboard/ui/leaderboard_screen.dart`, lignes 113 à 117
- **Description factuelle** :
  Dans la méthode `_buildPlayersView()`, l'assemblage du podium et de la liste s'effectue ainsi :
  ```dart
  if (entries.length >= 3) _buildPodium(entries.take(3).toList()),
  const SizedBox(height: 24),
  _buildPromotionDivider(),
  const SizedBox(height: 14),
  _buildRankingList(entries.skip(3).toList()),
  ```
  Si une division ou ligue comprend 1 ou 2 élèves (démarrage de saison, ligue d'élite *Légende*, ou base fraîchement initialisée), la condition `entries.length >= 3` est fausse : le podium ne s'affiche pas. Ensuite, `entries.skip(3)` sur une liste de 1 ou 2 éléments renvoie une séquence vide. En conséquence, l'écran de classement n'affiche absolument aucun élève, laissant un espace blanc vide sous la bannière.
- **Impact Produit & UX** :
  L'élève qui vient de remporter ses premiers matchs consulte le classement et constate qu'il n'y figure pas. Cette absence totale de retour visuel laisse penser à un bug bloquant de persistance ou à une panne du service.
- **Recommandation technique de remédiation** :
  Adapter dynamiquement la composition selon le cardinal de la collection :
  ```dart
  if (entries.isEmpty)
    _buildEmptyState()
  else if (entries.length < 3)
    _buildRankingList(entries) // ou podium adaptatif à 1 ou 2 marches
  else ...
  ```

---

#### UI-02 — Désynchronisation asynchrone et perte de scores adverses en duel Realtime
- **Sévérité** : `Critique`
- **Fichier & Lignes** : `lib/battle/logic/battle_providers.dart`, lignes 83–87 et 294–304 ; `lib/battle/ui/battle_screen.dart`, lignes 188–232
- **Description factuelle** :
  À la réception d'un broadcast `OpponentAnsweredEvent`, la ligne 84 filtre strictement l'événement :
  ```dart
  if (state.status == BattleStatus.active && e.questionIndex == state.currentIndex) {
    _registerOpponentAnswer(e.answerIndex);
  }
  ```
  Si le Joueur A répond vite à la question 0 et valide immédiatement le tiroir de correction (`BattleResultDrawer`), son `currentIndex` passe à 1. Lorsque le Joueur B répond à la question 0 une demi-seconde plus tard, l'événement envoyé comporte `e.questionIndex == 0`. Comme `state.currentIndex == 1`, l'événement est purement et simplement jeté. Le score de l'adversaire n'est jamais mis à jour sur l'écran du Joueur A. En fin de partie, le Joueur A clôture le match alors que le Joueur B n'a pas fini, attribuant la victoire sur un score adverse incomplet.
- **Impact Produit & UX** :
  Falsification involontaire des résultats de duel 1v1, frustration majeure des élèves jouant côte à côte en classe, et rupture d'équité compétitive.
- **Recommandation technique de remédiation** :
  1. Conserver un historique complet des réponses adverses dans l'état : `Map<int, int> opponentAnswers`.
  2. Introduire une barrière de synchronisation de manche (attente de la réponse de l'adversaire ou expiration du chrono) ou un état tampon « En attente du rival... » au round 5 avant d'afficher la victoire.

---

#### UI-03 — Risque de débordement `RenderFlex overflow` dans la barre de statut `DuoTopBar`
- **Sévérité** : `Majeur`
- **Fichier & Lignes** : `lib/design_system/widgets/duo_top_bar.dart`, lignes 33 à 46
- **Description factuelle** :
  La barre de statut aligne horizontalement dans un unique `Row` sans défilement : le logo (40px avec marge), la pilule de matière (`Flexible`, min. ~70px), la flamme de streak (min. 58px), la pilule d'Elo (min. 75px) et la pastille VIP (min. 62px). La largeur intrinsèque cumulée minimale est de 305px à 320px. Sur un appareil de 320dp de viewport (iPhone SE 1ère génération, terminaux d'entrée de gamme) auquel s'ajoutent les marges d'écran de 18px * 2 = 36px, la largeur disponible n'est que de 284px.
- **Impact Produit & UX** :
  Apparition d'une bande hachurée jaune et noire `RenderFlex overflowed by 25-35 pixels on the right` dès l'écran d'accueil de l'application.
- **Recommandation technique de remédiation** :
  Envelopper la section droite dans un `SingleChildScrollView(scrollDirection: Axis.horizontal)` ou utiliser `LayoutBuilder` pour compacter la pilule matière et masquer le texte de la pastille VIP sur les viewports `< 360dp`.

---

#### UI-04 — `Row` non contrainte des métriques de combat provoquant un débordement avec grand texte
- **Sévérité** : `Majeur`
- **Fichier & Lignes** : `lib/profile/ui/profile_stats_card.dart`, lignes 93 à 109
- **Description factuelle** :
  Les 4 blocs métriques (Victoires, Défaites, Ratio V/D, Série Max) sont disposés dans un `Row(mainAxisAlignment: MainAxisAlignment.spaceAround)`. Aucun bloc n'est encapsulé dans `Expanded` ou `Flexible`. Lorsque l'élève active l'option d'accessibilité d'agrandissement de police (130% ou 150%) ou atteint un nombre de victoires à 4 chiffres (ex: 1 250 victoires), la largeur totale excède le conteneur.
- **Impact Produit & UX** :
  Débordement graphique `RenderFlex overflow` sur la fiche de statistiques du profil utilisateur.
- **Recommandation technique de remédiation** :
  Encapsuler chaque colonne de métrique dans un `Expanded(child: ...)` et adjoindre un `FittedBox(fit: BoxFit.scaleDown)` sur le chiffre de score.

---

#### UI-05 — Absence de révision des fautes post-match (« Carnet d'erreurs ») et d'historique des duels
- **Sévérité** : `Majeur`
- **Fichier & Lignes** : `lib/battle/ui/battle_finished_view.dart`, lignes 156 à 167 ; `lib/profile/ui/profile_screen.dart`, lignes 137 à 150
- **Description factuelle** :
  À l'issue d'une partie, `BattleFinishedView` ne propose que deux actions : « Rejouer un duel » et « Retour à l'arène ». Il est impossible de revoir les questions où l'élève a échoué, ni de relire l'explication théorique. Par ailleurs, bien que chaque manche soit enregistrée dans la table Supabase `quiz_history`, aucune interface dans le profil ne permet de consulter l'historique des parties disputées.
- **Impact Produit & UX** :
  Rupture de la boucle d'apprentissage : l'application favorise le jeu réflexe au détriment de la remédiation pédagogique et de la consolidation des compétences scolaires.
- **Recommandation technique de remédiation** :
  1. Ajouter un bouton « Revoir mes erreurs » dans `BattleFinishedView` dépliant les questions manquées avec l'analyse mathématique associée.
  2. Ajouter une sous-section « Historique des duels » sur l'écran de profil.

---

#### UI-06 — Absence d'interception du bouton retour système (`PopScope`) dans le formulaire d'onboarding
- **Sévérité** : `Majeur`
- **Fichier & Lignes** : `lib/auth/ui/onboarding_screen.dart`, lignes 139 à 181
- **Description factuelle** :
  L'écran `OnboardingScreen` orchestre 4 étapes séquentielles. Le bouton d'interface `Retour` en bas d'écran gère le recul pas à pas (`_handleBack()`). En revanche, le `Scaffold` n'est pas enveloppé dans un widget `PopScope`. Tout appui sur le bouton retour physique d'Android ou geste de glissement retour sur iOS à l'étape 3 ou 4 ferme brutalement l'écran sans persistance des choix.
- **Impact Produit & UX** :
  Friction à l'entrée de l'application et perte de conversion des nouveaux inscrits.
- **Recommandation technique de remédiation** :
  Envelopper le `Scaffold` dans un `PopScope(canPop: _stepIndex == 0, onPopInvokedWithResult: (didPop, _) { if (!didPop && _stepIndex > 0) _handleBack(); })`.

---

#### UI-07 — Absence complète de procédure de réinitialisation de mot de passe (« Mot de passe oublié »)
- **Sévérité** : `Majeur`
- **Fichier & Lignes** : `lib/auth/ui/sign_in_screen.dart`, lignes 180 à 280
- **Description factuelle** :
  Le formulaire d'authentification ne propose aucun lien « Mot de passe oublié ? » ni boîte de dialogue de réinitialisation par courriel.
- **Impact Produit & UX** :
  Les collégiens et lycéens oubliant leur mot de passe sont définitivement bloqués hors de leur compte et contraints d'en recréer un nouveau, fragmentant leurs progrès et leur cote Elo.
- **Recommandation technique de remédiation** :
  Insérer un bouton d'action sous le mot de passe déclenchant `supabase.auth.resetPasswordForEmail(email)`.

---

#### UI-08 — Absence de contrainte de largeur maximale (`maxWidth`) sur résolutions Tablettes et Web
- **Sévérité** : `Majeur`
- **Fichier & Lignes** : `lib/home/ui/home_screen.dart:77-80`, `lib/auth/ui/sign_in_screen.dart:134-137`, `lib/battle/ui/battle_screen.dart:114-128`, `lib/subjects/ui/courses_screen.dart:79-82`
- **Description factuelle** :
  Les scaffolds principaux étendent leurs conteneurs sur 100% de la largeur d'écran sans encadrement contraint. Sur une tablette (iPad / tablette Android) ou sur desktop/web (1024px à 1920px), les cartes d'options et boutons s'étirent sur toute la largeur, dégradant la lisibilité et l'ergonomie.
- **Impact Produit & UX** :
  Impression visuelle d'une simple application mobile déformée sur écran large.
- **Recommandation technique de remédiation** :
  Encapsuler le contenu dans un conteneur centré réutilisable `ConstrainedBox(constraints: BoxConstraints(maxWidth: 640), child: ...)`.

---

#### UI-09 — Masquage silencieux des erreurs réseau et absence de bouton « Réessayer »
- **Sévérité** : `Majeur`
- **Fichier & Lignes** : `lib/subjects/ui/courses_screen.dart:93-104`, `lib/subjects/ui/course_detail_screen.dart:23-47`, `lib/leaderboard/ui/leaderboard_screen.dart:105-108`
- **Description factuelle** :
  Dans `CoursesScreen`, le `FutureBuilder` ne teste pas `snapshot.hasError` : en cas d'échec réseau, `snapshot.data` est nul et le composant affiche à tort « Aucune fiche disponible pour cette recherche ». Dans `LeaderboardScreen`, un message d'erreur statique sans action de réessai est présenté.
- **Impact Produit & UX** :
  En contexte de réseau mobile instable (courant en Afrique de l'Ouest), l'utilisateur reste coincé sans pouvoir relancer la requête.
- **Recommandation technique de remédiation** :
  Traiter systématiquement `hasError` et proposer un bouton tactile `PressableButton(label: 'Réessayer')`.

---

#### UI-10 — Démarrage abrupt du duel sans écran de face-off ni compte à rebours de préparation
- **Sévérité** : `Mineur`
- **Fichier & Lignes** : `lib/battle/ui/battle_screen.dart:115-128` ; `lib/battle/logic/battle_providers.dart:197-211`
- **Description factuelle** :
  Dès l'appariement d'un adversaire, l'état bascule immédiatement vers la question 1 avec démarrage instantané du chrono de 15s, sans écran de présentation des adversaires ni décompte « 3... 2... 1... Prêt ? ».
- **Impact Produit & UX** :
  Effet de surprise pénalisant l'élève sur la première question du duel.
- **Recommandation technique de remédiation** :
  Insérer une transition `BattleStatus.countdown` de 2 secondes affichant les deux avatars et blasons de ligue avant le premier round.

---

#### UI-11 — Colonnes non flexibles dans le comparateur de niveau risquant un débordement textuel
- **Sévérité** : `Mineur`
- **Fichier & Lignes** : `lib/profile/ui/level_upgrade_modal.dart`, lignes 231 à 252
- **Description factuelle** :
  Le widget `_buildLevelComparison` place deux `Column` non flexibles dans un `Row(mainAxisAlignment: MainAxisAlignment.spaceAround)`. Pour des libellés longs (ex: « Terminale Série A2 »), les libellés entrent en collision avec la flèche centrale.
- **Impact Produit & UX** :
  Risque d'écornure textuelle et de débordement cosmétique dans la modale.
- **Recommandation technique de remédiation** :
  Remplacer les colonnes directes par des `Expanded(child: Column(...))`.

---

#### UI-12 — Application hétérogène de la police tabulaire sur des scores et rangs isolés
- **Sévérité** : `Mineur`
- **Fichier & Lignes** : `lib/leaderboard/ui/school_leaderboard_view.dart:182` ; `lib/battle/ui/battle_finished_view.dart:83`
- **Description factuelle** :
  Dans `SchoolLeaderboardView`, le rang `#$rank` utilise la police proportionnelle *Archivo* au lieu de la police tabulaire *JetBrains Mono*, contrairement à l'écran de classement général des élèves.
- **Impact Produit & UX** :
  Déviation mineure par rapport à l'exigence de typographie tabulaire stricte stipulée dans `ELMAS.md §5`.
- **Recommandation technique de remédiation** :
  Harmoniser l'utilisation de `AppTypography.number` ou lui associer `FontFeature.tabularFigures()`.

---

#### UI-13 — Absence d'indicateurs visuels de complétion/maîtrise sur les nœuds du parcours de cours
- **Sévérité** : `Suggestion`
- **Fichier & Lignes** : `lib/subjects/ui/course_path_card.dart`, lignes 121 à 221
- **Description factuelle** :
  Chaque carte de sentier de cours `CoursePathCard` présente le même aspect visuel statique sans pastille de validation ou coche indiquant que le quiz du chapitre a été maîtrisé.
- **Impact Produit & UX** :
  L'élève ne perçoit pas visuellement la progression de ses révisions au fil du sentier académique.
- **Recommandation technique de remédiation** :
  Afficher une puce d'état (coche verte ou étoile) sur le nœud numéroté dès lors que le quiz de révision correspondant a été réussi.

---

## 4. Section 2 : Audit Architecture Logicielle et Qualité de Code — Exigence R2

### 4.1 Analyse du Respect de la Règle des 350 Lignes d'ELMAS.md (§2)
La charte **ELMAS.md §2** stipule sans équivoque :  
> *"350 lignes maximum par fichier, sans exception de confort. Un fichier qui approche cette limite est un signal : il fait probablement plusieurs choses et doit être découpé avant d'être étendu, pas après."*

L'inventaire automatisé réalisé sur les 94 fichiers Dart révèle les résultats suivants :
- **Conformité globale actuelle** : Aucun fichier ne dépasse formellement 351 lignes.
- **Plafond atteint** : `lib/design_system/widgets/duo_top_bar.dart` compte **350 lignes de code brutes** (351 lignes avec le retour chariot terminal).
- **Concentration critique** : 10 fichiers se situent dans la zone rouge d'alerte (entre 305 et 348 lignes), démontrant une accumulation de responsabilités multiples dans des fichiers uniques.

#### Tableau Exhaustif des Fichiers Approchant ou Atteignant le Plafond des 350 Lignes

| Chemin du Fichier Dart | Lignes (`ReadAllLines`) | Lignes (+ Terminaison) | Statut ELMAS.md §2 | Responsabilités Multiples Identifiées |
|:---|:---:|:---:|:---:|:---|
| `lib/design_system/widgets/duo_top_bar.dart` | **350** | **351** | **Plafond Atteint** | Barre supérieure + sélecteur modal de matière (88 l.) + dialogue streak (27 l.) + dialogue Elo (27 l.). Importe directement les données de cours. |
| `lib/quiz/data/official_curriculum_questions.dart` | 348 | 349 | Zone critique (<350) | Banque de questions statiques en dur dans un fichier source Dart. Tout ajout de question provoquera un dépassement immédiat. |
| `lib/auth/ui/onboarding_screen.dart` | 345 | 346 | Zone critique (<350) | Formulaire multi-étapes + contrôleurs + orchestration directe vers `ProfileRepository` + affichage des puces dans un fichier unique. |
| `lib/design_system/widgets/math_formatted_text.dart` | 344 | 345 | Zone critique (<350) | Tokenisation Markdown + parsing LaTeX TeX + rendu de tables GFM + grapheur de courbes. Boucle impérative de 94 lignes avec 10 `if` imbriqués. |
| `lib/battle/logic/battle_providers.dart` | 341 | 342 | Zone critique (<350) | `BattleNotifier` concentre le matchmaking, la simulation bot, les timers locaux, l'écoute websocket Realtime, le calcul de score et la persistance. |
| `lib/battle/ui/battle_screen.dart` | 331 | 332 | Zone critique (<350) | Écran complet : animations, round progress bar, écoute d'événements, gestion de pop confirmation et déclenchement d'effets de bord de monétisation. |
| `lib/subjects/ui/courses_screen.dart` | 326 | 327 | Zone critique (<350) | Liste des cours : sélecteur de matière, sélecteur de niveau invité, recherche textuelle, cache local `_lastFetchedKey` et appels repository statiques. |
| `lib/subjects/ui/course_detail_screen.dart` | 319 | 320 | Zone critique (<350) | Fiche de cours complète : appel statique du repository, en-tête de chapitre, sections théoriques TeX, boutons de quiz et modal de révision. |
| `lib/auth/ui/sign_in_screen.dart` | 314 | 315 | Zone critique (<350) | Connexion, inscription, 9 `setState`, contrôleurs de champs, bascule de visibilité de mot de passe, gestion d'erreurs et mode invité. |
| `lib/profile/ui/profile_screen.dart` | 311 | 312 | Zone critique (<350) | Fiche profil : en-tête avatar, onglets statistiques, liste d'amis, badges, demande de passage de classe et actions de déconnexion. |
| `lib/profile/ui/friends_tab_view.dart` | 305 | 306 | Zone critique (<350) | Liste d'amis, recherche d'élèves, gestion des demandes entrantes, suppression d'ami et invitation à un duel privé. |
| `lib/leaderboard/ui/leaderboard_screen.dart` | 299 | 300 | Dense | Classement général : podium top 3, liste scrollable des élèves, bascule division/ligue. |
| `lib/profile/ui/friends_section_cards.dart` | 298 | 299 | Dense | Cartes de statistiques sociales et demandes d'amis en attente. |
| `lib/leaderboard/ui/school_leaderboard_view.dart` | 294 | 295 | Dense | Classement officiel inter-établissements : podium des lycées, points et effectifs. |
| `lib/profile/ui/level_upgrade_modal.dart` | 291 | 292 | Dense | Formulaire modal de demande de passage en classe supérieure avec moyenne et pièce jointe. |
| `lib/design_system/widgets/math_graph_card.dart` | 280 | 281 | Dense | Rendu de courbes cartésiennes et géométriques avec `CustomPainter`. |
| `lib/subjects/ui/course_path_card.dart` | 263 | 264 | Dense | Nœud de sentier d'apprentissage gamifié. |
| `lib/play/ui/friend_room_dialog.dart` | 250 | 251 | Dense | Modal de création et saisie de code de salon privé d'ami. |
| `lib/subjects/data/syllabus_repository.dart` | 245 | 246 | Dense | Requêtes `courses` et normalisation de niveaux. |

---

### 4.2 Modularité par Domaine et Flux de Dépendances
1. **Organisation par Domaine Métier (ELMAS.md §1)** :
   - Le découpage en dossiers fonctionnels (`auth/`, `battle/`, `leaderboard/`, `monetization/`, `profile/`, `retention/`, `subjects/`) est formellement respecté.
   - Aucun dossier fourre-tout interdit (`utils/`, `helpers/`, `misc/`, `common/`) n'est présent à la racine, conformément à la charte.
2. **Inversion du Flux de Dépendance (Data vers Logic)** :
   - Une violation majeure du flux unidirectionnel (`UI → Logic → Data`) a été constatée : `battle_history_repository.dart` et `auth_repository.dart` importent `elo_calculator.dart` et exécutent des calculs de règles métier (XP, cotes Elo, seuils de promotion de ligue) directement dans la couche de données.
3. **Absence de Couche Logique dans `subjects/`** :
   - Le domaine `subjects` contourne l'architecture Riverpod du projet : il ne dispose d'aucun sous-dossier `logic/`. Les composants UI appellent directement des constantes statiques de `SyllabusRepository` et gèrent l'état via des `FutureBuilder` locaux, interdisant toute invalidation ou synchronisation globale de cache.

---

### 4.3 Fiches Détaillées des 12 Constats d'Architecture Logicielle

#### ARCH-01 — Atteinte du plafond strict des 350 lignes et concentration de responsabilités
- **Sévérité** : `Majeur`
- **Fichiers & Lignes** : `lib/design_system/widgets/duo_top_bar.dart:1-350` (350 lignes brutes, 351 avec saut de ligne final)
- **Description factuelle** :
  `duo_top_bar.dart` atteint la limite maximale de 350 lignes fixée par ELMAS.md §2. Ce composant concentre 4 responsabilités hétérogènes : la barre de statut de navigation, la modale de sélection de matière `_showSubjectPicker` (88 lignes), le dialogue explicatif de streak (27 lignes) et le dialogue de rang Elo (27 lignes). Il importe de surcroît directement `subjects/data/subjects_registry.dart`.
- **Impact** : Risque immédiat de franchissement du seuil au prochain ajout fonctionnel ; couplage indu du composant d'en-tête avec les données de cours.
- **Recommandation technique de remédiation** :
  Extraire `_showSubjectPicker` dans `lib/subjects/ui/subject_picker_bottom_sheet.dart`, et les deux dialogues d'information dans `lib/design_system/dialogs/`. Le fichier `duo_top_bar.dart` redescendra à moins de 120 lignes.

---

#### ARCH-02 — « Shotgun Surgery » & God Table `profiles` dispersée sur 7 domaines distincts
- **Sévérité** : `Critique`
- **Fichiers & Lignes** :
  - `lib/auth/data/auth_repository.dart:43` (`.from('profiles').upsert(...)`)
  - `lib/battle/data/battle_history_repository.dart:23, 50` (`.from('profiles').update(...)`)
  - `lib/battle/logic/battle_providers.dart:107` (`.from('profiles').select(...)`)
  - `lib/leaderboard/data/leaderboard_repository.dart:16, 23, 47` (`.from('profiles').select(...)`)
  - `lib/monetization/data/monetization_repository.dart:17, 41` (`.from('profiles').update(...)`)
  - `lib/profile/data/friendships_repository.dart:105` (`.from('profiles').select(...)`)
  - `lib/profile/data/profile_repository.dart:15, 51, 59` (`.from('profiles').upsert(...)`)
  - `lib/retention/data/retention_repository.dart:23, 54, 70, 75` (`.from('profiles').update(...)`)
- **Description factuelle** :
  La table Supabase `profiles` est manipulée et mutée directement par **8 fichiers répartis dans 7 domaines fonctionnels distincts**, sans passer par une interface ou un service unifié du domaine profil.
- **Impact** :
  Rupture directe d'ELMAS.md §3 (*Anti-Spaghetti & Pas de Shotgun Surgery*) : toute modification de schéma SQL ou renommage de colonne sur `profiles` exige de modifier 8 fichiers à travers l'ensemble du projet. Risque d'écrasements concurrents de colonnes.
- **Recommandation technique de remédiation** :
  Consacrer `ProfileRepository` comme le propriétaire exclusif de la table `profiles`. Remplacer les mutations directes par des fonctions PostgreSQL RPC ou des méthodes métier de `ProfileRepository`.

---

#### ARCH-03 — Inversion du flux de dépendances et calculs métier dans la couche de données
- **Sévérité** : `Critique`
- **Fichiers & Lignes** :
  - `lib/auth/data/auth_repository.dart:3, 47` (importe `../../battle/logic/elo_calculator.dart` et insère `EloCalculator.initialElo`)
  - `lib/battle/data/battle_history_repository.dart:4, 5, 28-59` (importe `../logic/battle_state.dart` et `../logic/elo_calculator.dart`, calcule XP, Elo, paliers et ligues)
- **Description factuelle** :
  Violation de la règle fondamentale ELMAS.md §1 (*« Une couche basse d'accès données n'importe jamais une couche haute »*). Des repositories de la couche `data/` calculent des règles métier d'XP, d'Elo et de rangs.
- **Impact** : Couplage fort entre domaines non corrélés (`auth` dépend de `battle`), logique métier dispersée et infalsifiable depuis le client.
- **Recommandation technique de remédiation** :
  Déplacer ces calculs dans un coordinateur logique ou les déléguer à une transaction RPC PostgreSQL sécurisée côté serveur. Supprimer l'import de `EloCalculator` dans `auth_repository.dart`.

---

#### ARCH-04 — Absence de couche logique (`logic/`) dans le domaine `subjects` et contournement de Riverpod
- **Sévérité** : `Majeur`
- **Fichiers & Lignes** :
  - `lib/subjects/ui/courses_screen.dart:24, 51-54` (`static const _repository = SyllabusRepository();`)
  - `lib/subjects/ui/course_detail_screen.dart:19, 23-25` (`static const _repository = SyllabusRepository();`)
- **Description factuelle** :
  Alors que tous les autres domaines disposent d'un sous-dossier `logic/` avec providers Riverpod, `subjects` n'a pas de couche logique. Les widgets instancient le repository via des constantes statiques et gèrent le cycle asynchrone avec des `FutureBuilder` et des clés de cache maison (`_lastFetchedKey`).
- **Impact** : Impossibilité d'invalider le cache des fiches de cours lors d'un changement de profil ou de niveau ; rupture d'homogénéité avec le reste du projet.
- **Recommandation technique de remédiation** :
  Créer `lib/subjects/logic/subjects_providers.dart` fournissant `coursesFamilyProvider` via `FutureProvider` ou `AsyncNotifier`, et migrer les vues vers `ref.watch()`.

---

#### ARCH-05 — Pollution de `design_system/widgets/` par des modales de domaine et des algorithmes de parsing
- **Sévérité** : `Majeur`
- **Fichiers & Lignes** :
  - `lib/design_system/widgets/kid_ad_dialog.dart:9` (importe `monetization`)
  - `lib/design_system/widgets/premium_pass_modal.dart:8` (importe `monetization`)
  - `lib/design_system/widgets/reward_chest_modal.dart:8-9` (importe `retention` et `profile`)
  - `lib/design_system/widgets/math_tex_sanitizer.dart:1-185` (classe algorithmique pure sans widget)
- **Description factuelle** :
  Le répertoire `design_system/widgets/` est utilisé comme fourre-tout pour des modales hautement couplées à des domaines fonctionnels spécifiques et pour un préprocesseur regex de chaînes LaTeX.
- **Impact** : Violation d'ELMAS.md §1 (modularité par domaine) ; le design system ne peut être extrait ou réutilisé isolément.
- **Recommandation technique de remédiation** :
  Déplacer les dialogues modaux dans les sous-dossiers `ui/` de leurs domaines respectifs (`monetization/ui/`, `retention/ui/`), et placer `math_tex_sanitizer.dart` dans `lib/design_system/math/` ou `lib/quiz/data/`.

---

#### ARCH-06 — Violation d'anti-spaghetti & rupture du SLA dans `math_formatted_text.dart`
- **Sévérité** : `Majeur`
- **Fichiers & Lignes** : `lib/design_system/widgets/math_formatted_text.dart:48-142` (`_buildMarkdownDocument`), 208-252 (`_buildMarkdownTable`)
- **Description factuelle** :
  `_buildMarkdownDocument` constitue un bloc monolithique impératif de 94 lignes avec boucle `while` à index manuel `i` et plus de 10 clauses conditionnelles `if (line.startsWith(...))` imbriquées. Il mêle tokenisation lexicale, parsing de blocs TeX multi-lignes, détection de tables GFM et création d'arbres de widgets Flutter. De plus, plusieurs fonctions privées acceptent 4 à 5 paramètres positionnels, violant la règle des 3 paramètres max d'ELMAS.md §3.
- **Impact** : Lisibilité très compromise, maintenance risquée du moteur d'équations, risques d'effets de bord lors de l'ajout de nouvelles syntaxes LaTeX.
- **Recommandation technique de remédiation** :
  Découpler le moteur en une passe de tokenisation pure produisant un AST typé (`FormulaNode`, `TableNode`, `ParagraphNode`), puis mapper cet AST vers les widgets. Regrouper les paramètres répétitifs dans un objet typé `MathTextStyleContext`.

---

#### ARCH-07 — Étouffement systématique des exceptions par `catch (_)` sans journalisation ni diagnostic
- **Sévérité** : `Majeur`
- **Fichiers & Lignes** : 18 occurrences répertoriées dans `lib/auth/data/auth_repository.dart:51`, `lib/battle/data/battle_history_repository.dart:87, 119`, `lib/battle/data/realtime_battle_service.dart:150, 161`, `lib/battle/logic/battle_providers.dart:30, 118`, `lib/leaderboard/data/leaderboard_repository.dart:36, 85`, `lib/monetization/data/monetization_repository.dart:26, 44`, `lib/profile/data/level_upgrade_repository.dart:86, 122`, `lib/quiz/data/questions_repository.dart:142`, `lib/retention/data/retention_repository.dart:36, 57, 79`, `lib/subjects/data/syllabus_repository.dart:57, 104`.
- **Description factuelle** :
  Les erreurs réseau, échecs de désérialisation JSON et refus de politiques RLS sont purement interceptées par `catch (_)` sans journalisation (`debugPrint` ou logger) ni notification utilisateur.
- **Impact** : Violation formelle d'ELMAS.md §8 (*« Toute erreur est gérée explicitement, jamais avalée silencieusement »*). Les pannes en production deviennent invisibles et impossibles à diagnostiquer.
- **Recommandation technique de remédiation** :
  Capturer le type et la stacktrace (`catch (e, st)`), journaliser via un service de diagnostic structuré et propager des erreurs typées vers les notifiers.

---

#### ARCH-08 — Rupture de l'injection de dépendances et couplage statique dans `BattleNotifier`
- **Sévérité** : `Majeur`
- **Fichiers & Lignes** : `lib/battle/logic/battle_providers.dart:22-33, 44-48, 103-121`
- **Description factuelle** :
  `BattleNotifier` instancie directement ses repositories dans `build()` via `Supabase.instance.client`, sans utiliser l'injection de dépendances Riverpod. Les dépôts de combat ne sont pas exposés sous forme de `Provider`.
- **Impact** : Impossibilité de mocker ou falsifier les repositories pour tester le moteur de jeu `BattleNotifier` dans les tests automatisés.
- **Recommandation technique de remédiation** :
  Exposer `questionsRepositoryProvider`, `realtimeBattleServiceProvider` et `battleHistoryRepositoryProvider`, et les injecter dans `BattleNotifier` via `ref.watch()`.

---

#### ARCH-09 — Fuite de l'orchestration de fin de partie dans la couche UI de `BattleScreen`
- **Sévérité** : `Majeur`
- **Fichiers & Lignes** : `lib/battle/ui/battle_screen.dart:87-103`
- **Description factuelle** :
  La vue `BattleScreen` écoute l'état et déclenche séquentiellement lors de la victoire 6 effets de bord à travers 3 domaines distincts : enregistrement de duel dans la rétention, invalidation du profil, invalidation du classement, avancement de palier, comptabilisation publicitaire et affichage différé de `KidAdDialog`.
- **Impact** : Si l'utilisateur quitte l'application ou si le widget est démonté avant l'exécution du délai de 900ms, la rétention n'est pas enregistrée et le profil n'est pas actualisé.
- **Recommandation technique de remédiation** :
  Centraliser l'orchestration des effets de fin de duel dans la méthode `_finishBattle()` de la couche logique métier.

---

#### ARCH-10 — Fragmentation structurelle du domaine de combat avec le dossier orphelin `lib/play/`
- **Sévérité** : `Mineur`
- **Fichiers & Lignes** : `lib/play/ui/friend_room_dialog.dart:1-250`
- **Description factuelle** :
  Le répertoire racine `lib/play/` ne contient aucun modèle, aucun provider, et n'héberge qu'un unique fichier de dialogue privé redirigeant vers `/battle`.
- **Impact** : Dispersion de la logique de duel ami entre deux répertoires racine distincts (`play/` et `battle/`), en contradiction avec ELMAS.md §1.
- **Recommandation technique de remédiation** :
  Déplacer `friend_room_dialog.dart` dans `lib/battle/ui/` et supprimer le répertoire `lib/play/`.

---

#### ARCH-11 — Fuite de concepts visuels UI (`Color`, `IconData`) dans les entités de données `subjects/data/`
- **Sévérité** : `Mineur`
- **Fichiers & Lignes** : `lib/subjects/data/subject_model.dart:1, 13, 14` ; `lib/subjects/data/subjects_registry.dart:1, 15...`
- **Description factuelle** :
  Le modèle `Subject` de la couche de données importe `package:flutter/material.dart` et stocke des propriétés de rendu visuel (`Color flatColor`, `IconData icon`).
- **Impact** : Couplage de la couche données avec le framework graphique Flutter, empêchant sa réutilisation dans un contexte Dart pur (CLI, workers de fond).
- **Recommandation technique de remédiation** :
  Remplacer ces champs par des jetons sémantiques textuels (`iconKey`, `colorToken`) et résoudre les instances graphiques dans le design system.

---

#### ARCH-12 — Fragilité de l'infrastructure de tests et absence de bibliothèques de mock
- **Sévérité** : `Majeur`
- **Fichiers & Lignes** : `pubspec.yaml:17-21` ; répertoires `test/unit/` (11 fichiers) et `test/widget/` (3 fichiers) ; absence de `integration_test/`
- **Description factuelle** :
  Les dépendances de développement ne contiennent aucun package de mocking (`mockito` ou `mocktail`). Les 61 tests actuels ne testent que des fonctions pures (calculateur d'Elo, JSON statiques) et 3 widgets isolés. Aucun test ne valide le comportement de `BattleNotifier`, les flux réseau Supabase ou la navigation complète d'onboarding.
- **Impact** : Risque critique de régression lors de la refactorisation de l'architecture ou de la sécurisation du backend.
- **Recommandation technique de remédiation** :
  Ajouter `mocktail` dans `dev_dependencies`, créer des mocks pour `SupabaseClient` et écrire des tests d'intégration simulant le parcours complet de l'élève.

---

## 5. Section 3 : Audit Backend Supabase et Sécurité — Exigence R3 (Partie 1)

### 5.1 Analyse des Politiques de Sécurité RLS et Permissions Supabase
L'application s'appuie sur Supabase comme Backend-as-a-Service. L'inspection des requêtes clientes révèle une faille de gouvernance majeure : les tables relationnelles sont exposées avec des permissions trop larges accordées au rôle `authenticated`.

En particulier, le client mobile exécute des requêtes de mise à jour directe sur des colonnes critiques :
- `profiles.is_premium` : élévation de privilèges sans contrôle de paiement (SEC-05).
- `profiles.elo`, `profiles.wins`, `profiles.total_xp` : falsification unilatérale de statistiques compétitives (SEC-02).
- `quiz_history` : insertion de faux historiques de scores sans vérification d'exécution réelle de quiz (SEC-03).

### 5.2 Audit de l'Infrastructure-as-Code (IaC) et Absence de Migrations SQL
Une vérification exhaustive du dépôt Git confirme l'**absence totale de dossier `supabase/` et de fichiers de migration SQL (`.sql`)** :
- Les tables, contraintes d'intégrité, index et politiques RLS ont été configurés manuellement via le dashboard web distant de Supabase.
- Aucune traçabilité de versionnement n'existe dans l'historique Git (`git log --all -- "**.sql"` renvoie 0 commit).
- Cette absence d'IaC empêche toute validation automatisée des règles de sécurité en CI/CD et rend impossible la réplication d'environnements de test ou de pré-production.

---

### 5.3 Fiches Détaillées des Constats Backend et Sécurité

#### SEC-05 — Élévation de privilèges et contournement d'achat (Pass Premium gratuit à vie)
- **Sévérité** : `Critique`
- **Fichiers & Lignes** : `lib/monetization/data/monetization_repository.dart`, lignes 33-47 ; `lib/monetization/logic/monetization_providers.dart`, lignes 83-86
- **Description factuelle** :
  La méthode `saveIsPremium(bool)` exécute directement :
  ```dart
  await client.from('profiles').update({'is_premium': isPremium}).eq('id', user.id);
  ```
  Le client met à jour unilatéralement la colonne `is_premium` sans passer par un serveur de validation de reçu Google Play Billing ou Apple StoreKit.
- **Scénario d'exploitation** :
  Un utilisateur authentifié peut forger une requête HTTPS `PATCH /rest/v1/profiles?id=eq.<uid>` avec le payload `{"is_premium": true}` via un outil d'inspection de requêtes ou un script Python, et s'octroyer le Pass VIP à vie sans débourser un centime.
- **Recommandation technique de remédiation** :
  1. Verrouiller la colonne en SQL : `REVOKE UPDATE (is_premium) ON profiles FROM authenticated;`.
  2. Valider les transactions côté serveur via une Supabase Edge Function sécurisée recevant les webhooks de store (Google Play Developer API / App Store Server Notifications).

---

#### SEC-08 — Absence totale de gestion d'Infrastructure-as-Code (IaC) pour Supabase
- **Sévérité** : `Majeur`
- **Fichiers** : Racine du projet (`.`). Absence totale de dossier `supabase/` et de fichiers `.sql`.
- **Description factuelle** :
  Aucune définition déclarative de la base de données, des tables, des triggers ou des politiques RLS n'est versionnée dans le dépôt Git.
- **Scénario d'exploitation** :
  En cas de corruption de la base, d'incident de configuration sur le projet Supabase distant ou de départ d'un administrateur, l'infrastructure ne peut pas être reconstituée de manière fiable.
- **Recommandation technique de remédiation** :
  Initialiser Supabase CLI (`supabase init`), exporter l'intégralité du schéma existant dans `supabase/migrations/` et ajouter un linter SQL (`supabase db lint`) dans le pipeline d'intégration continue.

---

#### SEC-09 — Vulnérabilité IDOR sur les tables `friendships` et `level_upgrade_requests`
- **Sévérité** : `Majeur`
- **Fichiers & Lignes** : `lib/profile/data/friendships_repository.dart:180-182, 194` ; `lib/profile/data/level_upgrade_repository.dart:103, 121`
- **Description factuelle** :
  Les requêtes de suppression/acceptation d'ami et de soumission de demande de surclassement ciblent des identifiants fournis par le client sans clause de propriété stricte dans la requête :
  ```dart
  await client.from('friendships').delete().eq('id', friendshipId);
  ```
- **Scénario d'exploitation** :
  Si la politique RLS associée autorise `DELETE USING (true)` ou omet de vérifier `auth.uid() = user_id OR auth.uid() = friend_id`, un attaquant peut supprimer arbitrairement les liens d'amitié d'autres élèves en itérant sur des identifiants.
- **Recommandation technique de remédiation** :
  Définir des politiques RLS strictes garantissant l'appartenance :
  `CREATE POLICY "friendships_delete_policy" ON friendships FOR DELETE USING (auth.uid() = user_id OR auth.uid() = friend_id);`.

---

#### SEC-10 — Requête non paginée sur la table `profiles` (Classement des Lycées)
- **Sévérité** : `Mineur` / `Performance`
- **Fichiers & Lignes** : `lib/leaderboard/data/leaderboard_repository.dart`, lignes 46-50
- **Description factuelle** :
  La méthode `fetchTopSchools()` extrait l'intégralité des lignes de la table `profiles` sans pagination ni filtre restrictif pour calculer en mémoire locale l'agrégation des points par lycée :
  ```dart
  final rows = await _client.from('profiles').select('school_name, city, elo, wins, losses').not('school_name', 'is', null);
  ```
- **Scénario d'exploitation** :
  Lorsque l'application atteindra 50 000 élèves inscrits, l'ouverture de l'onglet Lycées téléchargera plusieurs mégaoctets de données, saturera la mémoire vive des smartphones d'entrée de gamme et entraînera des coûts d'egress excessifs sur Supabase.
- **Recommandation technique de remédiation** :
  Créer une vue matérialisée ou une fonction RPC PostgreSQL `get_top_schools(limit_count int)` exécutant le regroupement `GROUP BY school_name, city` directement sur le serveur SQL.

---

#### SEC-11 — Isolation des clés d'environnement et politique de sécurité
- **Sévérité** : `Suggestion`
- **Fichiers & Lignes** : `lib/config/app_environment.dart:5-15`, `env.example.json`, `.gitignore:48`
- **Description factuelle** :
  Le projet injecte correctement `SUPABASE_ANON_KEY` via `--dart-define-from-file=env.json` et le fichier `env.json` est bien ignoré par Git.
- **Recommandation technique de remédiation** :
  Documenter explicitement dans `README.md` que la clé secrète `service_role_key` ne doit en aucun cas être injectée dans l'application cliente mobile, mais exclusivement réservée aux Supabase Edge Functions d'administration.

---

## 6. Section 4 : Audit Système Anticheat et Matchmaking — Exigence R3 (Partie 2)

### 6.1 Analyse Formelle et Statut Explicite sur la Fuite des Réponses (SEC-01)
Le principe fondamental de sécurité d'un jeu compétitif en ligne est la règle de la **Divulgation Minimale au Moment Opportun** (*Zero-Knowledge Answer Principle*) : un client ne doit jamais recevoir l'index de la réponse correcte ni son explication avant d'avoir formellement soumis son choix au serveur.

L'analyse du code source confirme formellement que **cette règle est totalement violée** :
- Dans `QuestionsRepository.fetchBattleQuestions()` (`questions_repository.dart:83-88`), le client télécharge la colonne JSON brute `questions` de la table `courses`.
- Le modèle Dart `QuizQuestion.fromJson` (`quiz_question.dart:13-21`) mappe directement :
  ```dart
  correctIndex: (json['correct_index'] ?? json['answer'] as num).toInt(),
  explanation: (json['explanation'] as String?) ?? '',
  ```
- La méthode `QuizQuestion.isCorrect(int selectedIndex)` teste la validité localement en mémoire vive.
- **Statut de l'Audit** : **VULNÉRABILITÉ CRITIQUE AVÉRÉE**. La bonne réponse circule en clair sur le réseau et réside dans la mémoire vive de l'application pendant les 15 secondes de réflexion du joueur. Tout outil de proxy réseau (Mitmproxy, Charles) ou script d'automatisation (Frida, script Python d'interception) permet de remporter 100% des duels de manière indétectable.

---

### 6.2 Analyse de la Falsification du Calcul Elo et des Scores Côté Client (SEC-02, SEC-03)
Dans l'architecture actuelle, **l'intégrité de la compétition est entièrement confiée au smartphone du joueur** :
1. **Falsification du Score (SEC-03)** : L'élève incrémente son propre compteur `state.playerScore` dans la mémoire vive (`battle_providers.dart:239-245`) et injecte lui-même le résultat dans la table `quiz_history` (`battle_history_repository.dart:70-83`). Aucune fonction serveur ne valide si les réponses étaient justes.
2. **Falsification de la Cote Elo (SEC-02)** : L'algorithme d'Elo (`EloCalculator.dart:85-112`) s'exécute localement. À la fin du match, le client mobile soumet directement un `UPDATE profiles` avec les colonnes `elo`, `elo_rank`, `elo_division`, `wins`, `win_streak`.
3. **Exploitation** : Un utilisateur disposant d'un compte peut envoyer une unique requête REST pour s'octroyer un Elo de 3 000 et le rang *Légende*, ruinant instantanément l'équité du classement national.

---

### 6.3 Analyse de la Rupture du Matchmaking 1v1 (SEC-04)
Le système de matchmaking en direct présente une rupture architecturale majeure :
1. **Désynchronisation Totale des Questions** :
   Dans `BattleNotifier.startMatchmaking()`, chaque client appelle `fetchBattleQuestions()` qui effectue un tirage aléatoire local `shuffle(Random())`. Le Joueur A et le Joueur B reçoivent des séries de 5 questions complètement distinctes.
2. **Évaluation Croisée Absurde** :
   Lorsqu'un joueur répond, il transmet `answerIndex` via websocket. L'adversaire évalue cette réponse par rapport à sa propre question locale (`state.currentQuestion.isCorrect(answerIndex)`).
3. **Collision de Salon Unique `ranked_lobby`** :
   Tous les joueurs classés rejoignent le même canal Realtime unique `battle:ranked_lobby`. Dès que plus de deux élèves recherchent un duel simultanément, les événements `player_joined` entrent en collision, générant des matchs fantômes et des déconnexions massives.

---

### 6.4 Fiches Détaillées des Constats Anticheat et Matchmaking

#### SEC-01 — Divulgation intégrale de la clé de correction dans le payload réseau et la mémoire vive
- **Sévérité** : `Critique`
- **Fichiers & Lignes** : `lib/quiz/data/questions_repository.dart:83-88, 107-115` ; `lib/quiz/data/quiz_question.dart:13-21, 26, 31`
- **Description factuelle** : Les champs `correct_index` et `explanation` sont systématiquement transmis au client avant le début de chaque round de question.
- **Impact** : Tricherie triviale et indétectable détruisant toute crédibilité académique.
- **Recommandation technique de remédiation** :
  Diviser le modèle en deux entités : `PublicQuizQuestion` (sans réponse) envoyée au client, et `PrivateQuizAnswer` conservée sur le serveur. La validation de la réponse doit se faire obligatoirement via une fonction RPC PostgreSQL sécurisée `submit_answer(match_id, question_id, chosen_index)` renvoyant uniquement un booléen.

---

#### SEC-02 — Calcul de la cote Elo côté client et mise à jour directe non restreinte de `profiles`
- **Sévérité** : `Critique`
- **Fichiers & Lignes** : `lib/battle/logic/elo_calculator.dart:85-112` ; `lib/battle/data/battle_history_repository.dart:42-60`
- **Description factuelle** : Le client calcule lui-même son nouveau rang Elo et modifie directement sa propre fiche utilisateur dans Supabase via `client.from('profiles').update({'elo': newElo})`.
- **Impact** : Falsification totale du classement national et destruction de l'équité compétitive.
- **Recommandation technique de remédiation** :
  Révoquer les droits d'écriture du rôle `authenticated` sur les colonnes compétitives (`elo`, `wins`, `win_streak`, `total_xp`). Créer une fonction RPC `finish_ranked_match(match_id)` exécutée en `SECURITY DEFINER` calculant atomiquement le delta Elo des deux rivaux sur le serveur PostgreSQL.

---

#### SEC-03 — Calcul de score client et insertion non vérifiée dans `quiz_history`
- **Sévérité** : `Critique`
- **Fichiers & Lignes** : `lib/battle/logic/battle_providers.dart:239-245` ; `lib/battle/data/battle_history_repository.dart:70-83`
- **Description factuelle** : Le score est incrémenté en mémoire locale et inséré directement sans vérification serveur.
- **Impact** : Possibilité d'injecter des milliers de parties parfaites via des scripts automatisés.
- **Recommandation technique de remédiation** :
  Interdire l'insertion directe dans `quiz_history` au rôle `authenticated`. Seul le moteur serveur doit acter l'issue d'une session.

---

#### SEC-04 — Rupture architecturale du Matchmaking 1v1 (Désynchronisation et Collision Lobby)
- **Sévérité** : `Critique`
- **Fichiers & Lignes** : `lib/battle/logic/battle_providers.dart:123-128, 156-175, 268-280` ; `lib/battle/data/realtime_battle_service.dart:55-83`
- **Description factuelle** :
  Tirage aléatoire local désynchronisé des questions entre les adversaires ; canal de broadcast Realtime unique `battle:ranked_lobby` provoquant des collisions dès > 2 joueurs.
- **Impact** : Duel multijoueur factice, questions différentes pour chaque joueur et instabilité réseau majeure.
- **Recommandation technique de remédiation** :
  Implémenter un système d'appariement serveur : table `matchmaking_queue` avec fonction RPC `join_ranked_queue(subject, level)`. Le serveur sélectionne 5 questions communes, crée une session `match_id` unique et ouvre un canal dédié `battle:match_<match_id>`.

---

#### SEC-06 — Minuterie locale de 15s sans référence temporelle serveur
- **Sévérité** : `Majeur`
- **Fichiers & Lignes** : `lib/battle/logic/battle_providers.dart:223-231` ; `lib/battle/logic/battle_state.dart:24, 40`
- **Description factuelle** : Le décompte de 15 secondes est géré par un `Timer.periodic` Dart local.
- **Impact** : Un joueur suspendant le thread de l'application bénéficie d'un temps infini pour chercher la réponse.
- **Recommandation technique de remédiation** :
  Le serveur horodate le début de la manche (`round_started_at = clock_timestamp()`). Toute réponse reçue après `round_started_at + 15s + marge_reseau` est rejetée pour dépassement de délai.

---

#### SEC-07 — Sortie de duel sans sanction (Rage-Quit immunisé et Win-Trading)
- **Sévérité** : `Majeur`
- **Fichiers & Lignes** : `lib/battle/logic/battle_providers.dart:321-326` ; `lib/battle/ui/battle_screen.dart:74-77`
- **Description factuelle** : L'abandon de duel (`abortBattle()`) annule les timers et quitte le websocket sans enregistrer de défaite ni de perte d'Elo.
- **Impact** : Un joueur en passe de perdre quitte simplement l'application pour protéger sa cote Elo et sa série de victoires.
- **Recommandation technique de remédiation** :
  Tout abandon ou déconnexion prolongée pendant une manche active doit être requalifié par le serveur en défaite par forfait (`forfeit`) avec attribution immédiate de la pénalité Elo maximale.

---

## 7. Section 5 : Plan d'Action Stratégique et Matrice de Priorisation

### 7.1 Matrice de Priorisation Criticité / Effort

```
             ┌────────────────────────────────────────────────────────┐
             │                                                        │
   ÉLEVÉ     │   [P0] SEC-04 (Matchmaking 1v1)                        │
             │   [P0] SEC-01 (Anticheat / Fuite Réponses)             │
             │   [P1] ARCH-12 (Infra Tests / Mocks)                   │
             │   [P1] ARCH-02 (Centralisation Profiles)               │
   EFFORT    │                                                        │
             │   [P0] SEC-02 & 03 (RPC Elo/Score)                     │
             │   [P0] SEC-05 (Sécurisation Premium)                   │
             │   [P0] UI-01 & UI-02 (Classement & Sync)               │
             │   [P1] ARCH-01 (Découpage duo_top_bar)                 │
   FAIBLE    │   [P1] UI-03, 04, 06, 07, 08 (Robustesse UI)          │
             │   [P2] UI-05, 10, 13 (Améliorations UX)                │
             │                                                        │
             └────────────────────────────────────────────────────────┘
                       MINEUR / MOYEN                 CRITIQUE
                                      IMPACT
```

---

### 7.2 Feuille de Route de Remédiation Priorisée

#### Phase 1 : P0 — Bloquants Immédiats (Sécurité, Anticheat & Intégrité)
*Objectif : Fermer les failles critiques de triche, rétablir l'intégrité du classement et corriger les bugs majeurs de gameplay.*
1. **Sécurisation Anticheat (SEC-01, SEC-02, SEC-03)** :
   - Masquer la colonne `correct_index` et l'explication aux rôles clients Supabase.
   - Créer les fonctions PostgreSQL RPC sécurisées (`submit_answer`, `finish_match`).
   - Révoquer les droits d'écriture sur les colonnes `elo`, `wins`, `is_premium` de la table `profiles`.
2. **Refonte du Matchmaking Multijoueur (SEC-04, UI-02)** :
   - Créer la table `matchmaking_queue` et la gestion de salons dédiés `battle:match_<match_id>`.
   - Synchroniser le tirage des 5 questions côté serveur pour les deux joueurs.
   - Instaurer une barrière de synchronisation par manche et un registre d'état complet `opponentAnswers`.
3. **Correctif du Classement Vidé (UI-01)** :
   - Supprimer la condition bloquante `entries.length >= 3` dans `leaderboard_screen.dart` et afficher tous les participants même si la ligue ne compte que 1 ou 2 élèves.
4. **Verrouillage de la Monétisation (SEC-05)** :
   - Valider le statut Premium exclusivement via webhook serveur lors de l'achat in-app.

#### Phase 2 : P1 — Majeurs / Court Terme (Architecture, Robustesse UI & Charte ELMAS.md)
*Objectif : Rétablir une architecture saine, respecter la charte ELMAS.md et fiabiliser l'expérience utilisateur.*
1. **Centralisation de `ProfileRepository` (ARCH-02)** :
   - Éliminer le Shotgun Surgery : faire de `ProfileRepository` la porte d'entrée unique de la table `profiles`.
2. **Allègement de `duo_top_bar.dart` (ARCH-01)** :
   - Extraire `subject_picker_bottom_sheet.dart` et les dialogues d'information pour ramener le composant à ~110 lignes.
3. **Gestion Rigoureuse des Erreurs (ARCH-07, UI-09)** :
   - Remplacer les 18 `catch (_)` silencieux par un logger d'infrastructure et propager les erreurs avec bouton « Réessayer » sur les écrans de cours et de classement.
4. **Robustesse Responsive et Formulaires (UI-03, UI-04, UI-06, UI-07, UI-08)** :
   - Sécuriser les `Row` de `DuoTopBar` et `ProfileStatsCard` contre les débordements `RenderFlex`.
   - Intégrer `PopScope` dans l'onboarding pour empêcher les abandons accidentels.
   - Ajouter le lien « Mot de passe oublié ? » sur l'écran de connexion.
   - Borner la largeur des scaffolds à 640px maximum (`maxWidth`) pour tablettes et navigateurs web.
5. **Assainissement du Design System et Moteur Mathématique (ARCH-05, ARCH-06)** :
   - Déplacer les modales métier (`kid_ad_dialog`, `premium_pass_modal`, `reward_chest_modal`) dans leurs domaines respectifs.
   - Refactoriser le parser de `math_formatted_text.dart` en séparant la tokenisation du rendu.
6. **Infrastructure-as-Code Supabase (SEC-08)** :
   - Initialiser Supabase CLI et commiter l'intégralité du schéma SQL dans `supabase/migrations/`.

#### Phase 3 : P2 — Mineurs / Moyen Terme (Pérennité des Tests & Confort Pédagogique)
*Objectif : Pérenniser la qualité de code par les tests et enrichir l'expérience d'apprentissage.*
1. **Infrastructure de Tests Automatisés (ARCH-12)** :
   - Ajouter `mocktail` aux `dev_dependencies`.
   - Rendre `BattleNotifier` injectable et tester son comportement temporel sous mocks.
   - Écrire des tests de bout en bout simulant le flux complet de l'élève.
2. **Complétude de la Boucle Pédagogique (UI-05)** :
   - Intégrer le « Carnet d'erreurs » post-match dans `BattleFinishedView` et l'historique des duels dans le profil.
3. **Harmonisation Ergonomique (UI-10, UI-11, UI-12, UI-13, ARCH-10, ARCH-11)** :
   - Insérer un décompte d'échauffement « 3... 2... 1... Prêt ? » avant le début des duels.
   - Harmoniser la police tabulaire sur les rangs d'établissement.
   - Ajouter des badges de complétion sur les nœuds du parcours de révision.
   - Supprimer le répertoire orphelin `lib/play/` en colocalisant le dialogue d'ami dans `lib/battle/ui/`.

---

## 8. Section 6 : Méthodologie et Procédures de Vérification Indépendante

Pour permettre à l'auditeur indépendant, à l'équipe d'assurance qualité ou à tout développeur tiers de vérifier immédiatement et objectivement l'exactitude de chacun des 36 constats, les procédures ci-dessous sont fournies.

### 8.1 Commandes PowerShell Reproductibles par Catégorie de Constat

#### 1. Contrôle Strict de la Longueur des Fichiers (ELMAS.md §2 & ARCH-01)
```powershell
# Liste tous les fichiers Dart de lib/ et test/ de plus de 300 lignes, triés par longueur
Get-ChildItem -Path lib, test -Recurse -Filter *.dart | ForEach-Object {
    [PSCustomObject]@{
        Path = $_.FullName.Replace((Get-Location).Path + '\', '')
        Lines = [System.IO.File]::ReadAllLines($_.FullName).Length
    }
} | Where-Object { $_.Lines -ge 300 } | Sort-Object -Property Lines -Descending | Format-Table -AutoSize
```
*Résultat attendu* : `lib/design_system/widgets/duo_top_bar.dart` apparaît en tête avec exactement 350 lignes, suivi des 10 fichiers entre 305 et 348 lignes documentés au §4.1.

#### 2. Détection du Shotgun Surgery sur la Table `profiles` (ARCH-02)
```powershell
# Détecte tous les fichiers accédant directement à la table 'profiles'
Get-ChildItem -Path lib -Recurse -Filter *.dart | Select-String -Pattern "\.from\(['\`"]profiles['\`"]\)" | Select-Object -Unique Path
```
*Résultat attendu* : 8 fichiers distincts répartis sur 7 domaines fonctionnels différents retournent des occurrences.

#### 3. Détection des Inversions de Dépendance Data → Logic (ARCH-03)
```powershell
# Détecte les imports d'une couche logic depuis une couche data
Get-ChildItem -Path lib/*/data -Recurse -Filter *.dart | Select-String -Pattern "import.*logic/"
```
*Résultat attendu* : Occurrences dans `auth_repository.dart` et `battle_history_repository.dart`.

#### 4. Détection des 18 Blocs `catch (_)` Silencieux (ARCH-07)
```powershell
# Recense tous les blocs d'interception d'erreur aveugle
Get-ChildItem -Path lib -Recurse -Filter *.dart | Select-String -Pattern "catch\s*\(_\)"
```
*Résultat attendu* : 18 occurrences réparties dans les repositories et notifiers.

#### 5. Contrôle de l'Absence d'Infrastructure-as-Code SQL (SEC-08)
```powershell
# Vérifie l'absence de fichiers SQL et de dossier Supabase dans le dépôt
Get-ChildItem -Recurse -Filter "*.sql"
Test-Path supabase
```
*Résultat attendu* : 0 fichier SQL trouvé et `Test-Path supabase` renvoie `$false`.

#### 6. Contrôle de la Fuite des Réponses en Mémoire (SEC-01)
```powershell
# Inspecte le modèle de question et l'interrogation Supabase
Select-String -Path "lib/quiz/data/quiz_question.dart" -Pattern "correctIndex"
Select-String -Path "lib/quiz/data/questions_repository.dart" -Pattern "\.select\(.*questions.*\)"
```
*Résultat attendu* : `correctIndex` et `explanation` sont désérialisés dès la réception du payload réseau.

#### 7. Contrôle du Zéro Emoji (ELMAS.md §5)
```powershell
# Recherche d'éventuels caractères emoji dans le code source Dart
python -c "import os, re; p=re.compile(r'[\U00010000-\U0010ffff]'); [(print(f'{root}/{f}'), exit(1)) for root,_,files in os.walk('lib') for f in files if f.endswith('.dart') and p.search(open(os.path.join(root,f), encoding='utf-8').read())]"
```
*Résultat attendu* : Aucun affichage et code de sortie 0 (0 emoji détecté).

---

### 8.2 Contrôle de Non-Régression et Intégrité du Code Source Existant
Conformément à la contrainte absolue d'intégrité stipulée dans l'exigence **R4**, cet audit technique n'a altéré aucun fichier source du dépôt.

#### Vérification Git :
```powershell
git status --porcelain
```
*Résultat attendu* : Seul le présent fichier `AUDIT_REPORT.md` figure comme fichier non suivi (`?? AUDIT_REPORT.md`). Aucun fichier de code existant n'est altéré par l'auditeur.

#### Vérification de la Suite de Tests :
```powershell
flutter test
```
*Résultat attendu* : L'intégralité des 61 tests unitaires et widget existants s'exécutent avec succès (`All tests passed!`).

---

*Fin du Rapport d'Audit Technique Global — NerdsBattle (`nerdsbattle_app`)*  
*Document certifié conforme à la Charte ElmasCore (`ELMAS.md`).*
