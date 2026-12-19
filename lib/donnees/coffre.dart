// HydroPocket — coffre des données personnelles.
//
// Règles de sûreté :
//  • l'ancienne clé de stockage (format 1) n'est jamais effacée ;
//  • avant toute migration, mise à jour, restauration ou importation, une copie est faite ;
//  • chaque copie porte une empreinte SHA-256 qui permet de vérifier son intégrité ;
//  • une donnée illisible n'est jamais écrasée : elle est mise de côté ;
//  • une suppression passe par la corbeille (30 jours).

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'migration.dart';
import 'modele.dart';

/// Version de l'appli. À augmenter à chaque publication : déclenche une copie « avant mise à jour ».
const kVersionAppli = '0.4.0';

const kCleV1 = 'hydropocket_carnet_v1';
const kCleDonnees = 'hydropocket_donnees_v2';
const kCleVersion = 'hydropocket_version_appli';
const kCleIndex = 'hydropocket_sauvegardes';
const kPrefixeSauvegarde = 'hydropocket_sauvegarde_';
const kPrefixeCorrompu = 'hydropocket_illisible_';
const kCleMesures = 'hydropocket_mesures';

const kMaxAuto = 10;
const kMaxEvenements = 8;
const kJoursCorbeille = 30;

String empreinte(String texte) => sha256.convert(utf8.encode(texte)).toString();

/// Accès au stockage de l'appareil (localStorage sur la version web).
abstract class Stockage {
  String? lire(String cle);
  Future<void> ecrire(String cle, String valeur);
  Future<void> effacer(String cle);
}

class StockageMemoire implements Stockage {
  final Map<String, String> valeurs = {};
  @override
  String? lire(String cle) => valeurs[cle];
  @override
  Future<void> ecrire(String cle, String valeur) async => valeurs[cle] = valeur;
  @override
  Future<void> effacer(String cle) async => valeurs.remove(cle);
}

class InfoSauvegarde {
  InfoSauvegarde({
    required this.id,
    required this.date,
    required this.raison,
    required this.type,
    required this.taille,
    required this.empreinte,
    required this.resume,
  });
  final String id;
  final DateTime date;
  final String raison;
  final String type; // auto | evenement
  final int taille;
  final String empreinte;
  final String resume;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'raison': raison,
        'type': type,
        'taille': taille,
        'sha256': empreinte,
        'resume': resume,
      };

  static InfoSauvegarde fromJson(Map<String, dynamic> j) => InfoSauvegarde(
        id: j['id'] as String,
        date: DateTime.parse(j['date'] as String),
        raison: j['raison'] as String? ?? '',
        type: j['type'] as String? ?? 'auto',
        taille: j['taille'] as int? ?? 0,
        empreinte: j['sha256'] as String? ?? '',
        resume: j['resume'] as String? ?? '',
      );
}

enum Integrite { intacte, alteree, absente }

class Coffre extends ChangeNotifier {
  Coffre(this._stock, {this.versionAppli = kVersionAppli, DateTime Function()? horloge})
      : _maintenant = horloge ?? DateTime.now;

  static Coffre? _instance;
  static Coffre get instance => _instance!;
  static set instance(Coffre c) => _instance = c;

  final Stockage _stock;
  final String versionAppli;
  final DateTime Function() _maintenant;

  Donnees donnees = Donnees();
  bool charge = false;
  int _compteur = 0;

  /// Message important à montrer une fois (récupération, migration…).
  String? alerte;

