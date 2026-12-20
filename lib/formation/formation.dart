// HydroPocket — formation : parcours, exercices fictifs et niveaux de maîtrise.
// Le parcours ne contient aucun texte technique : uniquement des références (fiches, simulateurs,
// exercices, outils). Corriger une fiche corrige donc le parcours.

import 'dart:convert';

import '../donnees/coffre.dart';
import '../donnees/encyclopedie.dart';
import '../donnees/modele.dart';

class EtapeModule {
  const EtapeModule(this.type, this.id);
  final String type; // fiche, simulateur, exercice, outil
  final String id;
}

class ModuleFormation {
  ModuleFormation.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        titre = j['titre'] as String,
        sousTitre = j['sousTitre'] as String? ?? '',
        prerequis = List<String>.from(j['prerequis'] as List? ?? const []),
        objectifs = List<String>.from(j['objectifs'] as List? ?? const []),
        etapes = [for (final e in j['etapes'] as List) EtapeModule(e['type'] as String, e['id'] as String)];
  final String id;
  final String titre;
  final String sousTitre;
  final List<String> prerequis;
  final List<String> objectifs;
  final List<EtapeModule> etapes;

  List<String> get fiches => [for (final e in etapes) if (e.type == 'fiche') e.id];
  int get numero => int.tryParse(id.substring(1)) ?? 0;
}

class QuestionExercice {
  QuestionExercice.fromJson(Map<String, dynamic> j)
      : type = j['type'] as String,
        enonce = j['q'] as String,
        reponse = (j['reponse'] as num?)?.toDouble(),
        tolerance = (j['tolerance'] as num?)?.toDouble() ?? 0.02,
        unite = j['unite'] as String? ?? '',
        options = List<String>.from(j['options'] as List? ?? const []),
        bonne = j['bonne'] as int?,
        explication = j['explication'] as String? ?? '';
  final String type; // calcul, choix
  final String enonce;
  final double? reponse;
  final double tolerance; // relative
  final String unite;
  final List<String> options;
  final int? bonne;
  final String explication;

  /// Corrige une réponse saisie (texte) ou choisie (index).
  bool corriger(Object? r) {
    if (type == 'choix') return r is int && r == bonne;
    final v = r is num ? r.toDouble() : double.tryParse('$r'.trim().replaceAll(' ', '').replaceAll(',', '.'));
    if (v == null || reponse == null) return false;
    return (v - reponse!).abs() <= (reponse!.abs() * tolerance).clamp(1e-9, double.infinity);
  }
}

class Exercice {
  Exercice.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        titre = j['titre'] as String,
        module = j['module'] as String? ?? '',
        fiches = List<String>.from(j['fiches'] as List? ?? const []),
        duree = j['duree'] as int? ?? 5,
        contexte = j['contexte'] as String? ?? '',
        donnees = [for (final d in j['donnees'] as List? ?? const []) (d['nom'] as String, d['valeur'] as String)],
        questions = [for (final q in j['questions'] as List) QuestionExercice.fromJson(Map<String, dynamic>.from(q as Map))];
  final String id;
  final String titre;
  final String module;
  final List<String> fiches;
  final int duree;
  final String contexte;
  final List<(String, String)> donnees;
  final List<QuestionExercice> questions;
}

/// Scénarios de simulateurs comptés comme exercices (identifiant « sim-<id> »).
const kFichesDesSimulateurs = {'statisme': ['statisme'], 'centrale-huile': ['centrale-huile-regulation']};

class Formation {
  Formation._();
  static String titre = '';
  static String avertissement = '';
  static String avertissementExercices = '';
  static List<ModuleFormation> modules = const [];
  static List<Exercice> exercices = const [];

  static void charger({required String parcours, required String listeExercices}) {
    final p = jsonDecode(parcours) as Map<String, dynamic>;
    titre = p['titre'] as String? ?? '';
    avertissement = p['avertissement'] as String? ?? '';
    modules = [for (final m in p['modules'] as List) ModuleFormation.fromJson(Map<String, dynamic>.from(m as Map))];
    final e = jsonDecode(listeExercices) as Map<String, dynamic>;
    avertissementExercices = e['avertissement'] as String? ?? '';
    exercices = [for (final x in e['exercices'] as List) Exercice.fromJson(Map<String, dynamic>.from(x as Map))];
  }

  static ModuleFormation? module(String id) => modules.where((m) => m.id == id).firstOrNull;
  static Exercice? exercice(String id) => exercices.where((x) => x.id == id).firstOrNull;

  /// Exercices et scénarios qui portent sur une fiche.
  static List<String> exercicesDe(String ficheId) => [
        for (final x in exercices) if (x.fiches.contains(ficheId)) x.id,
        for (final e in kFichesDesSimulateurs.entries) if (e.value.contains(ficheId)) 'sim-${e.key}',
      ];
}

/// Les quatre niveaux de maîtrise d'une fiche, indépendants du statut technique.
class Maitrise {
  const Maitrise({required this.lu, required this.compris, required this.memorise, required this.applique, required this.cartes, required this.exercices});
  final bool lu;
  final bool compris;
  final bool memorise;
  final bool applique;
  /// Cartes et exercices existants : sans eux, « mémorisé » ou « appliqué » ne peut pas être atteint.
  final int cartes;
  final int exercices;

  int get niveau => [lu, compris, memorise, applique].where((x) => x).length;
}

/// Dernier résultat d'un exercice (ou d'un scénario de simulateur).
ResultatExercice? dernierResultat(Donnees d, String exercice) {
  ResultatExercice? r;
  for (final x in d.resultats) {
    if (x.exercice == exercice && (r == null || !x.date.isBefore(r.date))) r = x;
  }
  return r;
}

Maitrise maitriseDe(String ficheId, [Donnees? donnees]) {
  final d = donnees ?? Coffre.instance.donnees;
  final s = d.encyclo[ficheId];
  final p = s?.progression ?? Progression.nonLue;
  final cartes = d.cartesEncyclo(ficheId);
  final exos = Formation.exercicesDe(ficheId);
  return Maitrise(
    lu: p.index >= Progression.lue.index,
    compris: p.index >= Progression.comprise.index,
    memorise: cartes.isNotEmpty && cartes.every((c) => c.maitrisee),
    applique: exos.any((e) => dernierResultat(d, e)?.reussi ?? false),
    cartes: cartes.length,
    exercices: exos.length,
  );
}

/// Avancement d'un module entre 0 et 1 : moyenne des niveaux de maîtrise de ses fiches,
/// plus la réussite de ses exercices.
double avancementModule(ModuleFormation m, [Donnees? donnees]) {
  final d = donnees ?? Coffre.instance.donnees;
  var total = 0.0;
  var n = 0;
  for (final e in m.etapes) {
    if (e.type == 'fiche' && Encyclopedie.parId(e.id) != null) {
      total += maitriseDe(e.id, d).niveau / 4;
      n++;
    } else if (e.type == 'exercice' || e.type == 'simulateur') {
      final id = e.type == 'simulateur' ? 'sim-${e.id}' : e.id;
      total += (dernierResultat(d, id)?.reussi ?? false) ? 1 : 0;
      n++;
    }
  }
  return n == 0 ? 0 : total / n;
}
