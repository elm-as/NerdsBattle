import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_dialog_shell.dart';
import '../data/subject_model.dart';
import '../data/subjects_registry.dart';

/// Modale de sélection rapide de la matière d'entraînement et d'arène.
class SubjectPickerBottomSheet {
  const SubjectPickerBottomSheet._();

  static Future<void> show(
    BuildContext context, {
    required String currentSubject,
    String? availableLevel,
    ValueChanged<String>? onSelected,
  }) {
    HapticFeedback.selectionClick();
    final subjects =
        SubjectsRegistry.getSubjectsForLevel(availableLevel ?? 'tous');

    return showModalBottomSheet<void>(
      context: context,
      barrierColor: appDialogBarrier,
      isScrollControlled: true,
      backgroundColor: AppPalette.panelRaised,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.72,
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppPalette.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'CHOISIR UNE MATIÈRE D\'ARÈNE',
                  style: AppTypography.label,
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: subjects.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final subject = subjects[index];
                      final currentLower = currentSubject.toLowerCase();
                      final isSelected =
                          subject.shortName.toLowerCase() == currentLower ||
                              subject.name.toLowerCase() == currentLower ||
                              subject.id.toLowerCase() == currentLower;

                      return _SubjectPickerTile(
                        subject: subject,
                        isSelected: isSelected,
                        onTap: () {
                          Navigator.pop(ctx);
                          onSelected?.call(subject.id);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SubjectPickerTile extends StatelessWidget {
  const _SubjectPickerTile({
    required this.subject,
    required this.isSelected,
    required this.onTap,
  });

  final Subject subject;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppPalette.infoSurface : AppPalette.canvas,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppPalette.duoBlue : AppPalette.border,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(subject.icon, color: subject.flatColor, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                subject.name,
                style: AppTypography.title.copyWith(fontSize: 15),
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                color: AppPalette.duoBlue,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
