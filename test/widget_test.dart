import 'package:flutter_test/flutter_test.dart';
import 'package:turni_2027/turni_data.dart';
import 'package:turni_2027/main.dart';

void main() {
  test('ogni squadra ha 365 giorni', () {
    for (final s in turni2027.keys) {
      expect(turni2027[s]!.split(' ').length, 365, reason: s);
    }
  });

  testWidgets('apre la schermata iniziale', (tester) async {
    await tester.pumpWidget(const TurniApp());
    expect(find.text('Accedi'), findsOneWidget);
  });
}
