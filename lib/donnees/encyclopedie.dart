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
/// « publiee » = toutes les affirmations vérifiées ET la fiche relue et validée par moi.
enum StatutTechnique { brouillon, aVerifier, verifiee, publiee, aReviser }

/// Document de référence (catalogue commun à toutes les fiches).
class SourceDoc {
  SourceDoc.fromJson(this.id, Map<String, dynamic> j)
      : titre = j['titre'] as String,
        auteur = j['auteur'] as String? ?? '',
        annee = j['annee'] as String? ?? '',
        url = j['url'] as String? ?? '',
        acces = j['acces'] as String? ?? '';
  final String id;
  final String titre;
  final String auteur;
  final String annee;
  final String url;
  final String acces;
  String get libelle => [auteur, titre, annee].where((x) => x.isNotEmpty).join(', ');
}

class RefAffirmation {
  const RefAffirmation(this.source, this.localisation);
  final String source;
  final String localisation;
}

/// Affirmation vérifiable d'une fiche, avec ses références localisées.
class Affirmation {
  Affirmation.fromJson(Map<String, dynamic> j)
      : texte = j['t'] as String,
        type = j['type'] as String? ?? '',
        etat = j['etat'] as String? ?? 'a_verifier',
        refs = [for (final r in (j['refs'] as List?) ?? const []) RefAffirmation(r['src'] as String, r['loc'] as String? ?? '')];
  final String texte;
  final String type;
  final String etat;
  final List<RefAffirmation> refs;
  bool get verifiee => etat == 'verifiee' || etat == 'verifiee2' || etat == 'demontree';
  bool get pratiqueSite => etat == 'pratique_site';
}

const kEtatsAffirmation = {
  'a_verifier': 'À vérifier',
  'verifiee': 'Vérifiée (1 source)',
  'verifiee2': 'Vérifiée (2 sources)',
  'demontree': 'Démontrée (calcul)',
  'contestee': 'Contestée',
  'pratique_site': 'Pratique propre à chaque aménagement : se référer aux consignes du site',
};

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
        schema = j['schema'] as String?,
        illustration = j['illustration'] as String?,
        illustrations = List<String>.from((j['illustrations'] as List?) ?? [if (j['illustration'] != null) j['illustration']]),
        simulateurs = List<String>.from((j['simulateurs'] as List?) ?? const []),
        affirmations = [for (final a in (j['affirmations'] as List?) ?? const []) Affirmation.fromJson(Map<String, dynamic>.from(a as Map))];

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
  final String? illustration;
  /// Toutes les planches de la fiche, la principale en premier.
  final List<String> illustrations;
  final List<String> simulateurs;
  final List<Affirmation> affirmations;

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
  static Map<String, SourceDoc> sources = const {};
  static String avertissement = '';

  static void charger(String json) {
    final j = jsonDecode(json) as Map<String, dynamic>;
    fiches = [for (final f in j['fiches'] as List) FicheEncyclo.fromJson(Map<String, dynamic>.from(f as Map))];
    date = j['date'] as String? ?? '';
    audit = j['audit'] as String? ?? date;
    sources = {
      for (final e in ((j['sources'] as Map?) ?? const {}).entries) '${e.key}': SourceDoc.fromJson('${e.key}', Map<String, dynamic>.from(e.value as Map)),
    };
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
