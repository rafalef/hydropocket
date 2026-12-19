// Test de bout en bout, dans l'interface réelle :
// question → réponse → fiche de connaissance → carte de révision → révision,
// puis relecture du stockage par une nouvelle instance (ce qui est affiché est bien ce qui est enregistré).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/schemas/schema_vue.dart';
import 'package:hydropocket_pilote/donnees/coffre.dart';
import 'package:hydropocket_pilote/donnees/encyclopedie.dart';
import 'package:hydropocket_pilote/donnees/modele.dart';
import 'package:hydropocket_pilote/main.dart';

const question = 'Pourquoi aère-t-on la roue à charge partielle ?';
const reponse = 'Pour casser la torche de cavitation et limiter les vibrations.';

/// Fait défiler (vers le bas, puis vers le haut) jusqu'à ce que l'élément soit construit et visible.
Future<void> amener(WidgetTester t, Finder f) async {
  bool absent() {
    try {
      return f.evaluate().isEmpty;
    } catch (_) {
      return true;
    }
  }

  for (final sens in const [-300.0, 300.0]) {
    for (var i = 0; i < 40 && absent(); i++) {
      // Défilement vertical principal (les champs de texte et les bandes horizontales ont aussi un Scrollable).
      await t.drag(find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last, Offset(0, sens));
      await t.pumpAndSettle();
    }
  }
  await t.ensureVisible(f);
  await t.pumpAndSettle();
}

Future<void> appuyer(WidgetTester t, Finder f) async {
  await amener(t, f);
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> ecrireDansDialogue(WidgetTester t, String texte) async {
  await t.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)).first, texte);
  await t.pumpAndSettle();
}

