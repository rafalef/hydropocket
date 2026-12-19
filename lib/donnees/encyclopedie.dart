// HydroPocket — encyclopédie pédagogique embarquée (assets/savoir/encyclopedie.json).
// Contenu générique, distinct des fiches personnelles ; il ne remplace jamais les procédures.

import 'dart:convert';

class QuestionEncyclo {
  const QuestionEncyclo(this.q, this.r);
  final String q;
  final String r;
}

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
        liees = List<String>.from((j['liees'] as List?) ?? const []);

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

  String get texteComplet => [titre, resume, ...essentiel, ...comprendre, ...ordres, ...questions.map((q) => '${q.q} ${q.r}')].join(' ');
}

class Encyclopedie {
  Encyclopedie._();
  static List<FicheEncyclo> fiches = const [];
  static String date = '';
  static String avertissement = '';

  static void charger(String json) {
    final j = jsonDecode(json) as Map<String, dynamic>;
    fiches = [for (final f in j['fiches'] as List) FicheEncyclo.fromJson(Map<String, dynamic>.from(f as Map))];
    date = j['date'] as String? ?? '';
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
