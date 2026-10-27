/// Représente une question de quiz à choix multiples.
class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.subject,
    this.estimatedSeconds = 15,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) => QuizQuestion(
        id: json['id'] as String,
        prompt: json['prompt'] as String,
        options: List<String>.from(json['options'] as List),
        correctIndex: (json['correct_index'] ?? json['answer'] as num).toInt(),
        explanation: (json['explanation'] as String?) ?? '',
        subject: (json['subject'] as String?) ?? 'maths',
        estimatedSeconds: (json['estimated_seconds'] as num?)?.toInt() ?? 15,
      );

  final String id;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final String subject;
  final int estimatedSeconds;

  bool isCorrect(int selectedIndex) => selectedIndex == correctIndex;
}
