import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_dialog_shell.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../data/level_upgrade_repository.dart';
import '../data/player_profile.dart';
import '../logic/profile_providers.dart';
import 'level_upgrade_proof_card.dart';

/// Modal officielle pour demander un passage en classe supérieure sur justificatif (bulletin ou attestation).
class LevelUpgradeModal extends ConsumerStatefulWidget {
  const LevelUpgradeModal({super.key, required this.profile});

  final PlayerProfile profile;

  static Future<void> show(BuildContext context, {required PlayerProfile profile}) {
    return showModalBottomSheet(
      context: context,
      barrierColor: appDialogBarrier,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LevelUpgradeModal(profile: profile),
    );
  }

  @override
  ConsumerState<LevelUpgradeModal> createState() => _LevelUpgradeModalState();
}

class _LevelUpgradeModalState extends ConsumerState<LevelUpgradeModal> {
  final _averageController = TextEditingController(text: '12.50');
  final _schoolController = TextEditingController();
  String _selectedProofType = LevelUpgradeProofCard.proofTypes.first;
  String _selectedSerie = 'Série D';
  bool _isSubmitting = false;

  static const _series = ['Série C', 'Série D', 'Série A1', 'Série A2'];

  @override
  void initState() {
    super.initState();
    _schoolController.text = widget.profile.schoolName ?? '';
  }

  @override
  void dispose() {
    _averageController.dispose();
    _schoolController.dispose();
    super.dispose();
  }

  String get _currentLevelId => widget.profile.levelId ?? 'terminale';

  String? get _nextBaseLevel => LevelUpgradeRepository.resolveNextAcademicLevel(_currentLevelId);

  bool get _requiresSerie => _nextBaseLevel == 'premiere' || _nextBaseLevel == 'terminale';

  String get _targetLevelId {
    final next = _nextBaseLevel;
    if (next == null) return _currentLevelId;
    if (_requiresSerie) {
      return '$next-${_selectedSerie.replaceAll(' ', '-').toLowerCase()}';
    }
    return next;
  }

  Future<void> _handleSubmit() async {
    final nextLevel = _nextBaseLevel;
    if (nextLevel == null) return;

    final avg = double.tryParse(_averageController.text.trim()) ?? 10.0;
    if (avg < 10.0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Le passage requiert une moyenne annuelle >= 10.00/20.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final repo = ref.read(levelUpgradeRepositoryProvider);

    try {
      await repo.submitUpgradeRequest(
        userId: widget.profile.id,
        currentLevel: _currentLevelId,
        targetLevel: _targetLevelId,
        documentName: '$_selectedProofType.pdf',
        schoolName: _schoolController.text.trim(),
        annualAverage: avg,
      );

      ref.invalidate(pendingUpgradeRequestProvider);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Dossier de passage vers ${LevelUpgradeRepository.formatLevelName(_targetLevelId)} soumis avec succès.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur d\'envoi: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final nextLevel = _nextBaseLevel;

    return Container(
      padding: EdgeInsets.only(
        top: 24,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      decoration: const BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),
            const SizedBox(height: 20),
            if (nextLevel == null) ...[
              _buildMaxLevelNotice(),
            ] else ...[
              _buildLevelComparison(nextLevel),
              const SizedBox(height: 18),
              if (_requiresSerie) ...[
                _buildSerieSelector(),
                const SizedBox(height: 18),
              ],
              LevelUpgradeProofCard(
                selectedProofType: _selectedProofType,
                onProofTypeChanged: (type) => setState(() => _selectedProofType = type),
                averageController: _averageController,
                schoolController: _schoolController,
              ),
              const SizedBox(height: 24),
              PressableButton(
                label: 'Transmettre mon dossier académique',
                tone: PressableTone.green,
                isLoading: _isSubmitting,
                onPressed: _handleSubmit,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppPalette.duoGreen.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.school_rounded, color: AppPalette.duoGreen, size: 24),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('PASSAGE DE CLASSE', style: AppTypography.label),
              SizedBox(height: 2),
              Text('Demande sur justificatif officiel', style: AppTypography.title),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.close_rounded, color: AppPalette.inkSoft),
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }

  Widget _buildMaxLevelNotice() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppPalette.canvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border, width: 2),
      ),
      child: Column(
        children: [
          const Icon(Icons.verified_rounded, color: AppPalette.duoYellow, size: 40),
          const SizedBox(height: 12),
          const Text('NIVEAU SUPÉRIEUR ATTEINT', style: AppTypography.title),
          const SizedBox(height: 6),
          Text(
            'Tu es actuellement en Terminale, la classe ultime de préparation au Baccalauréat.',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: AppPalette.inkMute),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelComparison(String nextLevel) {
    final currentLabel = LevelUpgradeRepository.formatLevelName(_currentLevelId);
    final targetLabel = LevelUpgradeRepository.formatLevelName(nextLevel);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.canvas,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border, width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Text('CLASSE ACTUELLE', style: AppTypography.label.copyWith(fontSize: 10)),
                const SizedBox(height: 4),
                Text(
                  currentLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.title.copyWith(fontSize: 15),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Icon(Icons.arrow_forward_rounded, color: AppPalette.duoGreen, size: 24),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  'CLASSE VISÉE',
                  style: AppTypography.label.copyWith(fontSize: 10, color: AppPalette.duoGreenLight),
                ),
                const SizedBox(height: 4),
                Text(
                  targetLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.title.copyWith(fontSize: 15, color: AppPalette.duoGreenLight),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSerieSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('FILIÈRE SCOLAIRE CIBLÉE', style: AppTypography.label),
        const SizedBox(height: 8),
        Row(
          children: _series.map((s) {
            final isSelected = s == _selectedSerie;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedSerie = s),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? AppPalette.duoGreen : AppPalette.canvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: isSelected ? AppPalette.duoGreen : AppPalette.border),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    s.replaceAll('Série ', ''),
                    style: TextStyle(
                      color: isSelected ? AppPalette.canvas : AppPalette.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
