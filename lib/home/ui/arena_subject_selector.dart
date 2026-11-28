import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../subjects/data/subjects_registry.dart';

class SubjectItem {
  const SubjectItem({
    required this.id,
    required this.label,
    required this.icon,
    this.color = AppPalette.duoBlue,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color color;
}

/// Sélecteur horizontal de matière d'arène aligné sur `SubjectsRegistry`.
class ArenaSubjectSelector extends StatelessWidget {
  const ArenaSubjectSelector({
    super.key,
    required this.selectedSubjectId,
    required this.onSubjectSelected,
    this.levelId,
  });

  final String selectedSubjectId;
  final ValueChanged<String> onSubjectSelected;
  final String? levelId;

  static List<SubjectItem> get subjects => SubjectsRegistry.all
      .map(
        (s) => SubjectItem(
          id: s.id,
          label: s.shortName,
          icon: s.icon,
          color: s.flatColor,
        ),
      )
      .toList();

  List<SubjectItem> _resolveAvailableSubjects() {
    final available = SubjectsRegistry.getSubjectsForLevel(levelId ?? 'tous');
    return available
        .map(
          (s) => SubjectItem(
            id: s.id,
            label: s.name.length <= 16 ? s.name : s.shortName,
            icon: s.icon,
            color: s.flatColor,
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _resolveAvailableSubjects();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'DISCIPLINE ACTIVE',
            style: AppTypography.label.copyWith(fontSize: 11, fontWeight: FontWeight.w800),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isSelected = item.id == selectedSubjectId;
              final bezel = isSelected ? AppPalette.bezelOf(item.color, 0.16) : AppPalette.borderBezel;

              return Padding(
                padding: EdgeInsets.only(right: index < items.length - 1 ? 8 : 0),
                child: GestureDetector(
                  onTap: () => onSubjectSelected(item.id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: isSelected ? item.color : AppPalette.panelRaised,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? bezel : AppPalette.border,
                        width: 1.8,
                      ),
                      boxShadow: [
                        BoxShadow(color: bezel, offset: const Offset(0, 3), blurRadius: 0),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.icon,
                          size: 16,
                          color: isSelected ? AppPalette.onAccent : item.color,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          item.label,
                          style: AppTypography.label.copyWith(
                            color: isSelected ? AppPalette.onAccent : AppPalette.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
