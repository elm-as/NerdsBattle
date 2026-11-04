/// Modèle immuable d'une demande de passage en classe supérieure avec pièce justificative.
class LevelUpgradeRequest {
  const LevelUpgradeRequest({
    required this.id,
    required this.userId,
    required this.currentLevel,
    required this.targetLevel,
    required this.documentName,
    required this.schoolName,
    required this.annualAverage,
    required this.status,
    required this.submittedAt,
  });

  final String id;
  final String userId;
  final String currentLevel;
  final String targetLevel;
  final String documentName;
  final String schoolName;
  final double annualAverage;
  final String status; // 'pending', 'approved', 'rejected'
  final DateTime submittedAt;

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';

  factory LevelUpgradeRequest.fromJson(Map<String, dynamic> json) {
    return LevelUpgradeRequest(
      id: json['id'] as String? ?? '',
      userId: json['user_id'] as String? ?? '',
      currentLevel: json['current_level'] as String? ?? '',
      targetLevel: json['target_level'] as String? ?? '',
      documentName: json['document_name'] as String? ?? 'Bulletin scolaire',
      schoolName: json['school_name'] as String? ?? '',
      annualAverage: (json['annual_average'] as num?)?.toDouble() ?? 10.0,
      status: json['status'] as String? ?? 'pending',
      submittedAt: json['submitted_at'] != null
          ? DateTime.tryParse(json['submitted_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'current_level': currentLevel,
        'target_level': targetLevel,
        'document_name': documentName,
        'school_name': schoolName,
        'annual_average': annualAverage,
        'status': status,
        'submitted_at': submittedAt.toIso8601String(),
      };
}
