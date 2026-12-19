// Captures d'écran de contrôle (données fictives), rendues avec les vraies polices.
// Lancement : flutter test test_captures --update-goldens

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/donnees/coffre.dart';
import 'package:hydropocket_pilote/donnees/modele.dart';
import 'package:hydropocket_pilote/main.dart';

Future<void> _polices() async {
  final m = FontLoader('Manrope');
  for (final f in ['Regular', 'SemiBold', 'Bold', 'ExtraBold']) {
    m.addFont(rootBundle.load('assets/fonts/Manrope-$f.ttf'));
  }
  await m.load();
  final racine = Platform.environment['FLUTTER_ROOT']!;
  final octets = File('$racine/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync();
  final i = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(octets)));
  await i.load();
}

Donnees _exemple() {
  final d = Donnees();
  final las = Amenagement('a1', 'Les Combes');
  final ausc = Tache('t1', 'Auscultation', favori: true)..derniere = DateTime.now().subtract(const Duration(days: 12));
  ausc.materiel.addAll([Item('Sonde piézométrique', coche: true), Item('Clé de regard'), Item('Lampe frontale', coche: true), Item('Fiche de relevés')]);
  ausc.aPenser.addAll([Item('Prévenir avant de descendre en galerie'), Item('Vérifier la charge de la sonde la veille')]);
  ausc.deroule.addAll([Item('Relever les piézomètres dans l\u2019ordre du circuit'), Item('Noter l\u2019heure de chaque mesure')]);
  ausc.notes.addAll([
    Note('n1', DateTime.now().subtract(const Duration(hours: 3)),
        'Une mesure qui s\u2019écarte nettement de la série précédente : refaire la mesure avant de conclure.', favori: true),
    Note('n2', DateTime.now().subtract(const Duration(days: 2)), 'Toujours comparer à la même saison de l\u2019année précédente.'),
  ]);
  final ronde = Tache('t2', 'Ronde');
  ronde.materiel.addAll([Item('Thermomètre infrarouge'), Item('Carnet')]);
  las.taches.addAll([ausc, ronde, Tache('t3', 'Essais périodiques')]);
  final b = Amenagement('a2', 'Aménagement B')..taches.add(Tache('t4', 'Visite d\u2019installation'));
  d.amenagements.addAll([las, b]);
  d.aClasser.add(NoteRapide('r1', DateTime.now().subtract(const Duration(minutes: 20)),
      'Demander comment on lit la courbe de tarage du déversoir.'));
  d.reglages.raccourcis = ['action:noteRapide', 'outil:boucle420', 'outil:pressions', 'tache:t1'];
  return d;
}

Future<void> _ecran(WidgetTester t, {required Donnees donnees}) async {
  t.view.physicalSize = const Size(1170, 2532);
  t.view.devicePixelRatio = 3;
  t.view.padding = const FakeViewPadding(top: 141, bottom: 102);
  t.view.viewPadding = const FakeViewPadding(top: 141, bottom: 102);
  final c = Coffre(StockageMemoire());
  Coffre.instance = c;
  await t.runAsync(c.charger);
  c.donnees = donnees;
  await t.pumpWidget(const HydroPocketApp());
  await t.pumpAndSettle();
}

Future<void> _photo(WidgetTester t, String nom) async {
  await t.pumpAndSettle();
  await expectLater(find.byType(HydroPocketApp), matchesGoldenFile('captures/$nom.png'));
}

void main() {
  setUpAll(_polices);

  testWidgets('Accueil', (t) async {
    await _ecran(t, donnees: _exemple());
    await _photo(t, '01_accueil');
    await t.tap(find.text('Note'));
    await t.pumpAndSettle();
    await _photo(t, '02_note_rapide');
  });

  testWidgets('Carnet', (t) async {
    await _ecran(t, donnees: _exemple());
    await t.tap(find.text('Carnet').last);
    await _photo(t, '03_carnet');
    await t.tap(find.text('Les Combes'));
    await _photo(t, '04_amenagement');
    await t.tap(find.text('Auscultation').last);
    await _photo(t, '05_tache');
    await t.drag(find.byType(ListView).last, const Offset(0, -900));
    await _photo(t, '06_tache_bas');
  });

  testWidgets('Savoir, Outils, Réviser', (t) async {
    await _ecran(t, donnees: _exemple());
    await t.tap(find.text('Savoir').last);
    await _photo(t, '07_savoir');
    await t.tap(find.text('Outils').last);
    await _photo(t, '08_outils');
    await t.tap(find.text('Réviser').last);
    await _photo(t, '09_reviser');
  });

  testWidgets('Recherche et données', (t) async {
    await _ecran(t, donnees: _exemple());
    await t.tap(find.text('Rechercher une note, un outil, une notion…'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'piezo');
    await _photo(t, '10_recherche');
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Données et sauvegardes').first);
    await _photo(t, '11_donnees');
  });

  testWidgets('Premier lancement', (t) async {
    await _ecran(t, donnees: Donnees());
    await _photo(t, '12_accueil_vide');
    await t.tap(find.text('Carnet').last);
    await _photo(t, '13_carnet_vide');
  });
}
