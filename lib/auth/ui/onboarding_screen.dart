import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_brand_assets.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../profile/logic/profile_providers.dart';
import '../../subjects/data/subjects_registry.dart';
import '../logic/auth_providers.dart';

enum _OnboardingStep { level, serie, subjects, school }

/// Écran d'onboarding obligatoire à la création de compte.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.nextPath});

  final String? nextPath;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _stepIndex = 0;
  String _selectedLevel = 'Terminale';
  String _selectedSerie = 'Série D';
  final Set<String> _selectedSubjects = {'maths', 'physique'};
  final _nameController = TextEditingController();
  final _schoolController = TextEditingController();
  bool _isLoading = false;

  static const _levels = ['Terminale', 'Première', 'Seconde', 'Troisième', 'Quatrième', 'Cinquième', 'Sixième'];
  static const _lyceeSeries = ['Série C', 'Série D', 'Série A1', 'Série A2'];
  static const _secondeSeries = ['Série C', 'Série A'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefillIdentity());
  }

  void _prefillIdentity() {
    final profile = ref.read(currentProfileProvider).value;
    final session = ref.read(sessionProvider).value;
    final initialName = profile?.name ?? (session?.user.userMetadata?['name'] as String?) ?? session?.user.email?.split('@').first ?? '';
    if (_nameController.text.isEmpty && initialName.isNotEmpty) _nameController.text = initialName;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _schoolController.dispose();
    super.dispose();
  }

  bool get _requiresSerie => _selectedLevel == 'Terminale' || _selectedLevel == 'Première' || _selectedLevel == 'Seconde';
  List<String> get _availableSeries => _selectedLevel == 'Seconde' ? _secondeSeries : _lyceeSeries;
  List<_OnboardingStep> get _activeSteps => [
        _OnboardingStep.level,
        if (_requiresSerie) _OnboardingStep.serie,
        _OnboardingStep.subjects,
        _OnboardingStep.school,
      ];

  String get _effectiveLevelSlug {
    if (!_requiresSerie) return _selectedLevel.toLowerCase();
    final serieToken = _selectedSerie.replaceAll('Série ', '').trim().toLowerCase();
    return '${_selectedLevel.toLowerCase()}-$serieToken';
  }

  void _syncSelectedSubjects() {
    if (_requiresSerie && !_availableSeries.contains(_selectedSerie)) {
      _selectedSerie = _availableSeries.first;
    }
    _selectedSubjects.removeWhere(
      (s) => !SubjectsRegistry.isAvailableForLevel(s, _effectiveLevelSlug),
    );
    if (_selectedSubjects.isEmpty) _selectedSubjects.add('maths');
  }

  void _onLevelSelected(String lvl) => setState(() {
        _selectedLevel = lvl;
        _syncSelectedSubjects();
      });

  void _onSerieSelected(String ser) => setState(() {
        _selectedSerie = ser;
        _syncSelectedSubjects();
      });

  Future<void> _handleComplete() async {
    final targetPath = widget.nextPath ?? '/';
    final session = ref.read(sessionProvider).value;
    if (session == null) return context.go(targetPath);

    setState(() => _isLoading = true);
    final playerTag = 'NERD-${1000 + Random().nextInt(9000)}';
    final school = _schoolController.text.trim();
    final name = _nameController.text.trim();

    try {
      await ref.read(profileRepositoryProvider).completeOnboarding(
            userId: session.user.id,
            name: name.isEmpty ? null : name,
            levelId: _effectiveLevelSlug,
            subjects: _selectedSubjects.toList(),
            schoolName: school.isEmpty ? null : school,
            playerTag: playerTag,
          );
      ref.invalidate(currentProfileProvider);
      await ref.read(currentProfileProvider.future);
      if (mounted) context.go(targetPath);
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur d\'enregistrement: $e')),
        );
      }
    }
  }

  void _handleNext() {
    if (_stepIndex < _activeSteps.length - 1) {
      setState(() => _stepIndex++);
    } else {
      _handleComplete();
    }
  }

  void _handleBack() {
    if (_stepIndex > 0) setState(() => _stepIndex--);
  }

  @override
  Widget build(BuildContext context) {
    final steps = _activeSteps;
    final safeIndex = _stepIndex.clamp(0, steps.length - 1);
    final currentStep = steps[safeIndex];

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildProgressRow(safeIndex + 1, steps.length),
              const SizedBox(height: 20),
              Expanded(
                child: switch (currentStep) {
                  _OnboardingStep.level => _buildSelectionStep(
                      title: 'Quel est ton niveau scolaire ?',
                      subtitle: 'Nous adapterons les questions officielles à ton programme.',
                      options: _levels,
                      isSelected: (lvl) => _selectedLevel == lvl,
                      onSelect: _onLevelSelected,
                    ),
                  _OnboardingStep.serie => _buildSelectionStep(
                      title: 'Quelle est ta série ?',
                      subtitle: 'Pour calibrer les coefficients et les matières de ta filière.',
                      options: _availableSeries,
                      isSelected: (ser) => _selectedSerie == ser,
                      onSelect: _onSerieSelected,
                    ),
                  _OnboardingStep.subjects => _buildSubjectsStep(),
                  _OnboardingStep.school => _buildSchoolStep(),
                },
              ),
              const SizedBox(height: 16),
              _buildNavigationButtons(safeIndex, steps.length),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressRow(int stepNumber, int totalSteps) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const BrandLogo(size: 26),
            const SizedBox(width: 8),
            Text(
              'NERDSBATTLE',
              style: AppTypography.label.copyWith(fontSize: 13, color: AppPalette.duoGreen, fontWeight: FontWeight.w900),
            ),
            const Spacer(),
            Text('Étape $stepNumber / $totalSteps', style: AppTypography.label.copyWith(color: AppPalette.inkSoft)),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: stepNumber / totalSteps,
          backgroundColor: AppPalette.panel,
          valueColor: const AlwaysStoppedAnimation(AppPalette.duoGreen),
          minHeight: 8,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }

  Widget _buildSelectionStep({
    required String title,
    required String subtitle,
    required List<String> options,
    required bool Function(String) isSelected,
    required void Function(String) onSelect,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.display),
        const SizedBox(height: 6),
        Text(subtitle, style: AppTypography.body),
        const SizedBox(height: 18),
        Expanded(
          child: ListView(
            children: [
              for (final opt in options)
                _buildOptionTile(label: opt, isSelected: isSelected(opt), onTap: () => onSelect(opt)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubjectsStep() {
    final availableSubjects = SubjectsRegistry.getSubjectsForLevel(_effectiveLevelSlug);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Tes matières favorites ?', style: AppTypography.display),
        const SizedBox(height: 6),
        const Text('Choisis au moins 1 matière pour tes duels d\'arène.', style: AppTypography.body),
        const SizedBox(height: 18),
        Expanded(
          child: ListView(
            children: [
              for (final sub in availableSubjects)
                _buildOptionTile(
                  label: sub.name,
                  icon: sub.icon,
                  isSelected: _selectedSubjects.contains(sub.id),
                  onTap: () => setState(() {
                    if (_selectedSubjects.contains(sub.id) && _selectedSubjects.length > 1) {
                      _selectedSubjects.remove(sub.id);
                    } else {
                      _selectedSubjects.add(sub.id);
                    }
                  }),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSchoolStep() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ton profil & ton lycée ?', style: AppTypography.display),
          const SizedBox(height: 8),
          const Text('Personnalise ton pseudo et représente ton établissement dans la Coupe des Lycées !', style: AppTypography.body),
          const SizedBox(height: 20),
          TextField(
            controller: _nameController,
            style: const TextStyle(color: AppPalette.ink, fontSize: 16),
            decoration: const InputDecoration(hintText: 'Ton pseudo ou prénom', prefixIcon: Icon(Icons.person_rounded, color: AppPalette.duoGreen)),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _schoolController,
            style: const TextStyle(color: AppPalette.ink, fontSize: 16),
            decoration: const InputDecoration(hintText: 'Optionnel : Ex. Lycée Classique d\'Abidjan', prefixIcon: Icon(Icons.school_rounded, color: AppPalette.duoGreen)),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile({required String label, required bool isSelected, required VoidCallback onTap, IconData? icon}) {
    final accent = isSelected ? AppPalette.duoGreenShadow : AppPalette.ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? AppPalette.successSurface : AppPalette.panelRaised,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isSelected ? AppPalette.duoGreen : AppPalette.border, width: isSelected ? 2.0 : 1.5),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: isSelected ? AppPalette.duoGreenShadow : AppPalette.inkSoft),
                const SizedBox(width: 12),
              ],
              Expanded(child: Text(label, style: AppTypography.title.copyWith(fontSize: 16, color: accent))),
              if (isSelected) const Icon(Icons.check_circle_rounded, color: AppPalette.duoGreen, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationButtons(int safeIndex, int totalSteps) {
    final isLastStep = safeIndex >= totalSteps - 1;
    return Row(
      children: [
        if (safeIndex > 0) ...[
          Expanded(
            flex: 1,
            child: PressableButton(label: 'Retour', tone: PressableTone.panel, onPressed: _handleBack),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          flex: 2,
          child: PressableButton(
            label: isLastStep ? 'Terminer & Jouer !' : 'Continuer',
            tone: PressableTone.green,
            isLoading: _isLoading,
            onPressed: _handleNext,
          ),
        ),
      ],
    );
  }
}
