import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/math_formatted_text.dart';
import '../../profile/data/level_upgrade_repository.dart';
import '../../profile/logic/profile_providers.dart';
import '../data/course_summary.dart';
import '../data/subjects_registry.dart';
import '../data/syllabus_repository.dart';

/// Écran des cours et fiches mémos du programme officiel, verrouillé sur la classe/série de l'élève connecté.
class CoursesScreen extends ConsumerStatefulWidget {
  const CoursesScreen({super.key});

  @override
  ConsumerState<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends ConsumerState<CoursesScreen> {
  static const _repository = SyllabusRepository();
  static const _guestLevels = [
    ('terminale', 'Terminale'), ('premiere', 'Première'), ('seconde', 'Seconde'),
    ('troisieme', '3ème'), ('quatrieme', '4ème'), ('cinquieme', '5ème'), ('sixieme', '6ème'),
  ];

  final _searchController = TextEditingController();
  String _guestSelectedLevel = 'terminale';
  String _selectedSubjectId = 'maths';
  String _searchQuery = '';
  String? _lastFetchedKey;
  late Future<List<CourseSummary>> _coursesFuture;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _ensureCoursesLoaded(String effectiveLevel) {
    final available = SubjectsRegistry.getSubjectsForLevel(effectiveLevel);
    if (available.isNotEmpty && !available.any((s) => s.id == _selectedSubjectId)) {
      _selectedSubjectId = available.first.id;
    }
    final key = '$effectiveLevel::$_selectedSubjectId';
    if (_lastFetchedKey == key) return;
    _lastFetchedKey = key;
    _coursesFuture = _repository.fetchCoursesForSubject(
      _selectedSubjectId,
      levelId: effectiveLevel,
    );
  }

  void _onSelectGuestLevel(String level) {
    if (_guestSelectedLevel == level) return;
    setState(() => _guestSelectedLevel = level);
  }

  void _onSelectSubject(String subjectId) {
    if (_selectedSubjectId == subjectId) return;
    setState(() => _selectedSubjectId = subjectId);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final lockedLevelId = (profile?.levelId != null && profile!.levelId!.trim().isNotEmpty)
        ? profile.levelId!.trim().toLowerCase()
        : null;
    final effectiveLevel = lockedLevelId ?? _guestSelectedLevel;

    _ensureCoursesLoaded(effectiveLevel);

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(lockedLevelId, effectiveLevel),
            _buildSearchBar(),
            const SizedBox(height: 10),
            if (lockedLevelId == null) ...[
              _buildGuestLevelChips(),
              const SizedBox(height: 10),
            ],
            _buildSubjectChips(effectiveLevel),
            const SizedBox(height: 10),
            Expanded(
              child: FutureBuilder<List<CourseSummary>>(
                future: _coursesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppPalette.duoGreen, strokeWidth: 3),
                    );
                  }
                  return _buildCourseList(snapshot.data ?? const [], effectiveLevel);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String? lockedLevelId, String effectiveLevel) {
    final formattedClass = LevelUpgradeRepository.formatLevelName(effectiveLevel);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, size: 16, color: AppPalette.duoYellow),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'BIBLIOTHÈQUE ACADÉMIQUE',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(color: AppPalette.duoYellow, fontWeight: FontWeight.w900),
                ),
              ),
              if (lockedLevelId != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppPalette.successSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppPalette.duoGreen, width: 1.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.school_rounded, size: 14, color: AppPalette.duoGreenShadow),
                      const SizedBox(width: 5),
                      Text(
                        formattedClass,
                        style: AppTypography.label.copyWith(color: AppPalette.duoGreenShadow, fontSize: 11, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Cours & Fiches Mémos', style: AppTypography.display),
        ],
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
        decoration: InputDecoration(
          hintText: 'Rechercher un chapitre ou une notion...',
          prefixIcon: const Icon(Icons.search_rounded, color: AppPalette.inkMute, size: 20),
          suffixIcon: _searchQuery.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear_rounded, color: AppPalette.inkMute, size: 18),
                  onPressed: () => setState(() {
                    _searchController.clear();
                    _searchQuery = '';
                  }),
                ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
      ),
    );
  }

  Widget _buildGuestLevelChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      child: Row(
        children: [
          for (var i = 0; i < _guestLevels.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _buildLevelChip(_guestLevels[i].$1, _guestLevels[i].$2),
          ],
        ],
      ),
    );
  }

  Widget _buildLevelChip(String levelId, String label) {
    final isSelected = levelId == _guestSelectedLevel;
    return GestureDetector(
      onTap: () => _onSelectGuestLevel(levelId),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppPalette.duoYellow : AppPalette.panelRaised,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? AppPalette.duoYellowShadow : AppPalette.border, width: 1.5),
          boxShadow: const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 2))],
        ),
        child: Text(
          label,
          style: AppTypography.label.copyWith(color: isSelected ? AppPalette.onAccent : AppPalette.ink, fontWeight: FontWeight.w800, fontSize: 12),
        ),
      ),
    );
  }

  Widget _buildSubjectChips(String effectiveLevel) {
    final subjects = SubjectsRegistry.getSubjectsForLevel(effectiveLevel);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      child: Row(
        children: [
          for (var i = 0; i < subjects.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _buildSubjectChip(subjects[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildSubjectChip(dynamic subject) {
    final isSelected = subject.id == _selectedSubjectId;
    final color = subject.flatColor as Color;
    return GestureDetector(
      onTap: () => _onSelectSubject(subject.id as String),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : AppPalette.panelRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isSelected ? color : AppPalette.border, width: 1.5),
          boxShadow: const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 2))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(subject.icon as IconData, size: 16, color: isSelected ? AppPalette.onAccent : color),
            const SizedBox(width: 6),
            Text(
              subject.shortName as String,
              style: AppTypography.label.copyWith(color: isSelected ? AppPalette.onAccent : AppPalette.ink, fontWeight: FontWeight.w800, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCourseList(List<CourseSummary> courses, String effectiveLevel) {
    final filtered = _searchQuery.isEmpty
        ? courses
        : courses
            .where((c) =>
                c.title.toLowerCase().contains(_searchQuery) ||
                c.summary.toLowerCase().contains(_searchQuery))
            .toList();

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

    final formattedLevel = LevelUpgradeRepository.formatLevelName(effectiveLevel);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final course = filtered[index];
        final subject = SubjectsRegistry.findById(course.subjectId);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppPalette.panelRaised,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppPalette.border, width: 1.5),
            boxShadow: const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 3))],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: subject.flatColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: subject.flatColor, width: 1.5),
              ),
              child: Icon(subject.icon, color: subject.flatColor, size: 22),
            ),
            title: MathFormattedText(
              text: course.title,
              textStyle: AppTypography.title.copyWith(fontSize: 15, fontWeight: FontWeight.w800),
              maxLines: 2,
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  const Icon(Icons.access_time_rounded, size: 13, color: AppPalette.inkMute),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      '$formattedLevel • ${course.estimatedMinutes} min',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(color: AppPalette.inkMute, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded, color: AppPalette.inkSoft),
            onTap: () => context.push('/courses/${course.slug}'),
          ),
        );
      },
    );
  }
}
