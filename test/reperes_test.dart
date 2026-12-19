// Repères d'aménagement (format 6) : saisie, période en vigueur, import sans perte, sauvegarde.
// Données de test entièrement fictives.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/donnees/coffre.dart';
import 'package:hydropocket_pilote/donnees/migration.dart';
import 'package:hydropocket_pilote/donnees/modele.dart';
import 'package:hydropocket_pilote/carnet.dart';
import 'package:hydropocket_pilote/ecrans/reperes.dart';

void main() {
  RepereSite qr(String l, String du, String au, String debit) =>
      RepereSite(id: l, categorie: 'qr', libelle: l, champs: {'du': du, 'au': au, 'debit': debit});

  test('période en vigueur, y compris à cheval sur l\u2019année', () {
    final hiver = qr('Hiver', '1/11', '31/03', '300 l/s');
    final ete = qr('Été', '01/04', '31/10', '200 l/s');
    final annee = RepereSite(id: 'x', categorie: 'qr', libelle: 'Année');
    expect(hiver.enVigueur(DateTime(2026, 12, 19)), isTrue);
    expect(hiver.enVigueur(DateTime(2027, 3, 31)), isTrue);
    expect(hiver.enVigueur(DateTime(2027, 4, 1)), isFalse);
    expect(ete.enVigueur(DateTime(2027, 4, 1)), isTrue);
    expect(ete.enVigueur(DateTime(2026, 11, 1)), isFalse);
    expect(annee.enVigueur(DateTime(2026, 7, 14)), isTrue);
    expect(RepereSite(id: 'c', categorie: 'cote').enVigueur(DateTime(2026)), isFalse);
  });

  test('format 6 : migration depuis le format 5 sans perte, repères relus à l\u2019identique', () {
    final d = Donnees()..amenagements.add(Amenagement('a', 'Les Combes')..reperes.add(qr('Hiver', '1/11', '31/03', '300 l/s')));
    final v5 = d.toJson()..['schema'] = 5;
    final v6 = migrer(jsonDecode(jsonEncode(v5)) as Map<String, dynamic>);
    expect(v6['schema'], kSchemaActuel);
    expect(kSchemaActuel, 7);
    final relu = Donnees.fromJson(v6);
    expect(relu.amenagements.single.reperes.single.champ('debit'), '300 l/s');
    expect(textesSaisis(v6), contains('300 l/s'));
    // Données sans repères (anciennes versions) : lues sans erreur.
    final ancien = {'schema': 5, 'amenagements': [{'id': 'b', 'nom': 'Le Moulin', 'taches': []}]};
    expect(Donnees.fromJson(migrer(ancien)).amenagements.single.reperes, isEmpty);
  });

  test('import : ajoute sans remplacer, rapproche les noms, ignore les doublons', () {
    final d = Donnees()..amenagements.add(Amenagement('a', 'Les Combes')..reperes.add(qr('Hiver', '1/11', '31/03', '300 l/s')));
    final fichier = {
      'format': 'hydropocket-reperes',
      'version': 1,
      'amenagements': [
        {'nom': 'les combes', 'reperes': [
          {'c': 'qr', 'l': 'Hiver', 'x': {'du': '1/11', 'au': '31/03', 'debit': '300 l/s'}},
          {'c': 'cote', 'l': 'Retenue normale', 'x': {'valeur': '500,00', 'unite': 'm'}, 's': 'Document fictif'},
        ]},
        {'nom': 'Le Moulin', 'reperes': [{'c': 'codeur', 'l': 'Niveau', 'x': {'talon': '400,00', 'resolution': '0,01'}}]},
      ],
    };
    final r = importerReperes(d, fichier);
    expect(r.amenagementsCrees, 1);
    expect(r.reperesAjoutes, 2);
    expect(r.doublons, 1);
    expect(d.amenagements.length, 2);
    expect(d.amenagements.first.reperes.length, 2);
    expect(d.amenagements.first.reperes.last.source, 'Document fictif');
    final r2 = importerReperes(d, fichier);
    expect(r2.reperesAjoutes, 0, reason: 'réimporter ne duplique rien');
    expect(() => importerReperes(d, {'format': 'autre'}), throwsFormatException);
  });

  test('persistance et copie avant import', () async {
    final s = StockageMemoire();
    final c = Coffre(s);
    await c.charger();
    await c.modifier(() => c.donnees.amenagements.add(Amenagement('a', 'Les Combes')..reperes.add(qr('Été', '1/04', '31/10', '200 l/s'))));
    final relu = Coffre(s);
    await relu.charger();
    expect(relu.donnees.amenagements.single.reperes.single.libelle, 'Été');
    expect(grandeurCodeur(RepereSite(id: 'k', categorie: 'codeur', champs: {'talon': '400', 'resolution': '0,01'}), 310), closeTo(403.10, 1e-9));
  });

  testWidgets('page aménagement : section repères, ajout d\u2019une cote, badge « en vigueur »', (t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final c = Coffre(StockageMemoire());
    Coffre.instance = c;
    await c.charger();
    final a = Amenagement('a', 'Les Combes')..reperes.add(qr('Toute l\u2019année', '', '', '150 l/s'));
    await c.modifier(() => c.donnees.amenagements.add(a));
    await t.pumpWidget(MaterialApp(home: AmenagementPage(a)));
    await t.pumpAndSettle();
    expect(find.text('En vigueur'), findsOneWidget);
    expect(find.textContaining('150 l/s'), findsOneWidget);
    await t.tap(find.text('Ajouter').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Cotes'));
    await t.pumpAndSettle();
    final champs = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
    await t.enterText(champs.at(0), 'Retenue normale');
    await t.enterText(champs.at(1), '500,00');
    await t.enterText(champs.at(2), 'm');
    await t.tap(find.text('Enregistrer'));
    await t.pumpAndSettle();
    expect(a.reperesDe('cote').single.champ('valeur'), '500,00');
    expect(find.text('500,00 m'), findsOneWidget);
  });
}
