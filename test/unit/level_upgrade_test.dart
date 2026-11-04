import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/profile/data/level_upgrade_repository.dart';

void main() {
  group('LevelUpgradeRepository', () {
    test('calcule correctement la progression académique d\'une classe à la suivante', () {
      expect(LevelUpgradeRepository.resolveNextAcademicLevel('sixieme'), 'cinquieme');
      expect(LevelUpgradeRepository.resolveNextAcademicLevel('cinquieme'), 'quatrieme');
      expect(LevelUpgradeRepository.resolveNextAcademicLevel('quatrieme'), 'troisieme');
      expect(LevelUpgradeRepository.resolveNextAcademicLevel('troisieme'), 'seconde');
      expect(LevelUpgradeRepository.resolveNextAcademicLevel('seconde'), 'premiere');
      expect(LevelUpgradeRepository.resolveNextAcademicLevel('premiere'), 'terminale');
      expect(LevelUpgradeRepository.resolveNextAcademicLevel('premiere-d'), 'terminale');
      // Terminale est le palier ultime du cycle secondaire
      expect(LevelUpgradeRepository.resolveNextAcademicLevel('terminale'), isNull);
      expect(LevelUpgradeRepository.resolveNextAcademicLevel('terminale-c'), isNull);
    });

    test('formate convenablement les intitulés de classe pour l\'élève', () {
      expect(LevelUpgradeRepository.formatLevelName('sixieme'), '6ème');
      expect(LevelUpgradeRepository.formatLevelName('troisieme'), '3ème');
      expect(LevelUpgradeRepository.formatLevelName('seconde'), 'Seconde');
      expect(LevelUpgradeRepository.formatLevelName('premiere-d'), 'Première D');
      expect(LevelUpgradeRepository.formatLevelName('terminale-c'), 'Terminale C');
    });

    test('soumet un dossier avec pièce justificative et conserve l\'état en attente', () async {
      final repo = LevelUpgradeRepository(null);
      const testUserId = 'user-test-academic-123';

      final request = await repo.submitUpgradeRequest(
        userId: testUserId,
        currentLevel: 'seconde',
        targetLevel: 'premiere-d',
        documentName: 'Bulletin_3e_trimestre.pdf',
        schoolName: 'Lycée Classique d\'Abidjan',
        annualAverage: 14.50,
      );

      expect(request.userId, testUserId);
      expect(request.currentLevel, 'seconde');
      expect(request.targetLevel, 'premiere-d');
      expect(request.documentName, 'Bulletin_3e_trimestre.pdf');
      expect(request.isPending, isTrue);
      expect(request.annualAverage, 14.50);

      final pending = await repo.getPendingRequest(testUserId);
      expect(pending, isNotNull);
      expect(pending!.targetLevel, 'premiere-d');
    });
  });
}
