import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';

/// Composant dédié à la sélection de la pièce justificative (bulletin, attestation) et des informations scolaires.
class LevelUpgradeProofCard extends StatelessWidget {
  const LevelUpgradeProofCard({
    super.key,
    required this.selectedProofType,
    required this.onProofTypeChanged,
    required this.averageController,
    required this.schoolController,
  });

  final String selectedProofType;
  final ValueChanged<String> onProofTypeChanged;
  final TextEditingController averageController;
  final TextEditingController schoolController;

  static const proofTypes = [
    'Bulletin de notes officiel (3e trimestre)',
    'Attestation de passage du conseil de classe',
    'Relevé de notes / Diplôme du BEPC',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDocumentSelector(),
        const SizedBox(height: 18),
        _buildAcademicInputs(),
      ],
    );
  }

  Widget _buildDocumentSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.canvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.description_rounded,
                color: AppPalette.duoBlue,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'PIÈCE JUSTIFICATIVE OFFICIELLE',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(color: AppPalette.duoBlue),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: selectedProofType,
            isExpanded: true,
            dropdownColor: AppPalette.panelRaised,
            style: const TextStyle(color: AppPalette.ink, fontSize: 13),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: AppPalette.panelRaised,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppPalette.border),
              ),
            ),
            items: proofTypes
                .map(
                  (t) => DropdownMenuItem(
                    value: t,
                    child: Text(t, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (val) {
              if (val != null) onProofTypeChanged(val);
            },
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                color: AppPalette.duoGreen,
                size: 16,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Document officiel joint au dossier de passage',
                  style: TextStyle(color: AppPalette.inkSoft, fontSize: 11),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAcademicInputs() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'MOYENNE (/20)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: averageController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: AppTypography.number.copyWith(
                  color: AppPalette.ink,
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: AppPalette.panelRaised,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppPalette.border),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ÉTABLISSEMENT',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: schoolController,
                style: const TextStyle(color: AppPalette.ink, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Lycée / Collège',
                  isDense: true,
                  filled: true,
                  fillColor: AppPalette.panelRaised,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppPalette.border),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
