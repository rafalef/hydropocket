// HydroPocket — migration des données entre formats.
// Règle : une migration ajoute ou renomme, elle ne jette jamais un contenu.
// Chaque étape est couverte par test/migration_test.dart.

import 'dart:convert';

import 'modele.dart' show modelesParDefaut;

/// Format actuel des données.
const kSchemaActuel = 7;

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
  if (s < 3) j = _de2Vers3(j);
  if (s < 4) j = _de3Vers4(j);
  if (s < 5) j = _de4Vers5(j);
  if (s < 6) j = Map<String, dynamic>.from(j)..['schema'] = 6; // format 6 : repères par aménagement, champ facultatif
  if (s < 7) j = Map<String, dynamic>.from(j)..['schema'] = 7; // format 7 : position GPS et répertoire, champs facultatifs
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

// ------------------------------------------------------------------ 2 → 3
// Les listes fixes d'une tâche deviennent des rubriques ; la date « faite le » devient
// le premier passage de l'historique. Les éléments gardent leurs clés (t, c, d, f).

Map<String, dynamic> _tacheDe2Vers3(Map<String, dynamic> t) {
  final id = '${t['id']}';
  final out = Map<String, dynamic>.from(t)
    ..remove('materiel')
    ..remove('aPenser')
    ..remove('deroule')
    ..remove('notes')
    ..remove('derniere');
  Map<String, dynamic> rubrique(String cle, String titre, String type) {
    final elements = <Map<String, dynamic>>[];
    var i = 0;
    for (final e in (t[cle] as List?) ?? const []) {
      if (e is! Map) continue;
      final m = Map<String, dynamic>.from(e);
      m['id'] = (m['id'] ?? '$id-$cle-$i').toString();
      elements.add(m);
      i++;
    }
    return {'id': '$id-$cle', 'titre': titre, 'type': type, 'elements': elements};
  }

  out['rubriques'] = [
    rubrique('materiel', 'Matériel à prendre', 'cases'),
    rubrique('aPenser', 'À penser', 'liste'),
    rubrique('deroule', 'Déroulé', 'etapes'),
    rubrique('notes', 'Notes de formation', 'notes'),
  ];
  out['historique'] = [
    if (t['derniere'] is String) {'d': t['derniere'], 't': ''},
  ];
  out['periodicite'] = null;
  out['modele'] = null;
  return out;
}

Map<String, dynamic> _amenagementDe2Vers3(Map<String, dynamic> a) => Map<String, dynamic>.from(a)
  ..['taches'] = [
    for (final t in (a['taches'] as List?) ?? const [])
      if (t is Map) _tacheDe2Vers3(Map<String, dynamic>.from(t)),
  ];

Map<String, dynamic> _de2Vers3(Map<String, dynamic> v2) {
  final corbeille = <Map<String, dynamic>>[];
  for (final c in (v2['corbeille'] as List?) ?? const []) {
    if (c is! Map) continue;
    final e = Map<String, dynamic>.from(c);
    final contenu = e['contenu'] is Map ? Map<String, dynamic>.from(e['contenu'] as Map) : <String, dynamic>{};
    // Les éléments jetés à la corbeille sont convertis eux aussi, pour rester récupérables.
    if (e['type'] == 'tache') e['contenu'] = _tacheDe2Vers3(contenu);
    if (e['type'] == 'amenagement') e['contenu'] = _amenagementDe2Vers3(contenu);
    corbeille.add(e);
  }
  return Map<String, dynamic>.from(v2)
    ..['schema'] = 3
    ..['amenagements'] = [
      for (final a in (v2['amenagements'] as List?) ?? const [])
        if (a is Map) _amenagementDe2Vers3(Map<String, dynamic>.from(a)),
    ]
    ..['modeles'] = (v2['modeles'] is List) ? v2['modeles'] : modelesParDefaut().map((m) => m.toJson()).toList()
    ..['corbeille'] = corbeille;
}

// ------------------------------------------------------------------ 3 → 4
// Les questions prises au vol deviennent des questions libres (plus besoin de les « classer »).
// Ajout des fiches de connaissance et des cartes de révision (vides).

