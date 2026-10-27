/// Synthèse d'un chapitre du programme scolaire.
class CourseSummary {
  const CourseSummary({
    required this.slug,
    required this.title,
    required this.subjectId,
    required this.levelId,
    required this.summary,
    required this.keyPoints,
    this.estimatedMinutes = 10,
  });

  final String slug;
  final String title;
  final String subjectId;
  final String levelId;
  final String summary;
  final List<String> keyPoints;
  final int estimatedMinutes;
}
