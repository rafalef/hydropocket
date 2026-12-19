// Position GPS d'un aménagement : lecture des coordonnées collées, liens d'itinéraire,
// persistance et sauvegarde, écran. Coordonnées et noms fictifs.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/carnet.dart';
import 'package:hydropocket_pilote/donnees/coffre.dart';
import 'package:hydropocket_pilote/donnees/modele.dart';
import 'package:hydropocket_pilote/plateforme/liens.dart';

void main() {
  group('lecture des coordonnées', () {
    void lit(String texte, double lat, double lon) {
      final p = Position.lire(texte);
      expect(p, isNotNull, reason: texte);
      expect(p!.lat, closeTo(lat, 1e-9), reason: texte);
      expect(p.lon, closeTo(lon, 1e-9), reason: texte);
    }

    test('formats courants', () {
      lit('45.12345, 2.34567', 45.12345, 2.34567);
      lit('45.12345,2.34567', 45.12345, 2.34567);
      lit('  45.12345 2.34567 ', 45.12345, 2.34567);
      lit('45,12345 2,34567', 45.12345, 2.34567);
      lit('45,12345 ; 2,34567', 45.12345, 2.34567);
      lit('-33.5, -70.25', -33.5, -70.25);
    });

    test('liens Google Maps, Plans et Waze', () {
      lit('https://www.google.com/maps/place/X/@45.12345,2.34567,15z', 45.12345, 2.34567);
      lit('https://maps.google.com/?q=45.12345,2.34567', 45.12345, 2.34567);
      lit('https://maps.apple.com/?ll=45.12345,2.34567&q=X', 45.12345, 2.34567);
      lit('https://waze.com/ul?ll=45.12345%2C2.34567&navigate=yes', 45.12345, 2.34567);
    });

    test('refus des textes sans coordonnées ou hors limites', () {
      expect(Position.lire(''), isNull);
      expect(Position.lire('Les Combes'), isNull);
      expect(Position.lire('https://maps.app.goo.gl/AbCdEf'), isNull);
      expect(Position.lire('95.1, 2.3'), isNull);
      expect(Position.lire('45.1, 200.3'), isNull);
      expect(Position.lire('0.0, 0.0'), isNull);
    });
  });

  test('liens d\u2019itinéraire', () {
    const p = Position(45.12345, 2.34567);
    expect(p.lienWaze, 'https://waze.com/ul?ll=45.123450,2.345670&navigate=yes');
    expect(p.lienPlans, contains('daddr=45.123450,2.345670'));
    expect(p.lienGoogle, contains('destination=45.123450,2.345670'));
  });

  test('position gardée dans les données, la sauvegarde et l\u2019import', () {
    final d = Donnees()..amenagements.add(Amenagement('a', 'Les Combes')..position = const Position(45.1, 2.3));
    final relu = Donnees.fromJson(jsonDecode(jsonEncode(d.toJson())) as Map<String, dynamic>);
    expect(relu.amenagements.single.position!.lat, 45.1);
    // Anciennes données sans position : lues sans erreur.
    expect(Donnees.fromJson(jsonDecode(jsonEncode((Donnees()..amenagements.add(Amenagement('b', 'Le Moulin'))).toJson())) as Map<String, dynamic>)
        .amenagements.single.position, isNull);
    // Import : la position complète un aménagement qui n'en a pas, sans écraser celle qui existe.
    final r = importerReperes(relu, {
      'format': 'hydropocket-reperes',
      'amenagements': [
        {'nom': 'les combes', 'position': {'lat': 44.0, 'lon': 3.0}},
        {'nom': 'Le Moulin', 'position': {'lat': 44.5, 'lon': 3.5}},
      ],
    });
    expect(r.amenagementsCrees, 1);
    expect(relu.amenagements.first.position!.lat, 45.1);
    expect(relu.amenagements.last.position!.lon, 3.5);
  });

  testWidgets('page aménagement : coller une position puis ouvrir Waze', (t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final stock = StockageMemoire();
    final c = Coffre(stock);
    Coffre.instance = c;
    await c.charger();
    final a = Amenagement('a', 'Les Combes');
    await c.modifier(() => c.donnees.amenagements.add(a));
    await t.pumpWidget(MaterialApp(home: AmenagementPage(a)));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('ajouter-position')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('position-coller')));
    await t.pumpAndSettle();
    await t.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)), 'https://www.google.com/maps/@45.12345,2.34567,15z');
    await t.tap(find.text('Enregistrer'));
    await t.pumpAndSettle();
    expect(a.position!.lon, closeTo(2.34567, 1e-9));
    expect(find.text('45.12345, 2.34567'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('ouvrir-waze')));
    await t.pumpAndSettle();
    expect(dernierLienOuvert, 'https://waze.com/ul?ll=45.123450,2.345670&navigate=yes');
    // Persistée : relue par un nouveau coffre.
    final relu = Coffre(stock);
    await relu.charger();
    expect(relu.donnees.amenagements.single.position!.lat, closeTo(45.12345, 1e-9));
    await t.pump(const Duration(seconds: 10));
  });
}
