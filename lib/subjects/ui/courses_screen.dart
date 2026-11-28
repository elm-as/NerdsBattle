import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../design_system/widgets/responsive_content_frame.dart';
import '../../profile/data/level_upgrade_repository.dart';
import '../../profile/logic/profile_providers.dart';
import '../data/course_summary.dart';
import '../data/subjects_registry.dart';
import '../logic/subjects_providers.dart';
import 'course_path_card.dart';
import 'courses_filter_chips.dart';

/// Écran des cours et fiches mémos en parcours structuré façon Nomad / Mimo.
class CoursesScreen extends ConsumerStatefulWidget {
  const CoursesScreen({super.key});

  @override
  ConsumerState<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends ConsumerState<CoursesScreen> {
  final _searchController = TextEditingController();
  String _guestSelectedLevel = 'terminale';
  String _selectedSubjectId = 'maths';
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final lockedLevelId =
        (profile?.levelId != null && profile!.levelId!.trim().isNotEmpty)
            ? profile.levelId!.trim().toLowerCase()
            : null;
    final effectiveLevel = lockedLevelId ?? _guestSelectedLevel;
    final availableSubjects =
        SubjectsRegistry.getSubjectsForLevel(effectiveLevel);
    final effectiveSubjectId =
        availableSubjects.any((s) => s.id == _selectedSubjectId)
            ? _selectedSubjectId
            : (availableSubjects.isNotEmpty
                ? availableSubjects.first.id
                : 'maths');

    final query = (subjectId: effectiveSubjectId, levelId: effectiveLevel);
    final coursesAsync = ref.watch(subjectCoursesProvider(query));

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: ResponsiveContentFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(lockedLevelId, effectiveLevel),
              _buildSearchBar(),
              const SizedBox(height: 10),
              if (lockedLevelId == null) ...[
                GuestLevelChipsBar(
                  selectedLevelId: _guestSelectedLevel,
                  onSelectLevel: (levelId) =>
                      setState(() => _guestSelectedLevel = levelId),
                ),
                const SizedBox(height: 8),
              ],
              SubjectFilterChipsBar(
                subjects: availableSubjects,
                selectedSubjectId: effectiveSubjectId,
                onSelectSubject: (subjectId) =>
                    setState(() => _selectedSubjectId = subjectId),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: coursesAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: AppPalette.duoGreen,
                      strokeWidth: 3,
                    ),
                  ),
                  error: (_, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            size: 38,
                            color: AppPalette.inkMute,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Impossible de charger les fiches pour le moment.',
                            textAlign: TextAlign.center,
                            style: AppTypography.body,
                          ),
                          const SizedBox(height: 14),
                          PressableButton(
                            label: 'Réessayer',
                            tone: PressableTone.blue,
                            onPressed: () =>
                                ref.invalidate(subjectCoursesProvider(query)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (courses) => _buildCoursePath(
                    courses,
                    effectiveLevel,
                    effectiveSubjectId,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String? lockedLevelId, String effectiveLevel) {
    final formattedClass =
        LevelUpgradeRepository.formatLevelName(effectiveLevel);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('PARCOURS DE RÉVISION', style: AppTypography.label),
                SizedBox(height: 2),
                Text('Cours & Fiches Mémos', style: AppTypography.display),
              ],
            ),
          ),
          if (lockedLevelId != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppPalette.successSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppPalette.duoGreen, width: 1.6),
                boxShadow: const [
                  BoxShadow(
                    color: AppPalette.duoGreenShadow,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.school_rounded,
                    size: 14,
                    color: AppPalette.duoGreenShadow,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    formattedClass,
                    style: AppTypography.label.copyWith(
                      color: AppPalette.duoGreenShadow,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: TextField(
        controller: _searchController,
        onChanged: (value) =>
            setState(() => _searchQuery = value.trim().toLowerCase()),
        style: AppTypography.body.copyWith(color: AppPalette.ink),
        decoration: InputDecoration(
          hintText: 'Rechercher un chapitre ou une notion...',
          prefixIcon:
              const Icon(Icons.search_rounded, color: AppPalette.inkMute, size: 20),
          suffixIcon: _searchQuery.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(
                    Icons.clear_rounded,
                    color: AppPalette.inkMute,
                    size: 18,
                  ),
                  onPressed: () => setState(() {
                    _searchController.clear();
                    _searchQuery = '';
                  }),
                ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
      ),
    );
  }

  Widget _buildCoursePath(
    List<CourseSummary> courses,
    String effectiveLevel,
    String activeSubjectId,
  ) {
    final filtered = _searchQuery.isEmpty
        ? courses
        : courses
            .where((c) =>
                c.title.toLowerCase().contains(_searchQuery) ||
                c.summary.toLowerCase().contains(_searchQuery))
            .toList();

    final formattedLevel =
        LevelUpgradeRepository.formatLevelName(effectiveLevel);
    final activeSubject = SubjectsRegistry.findById(activeSubjectId);

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Aucune fiche disponible pour cette recherche.',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(color: AppPalette.inkMute),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        UnitHeaderCard(
          subject: activeSubject,
          levelLabel: formattedLevel,
          chapterCount: filtered.length,
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < filtered.length; i++)
          CoursePathCard(
            index: i,
            isLast: i == filtered.length - 1,
            course: filtered[i],
            subject: SubjectsRegistry.findById(filtered[i].subjectId),
            levelLabel: formattedLevel,
            onTap: () => context.push('/courses/${filtered[i].slug}'),
          ),
      ],
    );
  }
}
