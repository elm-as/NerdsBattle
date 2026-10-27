/// Élève présent dans le classement compétitif.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.id,
    required this.name,
    required this.elo,
    required this.levelId,
    required this.rank,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json, int rank) =>
      LeaderboardEntry(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? 'Élève Anonyme',
        elo: (json['elo'] as num?)?.toInt() ?? 1000,
        levelId: (json['level_id'] as String?) ?? 'Terminale',
        rank: rank,
      );

  final String id;
  final String name;
  final int elo;
  final String levelId;
  final int rank;
}
