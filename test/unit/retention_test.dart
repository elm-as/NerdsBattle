import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/retention/data/daily_progress_model.dart';

void main() {
  group('DailyProgressModel', () {
    test('état initial démarre avec 0 duel et coffre verrouillé', () {
      final now = DateTime(2026, 10, 27, 10, 0);
      final model = DailyProgressModel.initial(now);

      expect(model.streakDays, 1);
      expect(model.duelsToday, 0);
      expect(model.isChestUnlocked, isFalse);
      expect(model.chestClaimedToday, isFalse);
      expect(model.streakFreezeAvailable, isTrue);
    });

    test('3 duels complétés déverrouillent le coffre', () {
      final now = DateTime(2026, 10, 27, 10, 0);
      var model = DailyProgressModel.initial(now);

      model = model.recordDuel(now);
      expect(model.duelsToday, 1);
      expect(model.isChestUnlocked, isFalse);

      model = model.recordDuel(now);
      expect(model.duelsToday, 2);
      expect(model.isChestUnlocked, isFalse);

      model = model.recordDuel(now);
      expect(model.duelsToday, 3);
      expect(model.isChestUnlocked, isTrue);

      final claimed = model.claimChest();
      expect(claimed.chestClaimedToday, isTrue);
      expect(claimed.isChestUnlocked, isFalse); // Déjà réclamé aujourd'hui
    });

    test('le lendemain consécutif incrémente la série et réinitialise les duels', () {
      final day1 = DateTime(2026, 10, 27, 14, 0);
      final day2 = DateTime(2026, 10, 28, 9, 0);

      var model = DailyProgressModel.initial(day1);
      model = model.recordDuel(day1);
      model = model.recordDuel(day1);
      model = model.recordDuel(day1);
      model = model.claimChest();

      expect(model.streakDays, 1);
      expect(model.chestClaimedToday, isTrue);

      final refreshed = model.refreshForDate(day2);
      expect(refreshed.streakDays, 2);
      expect(refreshed.duelsToday, 0);
      expect(refreshed.chestClaimedToday, isFalse);
    });

    test('le gel de flamme sauve la série en cas d\'absence d\'un jour', () {
      final day1 = DateTime(2026, 10, 25, 12, 0);
      final day3 = DateTime(2026, 10, 27, 12, 0); // 2 jours plus tard (absence le 26)

      final model = DailyProgressModel.initial(day1).copyWith(streakDays: 5, streakFreezeAvailable: true);
      final saved = model.refreshForDate(day3);

      expect(saved.streakDays, 5); // Préservé grâce au gel
      expect(saved.streakFreezeAvailable, isFalse); // Gel consommé
    });

    test('sans gel de flamme, l\'absence réinitialise la série à 1', () {
      final day1 = DateTime(2026, 10, 25, 12, 0);
      final day3 = DateTime(2026, 10, 27, 12, 0);

      final model = DailyProgressModel.initial(day1).copyWith(streakDays: 8, streakFreezeAvailable: false);
      final reset = model.refreshForDate(day3);

      expect(reset.streakDays, 1);
    });
  });
}
