// Tests des données personnelles : migration, sauvegardes, intégrité, corbeille, export chiffré.
// Ils s'exécutent avant chaque publication ; un échec bloque la mise en ligne.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/donnees/chiffrement.dart';
import 'package:hydropocket_pilote/donnees/coffre.dart';
import 'package:hydropocket_pilote/donnees/migration.dart';
import 'package:hydropocket_pilote/donnees/modele.dart';

/// Carnet au format 1, tel qu'enregistré par la version 0.1 (structure réelle, contenu fictif).
final carnetV1 = jsonEncode({
  'amenagements': [
    {
      'id': '1734600000000000',
      'nom': 'Les Combes',
      'taches': [
        {
          'id': '1734600000000001',
          'nom': 'Auscultation',
          'materiel': [
            {'t': 'Sonde piézo', 'c': true},
            {'t': 'Clé', 'c': false},
          ],
          'aPenser': [
            {'t': 'Prévenir avant de descendre — « galerie » 🔦', 'c': false},
          ],
          'deroule': [
            {'t': 'Étape 1', 'c': false},
          ],
          'notes': [
            {'d': '2026-12-18T09:30:00.000', 't': 'Note de formation\nsur deux lignes'},
            {'d': '2026-12-19T08:00:00.000', 't': 'Deuxième note'},
          ],
          'derniere': '2026-12-18T00:00:00.000',
        },
        {'id': '1734600000000002', 'nom': 'Ronde', 'materiel': [], 'aPenser': [], 'deroule': [], 'notes': []},
      ],
    },
    {'id': '1734600000000003', 'nom': 'Aménagement vide', 'taches': []},
  ],
});

/// Données au format 2, telles qu'enregistrées par la version 0.2 (avec un élément en corbeille).
final donneesV2 = jsonEncode({
  'schema': 2,
  'amenagements': [
    {
      'id': 'a1',
      'nom': 'Les Combes',
      'taches': [
        {
          'id': 't1',
          'nom': 'Auscultation',
          'favori': true,
          'materiel': [
            {'t': 'Sonde piézo', 'c': true}
          ],
          'aPenser': [
            {'t': 'Prévenir', 'c': false}
          ],
          'deroule': [],
          'notes': [
            {'id': 'n1', 'd': '2026-12-19T08:00:00.000', 't': 'Note favorite', 'f': true}
          ],
          'derniere': '2026-12-01T00:00:00.000',
        }
      ],
    }
  ],
  'aClasser': [
    {'id': 'r1', 'd': '2026-12-19T09:00:00.000', 't': 'Note à ranger'}
  ],
  'corbeille': [
    {
      'id': 'c1',
      'type': 'tache',
      'supprimeLe': '2026-12-19T10:00:00.000',
      'libelle': 'Les Combes › Ronde',
      'contenu': {
        'id': 't2',
        'nom': 'Ronde',
        'favori': false,
        'materiel': [
          {'t': 'Thermomètre', 'c': false}
        ],
        'aPenser': [],
        'deroule': [],
        'notes': [],
        'derniere': null,
      },
      'amenagementId': 'a1',
      'tacheId': null,
    }
  ],
  'reglages': {
    'raccourcis': ['action:noteRapide', 'outil:boucle420'],
    'derniereExport': '2026-12-19T10:30:00.000',
  },
});

/// JSON des données personnelles (sans les réglages de rappel), pour comparer deux états.
String contenu(Donnees d) {
  final j = d.toJson()..remove('reglages');
  return jsonEncode(j);
}

class Horloge {
  DateTime t = DateTime(2026, 12, 19, 10);
  DateTime call() => t;
}

/// Stockage qui refuse d'écrire au-delà d'une taille totale, comme un navigateur plein.
class StockageLimite extends StockageMemoire {
  StockageLimite(this.limite);
  final int limite;
  @override
  Future<void> ecrire(String cle, String valeur) async {
    final total = valeurs.entries.where((e) => e.key != cle).fold<int>(0, (s, e) => s + e.value.length) + valeur.length;
    if (total > limite) throw Exception('QuotaExceededError');
    valeurs[cle] = valeur;
  }
}