void main() {
  animerSchemas = false;
  setUpAll(() => Encyclopedie.charger(File('assets/savoir/encyclopedie.json').readAsStringSync()));

  testWidgets('encyclopédie : lecture, cartes, validation, fiche personnelle liée', (t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final s = StockageMemoire();
    final c = Coffre(s);
    Coffre.instance = c;
    await c.charger();
    await t.pumpWidget(const HydroPocketApp());
    await t.pumpAndSettle();

    await appuyer(t, find.text('Savoir').last);
    await appuyer(t, find.text('Hydraulique').first);
    await appuyer(t, find.text('Le coup de bélier'));
    expect(find.text('Intermédiaire'), findsOneWidget);
    expect(find.text('Vérifiée · à relire'), findsOneWidget);
    expect(find.byKey(const ValueKey('bandeau-dev')), findsOneWidget);
    await t.pumpAndSettle();
    expect(c.donnees.encyclo['coup-de-belier']!.progression, Progression.lue, reason: 'ouverte = lue');

    await appuyer(t, find.text('Tout ajouter à mes révisions'));
    final n = Encyclopedie.parId('coup-de-belier')!.questions.length;
    expect(c.donnees.cartesEncyclo('coup-de-belier').length, n);
    await appuyer(t, find.text('Tout ajouter à mes révisions'));
    expect(c.donnees.cartesEncyclo('coup-de-belier').length, n, reason: 'pas de doublon');

    await appuyer(t, find.text('Je l\u2019ai relue : je la publie'));
    await appuyer(t, find.text('Valider'));
    expect(c.donnees.encyclo['coup-de-belier']!.validee, isNotNull);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('bandeau-dev')), findsNothing, reason: 'vérifiée + relue = publiée');

    await appuyer(t, find.text('Écrire ma fiche'));
    await t.enterText(find.byType(TextField).last, 'Chez nous, temps de fermeture réglé à la mise en service.');
    await t.pumpAndSettle();
    await appuyer(t, find.widgetWithText(FilledButton, 'Enregistrer'));
    expect(c.donnees.fichesPersoLieesA('coup-de-belier').single.personnelle, isTrue);

    // Calculateur lié depuis la fiche.
    await appuyer(t, find.text('Coup de bélier').last);
    expect(find.textContaining('10,0 bar'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();

    final relu = Coffre(s);
    await relu.charger();
    expect(relu.donnees.cartesEncyclo('coup-de-belier').length, n);
    expect(relu.donnees.encyclo['coup-de-belier']!.validee, isNotNull);
    expect(relu.donnees.fichesPersoLieesA('coup-de-belier').length, 1);
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('parcours complet sans double saisie', (t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    final stockage = StockageMemoire();
    final c = Coffre(stockage);
    Coffre.instance = c;
    await c.charger();
    await t.pumpWidget(const HydroPocketApp());
    await t.pumpAndSettle();

    // 1. Question libre, sans aménagement ni fiche, depuis le Carnet › Toutes mes questions.
    await appuyer(t, find.text('Carnet').last);
    await appuyer(t, find.byTooltip('Plus').first);
    await appuyer(t, find.text('Toutes mes questions'));
    await appuyer(t, find.widgetWithText(FloatingActionButton, 'Question'));
    await ecrireDansDialogue(t, question);
    await appuyer(t, find.text('Enregistrer').last);
    expect(c.donnees.questions.single.texte, question);
    expect(c.donnees.nbQuestionsEnAttente, 1);
    expect(find.text('En attente de réponse'), findsOneWidget);

    // 2. Réponse du collègue.
    await appuyer(t, find.text(question));
    await appuyer(t, find.text('Noter la réponse'));
    await ecrireDansDialogue(t, reponse);
    await appuyer(t, find.text('Valider').last);
    expect(c.donnees.questions.single.reponse, reponse);
    expect(c.donnees.nbQuestionsEnAttente, 0);

    // 3. Fiche de connaissance, pré-remplie, relue puis enregistrée.
    await appuyer(t, find.text(question).first);
    await appuyer(t, find.text('En faire une fiche de connaissance'));
    expect(find.text('Nouvelle fiche'), findsOneWidget);
    await appuyer(t, find.widgetWithText(ChoiceChip, 'Hydraulique'));
    await appuyer(t, find.widgetWithText(FilledButton, 'Enregistrer'));
    final fiche = c.donnees.fiches.single;
    expect(fiche.titre, question);
    expect(fiche.contenu, reponse);
    expect(fiche.domaine, 'Hydraulique');
    expect(fiche.personnelle, isTrue);
    expect(fiche.sources.single.id, c.donnees.questions.single.id, reason: 'lien vers la question, pas de copie');

    // 4. Carte de révision, liée à la question et à la fiche.
    await appuyer(t, find.text(question).first);
    await appuyer(t, find.text('En faire une carte de révision'));
    await appuyer(t, find.text('Créer la carte'));
    final carte = c.donnees.cartes.single;
    expect(carte.recto, question);
    expect(carte.verso, reponse);
    expect(carte.ficheId, fiche.id);
    expect(carte.source?.id, c.donnees.questions.single.id);
    expect(c.donnees.cartesIssuesDe(fiche.id).single, same(carte));

    // 5. Révision.
    await t.pump(const Duration(seconds: 6)); // laisse partir les messages
    await t.pageBack();
    await t.pumpAndSettle();
    await appuyer(t, find.text('Réviser').last);
    expect(find.text('Réviser maintenant'), findsOneWidget);
    await appuyer(t, find.text('Réviser maintenant'));
    expect(find.text(question), findsOneWidget);
    await appuyer(t, find.text('Voir la réponse'));
    expect(find.text(reponse), findsOneWidget);
    await appuyer(t, find.text('Bien'));
    expect(find.text('Séance terminée'), findsOneWidget);
    expect(carte.revues, 1);
    expect(carte.aRevoir(DateTime.now()), isFalse);
    await appuyer(t, find.text('Terminer'));
    expect(find.text('Tout est à jour'), findsOneWidget);
    final echeanceApresRevision = carte.echeance;

    // 6. Modifier la carte : le lien à la question et la progression sont conservés.
    await appuyer(t, find.text(question));
    expect(find.text('Carte personnelle · question libre · fiche « $question »'), findsOneWidget, reason: 'provenance visible');
    await appuyer(t, find.text('Modifier'));
    await t.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)).first, 'Pourquoi aérer la roue ?');
    await t.pumpAndSettle();
    await appuyer(t, find.text('Enregistrer'));
    expect(carte.recto, 'Pourquoi aérer la roue ?');
    expect(carte.revues, 1);
    expect(carte.echeance, echeanceApresRevision);
    expect(carte.source?.id, c.donnees.questions.single.id);

    // 7. Supprimer puis annuler : la carte revient avec sa progression.
    await appuyer(t, find.text('Pourquoi aérer la roue ?'));
    await appuyer(t, find.text('Mettre à la corbeille'));
    expect(c.donnees.cartes, isEmpty);
    await appuyer(t, find.text('Annuler'));
    expect(c.donnees.cartes.single.revues, 1);
    expect(c.donnees.cartes.single.ficheId, fiche.id);
    await t.pump(const Duration(seconds: 6));

    // 6. Relecture du stockage : tout est là et toujours relié.
    final relu = Coffre(stockage);
    await relu.charger();
    final d = relu.donnees;
    expect(d.questions.single.reponse, reponse);
    expect(d.fiches.single.sources.single, isA<Lien>());
    expect(d.entreeDe(d.fiches.single.sources.single)?.texte, question);
    expect(d.cartes.single.ficheId, d.fiches.single.id);
    expect(d.cartes.single.revues, 1);
    expect(d.cartes.single.recto, 'Pourquoi aérer la roue ?');
    expect(d.cartes.single.echeance, echeanceApresRevision);
    expect(d.cartes.single.intervalle, 2);
    expect(d.cartes.single.source?.id, d.questions.single.id);

    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('note de terrain → fiche et carte, badges visibles dans le carnet', (t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    final c = Coffre(StockageMemoire());
    Coffre.instance = c;
    await c.charger();
    final a = Amenagement('a', 'Les Combes');
    final tache = Tache('t', 'Auscultation');
    final notes = Rubrique('r', 'Notes de formation', 'notes')
      ..elements.add(Entree(id: 'n', texte: 'Toujours noter la météo des jours précédents.', date: DateTime.now()));
    tache.rubriques.add(notes);
    a.taches.add(tache);
    await c.modifier(() => c.donnees.amenagements.add(a));

    await t.pumpWidget(const HydroPocketApp());
    await t.pumpAndSettle();
    await appuyer(t, find.text('Carnet').last);
    await appuyer(t, find.text('Les Combes'));
    await appuyer(t, find.text('Auscultation').last);
    await appuyer(t, find.text('Toujours noter la météo des jours précédents.'));
    await appuyer(t, find.text('En faire une fiche de connaissance'));
    await appuyer(t, find.widgetWithText(FilledButton, 'Enregistrer'));
    expect(c.donnees.fiches.single.sources.single.type, 'entree');
    expect(find.textContaining('Fiche :'), findsOneWidget, reason: 'badge sous la note');

    await appuyer(t, find.text('Toujours noter la météo des jours précédents.'));
    expect(find.textContaining('Ouvrir la fiche'), findsOneWidget, reason: 'pas de seconde fiche en double');
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 10));
  });
}
