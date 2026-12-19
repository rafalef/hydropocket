// Étape A : format 5, statuts développement / publiée, affirmations sourcées, illustration annotée,
// simulateur de statisme, exercices fictifs, parcours et niveaux de maîtrise.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/calculs.dart';
import 'package:hydropocket_pilote/donnees/coffre.dart';
import 'package:hydropocket_pilote/donnees/encyclopedie.dart';
import 'package:hydropocket_pilote/donnees/migration.dart';
import 'package:hydropocket_pilote/donnees/modele.dart';
import 'package:hydropocket_pilote/ecrans/encyclopedie.dart';
import 'package:hydropocket_pilote/ecrans/formation.dart';
import 'package:hydropocket_pilote/formation/formation.dart';
import 'package:hydropocket_pilote/illustrations/illustration_vue.dart';
import 'package:hydropocket_pilote/outils.dart' hide Formule;
import 'package:hydropocket_pilote/schemas/schema_vue.dart';
import 'package:hydropocket_pilote/simulateurs/statisme.dart';

import 'parcours_test.dart' show amener, appuyer;

void main() {
  setUpAll(() {
    Encyclopedie.charger(File('assets/savoir/encyclopedie.json').readAsStringSync());
    Formation.charger(
        parcours: File('assets/formation/parcours.json').readAsStringSync(),
        listeExercices: File('assets/formation/exercices.json').readAsStringSync());
    animerSchemas = false;
  });

  Future<Coffre> coffre() async {
    final c = Coffre(StockageMemoire());
    Coffre.instance = c;
    await c.charger();
    return c;
  }

  group('format 5', () {
    test('migration 4 → 5 : rien de perdu, résultats vides', () {
      final d = Donnees()
        ..questions.add(Entree(id: 'q', texte: 'Ma question'))
        ..encyclo['pt100'] = SuiviEncyclo(annotation: 'Repère', favori: true);
      final v4 = d.toJson()..['schema'] = 4;
      v4.remove('resultats');
      final v5 = migrer(jsonDecode(jsonEncode(v4)) as Map<String, dynamic>);
      expect(v5['schema'], kSchemaActuel);
      expect(textesSaisis(v5)..sort(), textesSaisis(v4)..sort());
      final relu = Donnees.fromJson(v5);
      expect(relu.resultats, isEmpty);
      expect(relu.encyclo['pt100']!.annotation, 'Repère');
      expect(relu.questions.single.texte, 'Ma question');
    });

    test('résultats et réglage persistés', () async {
      final s = StockageMemoire();
      final c = Coffre(s);
      await c.charger();
      await c.modifier(() {
        c.donnees.resultats.add(ResultatExercice(exercice: 'ex-centrale-puissance', date: DateTime(2026, 12, 19), score: 0.75));
        c.donnees.reglages.afficherDev = false;
      });
      final relu = Coffre(s);
      await relu.charger();
      expect(relu.donnees.resultats.single.score, 0.75);
      expect(relu.donnees.reglages.afficherDev, isFalse);
    });
  });

  group('vérification et statuts', () {
    test('PT100 : toutes les affirmations vérifiées, sources connues et ouvertes', () {
      final f = Encyclopedie.parId('pt100')!;
      expect(f.statut, StatutTechnique.verifiee);
      expect(f.affirmations.length, greaterThanOrEqualTo(6));
      for (final a in f.affirmations) {
        expect(a.verifiee, isTrue, reason: a.texte);
        for (final r in a.refs) {
          expect(Encyclopedie.sources[r.source], isNotNull, reason: r.source);
          expect(r.localisation, isNotEmpty, reason: a.texte);
        }
      }
      expect(f.texteComplet, isNot(contains('on la déconnecte')), reason: 'pas de geste d\u2019intervention');
    });

    test('lot 1 : statisme et cavitation vérifiés ; les fiches incomplètes restent en développement', () {
      for (final id in ['statisme', 'cavitation', 'alternateur-synchrone', 'puissances-active-reactive', 'turbine-francis', 'coup-de-belier']) {
        final f = Encyclopedie.parId(id)!;
        expect(f.statut, StatutTechnique.verifiee, reason: id);
        expect(f.affirmations.every((a) => a.verifiee), isTrue, reason: id);
      }
      for (final id in ['transformateur-groupe', 'symboles-electriques', 'schema-unifilaire', 'protections-synoptique']) {
        final f = Encyclopedie.parId(id)!;
        expect(f.statut, StatutTechnique.aVerifier, reason: id);
        expect(f.affirmations.where((a) => !a.verifiee), isNotEmpty, reason: id);
      }
      expect(Encyclopedie.parId('statisme')!.texteComplet, contains('3 à 10 %'));
      final cav = Encyclopedie.parId('cavitation')!.texteComplet;
      expect(cav, isNot(contains('nid d')));
      expect(cav, isNot(contains('microsecondes')), reason: 'affirmation non sourcée retirée');
      expect(cav, contains('venturi'));
    });

    test('publication = vérifiée + validée par moi ; masquage des fiches en développement', () async {
      final c = await coffre();
      final pt = Encyclopedie.parId('pt100')!;
      expect(estPubliee(pt), isFalse);
      await c.modifier(() => c.donnees.encyclo['pt100'] = SuiviEncyclo(validee: DateTime(2026, 12, 19)));
      expect(statutEffectif(pt), StatutTechnique.publiee);
      await c.modifier(() => c.donnees.encyclo['pendules'] = SuiviEncyclo(validee: DateTime(2026, 12, 19)));
      expect(estPubliee(Encyclopedie.parId('pendules')!), isFalse);
      await c.modifier(() => c.donnees.reglages.afficherDev = false);
      expect(chercherEncyclo('', 'toutes').map((f) => f.id), ['pt100']);
      await c.modifier(() => c.donnees.encyclo['pt100']!.correction = 'Erreur');
      expect(statutEffectif(pt), StatutTechnique.aReviser);
    });
  });

  group('illustration du groupe Francis', () {
    test('16 repères dans l\u2019image, reliés à des fiches existantes ; image légère', () {
      final j = jsonDecode(File('assets/illustrations/francis.json').readAsStringSync()) as Map<String, dynamic>;
      final il = Illustration.fromJson(j);
      expect(il.reperes.length, 16);
      expect(il.reperes.map((r) => r.n).toSet().length, 16);
      for (final r in il.reperes) {
        expect(r.x > 0 && r.x < 1 && r.y > 0 && r.y < 1, isTrue, reason: r.nom);
        if (r.fiche != null) expect(Encyclopedie.parId(r.fiche!), isNotNull, reason: r.fiche);
      }
      expect(File('assets/illustrations/francis.webp').lengthSync(), lessThan(300 * 1024));
      expect(Encyclopedie.parId('turbine-francis')!.illustration, 'francis');
      expect(Encyclopedie.parId('turbine-francis')!.illustrations, ['francis', 'distributeur', 'aeration', 'kaplan', 'pelton']);
    });

    test('toutes les illustrations : repères valides, fiches existantes, images légères', () {
      final ids = {for (final f in Encyclopedie.fiches) ...f.illustrations};
      expect(ids, containsAll(['francis', 'transformateur', 'accumulateur', 'pivot', 'alternateur', 'distributeur', 'robinet', 'centrale-huile', 'excitation', 'disjoncteur', 'tc', 'tt', 'pompe', 'verin', 'freinage', 'aeration', 'echangeur', 'papillon', 'pressostat', 'pt100', 'piezometre', 'pendules', 'kaplan', 'pelton']));
      for (final id in ids) {
        final il = Illustration.fromJson(jsonDecode(File('assets/illustrations/$id.json').readAsStringSync()) as Map<String, dynamic>);
        expect(il.reperes.map((r) => r.n).toSet().length, il.reperes.length, reason: id);
        for (final r in il.reperes) {
          expect(r.x > 0 && r.x < 1 && r.y > 0 && r.y < 1, isTrue, reason: '$id ${r.nom}');
          if (r.fiche != null) expect(Encyclopedie.parId(r.fiche!), isNotNull, reason: '$id ${r.fiche}');
        }
        expect(File(il.image).lengthSync(), lessThan(300 * 1024), reason: id);
      }
    });
  });

  group('simulateur de statisme', () {
    const m = ModeleStatisme(pn: 6, p0: 3);
    test('valeurs de référence', () {
      expect(m.variation(49.90, 0.04), closeTo(0.30, 1e-9));
      expect(m.variation(49.90, 0.08), closeTo(0.15, 1e-9));
      expect(m.variation(50.10, 0.04), closeTo(-0.30, 1e-9));
      expect(m.variation(50, 0.04), 0);
      expect(m.variation(49.90, 0.04), closeTo(deltaPuissanceStatisme(pn: 6, fn: 50, deltaF: -0.1, statismePct: 4), 1e-9));
    });
    test('bornes et sens de variation', () {
      expect(m.puissance(49.0, 0.02), 6);
      expect(m.enButee(49.0, 0.02), isTrue);
      expect(m.puissance(51.0, 0.02), 0);
      expect(m.enButee(49.9, 0.04), isFalse);
      for (var f = 49.5; f < 50.5; f += 0.05) {
        expect(m.puissance(f, 0.04) >= m.puissance(f + 0.05, 0.04), isTrue, reason: 'décroissante en f');
      }
    });
  });

  group('exercices et parcours', () {
    test('réponses attendues recalculées', () {
      final x = Formation.exercice('ex-centrale-puissance')!;
      expect(x.questions[0].corriger(puissanceHydraulique(12, 85) / 1e6), isTrue);
      expect(x.questions[1].corriger(puissanceHydraulique(12, 85, rendement: 0.9) / 1e6), isTrue);
      expect(x.questions[2].corriger(puissanceHydraulique(12, 85, rendement: 0.9) / 1e6 * 4), isTrue);
      final y = Formation.exercice('ex-statisme-partage')!;
      expect(y.questions[0].corriger(const ModeleStatisme(pn: 40, p0: 0).variation(49.95, 0.04)), isTrue);
      expect(y.questions[1].corriger(const ModeleStatisme(pn: 80, p0: 0).variation(49.95, 0.05)), isTrue);
    });

    test('correction tolérante aux virgules, stricte sur la valeur', () {
      final q = Formation.exercice('ex-centrale-puissance')!.questions[0];
      expect(q.corriger('10'), isTrue);
      expect(q.corriger('10,1'), isTrue);
      expect(q.corriger(' 9.9 '), isTrue);
      expect(q.corriger('9,7'), isFalse);
      expect(q.corriger('abc'), isFalse);
      final choix = Formation.exercice('ex-centrale-puissance')!.questions[3];
      expect(choix.corriger(1), isTrue);
      expect(choix.corriger(0), isFalse);
    });

    test('toutes les références du parcours existent', () {
      expect(Formation.modules.length, 9);
      for (final m in Formation.modules) {
        expect(m.objectifs, isNotEmpty, reason: m.id);
        for (final p in m.prerequis) {
          expect(Formation.module(p), isNotNull, reason: '${m.id} → $p');
        }
        for (final e in m.etapes) {
          final existe = switch (e.type) {
            'fiche' => Encyclopedie.parId(e.id) != null,
            'exercice' => Formation.exercice(e.id) != null,
            'simulateur' => kSimulateurs.containsKey(e.id),
            'outil' => outilParId(e.id) != null,
            _ => false,
          };
          expect(existe, isTrue, reason: '${m.id} → ${e.type} ${e.id}');
        }
      }
      for (final x in Formation.exercices) {
        for (final f in x.fiches) {
          expect(Encyclopedie.parId(f), isNotNull, reason: x.id);
        }
      }
    });

    test('quatre niveaux de maîtrise distincts', () {
      final d = Donnees();
      expect(maitriseDe('puissances-active-reactive', d).niveau, 0);
      d.encyclo['puissances-active-reactive'] = SuiviEncyclo(progression: Progression.lue);
      expect(maitriseDe('puissances-active-reactive', d).lu, isTrue);
      expect(maitriseDe('puissances-active-reactive', d).compris, isFalse);
      d.encyclo['puissances-active-reactive']!.progression = Progression.comprise;
      d.cartes.add(CarteRevision(id: 'k', recto: 'Q', verso: 'R', source: const Lien('encyclo', 'puissances-active-reactive#0'))..intervalle = 25);
      expect(maitriseDe('puissances-active-reactive', d).memorise, isTrue);
      d.resultats.add(ResultatExercice(exercice: 'ex-centrale-puissance', date: DateTime(2026, 12, 19), score: 0.5));
      expect(maitriseDe('puissances-active-reactive', d).applique, isFalse);
      d.resultats.add(ResultatExercice(exercice: 'ex-centrale-puissance', date: DateTime(2026, 12, 20), score: 1));
      expect(maitriseDe('puissances-active-reactive', d).niveau, 4);
      d.resultats.add(ResultatExercice(exercice: 'ex-centrale-puissance', date: DateTime(2026, 12, 21), score: 0.25));
      expect(maitriseDe('puissances-active-reactive', d).applique, isFalse, reason: 'un échec plus récent le fait redescendre');
    });
  });

  testWidgets('parcours : module 1, exercice réussi, niveau « appliqué »', (t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final c = await coffre();
    await t.pumpWidget(MaterialApp(home: const FormationPage()));
    await t.pumpAndSettle();
    expect(find.text('Comprendre une centrale'), findsOneWidget);
    await appuyer(t, find.text('Comprendre une centrale'));
    expect(find.text('Objectifs'.toUpperCase()), findsOneWidget);
    await appuyer(t, find.text("Puissance et énergie d'un groupe fictif"));
    expect(find.byKey(const ValueKey('bandeau-fictif')), findsOneWidget);
    await amener(t, find.byKey(const ValueKey('reponse-0')));
    await t.enterText(find.byKey(const ValueKey('reponse-0')), '10');
    await amener(t, find.byKey(const ValueKey('reponse-1')));
    await t.enterText(find.byKey(const ValueKey('reponse-1')), '9');
    await amener(t, find.byKey(const ValueKey('reponse-2')));
    await t.enterText(find.byKey(const ValueKey('reponse-2')), '36');
    await t.pumpAndSettle();
    await appuyer(t, find.widgetWithText(ChoiceChip, 'MWh'));
    await appuyer(t, find.text('Corriger'));
    await amener(t, find.byKey(const ValueKey('score-exercice')));
    expect(find.text('Score : 100 %'), findsOneWidget);
    expect(c.donnees.resultats.single.score, 1);
    expect(maitriseDe('puissances-active-reactive').applique, isTrue);
  });

  testWidgets('fiche statisme : simulateur, scénario prédis-observe enregistré', (t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final c = await coffre();
    await t.pumpWidget(MaterialApp(home: EncycloFichePage(Encyclopedie.parId('statisme')!)));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('bandeau-dev')), findsOneWidget);
    await appuyer(t, find.text('+ 0,30 MW'));
    await amener(t, find.byKey(const ValueKey('sim-frequence')));
    expect(find.text('49,90 Hz'), findsOneWidget);
    await appuyer(t, find.text('divisée par deux'));
    expect(c.donnees.resultats.single.exercice, 'sim-statisme');
    expect(c.donnees.resultats.single.score, 1);
    expect(maitriseDe('statisme').applique, isTrue);
  });

  testWidgets('fiche turbine Francis : illustration et repère touché', (t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await coffre();
    await t.runAsync(() => chargerIllustration('francis'));
    await t.runAsync(() => chargerIllustration('distributeur'));
    await t.pumpWidget(MaterialApp(home: EncycloFichePage(Encyclopedie.parId('turbine-francis')!)));
    await t.pumpAndSettle();
    await appuyer(t, find.byKey(const ValueKey('repere-15')));
    expect(find.text('15. Roue Francis'), findsOneWidget);
    expect(find.text('Voir la fiche'), findsOneWidget);
  });
}
