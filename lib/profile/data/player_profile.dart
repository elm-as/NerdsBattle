/// Profil joueur complet tel que stocké dans la table Supabase `profiles`.
class PlayerProfile {
  const PlayerProfile({
    required this.id,
    required this.name,
    required this.elo,
    this.levelId,
    this.playerTag,
    this.schoolName,
    this.subjects = const [],
    this.eloRank = 'bronze',
    this.eloDivision = 'III',
    this.wins = 0,
    this.losses = 0,
    this.winStreak = 0,
    this.totalXp = 0,
    this.streakCount = 0,
  });

  factory PlayerProfile.fromJson(Map<String, dynamic> json) => PlayerProfile(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? 'Élève Anonyme',
        elo: (json['elo'] as num?)?.toInt() ?? 1000,
        levelId: json['level_id'] as String?,
        playerTag: json['player_tag'] as String?,
        schoolName: json['school_name'] as String?,
        subjects: (json['subjects'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        eloRank: (json['elo_rank'] as String?) ?? 'bronze',
        eloDivision: (json['elo_division'] as String?) ?? 'III',
        wins: (json['wins'] as num?)?.toInt() ?? 0,
        losses: (json['losses'] as num?)?.toInt() ?? 0,
        winStreak: (json['win_streak'] as num?)?.toInt() ?? 0,
        totalXp: (json['total_xp'] as num?)?.toInt() ?? 0,
        streakCount: (json['streak_count'] as num?)?.toInt() ?? 0,
      );

  final String id;
  final String name;
  final int elo;
  final String? levelId;
  final String? playerTag;
  final String? schoolName;
  final List<String> subjects;
  final String eloRank;
  final String eloDivision;
  final int wins;
  final int losses;
  final int winStreak;
  final int totalXp;
  final int streakCount;

  /// Vérifie si l'élève a terminé son onboarding obligatoire.
  bool get isProfileCompleted =>
      levelId != null &&
      levelId!.isNotEmpty &&
      levelId != 'non_defini' &&
      subjects.isNotEmpty;

  double get winRatio {
    final total = wins + losses;
    if (total == 0) return 0.0;
    return (wins / total) * 100;
  }
}
