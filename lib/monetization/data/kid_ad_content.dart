import 'package:flutter/material.dart';

/// Modèle de spot publicitaire éducatif et kid-friendly.
class KidAdContent {
  const KidAdContent({
    required this.title,
    required this.tagline,
    required this.message,
    required this.category,
    required this.icon,
  });

  final String title;
  final String tagline;
  final String message;
  final String category;
  final IconData icon;

  static const sampleAds = <KidAdContent>[
    KidAdContent(
      title: 'Grandes Écoles Scientifiques',
      tagline: 'Construis ton avenir dès le lycée',
      message:
          'Découvre les filières d\'ingénierie et d\'informatique pour transformer l\'Afrique et le monde.',
      category: 'Orientation & Métiers',
      icon: Icons.school_rounded,
    ),
    KidAdContent(
      title: 'Méthode de Mémorisation Active',
      tagline: 'Révise 2x plus vite avec la répétition espacée',
      message:
          'Faire 3 duels par jour vaut mieux que 5 heures de bachotage la veille de l\'examen.',
      category: 'Astuce d\'Apprentissage',
      icon: Icons.psychology_rounded,
    ),
    KidAdContent(
      title: 'Olympiades Nationales de Mathématiques',
      tagline: 'Rejoins les meilleurs esprits de ta promotion',
      message:
          'Entraîne-toi sur NerdsBattle et prépare les concours d\'excellence scolaire.',
      category: 'Culture & Concours',
      icon: Icons.emoji_events_rounded,
    ),
    KidAdContent(
      title: 'Club Robotique & Intelligence Artificielle',
      tagline: 'Passe de consommateur à créateur de technologie',
      message:
          'Apprends le code et la logique algorithmique pour créer tes propres applications.',
      category: 'Sciences & Avenir',
      icon: Icons.smart_toy_rounded,
    ),
  ];
}
