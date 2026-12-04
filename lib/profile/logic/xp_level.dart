/// Niveau de maîtrise calculé à partir de l'XP cumulée.
///
/// Le palier n → n+1 coûte `100 + 50 × (n − 1)` XP : les premiers niveaux
/// tombent vite (accroche), puis la progression ralentit doucement.
class XpLevel {
  const XpLevel({
    required this.level,
    required this.xpIntoLevel,
    required this.xpForNextLevel,
  });

  factory XpLevel.fromTotal(int totalXp) {
    var remaining = totalXp < 0 ? 0 : totalXp;
    var level = 1;
    while (remaining >= costOf(level)) {
      remaining -= costOf(level);
      level++;
    }
    return XpLevel(
      level: level,
      xpIntoLevel: remaining,
      xpForNextLevel: costOf(level),
    );
  }

  static int costOf(int level) => 100 + 50 * (level - 1);

  final int level;
  final int xpIntoLevel;
  final int xpForNextLevel;

  int get xpRemaining => xpForNextLevel - xpIntoLevel;
  double get progress => xpForNextLevel == 0 ? 0 : xpIntoLevel / xpForNextLevel;
}
