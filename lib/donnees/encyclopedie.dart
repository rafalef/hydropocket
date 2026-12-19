// HydroPocket — encyclopédie pédagogique embarquée (assets/savoir/encyclopedie.json).
// Contenu générique, distinct des fiches personnelles ; il ne remplace jamais les procédures.

import 'dart:convert';

class QuestionEncyclo {
  const QuestionEncyclo(this.q, this.r);
  final String q;
  final String r;
}

class VariableFormule {
  const VariableFormule(this.symbole, this.nom, this.unite);
  final String symbole;
  final String nom;
  final String unite;
}

class Formule {
  Formule.fromJson(Map<String, dynamic> j)
      : expression = j['f'] as String,
        variables = [for (final v in j['v'] as List) VariableFormule(v['s'] as String, v['nom'] as String, v['u'] as String)],
        exemple = j['ex'] as String;
  final String expression;
  final List<VariableFormule> variables;
  final String exemple;
}

/// Statut technique du contenu, indépendant de la progression personnelle.
enum StatutTechnique { brouillon, aVerifier, verifiee, validee, aReviser }

const kNiveaux = {'F': 'Fondamental', 'I': 'Intermédiaire', 'A': 'Avancé'};

class FicheEncyclo {
  FicheEncyclo.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        domaine = j['domaine'] as String,
        titre = j['titre'] as String,
        resume = j['resume'] as String,
        essentiel = List<String>.from(j['essentiel'] as List),
        comprendre = List<String>.from(j['comprendre'] as List),
        ordres = List<String>.from((j['ordres'] as List?) ?? const []),
        vigilance = List<String>.from((j['vigilance'] as List?) ?? const []),
        questions = [for (final q in j['questions'] as List) QuestionEncyclo(q['q'] as String, q['r'] as String)],
        outils = List<String>.from((j['outils'] as List?) ?? const []),
        liees = List<String>.from((j['liees'] as List?) ?? const []),
        niveau = j['niveau'] as String? ?? 'F',
        prerequis = List<String>.from((j['prerequis'] as List?) ?? const []),
        role = j['role'] as String? ?? '',
        terrain = List<String>.from((j['terrain'] as List?) ?? const []),
        erreurs = List<String>.from((j['erreurs'] as List?) ?? const []),
        formules = [for (final f in (j['formules'] as List?) ?? const []) Formule.fromJson(Map<String, dynamic>.from(f as Map))],
        sources = List<String>.from((j['sources'] as List?) ?? const []),
        statut = switch (j['statut']) {
          'brouillon' => StatutTechnique.brouillon,
          'verifiee' => StatutTechnique.verifiee,
          'a_reviser' => StatutTechnique.aReviser,
          _ => StatutTechnique.aVerifier,
        },
        schema = j['schema'] as String?;

  final String id;
  final String domaine;
  final String titre;
  final String resume;
  final List<String> essentiel;
  final List<String> comprendre;
  final List<String> ordres;
  final List<String> vigilance;
  final List<QuestionEncyclo> questions;
  final List<String> outils;
  final List<String> liees;
  final String niveau;
  final List<String> prerequis;
  final String role;
  final List<String> terrain;
  final List<String> erreurs;
  final List<Formule> formules;
  final List<String> sources;
  final StatutTechnique statut;
  final String? schema;

  String get nomNiveau => kNiveaux[niveau] ?? 'Fondamental';

  String get texteComplet => [
        titre, domaine, resume, role, ...sources, ...essentiel, ...comprendre, ...ordres, ...terrain, ...erreurs,
        ...formules.map((f) => '${f.expression} ${f.variables.map((v) => v.nom).join(' ')}'),
        ...questions.map((q) => '${q.q} ${q.r}'),
      ].join(' ');
}

class Encyclopedie {
  Encyclopedie._();
  static List<FicheEncyclo> fiches = const [];
  static String date = '';
  static String audit = '';
  static String avertissement = '';

  static void charger(String json) {
    final j = jsonDecode(json) as Map<String, dynamic>;
    fiches = [for (final f in j['fiches'] as List) FicheEncyclo.fromJson(Map<String, dynamic>.from(f as Map))];
    date = j['date'] as String? ?? '';
    audit = j['audit'] as String? ?? date;
    avertissement = j['avertissement'] as String? ?? '';
  }

  static FicheEncyclo? parId(String id) => fiches.where((f) => f.id == id).firstOrNull;
  static List<FicheEncyclo> duDomaine(String d) => fiches.where((f) => f.domaine == d).toList();

  /// Question du jour : la même toute la journée, différente chaque jour.
  static (FicheEncyclo, QuestionEncyclo)? questionDuJour(DateTime jour) {
    final toutes = [for (final f in fiches) for (final q in f.questions) (f, q)];
    if (toutes.isEmpty) return null;
    final n = DateTime(jour.year, jour.month, jour.day).difference(DateTime(2026)).inDays;
    return toutes[(n * 7919).abs() % toutes.length];
  }
}
