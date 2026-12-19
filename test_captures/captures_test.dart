// Captures d'écran de contrôle (données fictives), rendues avec les vraies polices.
// Lancement : flutter test test_captures --update-goldens

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/formation/formation.dart';
import 'package:hydropocket_pilote/illustrations/illustration_vue.dart';
import 'package:hydropocket_pilote/schemas/schema_vue.dart';
import 'package:hydropocket_pilote/donnees/coffre.dart';
import 'package:hydropocket_pilote/donnees/encyclopedie.dart';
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
  final d = Donnees()..modeles.addAll(modelesParDefaut());
  final las = Amenagement('a1', 'Les Combes');
  final ausc = d.modeles.first.creerFiche('Auscultation')..favori = true;
  ausc.periodiciteJours = 91;
  ausc.historique.addAll([
    Passage(DateTime.now().subtract(const Duration(days: 100)), 'Niveau retenue bas'),
    Passage(DateTime.now().subtract(const Duration(days: 12)), ''),
  ]);
  Rubrique r(String type) => ausc.rubriques.firstWhere((x) => x.type == type);
  r('cases').elements.addAll([
    Entree(id: 'm1', texte: 'Sonde piézométrique', coche: true),
    Entree(id: 'm2', texte: 'Clé de regard'),
    Entree(id: 'm3', texte: 'Lampe frontale', coche: true),
  ]);
  r('liste').elements.add(Entree(id: 'p1', texte: 'Prévenir avant de descendre en galerie'));
  r('etapes').elements.addAll([
    Entree(id: 'e1', texte: 'Relever les piézomètres dans l\u2019ordre du circuit'),
    Entree(id: 'e2', texte: 'Noter l\u2019heure de chaque mesure'),
  ]);
  r('notes').elements.add(Entree(
      id: 'n1',
      date: DateTime.now().subtract(const Duration(hours: 3)),
      texte: 'Une mesure qui s\u2019écarte nettement de la série précédente : refaire la mesure avant de conclure.',
      favori: true));
  r('questions').elements.addAll([
    Entree(id: 'q1', texte: 'Pourquoi relève-t-on toujours dans le même ordre ?'),
    Entree(
        id: 'q2',
        texte: 'Que faire si un piézomètre est noyé ?',
        champs: {'reponse': 'Le signaler et noter l\u2019observation, sans conclure seul.'},
        date: DateTime.now().subtract(const Duration(days: 1))),
  ]);
  r('references').elements.add(Entree(id: 'd1', texte: 'Consigne d\u2019auscultation', champs: {'ref': 'Réf. et indice du document', 'ou': 'Classeur salle de commande'}));
  ausc.rubriques.add(Rubrique('rx', 'Retours d\u2019expérience', 'rex')
    ..elements.add(Entree(id: 'x1', texte: 'Mesure aberrante en hiver', date: DateTime(2026, 11, 20), champs: {
      'contexte': 'Relevé après une forte pluie.',
      'faits': 'Valeur très supérieure à la série.',
      'enseignement': 'Toujours noter la météo des jours précédents.',
    })));
  final ronde = d.modeles[1].creerFiche('Ronde')..periodiciteJours = 7;
  ronde.historique.add(Passage(DateTime.now().subtract(const Duration(days: 9))));
  las.taches.addAll([ausc, ronde, d.modeles[2].creerFiche('Essais périodiques')]);
  final b = Amenagement('a2', 'Aménagement B')..taches.add(d.modeles.last.creerFiche('Vanne de tête'));
  d.amenagements.addAll([las, b]);
  d.aClasser.add(NoteRapide('r2', DateTime.now().subtract(const Duration(hours: 2)), 'Penser à la clé de 13 pour le coffret.'));
  d.questions.addAll([
    Entree(id: 'ql1', texte: 'Comment lit-on la courbe de tarage du déversoir ?', cree: DateTime.now()),
    Entree(
        id: 'ql2',
        texte: 'Pourquoi aère-t-on la roue à charge partielle ?',
        cree: DateTime.now().subtract(const Duration(days: 3)),
        date: DateTime.now().subtract(const Duration(days: 1)),
        champs: {'reponse': 'Pour casser la torche de cavitation sous la roue et limiter les vibrations.'}),
  ]);
  final fiche = FicheSavoir(
      id: 'fs1',
      titre: 'Aération de la roue Francis',
      domaine: 'Hydraulique',
      contenu: 'À charge partielle, une torche tourbillonnaire se forme sous la roue, dans l\u2019aspirateur. '
          'Elle provoque des fluctuations de pression et des vibrations.\n\nInjecter de l\u2019air la stabilise et amortit ces fluctuations.')
    ..sources.add(const Lien('question', 'ql2'));
  d.fiches.addAll([
    fiche,
    FicheSavoir(id: 'fs2', titre: 'Statisme : principe', domaine: 'Régulation et réseau', contenu: 'Notes personnelles.'),
  ]);
  d.cartes.addAll([
    CarteRevision(id: 'k1', recto: 'Pourquoi aère-t-on la roue à charge partielle ?', verso: 'Pour casser la torche de cavitation et limiter les vibrations.', ficheId: 'fs1', source: const Lien('question', 'ql2')),
    CarteRevision(id: 'k2', recto: 'Que faire si un piézomètre est noyé ?', verso: 'Le signaler et noter l\u2019observation, sans conclure seul.', echeance: DateTime.now().add(const Duration(days: 3)))..intervalle = 3,
  ]);
  d.reglages.raccourcis = ['action:noteRapide', 'action:question', 'outil:boucle420', 'tache:${ausc.id}'];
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
  animerSchemas = false;
  setUpAll(() async {
    await _polices();
    Encyclopedie.charger(File('assets/savoir/encyclopedie.json').readAsStringSync());
    Formation.charger(
        parcours: File('assets/formation/parcours.json').readAsStringSync(),
        listeExercices: File('assets/formation/exercices.json').readAsStringSync());
  });

  testWidgets('Étape A : formation, illustration, simulateur, vérification', (t) async {
    await _ecran(t, donnees: _exemple());
    await t.tap(find.text('Réviser').last);
    await _photo(t, '40_reviser_formation');
    await t.tap(find.text('Ma formation'));
    await _photo(t, '41_formation');
    await t.tap(find.text('Comprendre une centrale'));
    await _photo(t, '42_module1');
    await t.drag(find.byType(Scrollable).last, const Offset(0, -700));
    await t.pumpAndSettle();
    await t.tap(find.text("Puissance et énergie d'un groupe fictif"));
    await _photo(t, '43_exercice');
    await t.pageBack();
    await t.pumpAndSettle();
    await t.drag(find.byType(Scrollable).last, const Offset(0, 700));
    await t.pumpAndSettle();
    await t.tap(find.text('La turbine Francis').first);
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await chargerIllustration('francis');
      final ctx = t.element(find.byType(Scaffold).last);
      await precacheImage(const AssetImage('assets/illustrations/francis.webp'), ctx);
    });
    await t.pumpAndSettle();
    await _photo(t, '44_francis_haut');
    for (var i = 0; i < 10 && find.byKey(const ValueKey('repere-15')).evaluate().isEmpty; i++) {
      await t.drag(find.byType(Scrollable).last, const Offset(0, -300));
      await t.pumpAndSettle();
    }
    await t.ensureVisible(find.byKey(const ValueKey('section-illustration')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('repere-13')));
    await t.pumpAndSettle();
    await t.drag(find.byType(Scrollable).last, const Offset(0, -350));
    await _photo(t, '45_francis_repere');
  });

  testWidgets('Étape A : statisme et PT100 vérifiée', (t) async {
    await _ecran(t, donnees: _exemple());
    await t.tap(find.text('Savoir').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Régulation et réseau'));
    await t.pumpAndSettle();
    await t.tap(find.text('Le statisme').first);
    await _photo(t, '46_statisme_haut');
    for (var i = 0; i < 10 && find.byKey(const ValueKey('sim-frequence')).evaluate().isEmpty; i++) {
      await t.drag(find.byType(Scrollable).last, const Offset(0, -300));
      await t.pumpAndSettle();
    }
    await t.ensureVisible(find.byKey(const ValueKey('section-sim-statisme')));
    await t.pumpAndSettle();
    await t.tap(find.text('+ 0,30 MW'));
    await t.pumpAndSettle();
    await _photo(t, '47_simulateur');
    await t.drag(find.byType(Scrollable).last, const Offset(0, -650));
    await _photo(t, '48_simulateur_suite');
    await t.pageBack();
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('Instrumentation'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('PT100').first);
    await t.pumpAndSettle();
    await _photo(t, '49_pt100_haut');
    for (var i = 0; i < 25; i++) {
      await t.drag(find.byType(Scrollable).last, const Offset(0, -600));
      await t.pumpAndSettle();
    }
    await t.drag(find.byType(Scrollable).last, const Offset(0, 900));
    await _photo(t, '50_pt100_sources');
  });

  testWidgets('Encyclopédie et outils', (t) async {
    await _ecran(t, donnees: _exemple());
    await t.tap(find.text('Savoir').last);
    await _photo(t, '22_savoir_encyclo');
    await t.tap(find.text('Hydraulique').first);
    await _photo(t, '23_domaine');
    await t.tap(find.text('Le coup de bélier'));
    await _photo(t, '24_fiche_encyclo');
    await t.tap(find.text('Approfondir'));
    await t.drag(find.byType(ListView).last, const Offset(0, -900));
    await _photo(t, '25_fiche_encyclo_suite');
    await t.drag(find.byType(ListView).last, const Offset(0, -900));
    await _photo(t, '26_fiche_encyclo_questions');
    await t.tap(find.text('Outils').last);
    await _photo(t, '27_outils');
    await t.tap(find.text('Sonde PT100'));
    await _photo(t, '28_pt100');
  });

  testWidgets('Fiche enrichie et schéma interactif', (t) async {
    await _ecran(t, donnees: _exemple());
    await t.runAsync(() => chargerSchema('cavitation'));
    await t.tap(find.text('Savoir').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Hydraulique').first);
    await t.pumpAndSettle();
    await t.tap(find.text('La cavitation'));
    await _photo(t, '30_fiche_v2_haut');
    for (var i = 0; i < 10 && find.byKey(const ValueKey('schema-dessin')).evaluate().isEmpty; i++) {
      await t.drag(find.byType(Scrollable).last, const Offset(0, -300));
      await t.pumpAndSettle();
    }
    await t.ensureVisible(find.byKey(const ValueKey('section-schema')));
    await t.pumpAndSettle();
    await _photo(t, '31_schema_haut');
    await t.tap(find.text('Niveau aval bas'));
    await t.pumpAndSettle();
    await t.drag(find.byType(Scrollable).last, const Offset(0, -150));
    await t.pumpAndSettle();
    final boite = t.getRect(find.byKey(const ValueKey('schema-dessin')));
    await t.tapAt(boite.topLeft + const Offset(190, 136) * (boite.width / 360));
    await _photo(t, '32_schema_bas_vapeur');
    for (var i = 0; i < 4; i++) {
      await t.drag(find.byType(Scrollable).last, const Offset(0, -800));
      await _photo(t, '3${3 + i}_fiche_v2_suite');
    }
    await t.pageBack();
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('Chercher dans l\u2019encyclopédie'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'pression');
    await _photo(t, '37_recherche_encyclo');
  });

  testWidgets('Accueil', (t) async {
    await _ecran(t, donnees: _exemple());
    await _photo(t, '01_accueil');
    await t.drag(find.byType(ListView).first, const Offset(0, -700));
    await _photo(t, '02_accueil_bas');
    await t.drag(find.byType(ListView).first, const Offset(0, 700));
    await t.pumpAndSettle();
    await t.tap(find.text('Question').first);
    await t.pumpAndSettle();
    await _photo(t, '03_question_rapide');
  });

  testWidgets('Carnet et fiche', (t) async {
    await _ecran(t, donnees: _exemple());
    await t.tap(find.text('Carnet').last);
    await _photo(t, '04_carnet');
    await t.tap(find.text('Les Combes'));
    await _photo(t, '05_amenagement');
    await t.tap(find.text('Auscultation').last);
    await _photo(t, '06_fiche');
    for (var i = 0; i < 4; i++) {
      await t.drag(find.byType(ListView).last, const Offset(0, -650));
      await _photo(t, '0${7 + i}_fiche_suite');
    }
  });

  testWidgets('Modèles, questions, historique', (t) async {
    await _ecran(t, donnees: _exemple());
    await t.tap(find.text('Carnet').last);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Plus').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Modèles de fiches'));
    await _photo(t, '11_modeles');
    await t.tap(find.text('Essai périodique').first);
    await _photo(t, '12_modele');
    await t.pageBack();
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Plus').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Toutes mes questions'));
    await _photo(t, '13_questions');
  });

  testWidgets('Savoir, Réviser, recherche, données', (t) async {
    await _ecran(t, donnees: _exemple());
    await t.tap(find.text('Savoir').last);
    await _photo(t, '14_savoir');
    await t.drag(find.byType(ListView).last, const Offset(0, -700));
    await t.pumpAndSettle();
    await t.tap(find.text('Aération de la roue Francis'));
    await _photo(t, '18_fiche_savoir');
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('Réviser').last);
    await _photo(t, '15_reviser');
    await t.tap(find.text('Réviser maintenant'));
    await t.pumpAndSettle();
    await t.tap(find.text('Voir la réponse'));
    await _photo(t, '19_session');
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.text('Accueil').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Rechercher partout…'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'piezo');
    await _photo(t, '16_recherche');
  });

  testWidgets('Petit écran', (t) async {
    await _ecran(t, donnees: _exemple());
    t.view.physicalSize = const Size(960, 1704);
    await t.pumpAndSettle();
    await _photo(t, '20_se_accueil');
    await t.tap(find.text('Réviser').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Réviser maintenant'));
    await t.pumpAndSettle();
    await t.tap(find.text('Voir la réponse'));
    await _photo(t, '21_se_session');
  });

  testWidgets('Premier lancement', (t) async {
    await _ecran(t, donnees: Donnees()..modeles.addAll(modelesParDefaut()));
    await _photo(t, '17_accueil_vide');
  });
}
