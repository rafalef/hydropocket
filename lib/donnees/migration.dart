// HydroPocket — migration des données entre formats.
// Règle : une migration ajoute ou renomme, elle ne jette jamais un contenu.
// Chaque étape est couverte par test/migration_test.dart.

import 'dart:convert';

/// Format actuel des données.
const kSchemaActuel = 2;

class ErreurDonnees implements Exception {
  ErreurDonnees(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Lit le numéro de format d'un contenu brut.
/// Format 1 : {"amenagements": […]} sans numéro, ou l'ancien export
/// {"format": "hydropocket-carnet", "version": 1, …}.
int schemaDe(Map<String, dynamic> j) {
  final s = j['schema'];
  if (s is int) return s;
  return 1;
}

/// Convertit n'importe quel format connu vers le format actuel.
Map<String, dynamic> migrer(Map<String, dynamic> brut) {
  var j = Map<String, dynamic>.from(brut);
  final s = schemaDe(j);
  if (s > kSchemaActuel) {
    throw ErreurDonnees('Ces données viennent d\u2019une version plus récente de HydroPocket (format $s).');
  }
  if (s < 2) j = _de1Vers2(j);
  return j;
}

/// Décode un texte JSON puis le migre. Lève ErreurDonnees si illisible.
Map<String, dynamic> lireEtMigrer(String texte) {
  Object? j;
  try {
    j = jsonDecode(texte);
  } on FormatException {
    throw ErreurDonnees('Le contenu n\u2019est pas lisible (JSON invalide).');
  }
  if (j is! Map) throw ErreurDonnees('Le contenu n\u2019a pas la forme attendue.');
  final m = Map<String, dynamic>.from(j);
  if (m['amenagements'] != null && m['amenagements'] is! List) {
    throw ErreurDonnees('La liste des aménagements est abîmée.');
  }
  return migrer(m);
}

// ------------------------------------------------------------------ 1 → 2
// Ajouts : identifiant des notes, favoris, « À classer », corbeille, réglages.

Map<String, dynamic> _de1Vers2(Map<String, dynamic> v1) {
  final amenagements = <Map<String, dynamic>>[];
  var na = 0;
  for (final a in (v1['amenagements'] as List?) ?? const []) {
    if (a is! Map) continue;
    final am = Map<String, dynamic>.from(a);
    am['id'] = (am['id'] ?? 'a$na').toString();
    final taches = <Map<String, dynamic>>[];
    var nt = 0;
    for (final t in (am['taches'] as List?) ?? const []) {
      if (t is! Map) continue;
      final ta = Map<String, dynamic>.from(t);
      ta['id'] = (ta['id'] ?? '${am['id']}-t$nt').toString();
      ta['favori'] = ta['favori'] == true;
      final notes = <Map<String, dynamic>>[];
      var nn = 0;
      for (final n in (ta['notes'] as List?) ?? const []) {
        if (n is! Map) continue;
        final no = Map<String, dynamic>.from(n);
        // Identifiant stable : la migration donne toujours le même résultat.
        no['id'] = (no['id'] ?? '${ta['id']}-n$nn').toString();
        no['f'] = no['f'] == true;
        notes.add(no);
        nn++;
      }
      ta['notes'] = notes;
      taches.add(ta);
      nt++;
    }
    am['taches'] = taches;
    amenagements.add(am);
    na++;
  }
  return {
    'schema': 2,
    'amenagements': amenagements,
    'aClasser': const <Object>[],
    'corbeille': const <Object>[],
    'reglages': const <String, Object>{},
  };
}

/// Tous les textes saisis par l'utilisateur (sert aux contrôles : aucun ne doit disparaître).
List<String> textesSaisis(Map<String, dynamic> j) {
  final out = <String>[];
  for (final a in (j['amenagements'] as List?) ?? const []) {
    if (a is! Map) continue;
    out.add('${a['nom']}');
    for (final t in (a['taches'] as List?) ?? const []) {
      if (t is! Map) continue;
      out.add('${t['nom']}');
      for (final k in ['materiel', 'aPenser', 'deroule', 'notes']) {
        for (final e in (t[k] as List?) ?? const []) {
          if (e is Map) out.add('${e['t']}');
        }
      }
    }
  }
  for (final n in (j['aClasser'] as List?) ?? const []) {
    if (n is Map) out.add('${n['t']}');
  }
  return out;
}