Map<String, dynamic> _de3Vers4(Map<String, dynamic> v3) {
  final aClasser = <Object>[];
  final questions = <Map<String, dynamic>>[...((v3['questions'] as List?) ?? const []).whereType<Map>().map((m) => Map<String, dynamic>.from(m))];
  for (final n in (v3['aClasser'] as List?) ?? const []) {
    if (n is Map && n['q'] == true) {
      final r = '${n['r'] ?? ''}';
      questions.add({
        'id': n['id'],
        't': n['t'],
        'c': false,
        'd': r.isNotEmpty ? n['d'] : null,
        'f': false,
        'k': n['d'],
        if (r.isNotEmpty) 'x': {'reponse': r},
      });
    } else if (n != null) {
      aClasser.add(n);
    }
  }
  return Map<String, dynamic>.from(v3)
    ..['schema'] = 4
    ..['aClasser'] = aClasser
    ..['questions'] = questions
    ..['fiches'] = (v3['fiches'] is List) ? v3['fiches'] : <Object>[]
    ..['cartes'] = (v3['cartes'] is List) ? v3['cartes'] : <Object>[];
}

/// Format 5 : résultats d'exercices et de simulateurs (formation). Rien n'est converti.
Map<String, dynamic> _de4Vers5(Map<String, dynamic> v4) => Map<String, dynamic>.from(v4)
  ..['schema'] = 5
  ..['resultats'] = (v4['resultats'] is List) ? v4['resultats'] : <Object>[];

/// Tous les textes saisis par l'utilisateur, quel que soit le format
/// (sert aux contrôles : aucun ne doit disparaître d'une migration).
List<String> textesSaisis(Map<String, dynamic> j) {
  final out = <String>[];
  void element(Object? e) {
    if (e is! Map) return;
    out.add('${e['t']}');
    if (e['x'] is Map) out.addAll((e['x'] as Map).values.map((v) => '$v'));
  }

  for (final a in (j['amenagements'] as List?) ?? const []) {
    if (a is! Map) continue;
    out.add('${a['nom']}');
    for (final r in (a['reperes'] as List?) ?? const []) {
      if (r is! Map) continue;
      out.add('${r['l']}');
      if (r['x'] is Map) out.addAll((r['x'] as Map).values.map((v) => '$v'));
    }
    for (final t in (a['taches'] as List?) ?? const []) {
      if (t is! Map) continue;
      out.add('${t['nom']}');
      for (final k in ['materiel', 'aPenser', 'deroule', 'notes']) {
        for (final e in (t[k] as List?) ?? const []) {
          element(e);
        }
      }
      for (final r in (t['rubriques'] as List?) ?? const []) {
        if (r is! Map) continue;
        for (final e in (r['elements'] as List?) ?? const []) {
          element(e);
        }
      }
      for (final p in (t['historique'] as List?) ?? const []) {
        if (p is Map && '${p['t']}'.isNotEmpty) out.add('${p['t']}');
      }
    }
  }
  for (final n in (j['aClasser'] as List?) ?? const []) {
    if (n is Map) {
      out.add('${n['t']}');
      if ('${n['r'] ?? ''}'.isNotEmpty) out.add('${n['r']}');
    }
  }
  for (final q in (j['questions'] as List?) ?? const []) {
    element(q);
  }
  for (final f in (j['fiches'] as List?) ?? const []) {
    if (f is Map) out.addAll(['${f['titre']}', '${f['contenu']}']);
  }
  for (final c in (j['cartes'] as List?) ?? const []) {
    if (c is Map) out.addAll(['${c['recto']}', '${c['verso']}']);
  }
  for (final m in (j['mesures'] as List?) ?? const []) {
    if (m is Map) out.addAll(['${m['p']}', '${m['l']}']);
  }
  for (final p in (j['photos'] as List?) ?? const []) {
    if (p is Map && p['l'] != null) out.add('${p['l']}');
  }
  for (final c in (j['contacts'] as List?) ?? const []) {
    if (c is Map) out.addAll(['${c['nom']}', '${c['tel']}', if (c['role'] != null) '${c['role']}', if (c['note'] != null) '${c['note']}']);
  }
  return out;
}