void main() {
  group('Migration 1 → actuel', () {
    test('aucun texte saisi ne disparaît', () {
      final v1 = jsonDecode(carnetV1) as Map<String, dynamic>;
      final v2 = migrer(v1);
      expect(v2['schema'], kSchemaActuel);
      expect(textesSaisis(v2), textesSaisis(v1));
      expect(textesSaisis(v1), contains('Prévenir avant de descendre — « galerie » 🔦'));
    });

    test('états, dates et identifiants conservés', () {
      final d = Donnees.fromJson(migrer(jsonDecode(carnetV1) as Map<String, dynamic>));
      final t = d.amenagements.first.taches.first;
      expect(d.amenagements.first.id, '1734600000000000');
      expect(t.id, '1734600000000001');
      expect(t.rubriques.map((r) => r.type), ['cases', 'liste', 'etapes', 'notes']);
      expect(t.rubriques.first.titre, 'Matériel à prendre');
      expect(t.rubriques.first.elements.first.coche, isTrue);
      expect(t.rubriques.first.elements.map((e) => e.texte), ['Sonde piézo', 'Clé']);
      expect(t.derniere, DateTime(2026, 12, 18));
      expect(t.notes.first.date, DateTime(2026, 12, 18, 9, 30));
      expect(t.notes.map((n) => n.id).toSet().length, 2, reason: 'chaque note reçoit un identifiant unique');
      expect(d.amenagements[1].taches, isEmpty);
      expect(d.modeles.length, 7, reason: 'les modèles par défaut sont ajoutés');
    });

    test('migration stable : relancée, elle donne le même résultat', () {
      final v1 = jsonDecode(carnetV1) as Map<String, dynamic>;
      final une = jsonEncode(migrer(v1));
      expect(jsonEncode(migrer(jsonDecode(une) as Map<String, dynamic>)), une);
      expect(jsonEncode(migrer(v1)), une);
    });

    test('aller-retour par le modèle sans perte', () {
      final v2 = migrer(jsonDecode(carnetV1) as Map<String, dynamic>);
      final relu = Donnees.fromJson(v2).toJson();
      expect(textesSaisis(relu), textesSaisis(v2));
      expect(jsonEncode(Donnees.fromJson(relu).toJson()), jsonEncode(relu));
    });

    test('ancienne sauvegarde copiée (format hydropocket-carnet) acceptée', () {
      final ancien = jsonEncode({
        'format': 'hydropocket-carnet',
        'version': 1,
        'exporte_le': '2026-12-18T10:00:00.000',
        ...jsonDecode(carnetV1) as Map<String, dynamic>,
      });
      final d = Coffre(StockageMemoire()).lireExport(ancien);
      expect(d.nbTaches, 2);
      expect(d.nbNotes, 2);
    });

    test('champs manquants tolérés', () {
      final d = Donnees.fromJson(lireEtMigrer('{"amenagements":[{"nom":"X","taches":[{"nom":"Y"}]}]}'));
      expect(d.amenagements.single.taches.single.nom, 'Y');
      expect(d.amenagements.single.id, isNotEmpty);
    });

    test('format plus récent refusé', () {
      expect(() => lireEtMigrer('{"schema":99}'), throwsA(isA<ErreurDonnees>()));
      expect(() => lireEtMigrer('pas du json'), throwsA(isA<ErreurDonnees>()));
    });
  });

  group('Migration 2 → 3', () {
    test('aucun texte perdu, états et dates conservés', () {
      final v2 = jsonDecode(donneesV2) as Map<String, dynamic>;
      final v3 = migrer(v2);
      expect(v3['schema'], kSchemaActuel);
      expect(textesSaisis(v3), textesSaisis(v2));
      final d = Donnees.fromJson(v3);
      final t = d.amenagements.single.taches.single;
      expect(t.favori, isTrue);
      expect(t.notes.single.favori, isTrue);
      expect(t.notes.single.id, 'n1');
      expect(t.derniere, DateTime(2026, 12, 1));
      expect(t.historique.length, 1);
      expect(d.aClasser.single.texte, 'Note à ranger');
      expect(d.reglages.raccourcis, ['action:noteRapide', 'outil:boucle420']);
      expect(d.reglages.derniereExport, DateTime(2026, 12, 19, 10, 30));
    });

    test('la tâche en corbeille reste récupérable après conversion', () async {
      final s = StockageMemoire()
        ..valeurs[kCleDonnees] = donneesV2
        ..valeurs[kCleVersion] = '0.2.0';
      final c = Coffre(s, versionAppli: '0.3.0');
      await c.charger();
      await c.recuperer(c.donnees.corbeille.single);
      final ronde = c.donnees.amenagements.single.taches.firstWhere((t) => t.nom == 'Ronde');
      expect(ronde.rubriques.first.elements.single.texte, 'Thermomètre');
    });

    test('migration stable et aller-retour sans perte', () {
      final v3 = migrer(jsonDecode(donneesV2) as Map<String, dynamic>);
      expect(jsonEncode(migrer(jsonDecode(jsonEncode(v3)) as Map<String, dynamic>)), jsonEncode(v3));
      final relu = Donnees.fromJson(v3).toJson();
      expect(textesSaisis(relu), textesSaisis(v3));
    });
  });

  group('Migration 3 → 4', () {
    Map<String, dynamic> v3() => migrer(jsonDecode(donneesV2) as Map<String, dynamic>)
      ..['schema'] = 3
      ..remove('questions')
      ..remove('fiches')
      ..remove('cartes')
      ..['aClasser'] = [
        {'id': 'r1', 'd': '2026-12-19T09:00:00.000', 't': 'Note à ranger'},
        {'id': 'q1', 'd': '2026-12-19T09:05:00.000', 't': 'Question au vol ?', 'q': true},
        {'id': 'q2', 'd': '2026-12-19T09:06:00.000', 't': 'Question répondue ?', 'q': true, 'r': 'Oui.'},
      ];

    test('les questions prises au vol deviennent des questions libres, sans perte', () {
      final ancien = v3();
      final v4 = migrer(ancien);
      expect(v4['schema'], kSchemaActuel);
      expect(textesSaisis(v4)..sort(), textesSaisis(ancien)..sort());
      final d = Donnees.fromJson(v4);
      expect(d.aClasser.single.texte, 'Note à ranger');
      expect(d.questions.map((q) => q.texte), ['Question au vol ?', 'Question répondue ?']);
      expect(d.questions.last.reponse, 'Oui.');
      expect(d.questions.first.cree, DateTime(2026, 12, 19, 9, 5));
      expect(d.nbQuestionsEnAttente, 1);
    });

    test('mise à jour 0.3 → 0.4 : copie exacte, relecture identique', () async {
      final brut = jsonEncode(v3());
      final s = StockageMemoire()
        ..valeurs[kCleDonnees] = brut
        ..valeurs[kCleVersion] = '0.3.0';
      final c = Coffre(s, versionAppli: '0.4.0');
      await c.charger();
      final copie = c.sauvegardes().firstWhere((x) => x.raison.contains('0.3.0 → 0.4.0'));
      expect(s.valeurs['$kPrefixeSauvegarde${copie.id}'], brut);
      final c2 = Coffre(s, versionAppli: '0.4.0');
      await c2.charger();
      expect(contenu(c2.donnees), contenu(c.donnees));
      expect(c2.donnees.questions.length, 2);
    });
  });

  group('Parcours question → fiche → carte → révision', () {
    test('liens sans copie, retrouvés dans les deux sens, persistés', () async {
      final h = Horloge();
      final s = StockageMemoire();
      final c = Coffre(s, horloge: h.call);
      await c.charger();
      final q = Entree(id: 'q', texte: 'Pourquoi aère-t-on la roue ?', cree: h.t);
      await c.modifier(() => c.donnees.questions.add(q));
      await c.modifier(() => q.champs['reponse'] = 'Pour limiter les vibrations à charge partielle.');
      final f = FicheSavoir(id: 'f', titre: q.texte, contenu: q.reponse, domaine: 'Hydraulique', cree: h.t)..sources.add(const Lien('question', 'q'));
      final carte = CarteRevision(id: 'k', recto: q.texte, verso: q.reponse, ficheId: 'f', source: const Lien('question', 'q'), cree: h.t);
      await c.modifier(() {
        c.donnees.fiches.add(f);
        c.donnees.cartes.add(carte);
      });
      expect(c.donnees.fichesIssuesDe('q').single.id, 'f');
      expect(c.donnees.cartesIssuesDe('q').single.id, 'k');
      expect(c.donnees.cartesIssuesDe('f').single.id, 'k');
      expect(c.donnees.entreeDe(f.sources.single), same(q));

      final relu = Coffre(s, horloge: h.call);
      await relu.charger();
      expect(contenu(relu.donnees), contenu(c.donnees));
      expect(relu.donnees.fiches.single.sources.single.id, 'q');
      expect(relu.donnees.cartes.single.ficheId, 'f');
    });

    test('révision espacée : Difficile, Bien et Facile ont des effets distincts', () {
      final t0 = DateTime(2026, 12, 19, 10);
      CarteRevision neuve() => CarteRevision(id: 'k', recto: 'R', verso: 'V', cree: t0);
      final k = neuve();
      expect(k.aRevoir(t0), isTrue);
      expect([for (final n in NoteRevision.values) k.intervalleSi(n)], [0, 1, 2, 4]);

      final difficile = neuve()..noter(NoteRevision.difficile, t0);
      final bien = neuve()..noter(NoteRevision.bien, t0);
      final facile = neuve()..noter(NoteRevision.facile, t0);
      expect(difficile.echeance, DateTime(2026, 12, 20));
      expect(bien.echeance, DateTime(2026, 12, 21));
      expect(facile.echeance, DateTime(2026, 12, 23));
      expect(difficile.facilite, lessThan(bien.facilite));
      expect(facile.facilite, greaterThan(bien.facilite));
    });

    test('révision espacée : les intervalles suivent l\u2019historique', () {
      final t0 = DateTime(2026, 12, 19, 10);
      // Toujours « Bien » : 2 j, puis 5 j, puis 12,5 j.
      final a = CarteRevision(id: 'a', recto: 'R', verso: 'V', cree: t0);
      var t = t0;
      final suiteBien = <double>[];
      for (var i = 0; i < 3; i++) {
        a.noter(NoteRevision.bien, t);
        suiteBien.add(a.intervalle);
        t = a.echeance.add(const Duration(hours: 9));
      }
      expect(suiteBien, [2, 5, 12.5]);

      // Même nombre de révisions, mais deux « Difficile » d'abord : intervalles plus courts ensuite.
      final b = CarteRevision(id: 'b', recto: 'R', verso: 'V', cree: t0);
      t = t0;
      for (final n in [NoteRevision.difficile, NoteRevision.difficile, NoteRevision.bien]) {
        b.noter(n, t);
        t = b.echeance.add(const Duration(hours: 9));
      }
      expect(b.intervalle, lessThan(a.intervalle));
      expect(b.facilite, closeTo(2.2, 0.001));
      expect(b.intervalleSi(NoteRevision.bien), lessThan(a.intervalleSi(NoteRevision.bien)));

      // Un oubli remet la carte à aujourd'hui et repart de zéro.
      a.noter(NoteRevision.aRevoir, t);
      expect(a.repetitions, 0);
      expect(a.oublis, 1);
      expect(a.aRevoir(t), isTrue);
      expect(a.facilite, closeTo(2.3, 0.001));
    });

    test('corbeille : question, fiche et carte récupérables', () async {
      final c = Coffre(StockageMemoire());
      await c.charger();
      final q = Entree(id: 'q', texte: 'Q ?');
      final f = FicheSavoir(id: 'f', titre: 'F');
      final k = CarteRevision(id: 'k', recto: 'R', verso: 'V');
      await c.modifier(() {
        c.donnees.questions.add(q);
        c.donnees.fiches.add(f);
        c.donnees.cartes.add(k);
      });
      await c.supprimerQuestionLibre(q);
      await c.supprimerFiche(f);
      await c.supprimerCarte(k);
      expect(c.donnees.questions.isEmpty && c.donnees.fiches.isEmpty && c.donnees.cartes.isEmpty, isTrue);
      for (final e in [...c.donnees.corbeille]) {
        await c.recuperer(e);
      }
      expect(c.donnees.questions.single.texte, 'Q ?');
      expect(c.donnees.fiches.single.titre, 'F');
      expect(c.donnees.cartes.single.recto, 'R');
    });
  });

  group('Mise à jour 0.2 → 0.3 sur l\u2019appareil', () {
    test('copie avant mise à jour identique à l\u2019octet près, puis données relues depuis le stockage', () async {
      final s = StockageMemoire()
        ..valeurs[kCleV1] = carnetV1
        ..valeurs[kCleDonnees] = donneesV2
        ..valeurs[kCleVersion] = '0.2.0';
      final c = Coffre(s, versionAppli: '0.3.0');
      await c.charger();
      final avant = c.sauvegardes().firstWhere((x) => x.raison.contains('0.2.0 → 0.3.0'));
      expect(s.valeurs['$kPrefixeSauvegarde${avant.id}'], donneesV2);
      expect(c.verifier(avant), Integrite.intacte);
      expect(s.valeurs[kCleV1], carnetV1, reason: 'la clé du format 1 reste intacte');

      // Relecture par une nouvelle instance : ce qui est affiché est bien ce qui est enregistré.
      final c2 = Coffre(s, versionAppli: '0.3.0');
      await c2.charger();
      expect(contenu(c2.donnees), contenu(c.donnees));
      expect(c2.donnees.nbNotes, 2);
    });

    test('restaurer la copie d\u2019avant mise à jour redonne exactement le contenu d\u2019origine', () async {
      final h = Horloge();
      final s = StockageMemoire()
        ..valeurs[kCleDonnees] = donneesV2
        ..valeurs[kCleVersion] = '0.2.0';
      final c = Coffre(s, versionAppli: '0.3.0', horloge: h.call);
      await c.charger();
      final attendu = contenu(Donnees.fromJson(lireEtMigrer(donneesV2)));
      h.t = h.t.add(const Duration(minutes: 1));
      await c.modifier(() => c.donnees.amenagements.clear());
      h.t = h.t.add(const Duration(minutes: 1));
      await c.restaurer(c.sauvegardes().firstWhere((x) => x.raison.contains('0.3.0')));
      final c2 = Coffre(s, versionAppli: '0.3.0', horloge: h.call);
      await c2.charger();
      expect(contenu(c2.donnees), attendu);
    });
  });

  group('Coffre', () {
    test('première ouverture : conversion, copie d\u2019origine, ancienne clé intacte', () async {
      final s = StockageMemoire()..valeurs[kCleV1] = carnetV1;
      final c = Coffre(s, versionAppli: '0.2.0');
      await c.charger();
      expect(s.valeurs[kCleV1], carnetV1, reason: 'la clé du format 1 ne doit jamais être modifiée');
      expect(c.donnees.nbTaches, 2);
      expect(textesSaisis(jsonDecode(s.valeurs[kCleDonnees]!) as Map<String, dynamic>),
          textesSaisis(jsonDecode(carnetV1) as Map<String, dynamic>));
      final origine = c.sauvegardes().firstWhere((x) => x.raison.contains('origine'));
      expect(c.verifier(origine), Integrite.intacte);
      expect(s.valeurs['$kPrefixeSauvegarde${origine.id}'], carnetV1);
    });

    test('rechargement : rien ne change', () async {
      final s = StockageMemoire()..valeurs[kCleV1] = carnetV1;
      await Coffre(s).charger();
      final apres1 = s.valeurs[kCleDonnees];
      final c2 = Coffre(s);
      await c2.charger();
      expect(s.valeurs[kCleDonnees], apres1);
      expect(c2.alerte, isNull);
    });

    test('mise à jour de l\u2019appli : copie avant mise à jour', () async {
      final s = StockageMemoire()..valeurs[kCleV1] = carnetV1;
      await Coffre(s, versionAppli: '0.2.0').charger();
      final c = Coffre(s, versionAppli: '0.3.0');
      await c.charger();
      expect(c.sauvegardes().any((x) => x.raison.contains('0.2.0 → 0.3.0')), isTrue);
      expect(c.donnees.nbNotes, 2);
    });

    test('données illisibles : mises de côté, dernière copie intacte rechargée', () async {
      final s = StockageMemoire()..valeurs[kCleV1] = carnetV1;
      await Coffre(s).charger();
      s.valeurs[kCleDonnees] = '{"amenagements": tronqué';
      final c = Coffre(s);
      await c.charger();
      expect(c.donnees.nbTaches, 2);
      expect(c.alerte, isNotNull);
      expect(s.valeurs.keys.any((k) => k.startsWith(kPrefixeCorrompu)), isTrue);
    });

    test('copie altérée détectée et restauration refusée', () async {
      final s = StockageMemoire()..valeurs[kCleV1] = carnetV1;
      final c = Coffre(s);
      await c.charger();
      final info = c.sauvegardes().first;
      s.valeurs['$kPrefixeSauvegarde${info.id}'] = s.valeurs['$kPrefixeSauvegarde${info.id}']!.replaceAll('Clé', 'Cle');
      expect(c.verifier(info), Integrite.alteree);
      expect(() => c.restaurer(info), throwsA(isA<ErreurDonnees>()));
    });

    test('restauration : copie de l\u2019état actuel d\u2019abord, puis retour en arrière', () async {
      final h = Horloge();
      final s = StockageMemoire()..valeurs[kCleV1] = carnetV1;
      final c = Coffre(s, horloge: h.call);
      await c.charger();
      final avant = c.sauvegardes().first;
      h.t = h.t.add(const Duration(minutes: 5));
      await c.modifier(() => c.donnees.amenagements.clear());
      expect(c.donnees.nbTaches, 0);
      h.t = h.t.add(const Duration(minutes: 5));
      await c.restaurer(avant);
      expect(c.donnees.nbTaches, 2);
      expect(c.sauvegardes().any((x) => x.raison.startsWith('Avant la restauration')), isTrue);
    });

    test('rotation des copies automatiques', () async {
      final h = Horloge();
      final c = Coffre(StockageMemoire(), horloge: h.call);
      await c.charger();
      for (var i = 0; i < 15; i++) {
        h.t = h.t.add(const Duration(hours: 7));
        await c.modifier(() => c.donnees.amenagements.add(Amenagement('a$i', 'A$i')));
      }
      expect(c.sauvegardes().where((x) => x.type == 'auto').length, kMaxAuto);
    });

    test('stockage plein : les plus anciennes copies automatiques laissent la place', () async {
      final h = Horloge();
      final s = StockageLimite(60000);
      final c = Coffre(s, horloge: h.call);
      await c.charger();
      for (var i = 0; i < 40; i++) {
        h.t = h.t.add(const Duration(hours: 7));
        await c.modifier(() => c.donnees.aClasser.add(NoteRapide('n$i', h.t, 'x' * 400)));
      }
      expect(c.donnees.aClasser.length, 40);
      expect(jsonDecode(s.valeurs[kCleDonnees]!)['aClasser'].length, 40, reason: 'les données passent avant les copies');
    });

    test('corbeille : récupération, puis purge après 30 jours', () async {
      final h = Horloge();
      final s = StockageMemoire()..valeurs[kCleV1] = carnetV1;
      final c = Coffre(s, horloge: h.call);
      await c.charger();
      final a = c.donnees.amenagements.first;
      final t = a.taches.first;
      final rNotes = t.rubriques.firstWhere((r) => r.type == 'notes');
      final premiere = rNotes.elements.first.texte;
      await c.supprimerElement(a, t, rNotes, rNotes.elements.first);
      await c.supprimerTache(a, t);
      expect(a.taches.length, 1);
      expect(c.donnees.corbeille.length, 2);
      await c.recuperer(c.donnees.corbeille.firstWhere((e) => e.type == 'tache'));
      await c.recuperer(c.donnees.corbeille.single);
      final retour = c.donnees.tacheParId('1734600000000001')!;
      expect(retour.notes.length, 2);
      expect(retour.notes.first.texte, premiere, reason: 'remise à sa place d\u2019origine');

      final rubrique = retour.rubriques.first;
      await c.supprimerRubrique(c.donnees.amenagementDe(retour)!, retour, rubrique);
      await c.recuperer(c.donnees.corbeille.first);
      expect(retour.rubriques.last.elements.length, 2);

      await c.supprimerAmenagement(c.donnees.amenagements.last);
      h.t = h.t.add(const Duration(days: 31));
      final c2 = Coffre(s, horloge: h.call);
      await c2.charger();
      expect(c2.donnees.corbeille, isEmpty);
    });

    test('rappel d\u2019export externe', () async {
      final h = Horloge();
      final c = Coffre(StockageMemoire()..valeurs[kCleV1] = carnetV1, horloge: h.call);
      await c.charger();
      expect(c.exportConseille, isTrue);
      await c.noterExport();
      expect(c.exportConseille, isFalse);
      h.t = h.t.add(const Duration(days: 31));
      expect(c.exportConseille, isTrue);
    });
  });

  group('Fiches', () {
    test('modèle → fiche → modèle', () {
      final m = modelesParDefaut().first;
      final f = m.creerFiche('Auscultation Les Combes');
      expect(f.rubriques.map((r) => r.titre), m.rubriques.map((r) => r.titre));
      f.rubriques.first.elements.add(Entree(id: 'e', texte: 'Sonde', coche: true));
      f.rubriques.firstWhere((r) => r.type == 'notes').elements.add(Entree(id: 'n', texte: 'note perso'));
      final m2 = Modele.depuisFiche(f, 'Mon modèle');
      expect(m2.rubriques.first.elements, ['Sonde']);
      expect(m2.rubriques.firstWhere((r) => r.type == 'notes').elements, isEmpty, reason: 'les notes ne passent pas dans un modèle');
      final f2 = m2.creerFiche('Nouvelle');
      expect(f2.rubriques.first.elements.single.coche, isFalse);
    });

    test('récurrence et historique', () {
      final t = Tache('t', 'Essai')..periodiciteJours = 30;
      expect(t.prochaine, isNull);
      t.historique.addAll([Passage(DateTime(2026, 11, 1)), Passage(DateTime(2026, 12, 1), 'RAS')]);
      expect(t.derniere, DateTime(2026, 12, 1));
      expect(t.prochaine, DateTime(2026, 12, 31));
    });
  });

  group('Export', () {
    test('aller-retour en clair avec empreinte', () async {
      final c = Coffre(StockageMemoire()..valeurs[kCleV1] = carnetV1);
      await c.charger();
      final export = c.exportClair();
      final relu = c.lireExport(export);
      expect(jsonEncode(relu.toJson()), jsonEncode(c.donnees.toJson()));
      final modifie = export.replaceAll('Sonde', 'Sondr');
      expect(() => c.lireExport(modifie), throwsA(isA<ErreurDonnees>()));
    });

    test('chiffrement : bon mot de passe, mauvais mot de passe, fichier modifié', () async {
      const texte = 'Données « personnelles » ✓';
      final env = await chiffrer(texte, 'phrase de passe', iterations: 1000);
      expect(estChiffre(env), isTrue);
      expect(env.contains('personnelles'), isFalse);
      expect(await dechiffrer(env, 'phrase de passe'), texte);
      await expectLater(dechiffrer(env, 'autre'), throwsA(isA<MotDePasseIncorrect>()));
      final j = jsonDecode(env) as Map<String, dynamic>;
      final octets = base64Decode(j['donnees'] as String);
      octets[0] ^= 1;
      j['donnees'] = base64Encode(octets);
      await expectLater(dechiffrer(jsonEncode(j), 'phrase de passe'), throwsA(isA<MotDePasseIncorrect>()));
    });

    test('chaîne complète : export chiffré, effacement, restauration, relecture depuis le stockage', () async {
      final s = StockageMemoire()
        ..valeurs[kCleDonnees] = donneesV2
        ..valeurs[kCleVersion] = '0.2.0';
      final c = Coffre(s, versionAppli: '0.3.0');
      await c.charger();
      final t = c.donnees.amenagements.first.taches.first;
      await c.modifier(() {
        t.periodiciteJours = 91;
        t.rubriqueDeType('questions', titreSiNouvelle: 'Questions à poser').elements.add(
            Entree(id: 'q1', texte: 'Pourquoi ?', champs: {'reponse': 'Parce que.'}, date: DateTime(2026, 12, 19)));
        t.rubriqueDeType('rex', titreSiNouvelle: 'REX').elements.add(
            Entree(id: 'x1', texte: 'Titre', champs: {'contexte': 'C', 'faits': 'F', 'enseignement': 'E'}));
      });
      final attendu = contenu(c.donnees);
      final fichier = await chiffrer(c.exportClair(), 'mot de passe solide', iterations: 1000);

      await c.modifier(() {
        c.donnees.amenagements.clear();
        c.donnees.aClasser.clear();
        c.donnees.modeles.clear();
        c.donnees.corbeille.clear();
      });
      expect(c.donnees.nbTaches, 0);

      final clair = await dechiffrer(fichier, 'mot de passe solide');
      await c.remplacerPar(c.lireExport(clair), 'fichier');

      final relu = Coffre(s, versionAppli: '0.3.0');
      await relu.charger();
      expect(contenu(relu.donnees), attendu);
      expect(relu.donnees.amenagements.first.taches.first.periodiciteJours, 91);
    });

    test('importation : copie de sécurité avant de remplacer', () async {
      final c = Coffre(StockageMemoire()..valeurs[kCleV1] = carnetV1);
      await c.charger();
      final export = c.exportClair();
      await c.modifier(() => c.donnees.amenagements.clear());
      await c.remplacerPar(c.lireExport(export), 'test');
      expect(c.donnees.nbTaches, 2);
      expect(c.sauvegardes().any((x) => x.raison.contains('importation')), isTrue);
    });
  });
}
