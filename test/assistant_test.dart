// Assistant de terrain (hors connexion) et répertoire. Noms, numéros et coordonnées fictifs.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/assistant/mission.dart';
import 'package:hydropocket_pilote/donnees/coffre.dart';
import 'package:hydropocket_pilote/donnees/migration.dart';
import 'package:hydropocket_pilote/donnees/modele.dart';
import 'package:hydropocket_pilote/ecrans/mission.dart';
import 'package:hydropocket_pilote/ecrans/repertoire.dart';
import 'package:hydropocket_pilote/plateforme/liens.dart';
import 'package:hydropocket_pilote/plateforme/photos.dart';

Donnees jeu() {
  final d = Donnees();
  final combes = Amenagement('a1', 'Les Combes')..position = const Position(45.1, 2.3);
  final ausc = Tache('t1', 'Auscultation');
  ausc.rubriques.add(Rubrique('r1', 'Matériel', 'cases')
    ..elements.addAll([Entree(id: 'e1', texte: 'Sonde lumineuse'), Entree(id: 'e2', texte: 'Carnet de relevés')]));
  ausc.rubriques.add(Rubrique('r2', 'À penser', 'liste')..elements.add(Entree(id: 'e3', texte: 'Noter la cote de retenue')));
  combes.taches.add(ausc);
  final verc = Amenagement('a2', 'Vercambie')..taches.add(Tache('t2', 'Ronde'));
  d.amenagements.addAll([combes, verc]);
  d.modeles.add(Modele('m1', 'Essai périodique')..rubriques.add(RubriqueModele('Matériel', 'cases', ['Multimètre'])));
  d.contacts.add(Contact(id: 'c1', nom: 'Alex Martin', role: 'Astreinte', telephone: '06 12 34 56 78', amenagements: ['a1']));
  return d;
}

