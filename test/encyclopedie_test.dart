// Contrôles de l'encyclopédie embarquée : structure, liens, calculateurs existants, persistance du suivi.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/donnees/coffre.dart';
import 'package:hydropocket_pilote/donnees/encyclopedie.dart';
import 'package:hydropocket_pilote/donnees/modele.dart';
import 'package:hydropocket_pilote/outils.dart';

void main() {
  setUpAll(() => Encyclopedie.charger(File('assets/savoir/encyclopedie.json').readAsStringSync()));

  test('30 fiches, 3 au moins par domaine, liens et calculateurs valides', () {
    final f = Encyclopedie.fiches;
    expect(f.length, greaterThanOrEqualTo(30));
    expect(f.map((x) => x.id).toSet().length, f.length, reason: 'identifiants uniques');
    for (final d in kDomaines.where((d) => d != 'Autre')) {
      expect(Encyclopedie.duDomaine(d).length, greaterThanOrEqualTo(3), reason: d);
    }
    for (final x in f) {
      expect(x.resume.isNotEmpty && x.essentiel.length >= 3 && x.questions.length >= 2, isTrue, reason: x.id);
      for (final l in x.liees) {
        expect(Encyclopedie.parId(l), isNotNull, reason: '${x.id} → $l');
      }
      for (final o in x.outils) {
        expect(outilParId(o), isNotNull, reason: '${x.id} → calculateur $o');
      }
    }
  });

  test('question du jour : stable dans la journée, change d\u2019un jour à l\u2019autre', () {
    final a = Encyclopedie.questionDuJour(DateTime(2026, 12, 19, 8))!;
    final b = Encyclopedie.questionDuJour(DateTime(2026, 12, 19, 22))!;
    final c = Encyclopedie.questionDuJour(DateTime(2026, 12, 20, 8))!;
    expect(a.$2.q, b.$2.q);
    expect(a.$2.q == c.$2.q, isFalse);
  });

  test('validation et correction personnelles persistées', () async {
    final s = StockageMemoire();
    final c = Coffre(s);
    await c.charger();
    await c.modifier(() {
      c.donnees.encyclo['cavitation'] = SuiviEncyclo(validee: DateTime(2026, 12, 19), correction: 'Chez nous : injection d\u2019air automatique.');
      c.donnees.cartes.add(CarteRevision(id: 'k', recto: 'Q', verso: 'R', source: const Lien('encyclo', 'cavitation#0')));
    });
    final relu = Coffre(s);
    await relu.charger();
    expect(relu.donnees.encyclo['cavitation']!.validee, DateTime(2026, 12, 19));
    expect(relu.donnees.encyclo['cavitation']!.correction, startsWith('Chez nous'));
    expect(relu.donnees.cartesEncyclo('cavitation').single.id, 'k');
    expect(jsonEncode(relu.donnees.toJson()), jsonEncode(c.donnees.toJson()));
  });
}
