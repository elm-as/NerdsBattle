import '../../design_system/logic/math_tex_sanitizer.dart';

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
    final pitfalls = _extractPitfalls(rawQuestions);

    final rawSummary = (json['summary'] as String?)?.trim() ?? '';
    final cleanSummary = rawSummary.isNotEmpty
        ? MathTexSanitizer.sanitizeMarkdownDocument(rawSummary)
        : '';
    final fallbackSummary = cleanSummary.isNotEmpty
        ? cleanSummary
        : _extractFirstParagraph(lesson);

    return CourseSummary(
      slug: (json['slug'] as String?) ?? (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Chapitre officiel',
      subjectId: (json['subject_id'] as String?) ?? 'maths',
      levelId: (json['level_id'] as String?) ?? 'terminale',
      summary: fallbackSummary,
      lesson: lesson,
      keyPoints: keyPoints.isNotEmpty
          ? keyPoints
          : [
              cleanSummary.isNotEmpty
                  ? cleanSummary
                  : 'Concepts et compétences exigibles au Baccalauréat.',
            ],
      examPitfalls: pitfalls,
      estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt() ?? 10,
    );
  }

  static final _orderedListRegex = RegExp(r'^\d+[.)]\s+(.+)$');
  static final _horizontalRuleRegex = RegExp(r'^([-*_])(?:\s*\1){2,}$');

  static List<String> _extractPitfalls(List<dynamic> rawQuestions) {
    final pitfalls = <String>[];
    for (final q in rawQuestions) {
      if (q is! Map<String, dynamic> || q['explanation'] == null) continue;
      final exp = (q['explanation'] as String).trim();
      if (exp.isEmpty || exp == 'Question issue du programme officiel.') continue;
      pitfalls.add(exp);
      if (pitfalls.length >= 3) break;
    }
    return pitfalls;
  }

  static List<String> _extractKeyPoints(String sanitizedLesson) {
    if (sanitizedLesson.isEmpty) return const [];
    final bullets = <String>[];
    final ordered = <String>[];
    var inCodeBlock = false;

    for (final rawLine in sanitizedLesson.split('\n')) {
      final trimmed = rawLine.trim();
      if (trimmed.startsWith('```')) {
        inCodeBlock = !inCodeBlock;
        continue;
      }
      if (_shouldSkipKeyPointLine(trimmed, inCodeBlock)) continue;

      if ((trimmed.startsWith('- ') || trimmed.startsWith('* ')) &&
          bullets.length < 5) {
        final item = trimmed.substring(2).trim();
        if (item.length >= 6) bullets.add(item);
        continue;
      }
      final match = _orderedListRegex.firstMatch(trimmed);
      if (match != null && ordered.length < 5) {
        final item = match.group(1)!.trim();
        if (item.length >= 6) ordered.add(item);
      }
    }

    if (bullets.isNotEmpty) return bullets;
    if (ordered.isNotEmpty) return ordered;
    return _extractFallbackParagraphPoints(sanitizedLesson);
  }

  static bool _shouldSkipKeyPointLine(String trimmed, bool inCodeBlock) {
    return inCodeBlock ||
        trimmed.isEmpty ||
        trimmed.startsWith('|') ||
        trimmed.startsWith('#') ||
        _horizontalRuleRegex.hasMatch(trimmed);
  }

  static List<String> _extractFallbackParagraphPoints(String sanitizedLesson) {
    final paragraphs = <String>[];
    var inCodeBlock = false;
    final current = <String>[];

    for (final rawLine in sanitizedLesson.split('\n')) {
      final trimmed = rawLine.trim();
      if (trimmed.startsWith('```')) {
        inCodeBlock = !inCodeBlock;
        _flushParagraph(current, paragraphs);
        continue;
      }
      if (inCodeBlock) continue;
      if (trimmed.isEmpty) {
        _flushParagraph(current, paragraphs);
        if (paragraphs.length >= 4) break;
        continue;
      }
      if (!_isProseParagraphLine(trimmed)) continue;
      current.add(trimmed);
    }
    _flushParagraph(current, paragraphs);
    return paragraphs.take(4).toList();
  }

  static bool _isProseParagraphLine(String trimmed) {
    return !trimmed.startsWith('#') &&
        !trimmed.startsWith('|') &&
        !trimmed.startsWith(r'$$') &&
        !_horizontalRuleRegex.hasMatch(trimmed);
  }

  static void _flushParagraph(List<String> current, List<String> out) {
    if (current.isEmpty) return;
    final joined = current.join(' ').trim();
    current.clear();
    if (joined.length >= 6) out.add(joined);
  }

  static String _extractFirstParagraph(String sanitizedLesson) {
    final paragraphs = _extractFallbackParagraphPoints(sanitizedLesson);
    return paragraphs.isNotEmpty
        ? paragraphs.first
        : 'Fiche mémo conforme au programme.';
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
