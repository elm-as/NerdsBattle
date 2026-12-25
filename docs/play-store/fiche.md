# Fiche Play Store : NerdsBattle

À copier dans Play Console. Les limites de caractères de Google sont indiquées.

## Détails de l'application

**Nom de l'application** (30 caractères max)
NerdsBattle : révise en duel

**Description courte** (80 caractères max)
Révise en duel contre les élèves de ta classe. Maths, physique, SVT et plus.

**Description complète** (4 000 caractères max)

Réviser seul, c'est long. Réviser en duel, c'est une autre histoire.

NerdsBattle te met face à un élève de ton niveau : 5 questions de ton programme, chronomètre lancé, le plus juste et le plus rapide l'emporte. Chaque victoire te fait monter dans le classement de ta classe et rapporte des points à ton lycée.

⚔️ DES DUELS À TON NIVEAU
• Des adversaires de ta classe et de ta série, au plus près de ton Elo. Personne de libre ? Delaty, la mascotte, joue avec toi.
• 5 questions, 15 secondes chacune : une partie dure deux minutes.
• Entraînement solo sans risque pour ton Elo.
• Défie un ami par lien : il joue les mêmes questions quand il veut, sans créer de compte.

📚 TON PROGRAMME, PAS UN AUTRE
• Plus de 900 fiches de cours et 10 000 questions, de la 6e à la Terminale (séries A, C et D).
• Maths, physique-chimie, SVT, philosophie, français, histoire-géographie, anglais.
• Formules mathématiques affichées proprement, graphiques de fonctions inclus.
• Après chaque quiz, la correction détaillée de tes erreurs et un lien direct vers le chapitre à revoir.

🏆 DES CLASSEMENTS QUE TU PEUX GAGNER
• Ta ligue de la semaine : 12 élèves de ta classe, remise à zéro chaque lundi.
• Le classement de tes amis.
• Le classement des lycées : fais gagner ton établissement.
• Des rangs de Bronze à Légende, avec un objectif clair : le prochain palier.

🔥 UNE HABITUDE QUI TIENT
• Choisis ton rythme : 3, 5 ou 7 jours par semaine.
• 3 duels par jour pour ouvrir ta capsule du jour.
• Delaty, ta mascotte, t'accompagne et te dit quoi réviser en priorité.

🛡️ UN JEU JUSTE
• Résultats vérifiés par le serveur.
• Détection de la triche : changement d'application, réponses trop rapides.

Sans compte, tu peux jouer tout de suite. Crée un compte pour garder ta progression et apparaître dans les classements.

NerdsBattle est gratuit. L'app affiche au plus une publicité tous les 3 duels, jamais pendant une question. Le pass sans publicité (2 500 FCFA, paiement unique par Mobile Money ou carte) les retire toutes.

NerdsBattle est conçu en Côte d'Ivoire, pour les élèves qui préparent le BEPC et le BAC.

**Catégorie** : Éducation
**Tags** : Éducation, Quiz, Révision

**Coordonnées**
- E-mail : elmastresoroulobo@gmail.com
- Site web : https://nerdsbattle.netlify.app
- Politique de confidentialité : https://nerdsbattle.netlify.app/confidentialite

## Éléments graphiques (dans `docs/play-store/`)

| Élément | Fichier | Format demandé |
|---|---|---|
| Icône | `icone-512.png` | 512 × 512 PNG |
| Image de présentation | `presentation-1024x500.png` | 1024 × 500 PNG ou JPG |
| Captures téléphone | `captures/*.png` | 1080 × 1920, de 2 à 8 |

## Contenu de l'application (questionnaires)

**Politique de confidentialité** : https://nerdsbattle.netlify.app/confidentialite

**Accès à l'application** : « Toutes les fonctionnalités sont disponibles sans restriction d'accès ». Le mode invité donne accès à tout sauf au paiement ; si Google demande un compte de test, créer un compte par e-mail et le donner ici.

**Annonces** : Oui, l'application contient des annonces (Google AdMob, pub plein écran entre deux duels, au plus une tous les 3 duels, aucune avec le pass).

**Identifiant publicitaire** (Contenu de l'application > Identifiant publicitaire) : Non. L'autorisation AD_ID est retirée du manifeste (règles « Familles »).

**Classification du contenu** (questionnaire IARC)
- Catégorie : « Référence, actualités ou éducation ».
- Violence, sexualité, langage grossier, substances, jeux d'argent : Non.
- Interactions entre utilisateurs : Oui (les élèves voient les prénoms et les avatars des autres, peuvent s'ajouter en ami et se défier). Pas de chat libre.
- Partage de la position : Non.
- Achats numériques : Oui (pass à 2 500 FCFA).

**Public cible et contenu**
- Tranches d'âge : 9-12 ans, 13-15 ans, 16-17 ans, 18 ans et plus (règles « Familles » de Google).
- Pubs : AdMob (réseau agréé « Familles »), requêtes marquées « destinées aux enfants », contenu tous publics, pas d'identifiant publicitaire.
- L'app n'attire pas involontairement les enfants : Oui, elle s'adresse aux collégiens et lycéens.

**Sécurité des données**
- L'app collecte-t-elle des données ? Oui. Sont-elles chiffrées en transit ? Oui. L'utilisateur peut-il demander leur suppression ? Oui (lien : https://nerdsbattle.netlify.app/confidentialite#suppression).
- Données collectées par l'app elle-même, « Collectées », non « Partagées », nécessaires au fonctionnement (voir plus bas pour AdMob) :

| Type Google | Donnée | Utilisation |
|---|---|---|
| Informations personnelles : Nom | Prénom ou pseudo | Fonctionnalité de l'app, Gestion du compte |
| Informations personnelles : Adresse e-mail | E-mail du compte | Gestion du compte |
| Informations personnelles : Autres infos | Classe, établissement | Fonctionnalité de l'app |
| Photos et vidéos : Photos | Photo de profil (facultative) | Fonctionnalité de l'app |
| Activité dans l'app : Interactions | Réponses, scores, duels | Fonctionnalité de l'app, Prévention de la fraude |
| Activité dans l'app : Autres actions | Amis, défis | Fonctionnalité de l'app |
| Informations financières : Historique d'achats | Commandes du pass | Fonctionnalité de l'app |

Données de AdMob (SDK Google dans l'app Android), à déclarer en plus, « Collectées » et « Partagées », non facultatives :

| Type Google | Donnée | Utilisation |
|---|---|---|
| Identifiants de l'appareil ou autres : ID d'appareil | Identifiant d'appareil technique (pas l'identifiant publicitaire) | Publicité ou marketing, Analyse |
| Infos et performances de l'app : Diagnostics | Plantages et performances du SDK | Analyse |
| Position : Position approximative | Déduite de l'adresse IP | Publicité ou marketing |

Les paiements passent par SasPay : les numéros de carte et de Mobile Money ne sont pas collectés par l'app.

**Suppression du compte (URL)** : https://nerdsbattle.netlify.app/confidentialite#suppression

**Application d'actualités** : Non. **Application gouvernementale** : Non. **Fonctionnalités financières** : Non.
