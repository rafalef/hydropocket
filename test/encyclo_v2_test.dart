// Version 0.6 : corrections de l'audit, modèle de fiche enrichi, statut technique distinct de la progression,
// annotation / épingle / favori, recherche interne, schéma interactif hors connexion.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/calculs.dart';
import 'package:hydropocket_pilote/donnees/coffre.dart';
import 'package:hydropocket_pilote/donnees/encyclopedie.dart';
import 'package:hydropocket_pilote/donnees/modele.dart';
import 'package:hydropocket_pilote/ecrans/encyclopedie.dart';
import 'package:hydropocket_pilote/main.dart';
import 'package:hydropocket_pilote/schemas/schema.dart';
import 'package:hydropocket_pilote/schemas/schema_vue.dart';

import 'parcours_test.dart' show amener, appuyer, ecrireDansDialogue;

void main() {
  setUpAll(() {
    Encyclopedie.charger(File('assets/savoir/encyclopedie.json').readAsStringSync());
    animerSchemas = false;
  });

  group('audit', () {
    String fiche(String id) => Encyclopedie.parId(id)!.texteComplet;

    test('puissance et énergie ne sont plus confondues', () {
      final p = Encyclopedie.parId('puissances-active-reactive')!;
      expect(p.resume, isNot(contains('énergie réellement transmise')));
      expect(p.resume, contains('MWh'));
      expect(p.formules.map((f) => f.expression), contains('E = P × t'));
    });

    test('valeurs corrigées présentes, anciennes absentes', () {
      expect(fiche('cavitation'), contains('23 cm'));
      expect(fiche('cavitation'), isNot(contains('quelques centimètres')));
      expect(fiche('boucle-4-20'), contains('3,6 mA'));
      expect(fiche('statisme'), contains('Pn / s'));
      expect(fiche('turbine-francis'), contains('0,98 MW'));
      expect(fiche('transformateur-groupe'), contains('ODAF'));
      expect(fiche('refroidissement'), contains('supérieur à 98 %'));
      expect(fiche('freinage-groupe'), contains('30 %'));
    });

    test('lot 2 : valeurs non sourcées retirées ou corrigées', () {
      expect(fiche('freinage-groupe'), isNot(contains('6 à 8 bar')));
      expect(fiche('freinage-groupe'), isNot(contains('15 à 30 %')));
      expect(fiche('centrale-huile-regulation'), contains('250 bar'));
      expect(fiche('vibrations-groupe'), contains('0,2 à 0,4'));
      expect(fiche('paliers-hydrodynamiques'), contains('une centaine de micromètres'));
      for (final id in ['paliers-hydrodynamiques', 'pivot-butee', 'vibrations-groupe', 'centrale-huile-regulation', 'refroidissement', 'freinage-groupe']) {
        final f = Encyclopedie.parId(id)!;
        expect(f.affirmations.where((a) => a.verifiee).length, greaterThanOrEqualTo(2), reason: id);
        expect(f.sources, isNotEmpty, reason: id);
      }
    });

    test('lot 1 : valeurs resserrées sur les sources', () {
      expect(fiche('alternateur-synchrone'), contains('supérieur à 98 %'));
      expect(fiche('puissances-active-reactive'), contains('0,9 à 0,95'));
      expect(fiche('transformateur-groupe'), isNot(contains('au-delà de 99 %')));
    });

    test('lot 3 : toutes les fiches auditées, chacune avec des sources ouvertes', () {
      for (final f in Encyclopedie.fiches) {
        expect(f.affirmations, isNotEmpty, reason: f.id);
        expect(f.affirmations.where((a) => a.verifiee), isNotEmpty, reason: f.id);
        expect(f.sources, isNotEmpty, reason: f.id);
      }
      expect(fiche('retour-puissance'), contains('10 %'));
      expect(fiche('couplage-synchronisation'), contains('pas une condition de couplage'));
      expect(fiche('retour-puissance'), contains('non valeurs de réglage'));
      // Pratiques propres à un aménagement : distinguées, jamais comptées comme vérifiées.
      final seq = Encyclopedie.parId('sequences-demarrage-arret')!;
      expect(seq.affirmations.where((a) => a.pratiqueSite), isNotEmpty);
      expect(seq.affirmations.where((a) => a.pratiqueSite).every((a) => !a.verifiee), isTrue);
      expect(seq.affirmations.where((a) => a.pratiqueSite).every((a) => a.refs.isEmpty), isTrue);
    });

    test('exemples des formules recalculés avec les calculateurs', () {
      expect(puissanceHydraulique(1, 100) / 1e6, closeTo(0.98, 0.005));
      expect(surpressionJoukowsky(1000, 1) / 1e5, closeTo(10, 1e-9));
      expect(tempsAllerRetour(500, 1000), 1);
      expect(deltaPuissanceStatisme(pn: 100, fn: 50, deltaF: -0.1, statismePct: 4), closeTo(5, 1e-9));
      expect(pt100Resistance(20), closeTo(107.79, 0.01));
      expect(2300 / (1000 * 9.80665), closeTo(0.23, 0.005));
      expect(50 * 4186 * 4 / 1e6, closeTo(0.84, 0.005));
      expect(vitesseSynchronisme(50, 10), 300);
    });
  });

  test('modèle enrichi complet pour les 30 fiches', () {
    for (final f in Encyclopedie.fiches) {
      expect(f.role, isNotEmpty, reason: f.id);
      expect(f.sources, isNotEmpty, reason: f.id);
      expect(kNiveaux.containsKey(f.niveau), isTrue, reason: f.id);
      expect(f.statut, const {'pt100', 'statisme', 'cavitation', 'debit-reserve', 'code-gray', 'alternateur-synchrone', 'puissances-active-reactive', 'turbine-francis', 'coup-de-belier', 'schema-hydraulique', 'boucle-4-20', 'capteurs-pression-niveau', 'sequences-demarrage-arret', 'turbine-kaplan', 'turbine-pelton'}.contains(f.id) ? StatutTechnique.verifiee : StatutTechnique.aVerifier, reason: f.id);
      for (final p in f.prerequis) {
        expect(Encyclopedie.parId(p), isNotNull, reason: '${f.id} → $p');
      }
      for (final fo in f.formules) {
        expect(fo.variables, isNotEmpty, reason: f.id);
        expect(fo.exemple, isNotEmpty, reason: f.id);
      }
    }
    expect(Encyclopedie.fiches.where((f) => f.formules.isNotEmpty).length, greaterThanOrEqualTo(15));
  });

  test('progression, favori, épingle, annotation : persistés ; anciennes données relues sans perte', () async {
    final s = StockageMemoire();
    final c = Coffre(s);
    await c.charger();
    await c.modifier(() {
      c.donnees.encyclo['pt100'] = SuiviEncyclo(progression: Progression.comprise, favori: true, epinglee: true, annotation: 'Repère perso');
    });
    final relu = Coffre(s);
    await relu.charger();
    final r = relu.donnees.encyclo['pt100']!;
    expect([r.progression, r.favori, r.epinglee, r.annotation], [Progression.comprise, true, true, 'Repère perso']);
    // Suivi écrit par la version 0.5 (sans les nouveaux champs).
    final ancien = SuiviEncyclo.fromJson(jsonDecode('{"validee":"2026-12-19T00:00:00.000","correction":"x"}') as Map<String, dynamic>);
    expect(ancien.validee, DateTime(2026, 12, 19));
    expect(ancien.correction, 'x');
    expect(ancien.progression, Progression.nonLue);
    expect(ancien.annotation, '');
  });

  test('statut technique distinct de la progression', () async {
    final c = Coffre(StockageMemoire());
    Coffre.instance = c;
    await c.charger();
    final f = Encyclopedie.parId('pendules')!;
    expect(statutEffectif(f), StatutTechnique.aVerifier);
    await c.modifier(() => c.donnees.encyclo[f.id] = SuiviEncyclo(validee: DateTime(2026, 12, 19), progression: Progression.memorisee));
    expect(statutEffectif(f), StatutTechnique.aVerifier, reason: 'contenu non vérifié : ma relecture ne suffit pas à publier');
    await c.modifier(() => c.donnees.encyclo[f.id]!.correction = 'Erreur repérée');
    expect(statutEffectif(f), StatutTechnique.aReviser, reason: 'un signalement l\u2019emporte');
    expect(c.donnees.encyclo[f.id]!.progression, Progression.memorisee, reason: 'la progression ne bouge pas');
  });

  test('recherche interne : mots dans le désordre, accents, annotation, filtres', () async {
    final c = Coffre(StockageMemoire());
    Coffre.instance = c;
    await c.charger();
    expect(chercherEncyclo('belier', 'toutes').first.id, 'coup-de-belier', reason: 'sans accent, titre d\u2019abord');
    expect(chercherEncyclo('pression vapeur', 'toutes').map((f) => f.id), contains('cavitation'));
    expect(chercherEncyclo('zzzz', 'toutes'), isEmpty);
    await c.modifier(() => c.donnees.encyclo['pendules'] = SuiviEncyclo(annotation: 'motclefperso', favori: true));
    expect(chercherEncyclo('motclefperso', 'toutes').single.id, 'pendules');
    expect(chercherEncyclo('', 'favoris').single.id, 'pendules');
    expect(chercherEncyclo('', 'epinglees'), isEmpty);
  });

  group('schémas', () {
    test('tracés SVG : absolus, relatifs, courbes, arcs', () {
      final p = lireTrace('M0 0 H10 V10 L0 10 Z');
      expect(p.getBounds(), const Rect.fromLTRB(0, 0, 10, 10));
      expect(p.contains(const Offset(5, 5)), isTrue);
      final r = lireTrace('M10 10 l5 0 v5 h-5 z');
      expect(r.getBounds(), const Rect.fromLTRB(10, 10, 15, 15));
      final cercle = lireTrace('M0 0 a4 4 0 1 0 8 0 a4 4 0 1 0 -8 0');
      expect(cercle.getBounds().width, closeTo(8, 0.01));
      expect(lireTrace('M0 0 Q5 10 10 0 C12 2 14 2 16 0').getBounds().right, 16);
      expect(() => lireTrace('M0 0 S1 1 2 2'), throwsFormatException);
    });

    test('schéma cavitation : zones, états, liens', () {
      final s = Schema.lire(File('assets/schemas/cavitation.json').readAsStringSync());
      expect(s.etats.map((e) => e.id), ['haut', 'bas']);
      expect(s.zoneEn(const Offset(170, 100), 'haut')?.id, 'roue');
      expect(s.zoneEn(const Offset(330, 160), 'haut')?.id, 'aval');
      expect(s.zoneEn(const Offset(330, 160), 'bas'), isNull, reason: 'eau aval plus basse');
      expect(s.zoneEn(const Offset(190, 135), 'bas')?.id, 'vapeur');
      expect(s.zoneEn(const Offset(190, 135), 'haut')?.id, 'aspirateur');
      for (final z in s.zones) {
        expect(Encyclopedie.parId(z.fiche), isNotNull, reason: z.id);
      }
      expect(File('assets/schemas/cavitation.json').lengthSync(), lessThan(60000));
    });

    testWidgets('fiche cavitation : schéma, états, zone touchée, annotation, épingle', (t) async {
      t.view.physicalSize = const Size(1170, 2532);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final c = Coffre(StockageMemoire());
      Coffre.instance = c;
      await c.charger();
      await t.runAsync(() => chargerSchema('cavitation'));
      await t.pumpWidget(MaterialApp(home: EncycloFichePage(Encyclopedie.parId('cavitation')!)));
      await t.pumpAndSettle();
      expect(c.donnees.encyclo['cavitation']!.progression, Progression.lue);

      await t.tap(find.byTooltip('Épingler en haut de Savoir'));
      await t.tap(find.byTooltip('Ajouter aux favoris'));
      await t.pumpAndSettle();
      expect(c.donnees.encyclo['cavitation']!.epinglee, isTrue);
      expect(c.donnees.encyclo['cavitation']!.favori, isTrue);

      await amener(t, find.byKey(const ValueKey('section-schema')));
      expect(find.textContaining('Schéma indisponible'), findsNothing);
      await amener(t, find.byKey(const ValueKey('schema-dessin')));
      await appuyer(t, find.text('Niveau aval bas'));
      expect(find.textContaining('trop basse'), findsOneWidget);
      await amener(t, find.byKey(const ValueKey('schema-dessin')));
      // Toucher la roue (coordonnées du schéma 170,100).
      final boite = t.getRect(find.byKey(const ValueKey('schema-dessin')));
      final k = boite.width / 360;
      await t.tapAt(boite.topLeft + const Offset(170, 100) * k);
      await t.pumpAndSettle();
      expect(find.text('Roue'), findsWidgets);
      expect(find.text('Voir la fiche'), findsOneWidget);

      await appuyer(t, find.text('Annoter'));
      await ecrireDansDialogue(t, 'Repère personnel');
      await appuyer(t, find.text('Valider'));
      expect(c.donnees.encyclo['cavitation']!.annotation, 'Repère personnel');
      await appuyer(t, find.text('Comprise'));
      expect(c.donnees.encyclo['cavitation']!.progression, Progression.comprise);
    });
  });

  testWidgets('Savoir : plus de bouton flottant ; épinglées en tête ; recherche', (t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final c = Coffre(StockageMemoire());
    Coffre.instance = c;
    await c.charger();
    await c.modifier(() => c.donnees.encyclo['pt100'] = SuiviEncyclo(epinglee: true));
    await t.pumpWidget(const HydroPocketApp());
    await t.pumpAndSettle();
    await appuyer(t, find.text('Savoir').last);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.text('ÉPINGLÉES · 1'), findsOneWidget);
    await amener(t, find.text('Nouvelle fiche'));
    expect(find.text('Nouvelle fiche'), findsOneWidget);
    await appuyer(t, find.text('Chercher dans l\u2019encyclopédie'));
    await t.enterText(find.byType(TextField), 'joukowsky');
    await t.pumpAndSettle();
    expect(find.text('Le coup de bélier'), findsOneWidget);
  });
}
