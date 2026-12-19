// Débit réservé, code de Gray (calculateur et exercice), synoptique type des protections.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/calculs.dart';
import 'package:hydropocket_pilote/donnees/encyclopedie.dart';
import 'package:hydropocket_pilote/formation/formation.dart';
import 'package:hydropocket_pilote/outil_gray.dart';
import 'package:hydropocket_pilote/outils.dart' hide Formule;
import 'package:hydropocket_pilote/schemas/schema.dart';

void main() {
  setUpAll(() {
    Encyclopedie.charger(File('assets/savoir/encyclopedie.json').readAsStringSync());
    Formation.charger(
        parcours: File('assets/formation/parcours.json').readAsStringSync(),
        listeExercices: File('assets/formation/exercices.json').readAsStringSync());
  });

  group('code de Gray', () {
    test('poids alternés = décodage par OU exclusif, sur les 4 096 codes de 12 bits', () {
      for (var g = 0; g < 4096; g++) {
        final bits = g.toRadixString(2).padLeft(12, '0');
        expect(termesGrayAlternes(bits).fold(0, (a, b) => a + b), grayVersBinaire(g), reason: bits);
      }
    });
    test('valeurs de référence', () {
      expect(grayVersBinaire(int.parse('0100', radix: 2)), 7);
      expect(grayVersBinaire(int.parse('1100', radix: 2)), 8);
      expect(termesGrayAlternes('000110101101'), [511, -255, 63, -15, 7, -1]);
      expect(grayVersBinaire(int.parse('000110101101', radix: 2)), 310);
      expect(bitsValides('0101'), isTrue);
      expect(bitsValides('0121'), isFalse);
      expect(bitsValides(''), isFalse);
      // Deux valeurs voisines ne diffèrent que d'un bit.
      for (var v = 0; v < 4095; v++) {
        final g1 = v ^ (v >> 1), g2 = (v + 1) ^ ((v + 1) >> 1);
        expect((g1 ^ g2).toRadixString(2).replaceAll('0', '').length, 1);
      }
    });
    test('exercice : réponses recalculées', () {
      final x = Formation.exercice('ex-code-gray')!;
      final v = grayVersBinaire(int.parse('000010110011', radix: 2));
      expect(x.questions[0].corriger(v), isTrue);
      expect(x.questions[1].corriger(v * 0.01 + 200), isTrue);
    });
    testWidgets('calculateur : saisie, décodage, grandeur', (t) async {
      t.view.physicalSize = const Size(1170, 2532);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(const MaterialApp(home: CodeGrayPage()));
      expect(find.text('310'), findsOneWidget);
      expect(find.text('103,10'), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('gray-bits')), '0100');
      await t.pump();
      expect(find.text('7'), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('gray-bits')), '01a0');
      await t.pump();
      expect(find.textContaining('Uniquement des 0 et des 1'), findsOneWidget);
      expect(outilParId('codegray'), isNotNull);
    });
  });

  test('débit réservé et code de Gray vérifiés ; synoptique encore en développement', () {
    for (final id in ['debit-reserve', 'code-gray']) {
      final f = Encyclopedie.parId(id)!;
      expect(f.statut, StatutTechnique.verifiee, reason: id);
      for (final a in f.affirmations) {
        for (final r in a.refs) {
          expect(Encyclopedie.sources[r.source], isNotNull, reason: r.source);
        }
      }
    }
    expect(Encyclopedie.parId('debit-reserve')!.texteComplet, contains('80 m³/s'));
    expect(Encyclopedie.parId('protections-synoptique')!.statut, StatutTechnique.aVerifier);
  });

  test('synoptique des protections : zones touchables reliées à des fiches existantes', () {
    final s = Schema.lire(File('assets/schemas/protections.json').readAsStringSync());
    expect(s.zones.length, 10);
    for (final z in s.zones) {
      expect(Encyclopedie.parId(z.fiche), isNotNull, reason: z.id);
    }
    expect(s.zoneEn(const Offset(290, 200), 'normal')?.id, 'p87g');
    expect(s.zoneEn(const Offset(40, 222), 'normal')?.id, 'p64r');
    expect(s.zoneEn(const Offset(180, 30), 'normal'), isNull);
    final x = Formation.exercice('ex-protections-fonctions')!;
    expect(x.questions.length, 4);
  });
}
