// Contrôle de mise en page : chaque écran principal, sur plusieurs tailles d'iPhone et avec un texte agrandi,
// avec des textes très longs. Un débordement (texte, bouton ou conteneur rogné) fait échouer le test.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/formation/formation.dart';
import 'package:hydropocket_pilote/schemas/schema_vue.dart';
import 'package:hydropocket_pilote/donnees/coffre.dart';
import 'package:hydropocket_pilote/donnees/encyclopedie.dart';
import 'package:hydropocket_pilote/donnees/modele.dart';
import 'package:hydropocket_pilote/main.dart';

const long = 'Aménagement hydroélectrique de la vallée supérieure avec un nom particulièrement long';
const questionLongue = 'Pourquoi faut-il impérativement attendre la stabilisation complète de la pression '
    'dans la conduite forcée avant de rouvrir progressivement le robinet de garde lors de la remise en eau ?';

Donnees exemple() {
  final d = Donnees()..modeles.addAll(modelesParDefaut());
  final a = Amenagement('a', long);
  final t = d.modeles.first.creerFiche('Auscultation des piézomètres et des drains de la galerie inférieure')
    ..favori = true
    ..periodiciteJours = 91
    ..historique.add(Passage(DateTime.now().subtract(const Duration(days: 120)), 'Commentaire'));
  t.rubriques.first.elements.add(Entree(id: 'm', texte: 'Sonde piézométrique électrique avec câble gradué de cinquante mètres', coche: true));
  t.rubriques.firstWhere((r) => r.type == 'notes').elements.add(Entree(id: 'n', texte: questionLongue, date: DateTime.now(), favori: true));
  t.rubriques.firstWhere((r) => r.type == 'questions').elements.add(Entree(id: 'q', texte: questionLongue));
  t.rubriques.firstWhere((r) => r.type == 'references').elements.add(
      Entree(id: 'r', texte: 'Document de référence au titre très long et détaillé', champs: {'ref': 'REF-0000-0000-INDICE-Z', 'ou': long}));
  a.taches.add(t);
  d.amenagements.add(a);
  d.questions.addAll([
    Entree(id: 'ql', texte: questionLongue, cree: DateTime.now()),
    Entree(id: 'qr', texte: questionLongue, champs: {'reponse': questionLongue}, date: DateTime.now()),
  ]);
  d.fiches.add(FicheSavoir(id: 'f', titre: questionLongue, domaine: 'Barrages et auscultation', contenu: '$questionLongue\n\n$questionLongue')
    ..sources.add(const Lien('question', 'qr')));
  d.cartes.addAll([
    CarteRevision(id: 'k1', recto: questionLongue, verso: questionLongue, ficheId: 'f', source: const Lien('question', 'qr')),
    CarteRevision(id: 'k2', recto: 'Court', verso: 'Court', echeance: DateTime.now().add(const Duration(days: 40)))..intervalle = 30,
  ]);
  d.aClasser.add(NoteRapide('r', DateTime.now(), questionLongue));
  d.reglages.raccourcis = ['action:noteRapide', 'action:question', 'action:fiche', 'outil:puissances', 'page:questions', 'page:aClasser', 'tache:${t.id}', 'outil:pressions'];
  return d;
}

