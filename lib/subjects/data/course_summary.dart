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
    final lesson = json['lesson'] as String? ?? '';
    final rawQuestions = json['questions'] as List<dynamic>? ?? [];

    final keyPoints = <String>[];
    if (lesson.isNotEmpty) {
      for (final line in lesson.split('\n')) {
        final trimmed = line.trim();
        if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
          keyPoints.add(trimmed.substring(2));
        } else if (trimmed.isNotEmpty && !trimmed.startsWith('#') && keyPoints.length < 4) {
          keyPoints.add(trimmed);
        }
      }
    }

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

    final fallbackSummary = (json['summary'] as String?)?.trim();

    return CourseSummary(
      slug: (json['slug'] as String?) ?? (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Chapitre officiel',
      subjectId: (json['subject_id'] as String?) ?? 'maths',
      levelId: (json['level_id'] as String?) ?? 'terminale',
      summary: (fallbackSummary != null && fallbackSummary.isNotEmpty)
          ? fallbackSummary
          : (lesson.isNotEmpty ? lesson.split('\n\n').first : 'Fiche mémo conforme au programme.'),
      lesson: lesson,
      keyPoints: keyPoints.isNotEmpty
          ? keyPoints
          : [fallbackSummary ?? 'Concepts et compétences exigibles au Baccalauréat.'],
      examPitfalls: pitfalls,
      estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt() ?? 10,
    );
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