void main() {
  group('analyse de la phrase', () {
    test('activité et aménagement reconnus, article et accents ignorés', () {
      final m = analyserMission(jeu(), 'Je pars pour une auscultation aux Combes');
      expect(m.amenagement!.nom, 'Les Combes');
      expect(m.fiche!.nom, 'Auscultation');
      expect(m.activite, 'auscultation');
    });

    test('nom déformé par la dictée', () {
      final m = analyserMission(jeu(), 'je vais faire la ronde à ver cambi');
      expect(m.amenagement!.nom, 'Vercambie');
      expect(m.fiche!.nom, 'Ronde');
    });

    test('modèle proposé quand aucune fiche n\u2019existe', () {
      final m = analyserMission(jeu(), 'essai périodique à Vercambie');
      expect(m.amenagement!.nom, 'Vercambie');
      expect(m.fiche, isNull);
      expect(m.modele!.nom, 'Essai périodique');
      expect(m.activite, 'essai');
    });

    test('rien reconnu', () {
      final m = analyserMission(jeu(), 'bonjour');
      expect(m.rien, isTrue);
      expect(noteNom('Les Combes', 'les comptes'), 0);
    });
  });

  test('format 7 : contacts et position migrés et relus sans perte', () {
    final d = jeu();
    final j = d.toJson();
    expect(j['schema'], kSchemaActuel);
    final v6 = Map<String, dynamic>.from(jsonDecode(jsonEncode(j)) as Map)..['schema'] = 6;
    final relu = Donnees.fromJson(migrer(v6));
    expect(relu.contacts.single.numero, '0612345678');
    expect(relu.contactsDe(relu.amenagements.first).single.role, 'Astreinte');
    expect(textesSaisis(migrer(v6)), containsAll(['Alex Martin', '06 12 34 56 78', 'Astreinte']));
  });

  Future<Coffre> coffre(WidgetTester t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final c = Coffre(StockageMemoire());
    Coffre.instance = c;
    await c.charger();
    final d = jeu();
    await c.modifier(() {
      c.donnees.amenagements.addAll(d.amenagements);
      c.donnees.modeles.addAll(d.modeles);
      c.donnees.contacts.addAll(d.contacts);
    });
    return c;
  }

  testWidgets('page mission : liste à prendre cochable, Waze, contacts', (t) async {
    final c = await coffre(t);
    await t.pumpWidget(const MaterialApp(home: MissionPage('Je pars pour une auscultation aux Combes')));
    await t.pumpAndSettle();
    expect(find.text('Auscultation · Les Combes'), findsOneWidget);
    expect(find.text('Sonde lumineuse'), findsOneWidget);
    expect(find.text('Noter la cote de retenue'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('a-prendre-e1')));
    await t.pumpAndSettle();
    expect(c.donnees.amenagements.first.taches.first.elementsDeType('cases').first.coche, isTrue);
    expect(find.text('1 / 2 prêts'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('ouvrir-waze')));
    expect(dernierLienOuvert, contains('waze.com/ul?ll=45.100000,2.300000'));
    await t.scrollUntilVisible(find.byKey(const ValueKey('appeler-c1')), 300);
    await t.ensureVisible(find.byKey(const ValueKey('appeler-c1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('appeler-c1')));
    expect(dernierLienOuvert, 'tel:0612345678');
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('compte rendu : enregistré, affiché la fois suivante, liste remise à zéro ; photos du site', (t) async {
    final c = await coffre(t);
    final fiche = c.donnees.amenagements.first.taches.first;
    fiche.elementsDeType('cases').first.coche = true;
    await t.pumpWidget(const MaterialApp(home: MissionPage('auscultation aux Combes')));
    await t.pumpAndSettle();
    expect(find.textContaining('Aucun compte rendu'), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const ValueKey('compte-rendu')), 300);
    await t.tap(find.byKey(const ValueKey('compte-rendu')));
    await t.pumpAndSettle();
    await t.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)), 'Piézomètre P3 sec, à signaler');
    await t.tap(find.text('Enregistrer'));
    await t.pumpAndSettle();
    expect(fiche.historique.single.commentaire, 'Piézomètre P3 sec, à signaler');
    expect(fiche.elementsDeType('cases').every((e) => !e.coche), isTrue);
    await t.scrollUntilVisible(find.text('Piézomètre P3 sec, à signaler'), -300);
    expect(find.text('Piézomètre P3 sec, à signaler'), findsOneWidget);

    // Photo ajoutée depuis la page mission : liée au site et à la fiche, avertissement montré une fois.
    photosAChoisir = ['data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='];
    await t.scrollUntilVisible(find.textContaining('Photos ·'), 300);
    await t.ensureVisible(find.textContaining('Photos ·'));
    await t.pumpAndSettle();
    await t.tap(find.descendant(of: find.ancestor(of: find.textContaining('Photos ·'), matching: find.byType(Row)), matching: find.text('Ajouter')));
    await t.pumpAndSettle();
    await t.tap(find.text('J’ai compris'));
    await t.pumpAndSettle();
    final p = c.donnees.photos.single;
    expect(p.amenagement, 'a1');
    expect(p.tache, fiche.id);
    expect(c.donnees.reglages.photosAverties, isTrue);
    expect(await lirePhoto(p.id), startsWith('data:image/png'));
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('modèle : créer la fiche depuis la page mission', (t) async {
    final c = await coffre(t);
    await t.pumpWidget(const MaterialApp(home: MissionPage('essai périodique à Vercambie')));
    await t.pumpAndSettle();
    expect(find.text('Multimètre'), findsOneWidget);
    await t.tap(find.textContaining('Créer la fiche'));
    await t.pumpAndSettle();
    expect(c.donnees.amenagements.last.taches.map((x) => x.nom), contains('Essai périodique'));
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('répertoire : ajouter un contact rattaché à un aménagement', (t) async {
    final c = await coffre(t);
    await t.pumpWidget(const MaterialApp(home: RepertoirePage()));
    await t.pumpAndSettle();
    await t.tap(find.text('Contact'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('contact-nom')), 'Sam Durand');
    await t.enterText(find.byKey(const ValueKey('contact-tel')), '+33 6 98 76 54 32');
    await t.tap(find.text('Vercambie'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('contact-enregistrer')));
    await t.pumpAndSettle();
    final s = c.donnees.contacts.firstWhere((x) => x.nom == 'Sam Durand');
    expect(s.numero, '+33698765432');
    expect(c.donnees.contactsDe(c.donnees.amenagements.last), [s]);
    expect(find.text('Sam Durand'), findsOneWidget);
    await t.pump(const Duration(seconds: 10));
  });
}
