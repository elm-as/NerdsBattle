import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/profile/logic/xp_level.dart';

void main() {
  group('XpLevel', () {
    test('0 XP : niveau 1, palier de 100 XP', () {
      final level = XpLevel.fromTotal(0);
      expect(level.level, 1);
      expect(level.xpIntoLevel, 0);
      expect(level.xpForNextLevel, 100);
      expect(level.progress, 0);
    });

    test('le palier franchi exactement fait passer au niveau suivant', () {
      final level = XpLevel.fromTotal(100);
      expect(level.level, 2);
      expect(level.xpIntoLevel, 0);
      expect(level.xpForNextLevel, 150);
    });

    test('XP intermédiaire répartie sur les paliers croissants', () {
      // 100 + 150 + 200 = 450 XP pour atteindre le niveau 4.
      final level = XpLevel.fromTotal(500);
      expect(level.level, 4);
      expect(level.xpIntoLevel, 50);
      expect(level.xpForNextLevel, 250);
      expect(level.xpRemaining, 200);
      expect(level.progress, closeTo(0.2, 1e-9));
    });

    test('XP négative traitée comme 0', () {
      expect(XpLevel.fromTotal(-40).level, 1);
    });
  });
}
