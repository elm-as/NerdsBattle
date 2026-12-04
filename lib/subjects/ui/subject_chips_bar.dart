import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../data/subject_model.dart';

/// Barre horizontale unique de sélection de matière (Accueil, Cours…).
class SubjectChipsBar extends StatelessWidget {
  const SubjectChipsBar({
    super.key,
    required this.subjects,
    required this.selectedSubjectId,
    required this.onSelect,
    this.padding = EdgeInsets.zero,
  });

  final List<Subject> subjects;
  final String selectedSubjectId;
  final ValueChanged<String> onSelect;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (var i = 0; i < subjects.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            AppChip(
              label: subjects[i].name.length <= 16 ? subjects[i].name : subjects[i].shortName,
              icon: subjects[i].icon,
              color: subjects[i].flatColor,
              isSelected: subjects[i].id == selectedSubjectId,
              onTap: () => onSelect(subjects[i].id),
            ),
          ],
        ],
      ),
    );
  }
}

/// Puce de filtre commune : pleine et colorée quand elle est active.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
    this.color = AppPalette.ink,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: () {
          if (isSelected) return;
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            color: isSelected ? color : AppPalette.panelRaised,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: isSelected ? color : AppPalette.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: isSelected ? AppPalette.onAccent : color),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: AppTypography.label.copyWith(
                  color: isSelected ? AppPalette.onAccent : AppPalette.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
