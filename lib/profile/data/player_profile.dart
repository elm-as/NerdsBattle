/// Profil joueur tel que stocké dans la table Supabase `profiles`.
class PlayerProfile {
  const PlayerProfile({
    required this.id,
    required this.name,
    required this.elo,
    required this.levelId,
  });

  /// Valeurs par défaut alignées sur le web : un compte neuf démarre à 1000 Elo.
  factory PlayerProfile.fromJson(Map<String, dynamic> json) => PlayerProfile(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? 'Élève Anonyme',
        elo: (json['elo'] as num?)?.toInt() ?? 1000,
        levelId: json['level_id'] as String?,
      );

  final String id;
  final String name;
  final int elo;
  final String? levelId;
}
