/// Modèle représentant un ami ou une relation d'amitié.
class FriendModel {
  const FriendModel({
    required this.id,
    required this.name,
    required this.elo,
    required this.playerTag,
    required this.status,
    this.schoolName,
    this.levelId,
  });

  factory FriendModel.fromJson(Map<String, dynamic> json) {
    return FriendModel(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? 'Élève',
      elo: (json['elo'] as num?)?.toInt() ?? 1000,
      playerTag: (json['player_tag'] as String?) ?? 'NERD-0000',
      status: (json['status'] as String?) ?? 'accepted',
      schoolName: json['school_name'] as String?,
      levelId: json['level_id'] as String?,
    );
  }

  final String id;
  final String name;
  final int elo;
  final String playerTag;
  final String status;
  final String? schoolName;
  final String? levelId;
}
