import '../../design_system/widgets/math_tex_sanitizer.dart';

/// Synthèse d'un chapitre du programme scolaire connectée à Supabase `courses`.
class CourseSummary {
  const CourseSummary({
    required this.slug,
    required this.title,
    required this.subjectId,
    required this.levelId,
    required this.summary,
    this.lesson = '',
    required this.keyPoints,
    this.examPitfalls = const [],
    this.estimatedMinutes = 10,
  });

  factory CourseSummary.fromJson(Map<String, dynamic> json) {
    final rawLesson = json['lesson'] as String? ?? '';
    final lesson = MathTexSanitizer.sanitizeMarkdownDocument(rawLesson);
    final rawQuestions = json['questions'] as List<dynamic>? ?? [];
    final keyPoints = _extractKeyPoints(lesson);

    final pitfalls = <String>[];
    for (final q in rawQuestions) {
      if (q is Map<String, dynamic> && q['explanation'] != null) {
        final exp = (q['explanation'] as String).trim();
        if (exp.isNotEmpty &&
            exp != 'Question issue du programme officiel.' &&
            pitfalls.length < 3) {
          pitfalls.add(exp);
        }
      }
    }

    final rawSummary = (json['summary'] as String?)?.trim() ?? '';
    final cleanSummary = rawSummary.isNotEmpty
        ? MathTexSanitizer.sanitizeMarkdownDocument(rawSummary)
        : '';

    return CourseSummary(
      slug: (json['slug'] as String?) ?? (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Chapitre officiel',
      subjectId: (json['subject_id'] as String?) ?? 'maths',
      levelId: (json['level_id'] as String?) ?? 'terminale',
      summary: cleanSummary.isNotEmpty
          ? cleanSummary
          : _extractFirstParagraph(lesson),
      lesson: lesson,
      keyPoints: keyPoints.isNotEmpty
          ? keyPoints
          : [cleanSummary.isNotEmpty ? cleanSummary : 'Concepts et compétences exigibles au Baccalauréat.'],
      examPitfalls: pitfalls,
      estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt() ?? 10,
    );
  }

  static List<String> _extractKeyPoints(String sanitizedLesson) {
    if (sanitizedLesson.isEmpty) return const [];
    final points = <String>[];
    var inCodeBlock = false;

    for (final rawLine in sanitizedLesson.split('\n')) {
      final trimmed = rawLine.trim();
      if (trimmed.startsWith('```')) {
        inCodeBlock = !inCodeBlock;
        continue;
      }
      if (inCodeBlock || trimmed.isEmpty || trimmed.startsWith('|') || trimmed.startsWith('#')) {
        continue;
      }
      if ((trimmed.startsWith('- ') || trimmed.startsWith('* ')) && points.length < 5) {
        final item = trimmed.substring(2).trim();
        if (item.length >= 6) points.add(item);
      }
    }
    return points;
  }

  static String _extractFirstParagraph(String sanitizedLesson) {
    for (final block in sanitizedLesson.split('\n\n')) {
      final clean = block.trim();
      if (clean.isNotEmpty && !clean.startsWith('#') && !clean.startsWith('```')) {
        return clean;
      }
    }
    return 'Fiche mémo conforme au programme.';
  }

  final String slug;
  final String title;
  final String subjectId;
  final String levelId;
  final String summary;
  final String lesson;
  final List<String> keyPoints;
  final List<String> examPitfalls;
  final int estimatedMinutes;
}
