// Chrono de fuite : calcul du débit, enregistrement par point, comparaison avec la mesure précédente.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/donnees/coffre.dart';
import 'package:hydropocket_pilote/donnees/modele.dart';
import 'package:hydropocket_pilote/outil_chrono.dart';

void main() {
  test('débit en l/min', () {
    final m = MesureFuite(id: 'm', amenagement: 'a', point: 'D3', date: DateTime(2026), litres: 1.2, secondes: 30);
    expect(m.litresParMinute, closeTo(2.4, 1e-9));
  });

  testWidgets('saisie du volume, débit affiché, mesure enregistrée et comparée', (t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final c = Coffre(StockageMemoire());
    Coffre.instance = c;
    await c.charger();
    await c.modifier(() {
      c.donnees.amenagements.add(Amenagement('a', 'Les Combes'));
      c.donnees.mesures.add(MesureFuite(id: 'old', amenagement: 'a', point: 'Drain D3', date: DateTime(2026, 11, 1), litres: 1, secondes: 30));
    });
    await t.pumpWidget(const MaterialApp(home: ChronoFuitePage(mesureDeTest: 30)));
    await t.pumpAndSettle();
    expect(find.text('30,0 s'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '1,2');
    await t.pumpAndSettle();
    expect(find.text('2,40 l/min'), findsOneWidget);
    await t.ensureVisible(find.text('Drain D3'));
    await t.pumpAndSettle();
    await t.tap(find.text('Drain D3'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('chrono-precedente')), findsOneWidget);
    expect(find.textContaining('+20 %'), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('chrono-enregistrer')));
    await t.tap(find.byKey(const ValueKey('chrono-enregistrer')));
    await t.pumpAndSettle();
    final m = c.donnees.mesuresDe('a', 'drain d3');
    expect(m.length, 2);
    expect(m.first.litresParMinute, closeTo(2.4, 1e-9));
    await t.pump(const Duration(seconds: 10));
  });
}
