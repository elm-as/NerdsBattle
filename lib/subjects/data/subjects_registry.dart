import 'package:flutter/material.dart';
import 'subject_model.dart';

/// Registre des matières aligné sur le programme officiel ivoirien et francophone.
abstract final class SubjectsRegistry {
  static const all = <Subject>[
    Subject(
      id: 'maths',
      name: 'Mathématiques',
      shortName: 'Maths',
      flatColor: Color(0xFF0E9F8E),
      icon: Icons.calculate_outlined,
      seriesAvailability: ['A', 'A1', 'C', 'D'],
    ),
    Subject(
      id: 'physique',
      name: 'Physique-Chimie',
      shortName: 'PC',
      flatColor: Color(0xFF2457D6),
      icon: Icons.science_outlined,
      seriesAvailability: ['A', 'C', 'D'],
    ),
    Subject(
      id: 'svt',
      name: 'Sciences de la Vie et de la Terre',
      shortName: 'SVT',
      flatColor: Color(0xFF3FA34D),
      icon: Icons.biotech_outlined,
      seriesAvailability: ['A', 'C', 'D'],
    ),
    Subject(
      id: 'philosophie',
      name: 'Philosophie',
      shortName: 'Philo',
      flatColor: Color(0xFF7C4DFF),
      icon: Icons.psychology_outlined,
      seriesAvailability: null,
    ),
    Subject(
      id: 'francais',
      name: 'Français & Littérature',
      shortName: 'Français',
      flatColor: Color(0xFFE0A21B),
      icon: Icons.menu_book_outlined,
      seriesAvailability: null,
    ),
    Subject(
      id: 'histoire',
      name: 'Histoire-Géographie',
      shortName: 'HG',
      flatColor: Color(0xFFC8502F),
      icon: Icons.public_outlined,
      seriesAvailability: null,
    ),
    Subject(
      id: 'anglais',
      name: 'Anglais',
      shortName: 'Anglais',
      flatColor: Color(0xFFD2336B),
      icon: Icons.translate_outlined,
      seriesAvailability: null,
    ),
    Subject(
      id: 'edhc',
      name: 'Éducation aux Droits de l\'Homme',
      shortName: 'EDHC',
      flatColor: Color(0xFF00897B),
      icon: Icons.gavel_outlined,
      seriesAvailability: null,
    ),
  ];

  static Subject findById(String id) {
    return all.firstWhere((s) => s.id == id, orElse: () => all.first);
  }
}
