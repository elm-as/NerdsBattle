/// Établissement scolaire classé dans le Championnat National des Lycées.
class SchoolLeaderboardEntry {
  const SchoolLeaderboardEntry({
    required this.id,
    required this.name,
    required this.points,
    required this.activeStudentsCount,
    required this.rank,
    this.city,
  });

  final String id;
  final String name;
  final int points;
  final int activeStudentsCount;
  final int rank;
  final String? city;
}
