import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/math_formatted_text.dart';
import '../../design_system/widgets/page_scaffolding.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../design_system/widgets/progress_widgets.dart';
import '../../design_system/widgets/responsive_content_frame.dart';
import '../data/course_summary.dart';
import '../data/subject_model.dart';
import '../data/subjects_registry.dart';
import '../logic/subjects_providers.dart';
import 'course_detail_sections.dart';

/// Fiche de cours en mode lecture : barre de progression de lecture,
/// contenu du chapitre et quiz d'assimilation toujours à portée de pouce.
class CourseDetailScreen extends ConsumerStatefulWidget {
  const CourseDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends ConsumerState<CourseDetailScreen> {
  final _scrollController = ScrollController();
  final _readProgress = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateProgress);
  }

  void _updateProgress() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final max = position.maxScrollExtent;
    _readProgress.value = max <= 0 ? 1 : (position.pixels / max).clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _readProgress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final courseAsync = ref.watch(courseDetailProvider(widget.slug));

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: courseAsync.when(
          loading: () => Column(
            children: [
              _buildTopBar(null),
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(color: AppPalette.duoGreen, strokeWidth: 3),
                ),
              ),
            ],
          ),
          error: (_, _) => Column(
            children: [
              _buildTopBar(null),
              Expanded(
                child: AppEmptyState(
                  icon: Icons.wifi_off_rounded,
                  title: 'Fiche indisponible',
                  message: 'Impossible de charger cette fiche pour le moment.',
                  actionLabel: 'Réessayer',
                  onAction: () => ref.invalidate(courseDetailProvider(widget.slug)),
                ),
              ),
            ],
          ),
          data: (course) {
            if (course == null) {
              return Column(
                children: [
                  _buildTopBar(null),
                  Expanded(
                    child: AppEmptyState(
                      icon: Icons.menu_book_rounded,
                      title: 'Fiche introuvable',
                      message: 'Ce chapitre n\'existe plus ou a été déplacé.',
                      actionLabel: 'Voir tous les cours',
                      onAction: () => context.go('/courses'),
                    ),
                  ),
                ],
              );
            }
            final subject = SubjectsRegistry.findById(course.subjectId);
            WidgetsBinding.instance.addPostFrameCallback((_) => _updateProgress());
            return Column(
              children: [
                _buildTopBar(course, subject: subject),
                Expanded(child: _buildContent(course, subject)),
                _buildQuizDock(course, subject),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar(CourseSummary? course, {Subject? subject}) {
    final color = subject?.flatColor ?? AppPalette.duoGreen;
    return ResponsiveContentFrame(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        child: Column(
          children: [
            Row(
              children: [
                const AppBackButton(fallbackLocation: '/courses'),
                const SizedBox(width: 12),
                if (subject != null)
                  Expanded(
                    child: Row(
                      children: [
                        Icon(subject.icon, size: 16, color: color),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            subject.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.label.copyWith(
                              color: AppPalette.ink,
                              fontSize: 12.5,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  const Spacer(),
                if (course != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.schedule_rounded, size: 14, color: AppPalette.inkMute),
                      const SizedBox(width: 4),
                      Text(
                        '${course.estimatedMinutes} min',
                        style: AppTypography.number.copyWith(color: AppPalette.inkMute, fontSize: 12.5),
                      ),
                    ],
                  ),
              ],
            ),
            if (course != null) ...[
              const SizedBox(height: 10),
              ValueListenableBuilder<double>(
                valueListenable: _readProgress,
                builder: (context, value, _) => AnimatedProgressBar(
                  progress: value,
                  color: color,
                  height: 6,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildContent(CourseSummary course, Subject subject) {
    return ResponsiveContentFrame(
      child: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        children: [
          MathFormattedText(
            text: course.title,
            textStyle: AppTypography.display.copyWith(fontSize: 25, height: 1.15),
            fontSize: 25,
          ),
          if (course.summary.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildSummaryLead(course.summary, subject.flatColor),
          ],
          if (course.lesson.isNotEmpty) ...[
            const SizedBox(height: 20),
            MathFormattedText(
              text: course.lesson,
              textStyle: AppTypography.body.copyWith(
                color: AppPalette.ink,
                fontSize: 15,
                height: 1.55,
              ),
            ),
          ],
          if (course.keyPoints.isNotEmpty) ...[
            const SizedBox(height: 22),
            CourseKeyPointsSection(keyPoints: course.keyPoints),
          ],
          if (course.examPitfalls.isNotEmpty) ...[
            const SizedBox(height: 14),
            CoursePitfallsSection(pitfalls: course.examPitfalls),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryLead(String summary, Color accentColor) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border(left: BorderSide(color: accentColor, width: 3.0)),
      ),
      child: MathFormattedText(
        text: summary,
        textStyle: AppTypography.body.copyWith(
          color: AppPalette.ink,
          fontSize: 14,
          height: 1.48,
        ),
      ),
    );
  }

  Widget _buildQuizDock(CourseSummary course, Subject subject) {
    return Container(
      decoration: const BoxDecoration(
        color: AppPalette.panelRaised,
        border: Border(top: BorderSide(color: AppPalette.border)),
      ),
      child: ResponsiveContentFrame(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: PressableButton(
            label: 'Valider le chapitre en quiz',
            tone: PressableTone.green,
            leading: const Icon(Icons.bolt_rounded, color: AppPalette.onAccent, size: 20),
            onPressed: () => context.push('/quiz/${course.slug}?subject=${course.subjectId}'),
          ),
        ),
      ),
    );
  }
}