  void effacerAlerte() {
    alerte = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------- chargement

  Future<void> charger() async {
    final versionPrecedente = _stock.lire(kCleVersion);
    final brut = _stock.lire(kCleDonnees);

    if (brut != null) {
      if (versionPrecedente != versionAppli) {
        await creerSauvegarde('Avant la mise à jour ${versionPrecedente ?? ''} → $versionAppli'.replaceAll('  ', ' '),
            contenu: brut, type: 'evenement');
      }
      try {
        donnees = Donnees.fromJson(lireEtMigrer(brut));
      } catch (e) {
        await _recupererApresErreur(brut, e);
      }
    } else {
      final v1 = _stock.lire(kCleV1);
      if (v1 != null) {
        // Première ouverture de la version 0.2 : copie du carnet d'origine, puis conversion.
        await creerSauvegarde('Carnet d\u2019origine, avant conversion au format 2', contenu: v1, type: 'evenement');
        try {
          donnees = Donnees.fromJson(lireEtMigrer(v1));
          await _enregistrer(copieAuto: false);
          alerte = 'Ton carnet a été converti au nouveau format. Une copie de l\u2019original est conservée.';
        } catch (e) {
          alerte = 'Le carnet d\u2019origine n\u2019a pas pu être converti ($e). Il reste intact et une copie existe.';
        }
      }
    }

    if (versionPrecedente != versionAppli) await _stock.ecrire(kCleVersion, versionAppli);
    await _purgerCorbeille();
    await _copieQuotidienne();
    charge = true;
    notifyListeners();
  }

  Future<void> _recupererApresErreur(String brut, Object erreur) async {
    // On ne détruit rien : la donnée illisible est mise de côté.
    await _stock.ecrire('$kPrefixeCorrompu${_maintenant().millisecondsSinceEpoch}', brut);
    for (final s in sauvegardes()) {
      if (verifier(s) != Integrite.intacte) continue;
      try {
        donnees = Donnees.fromJson(lireEtMigrer(_stock.lire('$kPrefixeSauvegarde${s.id}')!));
        await _enregistrer(copieAuto: false);
        alerte = 'Les données étaient illisibles. La sauvegarde du ${_date(s.date)} a été rechargée ; '
            'la version illisible est conservée à part.';
        return;
      } catch (_) {}
    }
    donnees = Donnees();
    alerte = 'Les données sont illisibles et aucune sauvegarde intacte n\u2019a été trouvée. '
        'La version illisible est conservée ; tu peux restaurer un export.';
  }

  // ---------------------------------------------------------------- écriture

  Future<void> modifier(void Function() action) async {
    action();
    await _enregistrer();
  }

  Future<void> _enregistrer({bool copieAuto = true}) async {
    final texte = jsonEncode(donnees.toJson());
    await _ecrireAvecPlace(kCleDonnees, () => texte);
    notifyListeners();
    if (!copieAuto) return;
    try {
      await _copieAuto(const Duration(hours: 6));
    } catch (_) {
      // Les données sont enregistrées ; seule la copie de confort n'a pas pu être faite.
    }
  }

  /// Écrit ; si le stockage est plein, libère la plus ancienne copie automatique et réessaie.
  Future<void> _ecrireAvecPlace(String cle, String Function() valeur) async {
    for (var essai = 0; essai < 6; essai++) {
      try {
        await _stock.ecrire(cle, valeur());
        return;
      } catch (e) {
        final autos = sauvegardes().where((s) => s.type == 'auto').toList();
        if (autos.length <= 1) rethrow;
        await _supprimerSauvegarde(autos.last);
      }
    }
    throw Exception('Le stockage de l\u2019appareil est plein.');
  }

  // ---------------------------------------------------------------- copies de sauvegarde

  List<InfoSauvegarde> sauvegardes() {
    final brut = _stock.lire(kCleIndex);
    if (brut == null) return [];
    try {
      final l = (jsonDecode(brut) as List).map((e) => InfoSauvegarde.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      l.sort((a, b) => b.date.compareTo(a.date));
      return l;
    } catch (_) {
      return [];
    }
  }

  Future<void> _ecrireIndex(List<InfoSauvegarde> l) =>
      _ecrireAvecPlace(
          kCleIndex,
          () => jsonEncode(
              l.where((s) => _stock.lire('$kPrefixeSauvegarde${s.id}') != null).map((s) => s.toJson()).toList()));

  String _resume(String contenu) {
    try {
      final d = Donnees.fromJson(lireEtMigrer(contenu));
      return '${d.nbTaches} fiche${d.nbTaches > 1 ? 's' : ''} de terrain · ${d.nbNotes} note${d.nbNotes > 1 ? 's' : ''}'
          '${d.questions.isNotEmpty ? ' · ${d.questions.length} question(s)' : ''}'
          '${d.fiches.isNotEmpty ? ' · ${d.fiches.length} fiche(s) de savoir' : ''}'
          '${d.cartes.isNotEmpty ? ' · ${d.cartes.length} carte(s)' : ''}';
    } catch (_) {
      return 'Contenu non lisible';
    }
  }

  Future<InfoSauvegarde> creerSauvegarde(String raison, {String? contenu, String type = 'evenement'}) async {
    final texte = contenu ?? jsonEncode(donnees.toJson());
    final info = InfoSauvegarde(
      id: '${_maintenant().millisecondsSinceEpoch}-${_compteur++}',
      date: _maintenant(),
      raison: raison,
      type: type,
      taille: texte.length,
      empreinte: empreinte(texte),
      resume: _resume(texte),
    );
    await _ecrireAvecPlace('$kPrefixeSauvegarde${info.id}', () => texte);
    final l = sauvegardes()..removeWhere((s) => s.id == info.id);
    l.insert(0, info);
    // Rotation : on garde les plus récentes de chaque sorte.
    final autos = l.where((s) => s.type == 'auto').toList();
    final evts = l.where((s) => s.type != 'auto').toList();
    final aSupprimer = [...autos.skip(kMaxAuto), ...evts.skip(kMaxEvenements)];
    for (final s in aSupprimer) {
      await _stock.effacer('$kPrefixeSauvegarde${s.id}');
      l.remove(s);
    }
    await _ecrireIndex(l);
    return info;
  }

  Future<void> _supprimerSauvegarde(InfoSauvegarde s) async {
    await _stock.effacer('$kPrefixeSauvegarde${s.id}');
    await _ecrireIndex(sauvegardes()..removeWhere((x) => x.id == s.id));
  }

  Future<void> _copieAuto(Duration intervalle) async {
    if (donnees.estVide) return;
    final autos = sauvegardes().where((s) => s.type == 'auto');
    if (autos.isNotEmpty && _maintenant().difference(autos.first.date) < intervalle) return;
    final texte = jsonEncode(donnees.toJson());
    if (autos.isNotEmpty && autos.first.empreinte == empreinte(texte)) return; // rien n'a changé
    await creerSauvegarde('Copie automatique', contenu: texte, type: 'auto');
  }

  Future<void> _copieQuotidienne() => _copieAuto(const Duration(hours: 20));

  /// Vérifie qu'une copie est complète et non modifiée.
  Integrite verifier(InfoSauvegarde s) {
    final texte = _stock.lire('$kPrefixeSauvegarde${s.id}');
    if (texte == null) return Integrite.absente;
    if (empreinte(texte) != s.empreinte) return Integrite.alteree;
    try {
      lireEtMigrer(texte);
      return Integrite.intacte;
    } catch (_) {
      return Integrite.alteree;
    }
  }

  Future<void> restaurer(InfoSauvegarde s) async {
    if (verifier(s) != Integrite.intacte) {
      throw ErreurDonnees('Cette sauvegarde n\u2019est pas intacte : restauration refusée.');
    }
    final texte = _stock.lire('$kPrefixeSauvegarde${s.id}')!;
    final nouvelles = Donnees.fromJson(lireEtMigrer(texte));
    await creerSauvegarde('Avant la restauration du ${_date(s.date)}');
    nouvelles.reglages.derniereExport = donnees.reglages.derniereExport;
    donnees = nouvelles;
    await _enregistrer(copieAuto: false);
  }

  // ---------------------------------------------------------------- export / import

  /// Contenu en clair d'un export (il est ensuite chiffré avant de quitter l'appli).
  String exportClair() {
    final texte = jsonEncode(donnees.toJson());
    return jsonEncode({
      'format': 'hydropocket-export',
      'schema': kSchemaActuel,
      'appli': versionAppli,
      'exporte_le': _maintenant().toIso8601String(),
      'sha256': empreinte(texte),
      'donnees': texte,
    });
  }

  Future<void> noterExport() => modifier(() => donnees.reglages.derniereExport = _maintenant());

  /// Lit un export en clair (nouveau format ou ancienne sauvegarde copiée) et le vérifie.
  Donnees lireExport(String clair) {
    final Object? j;
    try {
      j = jsonDecode(clair);
    } on FormatException {
      throw ErreurDonnees('Ce contenu n\u2019est pas une sauvegarde HydroPocket.');
    }
    if (j is! Map) throw ErreurDonnees('Ce contenu n\u2019est pas une sauvegarde HydroPocket.');
    if (j['format'] == 'hydropocket-export') {
      final texte = j['donnees'] as String;
      if (empreinte(texte) != j['sha256']) {
        throw ErreurDonnees('L\u2019empreinte ne correspond pas : la sauvegarde a été modifiée ou est incomplète.');
      }
      return Donnees.fromJson(lireEtMigrer(texte));
    }
    if (j['format'] == 'hydropocket-carnet' || j['amenagements'] is List) {
      return Donnees.fromJson(lireEtMigrer(clair));
    }
    throw ErreurDonnees('Ce contenu n\u2019est pas une sauvegarde HydroPocket.');
  }

  Future<void> remplacerPar(Donnees nouvelles, String origine) async {
    await creerSauvegarde('Avant l\u2019importation ($origine)');
    nouvelles.reglages.derniereExport ??= donnees.reglages.derniereExport;
    donnees = nouvelles;
    await _enregistrer(copieAuto: false);
  }

  // ---------------------------------------------------------------- corbeille

  Future<void> _jeter(ElementCorbeille e, void Function() retrait) async {
    await modifier(() {
      retrait();
      donnees.corbeille.insert(0, e);
    });
  }

  Future<void> supprimerAmenagement(Amenagement a) => _jeter(
        ElementCorbeille(
            id: nouvelId(), type: 'amenagement', supprimeLe: _maintenant(), libelle: a.nom, contenu: a.toJson()),
        () => donnees.amenagements.remove(a),
      );

  Future<void> supprimerTache(Amenagement a, Tache t) => _jeter(
        ElementCorbeille(
            id: nouvelId(),
            type: 'tache',
            supprimeLe: _maintenant(),
            libelle: '${a.nom} › ${t.nom}',
            contenu: t.toJson(),
            amenagementId: a.id),
        () => a.taches.remove(t),
      );

  Future<void> supprimerRubrique(Amenagement a, Tache t, Rubrique r) => _jeter(
        ElementCorbeille(
            id: nouvelId(),
            type: 'rubrique',
            supprimeLe: _maintenant(),
            libelle: '${t.nom} › ${r.titre}',
            contenu: r.toJson(),
            amenagementId: a.id,
            tacheId: t.id),
        () => t.rubriques.remove(r),
      );

  Future<void> supprimerElement(Amenagement a, Tache t, Rubrique r, Entree e) => _jeter(
        ElementCorbeille(
            id: nouvelId(),
            type: 'element',
            supprimeLe: _maintenant(),
            libelle: e.texte,
            contenu: {...e.toJson(), 'position': r.elements.indexOf(e), 'rubriqueType': r.type, 'rubriqueTitre': r.titre},
            amenagementId: a.id,
            tacheId: t.id,
            rubriqueId: r.id),
        () => r.elements.remove(e),
      );

  Future<void> supprimerNoteRapide(NoteRapide n) => _jeter(
        ElementCorbeille(id: nouvelId(), type: 'noteRapide', supprimeLe: _maintenant(), libelle: n.texte, contenu: n.toJson()),
        () => donnees.aClasser.remove(n),
      );

  Future<void> supprimerModele(Modele m) => _jeter(
        ElementCorbeille(
            id: nouvelId(), type: 'modele', supprimeLe: _maintenant(), libelle: 'Modèle « ${m.nom} »', contenu: m.toJson()),
        () => donnees.modeles.remove(m),
      );

  Future<void> supprimerQuestionLibre(Entree q) => _jeter(
        ElementCorbeille(id: nouvelId(), type: 'question', supprimeLe: _maintenant(), libelle: q.texte, contenu: q.toJson()),
        () => donnees.questions.remove(q),
      );

  Future<void> supprimerFiche(FicheSavoir f) => _jeter(
        ElementCorbeille(id: nouvelId(), type: 'fiche', supprimeLe: _maintenant(), libelle: 'Fiche « ${f.titre} »', contenu: f.toJson()),
        () => donnees.fiches.remove(f),
      );

  Future<void> supprimerCarte(CarteRevision c) => _jeter(
        ElementCorbeille(id: nouvelId(), type: 'carte', supprimeLe: _maintenant(), libelle: c.recto, contenu: c.toJson()),
        () => donnees.cartes.remove(c),
      );

  /// Tâche d'origine d'un élément de la corbeille, ou tâche de secours si elle a disparu.
  Tache _tacheOuNouvelle(ElementCorbeille e) {
    final t = donnees.tacheParId(e.tacheId ?? '');
    if (t != null) return t;
    var a = donnees.amenagements.where((x) => x.id == e.amenagementId).firstOrNull;
    if (a == null) {
      a = Amenagement(nouvelId(), 'Récupéré de la corbeille');
      donnees.amenagements.add(a);
    }
    final nt = Tache(nouvelId(), 'Récupéré de la corbeille');
    a.taches.add(nt);
    return nt;
  }

  /// Remet un élément à sa place (ou au plus près si son parent a disparu).
  Future<void> recuperer(ElementCorbeille e) => modifier(() {
        donnees.corbeille.remove(e);
        switch (e.type) {
          case 'amenagement':
            donnees.amenagements.add(Amenagement.fromJson(e.contenu));
          case 'tache':
            final t = Tache.fromJson(e.contenu);
            final a = donnees.amenagements.where((x) => x.id == e.amenagementId).firstOrNull;
            if (a != null) {
              a.taches.add(t);
            } else {
              final nouvel = Amenagement(nouvelId(), 'Récupéré de la corbeille');
              nouvel.taches.add(t);
              donnees.amenagements.add(nouvel);
            }
          case 'rubrique':
            _tacheOuNouvelle(e).rubriques.add(Rubrique.fromJson(e.contenu));
          case 'element':
            final t = _tacheOuNouvelle(e);
            final type = e.contenu['rubriqueType'] as String? ?? 'liste';
            final r = t.rubriques.where((x) => x.id == e.rubriqueId).firstOrNull ??
                t.rubriqueDeType(type, titreSiNouvelle: e.contenu['rubriqueTitre'] as String? ?? 'Récupéré');
            final pos = (e.contenu['position'] as int? ?? r.elements.length).clamp(0, r.elements.length);
            r.elements.insert(pos, Entree.fromJson(e.contenu));
          case 'note':
            // Note jetée avec la version 0.2.
            final t = donnees.tacheParId(e.tacheId ?? '');
            final el = Entree.fromJson(e.contenu);
            if (t != null) {
              t.rubriqueDeType('notes', titreSiNouvelle: 'Notes').elements.add(el);
            } else {
              donnees.aClasser.insert(0, NoteRapide(nouvelId(), el.date ?? _maintenant(), el.texte));
            }
          case 'noteRapide':
            final n = NoteRapide.fromJson(e.contenu);
            if (n.question) {
              donnees.questions.insert(0, Entree(id: n.id, texte: n.texte, cree: n.date, champs: n.reponse.isEmpty ? null : {'reponse': n.reponse}));
            } else {
              donnees.aClasser.insert(0, n);
            }
          case 'question':
            donnees.questions.insert(0, Entree.fromJson(e.contenu));
          case 'fiche':
            donnees.fiches.add(FicheSavoir.fromJson(e.contenu));
          case 'carte':
            donnees.cartes.add(CarteRevision.fromJson(e.contenu));
          case 'modele':
            donnees.modeles.add(Modele.fromJson(e.contenu));
        }
      });

  Future<void> supprimerDefinitivement(ElementCorbeille e) => modifier(() => donnees.corbeille.remove(e));

  Future<void> _purgerCorbeille() async {
    final limite = _maintenant().subtract(const Duration(days: kJoursCorbeille));
    final avant = donnees.corbeille.length;
    donnees.corbeille.removeWhere((e) => e.supprimeLe.isBefore(limite));
    if (donnees.corbeille.length != avant) await _enregistrer(copieAuto: false);
  }

  // ---------------------------------------------------------------- rappels

  /// Vrai quand un export externe est conseillé (jamais fait, ou plus d'un mois).
  bool get exportConseille {
    if (donnees.estVide) return false;
    final now = _maintenant();
    final r = donnees.reglages.rappelReporte;
    if (r != null && now.difference(r).inDays < 7) return false;
    final d = donnees.reglages.derniereExport;
    return d == null || now.difference(d).inDays >= 30;
  }

  Future<void> reporterRappel() => modifier(() => donnees.reglages.rappelReporte = _maintenant());

  int get tailleOctets => (_stock.lire(kCleDonnees) ?? '').length;

  // ---------------------------------------------------------------- mesures de performance (hors données)

  List<Map<String, dynamic>> mesures() {
    try {
      return (jsonDecode(_stock.lire(kCleMesures) ?? '[]') as List).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> noterDemarrage(double ms, {int? memoire}) async {
    final l = mesures()
      ..add({'d': _maintenant().toIso8601String(), 'ms': ms.round(), 'v': versionAppli, if (memoire != null) 'mem': memoire});
    while (l.length > 30) {
      l.removeAt(0);
    }
    try {
      await _stock.ecrire(kCleMesures, jsonEncode(l));
    } catch (_) {}
  }
}

String _date(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
    '${d.hour.toString().padLeft(2, '0')}h${d.minute.toString().padLeft(2, '0')}';
