import 'package:flutter/material.dart';
import 'subject_model.dart';

/// Registre des matières aligné sur le programme officiel ivoirien et francophone.
///
/// Logique du système éducatif :
/// - Collège (6e-3e) : Tronc commun (LV2 dès la 4e, pas de Philo).
/// - Lycée (2nde A/C, 1re/Tle A1, A2, C, D) : Filtrage par niveau et par série.
abstract final class SubjectsRegistry {
  static const all = <Subject>[
    Subject(
      id: 'maths',
      name: 'Mathématiques',
      shortName: 'Maths',
      flatColor: Color(0xFF0E9F8E),
      icon: Icons.functions_rounded,
      seriesAvailability: ['A', 'A1', 'C', 'D'],
    ),
    Subject(
      id: 'physique',
      name: 'Physique-Chimie',
      shortName: 'PC',
      flatColor: Color(0xFF2457D6),
      icon: Icons.science_rounded,
      seriesAvailability: ['A', 'C', 'D'],
    ),
    Subject(
      id: 'svt',
      name: 'Sciences de la Vie et de la Terre',
      shortName: 'SVT',
      flatColor: Color(0xFF3FA34D),
      icon: Icons.biotech_rounded,
      seriesAvailability: ['A', 'C', 'D'],
    ),
    Subject(
      id: 'philosophie',
      name: 'Philosophie',
      shortName: 'Philo',
      flatColor: Color(0xFF7C4DFF),
      icon: Icons.psychology_rounded,
      seriesAvailability: null,
    ),
    Subject(
      id: 'francais',
      name: 'Français & Littérature',
      shortName: 'Français',
      flatColor: Color(0xFFD97706),
      icon: Icons.menu_book_rounded,
      seriesAvailability: null,
    ),
    Subject(
      id: 'histoire',
      name: 'Histoire-Géographie',
      shortName: 'HG',
      flatColor: Color(0xFFC8502F),
      icon: Icons.public_rounded,
      seriesAvailability: null,
    ),
    Subject(
      id: 'anglais',
      name: 'Anglais',
      shortName: 'Anglais',
      flatColor: Color(0xFFD2336B),
      icon: Icons.translate_rounded,
      seriesAvailability: null,
    ),
    Subject(
      id: 'edhc',
      name: 'Éducation aux Droits de l\'Homme',
      shortName: 'EDHC',
      flatColor: Color(0xFF00897B),
      icon: Icons.gavel_rounded,
      seriesAvailability: null,
    ),
    Subject(
      id: 'espagnol',
      name: 'Espagnol (LV2)',
      shortName: 'Espagnol',
      flatColor: Color(0xFFE65100),
      icon: Icons.forum_rounded,
      seriesAvailability: ['A', 'A1', 'A2'],
    ),
    Subject(
      id: 'allemand',
      name: 'Allemand (LV2)',
      shortName: 'Allemand',
      flatColor: Color(0xFF546E7A),
      icon: Icons.account_balance_rounded,
      seriesAvailability: ['A', 'A1', 'A2'],
    ),
    Subject(
      id: 'education-musicale',
      name: 'Éducation Musicale',
      shortName: 'Musique',
      flatColor: Color(0xFF8E24AA),
      icon: Icons.music_note_rounded,
      seriesAvailability: null,
    ),
    Subject(
      id: 'eps',
      name: 'Éducation Physique & Sportive',
      shortName: 'EPS',
      flatColor: Color(0xFF00ACC1),
      icon: Icons.directions_run_rounded,
      seriesAvailability: null,
    ),
  ];

  /// Normalise les identifiants de matière (ex: `histoire_geo` -> `histoire`).
  static String normalizeId(String id) {
    final cleaned = id.trim().toLowerCase();
    return cleaned == 'histoire_geo' ? 'histoire' : cleaned;
  }

  /// Retourne une matière par son identifiant (gère l'alias historique `histoire_geo` -> `histoire`).
  static Subject findById(String id) {
    final normalized = normalizeId(id);
    return all.firstWhere((s) => s.id == normalized, orElse: () => all.first);
  }

  /// Extrait la série scolaire éventuelle d'un identifiant de niveau (ex: `terminale-a2` -> `A2`).
  static String? extractSeries(String level) {
    final parts = level.trim().toLowerCase().split('-');
    if (parts.length < 2) return null;
    final tail = parts.last.toUpperCase();
    if (const {'A', 'A1', 'A2', 'C', 'D'}.contains(tail)) {
      return tail;
    }
    return null;
  }

  /// Indique si une matière est au programme d'un niveau et d'une série donnés.
  /// Règle officielle :
  /// - LV2 (Espagnol, Allemand) dès la 4e, et au lycée dans les séries littéraires (A, A1, A2).
  /// - Philosophie dès la 1ère.
  /// - Filtrage par série si la série est précisée dans `level` (ex: `terminale-a2`).
  static bool isAvailableForLevel(String subjectId, String level) {
    final normalizedId = subjectId == 'histoire_geo' ? 'histoire' : subjectId;
    final cleanLevel = level.split('-').first.trim().toLowerCase();

    if (normalizedId == 'philosophie') {
      return cleanLevel == 'premiere' || cleanLevel == 'terminale';
    }
    if (normalizedId == 'espagnol' || normalizedId == 'allemand') {
      if (cleanLevel == 'sixieme' || cleanLevel == 'cinquieme') {
        return false;
      }
    }

    final series = extractSeries(level);
    if (series != null) {
      final subject = findById(normalizedId);
      return subject.isAvailableForSeries(series);
    }

    return true;
  }

  /// Retourne les matières enseignées pour un niveau scolaire donné.
  static List<Subject> getSubjectsForLevel(String level) {
    if (level.isEmpty || level.toLowerCase() == 'tous') return all;
    return all.where((s) => isAvailableForLevel(s.id, level)).toList();
  }
}
