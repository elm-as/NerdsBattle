import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/subjects/logic/subjects_providers.dart';

void main() {
  group('resolveActiveSubject', () {
    test('garde la matière choisie si elle est au programme du niveau', () {
      expect(resolveActiveSubject('physique', 'terminale-c').id, 'physique');
    });

    test('retombe sur la première matière disponible sinon', () {
      // La philosophie n'est enseignée qu'en Première et Terminale.
      final subject = resolveActiveSubject('philosophie', 'troisieme');
      expect(subject.id, isNot('philosophie'));
    });

    test('normalise l\'alias historique histoire_geo', () {
      expect(resolveActiveSubject('histoire_geo', 'tous').id, 'histoire');
    });
  });

  test('selectedSubjectProvider est partagé et normalisé', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(selectedSubjectProvider), 'maths');
    container.read(selectedSubjectProvider.notifier).select('Histoire_Geo');
    expect(container.read(selectedSubjectProvider), 'histoire');
  });
}
