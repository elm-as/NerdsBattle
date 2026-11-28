import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../data/subject_model.dart';

/// Barre de sélection de classe affichée aux visiteurs non connectés.
class GuestLevelChipsBar extends StatelessWidget {
  const GuestLevelChipsBar({
    super.key,
    required this.selectedLevelId,
    required this.onSelectLevel,
  });

  static const _guestLevels = [
    ('terminale', 'Terminale'),
    ('premiere', 'Première'),
    ('seconde', 'Seconde'),
    ('troisieme', '3ème'),
    ('quatrieme', '4ème'),
    ('cinquieme', '5ème'),
    ('sixieme', '6ème'),
  ];

  final String selectedLevelId;
  final ValueChanged<String> onSelectLevel;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 4),
      child: Row(
        children: [
          for (var i = 0; i < _guestLevels.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _GuestLevelChip(
              label: _guestLevels[i].$2,
              isSelected: _guestLevels[i].$1 == selectedLevelId,
              onTap: () => onSelectLevel(_guestLevels[i].$1),
            ),
          ],
        ],
      ),
    );
  }
}

class _GuestLevelChip extends StatelessWidget {
  const _GuestLevelChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bezel =
        isSelected ? AppPalette.duoYellowShadow : AppPalette.borderBezel;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppPalette.duoYellow : AppPalette.panelRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? bezel : AppPalette.border,
            width: 1.6,
          ),
          boxShadow: [BoxShadow(color: bezel, offset: const Offset(0, 2.5))],
        ),
        child: Text(
          label,
          style: AppTypography.label.copyWith(
            color: isSelected ? AppPalette.onAccent : AppPalette.ink,
            fontWeight: FontWeight.w800,
            fontSize: 12,
            letterSpacing: 0.1,
          ),
        ),
      ),
    );
  }
}

/// Barre horizontale de filtrage par matière.
class SubjectFilterChipsBar extends StatelessWidget {
  const SubjectFilterChipsBar({
    super.key,
    required this.subjects,
    required this.selectedSubjectId,
    required this.onSelectSubject,
  });

  final List<Subject> subjects;
  final String selectedSubjectId;
  final ValueChanged<String> onSelectSubject;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 4),
      child: Row(
        children: [
          for (var i = 0; i < subjects.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _SubjectFilterChip(
              subject: subjects[i],
              isSelected: subjects[i].id == selectedSubjectId,
              onTap: () => onSelectSubject(subjects[i].id),
            ),
          ],
        ],
      ),
    );
  }
}

class _SubjectFilterChip extends StatelessWidget {
  const _SubjectFilterChip({
    required this.subject,
    required this.isSelected,
    required this.onTap,
  });

  final Subject subject;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = subject.flatColor;
    final bezel =
        isSelected ? AppPalette.bezelOf(color, 0.16) : AppPalette.borderBezel;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : AppPalette.panelRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? bezel : AppPalette.border,
            width: 1.6,
          ),
          boxShadow: [BoxShadow(color: bezel, offset: const Offset(0, 2.5))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              subject.icon,
              size: 16,
              color: isSelected ? AppPalette.onAccent : color,
            ),
            const SizedBox(width: 6),
            Text(
              subject.shortName,
              style: AppTypography.label.copyWith(
                color: isSelected ? AppPalette.onAccent : AppPalette.ink,
                fontWeight: FontWeight.w800,
                fontSize: 12,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
