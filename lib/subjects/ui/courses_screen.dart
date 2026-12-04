import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/page_scaffolding.dart';
import '../../design_system/widgets/responsive_content_frame.dart';
import '../../profile/data/level_upgrade_repository.dart';
import '../../profile/logic/profile_providers.dart';
import '../data/course_summary.dart';
import '../data/subjects_registry.dart';
import '../logic/subjects_providers.dart';
import 'course_path_card.dart';
import 'subject_chips_bar.dart';

/// Onglet Cours : parcours de chapitres de la matière active (partagée avec l'accueil),
/// recherche, et accès direct fiche → quiz.
class CoursesScreen extends ConsumerStatefulWidget {
  const CoursesScreen({super.key, this.initialSubjectId});

  /// Matière imposée par l'URL (`/courses?subject=physique`).
  final String? initialSubjectId;

  @override
  ConsumerState<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends ConsumerState<CoursesScreen> {
  static const _guestLevels = [
    ('terminale', 'Terminale'),
    ('premiere', 'Première'),
    ('seconde', 'Seconde'),
    ('troisieme', '3ème'),
    ('quatrieme', '4ème'),
    ('cinquieme', '5ème'),
    ('sixieme', '6ème'),
  ];

  final _searchController = TextEditingController();
  String _guestSelectedLevel = 'terminale';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _applyRouteSubject();
  }

  @override
  void didUpdateWidget(covariant CoursesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSubjectId != widget.initialSubjectId) _applyRouteSubject();
  }

  void _applyRouteSubject() {
    final subjectId = widget.initialSubjectId;
    if (subjectId == null || subjectId.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(selectedSubjectProvider.notifier).select(subjectId);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() => setState(() {
        _searchController.clear();
        _searchQuery = '';
      });

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final lockedLevelId =
        (profile?.levelId != null && profile!.levelId!.trim().isNotEmpty)
            ? profile.levelId!.trim().toLowerCase()
            : null;
    final effectiveLevel = lockedLevelId ?? _guestSelectedLevel;
    final availableSubjects = SubjectsRegistry.getSubjectsForLevel(effectiveLevel);
    final effectiveSubjectId =
        resolveActiveSubject(ref.watch(selectedSubjectProvider), effectiveLevel).id;

    final query = (subjectId: effectiveSubjectId, levelId: effectiveLevel);
    final coursesAsync = ref.watch(subjectCoursesProvider(query));
    final formattedLevel = LevelUpgradeRepository.formatLevelName(effectiveLevel);

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: ResponsiveContentFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: 'Cours',
                subtitle: 'Lis la fiche, puis valide avec le quiz.',
                trailing: lockedLevelId == null
                    ? null
                    : AppHeaderBadge(label: formattedLevel, icon: Icons.school_rounded),
              ),
              _buildSearchBar(),
              const SizedBox(height: 12),
              if (lockedLevelId == null) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      for (var i = 0; i < _guestLevels.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        AppChip(
                          label: _guestLevels[i].$2,
                          color: AppPalette.ink,
                          isSelected: _guestLevels[i].$1 == _guestSelectedLevel,
                          onTap: () => setState(() => _guestSelectedLevel = _guestLevels[i].$1),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              SubjectChipsBar(
                subjects: availableSubjects,
                selectedSubjectId: effectiveSubjectId,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                onSelect: (id) => ref.read(selectedSubjectProvider.notifier).select(id),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: coursesAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppPalette.duoGreen, strokeWidth: 3),
                  ),
                  error: (_, _) => AppEmptyState(
                    icon: Icons.wifi_off_rounded,
                    title: 'Fiches indisponibles',
                    message: 'Vérifie ta connexion puis réessaie.',
                    actionLabel: 'Réessayer',
                    onAction: () => ref.invalidate(subjectCoursesProvider(query)),
                  ),
                  data: (courses) => _buildCoursePath(courses, formattedLevel, effectiveSubjectId),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _searchQuery = value.trim().toLowerCase()),
        style: AppTypography.body.copyWith(color: AppPalette.ink),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Rechercher un chapitre…',
          isDense: true,
          prefixIcon: const Icon(Icons.search_rounded, color: AppPalette.inkMute, size: 20),
          suffixIcon: _searchQuery.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Effacer',
                  icon: const Icon(Icons.close_rounded, color: AppPalette.inkMute, size: 18),
                  onPressed: _clearSearch,
                ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildCoursePath(
    List<CourseSummary> courses,
    String formattedLevel,
    String activeSubjectId,
  ) {
    final activeSubject = SubjectsRegistry.findById(activeSubjectId);
    final filtered = _searchQuery.isEmpty
        ? courses
        : courses
            .where((c) =>
                c.title.toLowerCase().contains(_searchQuery) ||
                c.summary.toLowerCase().contains(_searchQuery))
            .toList();

    if (courses.isEmpty) {
      return AppEmptyState(
        icon: activeSubject.icon,
        color: activeSubject.flatColor,
        title: 'Fiches en préparation',
        message: 'Les chapitres de ${activeSubject.name} arrivent bientôt pour ta classe.',
      );
    }
    if (filtered.isEmpty) {
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        title: 'Aucun chapitre trouvé',
        message: 'Aucun résultat pour « $_searchQuery » en ${activeSubject.shortName}.',
        actionLabel: 'Effacer la recherche',
        onAction: _clearSearch,
      );
    }

    final totalMinutes = filtered.fold<int>(0, (sum, c) => sum + c.estimatedMinutes);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 28),
      children: [
        UnitHeaderCard(
          subject: activeSubject,
          levelLabel: formattedLevel,
          chapterCount: filtered.length,
          totalMinutes: totalMinutes,
          onPractice: () => context.push('/battle?mode=solo&subject=${activeSubject.id}'),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < filtered.length; i++)
          CoursePathCard(
            index: i,
            isLast: i == filtered.length - 1,
            course: filtered[i],
            subject: activeSubject,
            levelLabel: formattedLevel,
            onTap: () => context.push('/courses/${filtered[i].slug}'),
            onQuiz: () => context.push('/quiz/${filtered[i].slug}?subject=${filtered[i].subjectId}'),
          ),
      ],
    );
  }
}