Future<void> tout(WidgetTester t) async {
  Future<void> aller(Finder f) async {
    bool absent() {
      try {
        return f.evaluate().isEmpty;
      } catch (_) {
        return true;
      }
    }

    if (absent()) {
      final textes = find.byType(Text).evaluate().map((e) => (e.widget as Text).data ?? '').where((x) => x.isNotEmpty).take(25).toList();
      // ignore: avoid_print
      print('Introuvable\nÀ l\u2019écran : $textes\nDéfilables : ${find.byType(Scrollable).evaluate().length}');
      // Défile vers le bas, puis vers le haut, jusqu'à ce que l'élément soit construit.
      for (final pas in [-150.0, 150.0]) {
        for (var i = 0; i < 60 && absent(); i++) {
          await t.drag(find.byType(Scrollable).last, Offset(0, pas));
          await t.pumpAndSettle();
        }
      }
    }
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    // Appui en haut à gauche de l'élément : jamais sous le bouton flottant.
    await t.tapAt(t.getTopLeft(f) + const Offset(6, 6));
    await t.pumpAndSettle();
  }

  Future<void> defiler() async {
    final l = find.byType(Scrollable);
    if (l.evaluate().isNotEmpty) {
      await t.drag(l.last, const Offset(0, -3000));
      await t.pumpAndSettle();
    }
  }

  // Les cinq onglets, en haut puis en bas.
  for (final o in ['Accueil', 'Carnet', 'Savoir', 'Outils', 'Réviser']) {
    await aller(find.text(o).last);
    await defiler();
  }
  // Séance de révision, réponse visible.
  await aller(find.text('Réviser maintenant'));
  await aller(find.text('Voir la réponse'));
  await t.pageBack();
  await t.pumpAndSettle();
  // Fiche de terrain.
  await aller(find.text('Carnet').last);
  await t.drag(find.byType(Scrollable).last, const Offset(0, 3000));
  await t.pumpAndSettle();
  await aller(find.text(long).first);
  await aller(find.textContaining('Auscultation des piézomètres').last);
  await defiler();
  // Second appui sur l'onglet : retour à sa racine.
  await t.tap(find.text('Carnet').last);
  await t.pumpAndSettle();
  // Questions et fiche de savoir.
  await aller(find.byTooltip('Plus').first);
  await aller(find.text('Toutes mes questions'));
  await defiler();
  await t.pageBack();
  await t.pumpAndSettle();
  await aller(find.text('Savoir').last);
  await t.drag(find.byType(Scrollable).last, const Offset(0, 3000));
  await t.pumpAndSettle();
  await aller(find.text(questionLongue).first);
  await defiler();
  // Encyclopédie : domaine au nom long, fiche complète dépliée.
  await t.tap(find.text('Savoir').last);
  await t.pumpAndSettle();
  await t.drag(find.byType(Scrollable).last, const Offset(0, 5000));
  await t.pumpAndSettle();
  await aller(find.text('Barrages et auscultation').first);
  await aller(find.text('Pourquoi ausculter un barrage'));
  await aller(find.text('Approfondir'));
  await defiler();
  // Calculateur.
  await aller(find.text('Outils').last);
  await aller(find.text('Coup de bélier'));
  await defiler();
}

void main() {
  animerSchemas = false;
  setUpAll(() {
    Encyclopedie.charger(File('assets/savoir/encyclopedie.json').readAsStringSync());
    Formation.charger(
        parcours: File('assets/formation/parcours.json').readAsStringSync(),
        listeExercices: File('assets/formation/exercices.json').readAsStringSync());
  });
  const tailles = {
    'iPhone SE (320 × 568)': Size(320, 568),
    'iPhone 8 (375 × 667)': Size(375, 667),
    'iPhone 15 (393 × 852)': Size(393, 852),
    'iPhone 15 Pro Max (430 × 932)': Size(430, 932),
  };
  for (final e in tailles.entries) {
    for (final echelle in [1.0, 1.3]) {
      testWidgets('${e.key}, texte ×$echelle : aucun débordement', (t) async {
        t.view.physicalSize = e.value * 3;
        t.view.devicePixelRatio = 3;
        t.platformDispatcher.textScaleFactorTestValue = echelle;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final c = Coffre(StockageMemoire());
        Coffre.instance = c;
        await c.charger();
        c.donnees = exemple();
        await t.pumpWidget(const HydroPocketApp());
        await t.pumpAndSettle();
        await tout(t);
        await t.pump(const Duration(seconds: 10));
      });
    }
  }
}
