// HydroPocket — modèle de données du carnet (format 3).
// Fichier sans dépendance à Flutter : il est testé seul, hors de l'appli.
//
// Une fiche (Tache) est faite de rubriques ; chaque rubrique a un type qui décide
// de son affichage. Les rubriques sont personnalisables et viennent d'un modèle.

int _compteurId = 0;
String nouvelId() => '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${(_compteurId++).toRadixString(36)}';

DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v) : null;
String _texte(Object? v) => v is String ? v : (v == null ? '' : '$v');
List<Map<String, dynamic>> _liste(Object? v) =>
    v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : <Map<String, dynamic>>[];

// ------------------------------------------------------------------ types de rubriques

class TypeRubrique {
  const TypeRubrique(this.id, this.nom, this.description);
  final String id;
  final String nom;
  final String description;
}

const kTypesRubriques = [
  TypeRubrique('cases', 'Liste à cocher', 'Matériel, préparation : cases réinitialisables'),
  TypeRubrique('liste', 'Points', 'Points d\u2019attention, à penser'),
  TypeRubrique('etapes', 'Étapes', 'Déroulé numéroté, dans l\u2019ordre'),
  TypeRubrique('notes', 'Notes datées', 'Ce que tu apprends, au fil des formations'),
  TypeRubrique('questions', 'Questions à poser', 'Questions en attente, puis leur réponse'),
  TypeRubrique('rex', 'Retours d\u2019expérience', 'Contexte, faits, enseignement'),
  TypeRubrique('references', 'Documents de référence', 'Titre et référence des documents officiels'),
];

TypeRubrique typeRubrique(String id) =>
    kTypesRubriques.firstWhere((t) => t.id == id, orElse: () => kTypesRubriques[1]);

// ------------------------------------------------------------------ éléments

/// Élément d'une rubrique. Selon le type :
///  cases/liste/etapes : texte (+ coche) ;
///  notes : texte + date ;
///  questions : texte = question, champs['reponse'], date = date de réponse ;
///  rex : texte = titre, date, champs contexte / faits / enseignement ;
///  references : texte = titre, champs ref / ou.
/// Les clés JSON (t, c, d, f) sont celles des anciennes lignes et notes : rien à convertir.
class Entree {
  Entree({required this.id, this.texte = '', this.coche = false, this.date, this.favori = false, this.cree, Map<String, String>? champs})
      : champs = champs ?? {};
  final String id;
  String texte;
  bool coche;
  DateTime? date;
  DateTime? cree;
  bool favori;
  final Map<String, String> champs;

  String get reponse => champs['reponse'] ?? '';
  bool get repondue => reponse.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        't': texte,
        'c': coche,
        'd': date?.toIso8601String(),
        'f': favori,
        if (cree != null) 'k': cree!.toIso8601String(),
        if (champs.isNotEmpty) 'x': champs,
      };

  static Entree fromJson(Map<String, dynamic> j) => Entree(
        id: _texte(j['id']).isEmpty ? nouvelId() : _texte(j['id']),
        texte: _texte(j['t']),
        coche: j['c'] == true,
        date: _date(j['d']),
        favori: j['f'] == true,
        cree: _date(j['k']),
        champs: j['x'] is Map ? (j['x'] as Map).map((k, v) => MapEntry('$k', _texte(v))) : null,
      );

  Entree copie() => Entree(id: nouvelId(), texte: texte, coche: false, date: date, champs: {...champs});
}

class Rubrique {
  Rubrique(this.id, this.titre, this.type);
  final String id;
  String titre;
  final String type;
  final List<Entree> elements = [];

  Map<String, dynamic> toJson() =>
      {'id': id, 'titre': titre, 'type': type, 'elements': elements.map((e) => e.toJson()).toList()};

  static Rubrique fromJson(Map<String, dynamic> j) {
    final r = Rubrique(_texte(j['id']), _texte(j['titre']), _texte(j['type']));
    r.elements.addAll(_liste(j['elements']).map(Entree.fromJson));
    return r;
  }
}

/// Une réalisation de la tâche, avec un commentaire facultatif.
class Passage {
  Passage(this.date, [this.commentaire = '']);
  DateTime date;
  String commentaire;
  Map<String, dynamic> toJson() => {'d': date.toIso8601String(), 't': commentaire};
  static Passage fromJson(Map<String, dynamic> j) => Passage(_date(j['d']) ?? DateTime(2000), _texte(j['t']));
}

class Tache {
  Tache(this.id, this.nom, {this.favori = false, this.modele});
  final String id;
  String nom;
  bool favori;
  String? modele;
  int? periodiciteJours;
  final List<Passage> historique = [];
  final List<Rubrique> rubriques = [];

  DateTime? get derniere {
    if (historique.isEmpty) return null;
    return historique.map((p) => p.date).reduce((a, b) => a.isAfter(b) ? a : b);
  }

  DateTime? get prochaine {
    final d = derniere;
    final p = periodiciteJours;
    if (d == null || p == null || p <= 0) return null;
    return d.add(Duration(days: p));
  }

  Iterable<Entree> elementsDeType(String type) => rubriques.where((r) => r.type == type).expand((r) => r.elements);
  Iterable<Entree> get notes => elementsDeType('notes');
  Iterable<Entree> get questionsEnAttente => elementsDeType('questions').where((e) => !e.repondue);

  /// Rubrique du type demandé ; créée à la fin si elle n'existe pas.
  Rubrique rubriqueDeType(String type, {required String titreSiNouvelle}) {
    for (final r in rubriques) {
      if (r.type == type) return r;
    }
    final r = Rubrique(nouvelId(), titreSiNouvelle, type);
    rubriques.add(r);
    return r;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'favori': favori,
        'modele': modele,
        'periodicite': periodiciteJours,
        'historique': historique.map((p) => p.toJson()).toList(),
        'rubriques': rubriques.map((r) => r.toJson()).toList(),
      };

  static Tache fromJson(Map<String, dynamic> j) {
    final t = Tache(_texte(j['id']), _texte(j['nom']), favori: j['favori'] == true, modele: j['modele'] as String?);
    t.periodiciteJours = j['periodicite'] is int ? j['periodicite'] as int : null;
    t.historique.addAll(_liste(j['historique']).map(Passage.fromJson));
    t.rubriques.addAll(_liste(j['rubriques']).map(Rubrique.fromJson));
    return t;
  }
}

/// Catégories de repères d'un aménagement (données saisies par l'utilisateur, gardées sur l'appareil).
const kCategoriesReperes = {'cote': 'Cotes', 'qr': 'Débits réservés', 'codeur': 'Codeurs', 'info': 'Autres repères'};

/// Valeur de référence propre à un aménagement : cote, débit réservé, codeur, autre.
class RepereSite {
  RepereSite({required this.id, required this.categorie, this.libelle = '', Map<String, String>? champs, this.source = ''})
      : champs = champs ?? {};
  final String id;
  String categorie; // cote | qr | codeur | info
  String libelle;
  final Map<String, String> champs;
  /// Document d'origine et sa date, pour savoir d'où vient la valeur.
  String source;

  String champ(String c) => champs[c] ?? '';

  Map<String, dynamic> toJson() => {'id': id, 'c': categorie, 'l': libelle, if (champs.isNotEmpty) 'x': champs, if (source.isNotEmpty) 's': source};
  static RepereSite fromJson(Map<String, dynamic> j) => RepereSite(
        id: _texte(j['id']).isEmpty ? nouvelId() : _texte(j['id']),
        categorie: _texte(j['c']).isEmpty ? 'info' : _texte(j['c']),
        libelle: _texte(j['l']),
        champs: j['x'] is Map ? {for (final e in (j['x'] as Map).entries) '${e.key}': _texte(e.value)} : null,
        source: _texte(j['s']),
      );

  /// Débit réservé en vigueur à une date (période jj/mm → jj/mm, éventuellement à cheval sur l'année).
  /// Sans période : en vigueur toute l'année.
  bool enVigueur(DateTime jour) {
    if (categorie != 'qr') return false;
    final du = _jourMois(champ('du')), au = _jourMois(champ('au'));
    if (du == null || au == null) return true;
    final x = jour.month * 100 + jour.day;
    return du <= au ? (x >= du && x <= au) : (x >= du || x <= au);
  }

  static int? _jourMois(String t) {
    final m = RegExp(r'^\s*(\d{1,2})\s*/\s*(\d{1,2})\s*$').firstMatch(t);
    if (m == null) return null;
    final j = int.parse(m[1]!), mo = int.parse(m[2]!);
    if (j < 1 || j > 31 || mo < 1 || mo > 12) return null;
    return mo * 100 + j;
  }
}

class Amenagement {
  Amenagement(this.id, this.nom);
  final String id;
  String nom;
  final List<Tache> taches = [];
  final List<RepereSite> reperes = [];

  /// Position GPS (degrés décimaux, WGS 84), gardée sur l'appareil seulement.
  Position? position;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'taches': taches.map((t) => t.toJson()).toList(),
        if (reperes.isNotEmpty) 'reperes': reperes.map((r) => r.toJson()).toList(),
        if (position != null) 'position': position!.toJson(),
      };

  static Amenagement fromJson(Map<String, dynamic> j) {
    final a = Amenagement(_texte(j['id']), _texte(j['nom']));
    a.taches.addAll(_liste(j['taches']).map(Tache.fromJson));
    a.reperes.addAll(_liste(j['reperes']).map(RepereSite.fromJson));
    a.position = Position.fromJson(j['position']);
    return a;
  }

  List<RepereSite> reperesDe(String categorie) => reperes.where((r) => r.categorie == categorie).toList();
}

/// Contact du répertoire (collègue, astreinte, entreprise…), gardé sur l'appareil seulement.
class Contact {
  Contact({required this.id, this.nom = '', this.role = '', this.telephone = '', this.note = '', List<String>? amenagements})
      : amenagements = amenagements ?? [];
  final String id;
  String nom;
  String role;
  String telephone;
  String note;

  /// Identifiants des aménagements auxquels le contact est rattaché.
  final List<String> amenagements;

  /// Numéro pour un lien tel: ou sms: (chiffres et + seulement).
  String get numero => telephone.replaceAll(RegExp(r'[^0-9+]'), '');

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        if (role.isNotEmpty) 'role': role,
        'tel': telephone,
        if (note.isNotEmpty) 'note': note,
        if (amenagements.isNotEmpty) 'am': amenagements,
      };

  static Contact fromJson(Map<String, dynamic> j) => Contact(
        id: _texte(j['id']),
        nom: _texte(j['nom']),
        role: _texte(j['role']),
        telephone: _texte(j['tel']),
        note: _texte(j['note']),
        amenagements: (j['am'] is List) ? (j['am'] as List).map(_texte).toList() : null,
      );
}

/// Photo d'un aménagement (l'image est dans la base de photos de l'appareil, pas ici).
class PhotoSite {
  PhotoSite({required this.id, required this.amenagement, required this.date, this.legende = '', this.tache});
  final String id;
  final String amenagement;
  final DateTime date;
  String legende;

  /// Fiche du carnet liée (activité au cours de laquelle la photo a été prise), facultative.
  String? tache;

  Map<String, dynamic> toJson() => {
        'id': id,
        'am': amenagement,
        'd': date.toIso8601String(),
        if (legende.isNotEmpty) 'l': legende,
        if (tache != null) 'tache': tache,
      };

  static PhotoSite fromJson(Map<String, dynamic> j) => PhotoSite(
        id: _texte(j['id']),
        amenagement: _texte(j['am']),
        date: _date(j['d']) ?? DateTime(2000),
        legende: _texte(j['l']),
        tache: j['tache'] as String?,
      );
}

/// Mesure de débit de fuite par prélèvement chronométré (volume recueilli ÷ durée).
class MesureFuite {
  MesureFuite({required this.id, required this.amenagement, required this.point, required this.date, required this.litres, required this.secondes});
  final String id;
  final String amenagement;
  String point;
  final DateTime date;
  final double litres;
  final double secondes;

  double get litresParMinute => secondes > 0 ? litres / secondes * 60 : double.nan;

  Map<String, dynamic> toJson() => {'id': id, 'am': amenagement, 'p': point, 'd': date.toIso8601String(), 'l': litres, 's': secondes};
  static MesureFuite fromJson(Map<String, dynamic> j) => MesureFuite(
        id: _texte(j['id']),
        amenagement: _texte(j['am']),
        point: _texte(j['p']),
        date: _date(j['d']) ?? DateTime(2000),
        litres: (j['l'] as num?)?.toDouble() ?? 0,
        secondes: (j['s'] as num?)?.toDouble() ?? 0,
      );
}

/// Position GPS d'un aménagement.
class Position {
  const Position(this.lat, this.lon);
  final double lat;
  final double lon;

  static bool valide(double lat, double lon) => lat.isFinite && lon.isFinite && lat.abs() <= 90 && lon.abs() <= 180 && !(lat == 0 && lon == 0);

  Map<String, dynamic> toJson() => {'lat': lat, 'lon': lon};

  static Position? fromJson(Object? j) {
    if (j is! Map) return null;
    final lat = (j['lat'] as num?)?.toDouble(), lon = (j['lon'] as num?)?.toDouble();
    return lat != null && lon != null && valide(lat, lon) ? Position(lat, lon) : null;
  }

  String get texte => '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}';

  /// Itinéraire dans Waze (lien universel : ouvre l'appli si elle est installée).
  String get lienWaze => 'https://waze.com/ul?ll=${lat.toStringAsFixed(6)},${lon.toStringAsFixed(6)}&navigate=yes';
  String get lienPlans => 'https://maps.apple.com/?daddr=${lat.toStringAsFixed(6)},${lon.toStringAsFixed(6)}&dirflg=d';
  String get lienGoogle => 'https://www.google.com/maps/dir/?api=1&destination=${lat.toStringAsFixed(6)},${lon.toStringAsFixed(6)}';

  /// Lit des coordonnées collées : « 45.12345, 2.34567 », « 45,12345 2,34567 »,
  /// ou un lien Google Maps, Plans ou Waze qui contient les coordonnées.
  static Position? lire(String brut) {
    var t = brut.trim();
    try {
      t = Uri.decodeFull(t);
    } catch (_) {}
    t = t.replaceAll('\u00a0', ' ');
    if (t.isEmpty) return null;
    // Liens : @lat,lon  ll=lat,lon  q=lat,lon  daddr=lat,lon  destination=lat,lon
    final lien = RegExp(r'(?:@|[?&](?:ll|q|daddr|destination|query|center)=)(-?\d{1,3}\.\d+)\s*,\s*(-?\d{1,3}\.\d+)').firstMatch(t);
    if (lien != null) return _de(lien.group(1)!, lien.group(2)!);
    // Points décimaux : deux nombres séparés par une virgule, un point-virgule ou des espaces.
    final points = RegExp(r'(-?\d{1,3}\.\d+)\s*[,;\s]\s*(-?\d{1,3}\.\d+)').firstMatch(t);
    if (points != null) return _de(points.group(1)!, points.group(2)!);
    // Virgules décimales à la française : « 45,12345 2,34567 » ou « 45,12345 ; 2,34567 ».
    final fr = RegExp(r'(-?\d{1,3},\d+)\s*(?:;|\s)\s*(-?\d{1,3},\d+)').firstMatch(t);
    if (fr != null) return _de(fr.group(1)!.replaceAll(',', '.'), fr.group(2)!.replaceAll(',', '.'));
    return null;
  }

  static Position? _de(String a, String b) {
    final lat = double.tryParse(a), lon = double.tryParse(b);
    return lat != null && lon != null && valide(lat, lon) ? Position(lat, lon) : null;
  }
}

/// Import de repères (fichier « hydropocket-reperes ») : ajoute sans rien remplacer.
/// Rapproche les aménagements par leur nom (sans tenir compte des accents ni de la casse),
/// crée ceux qui manquent, ignore les repères déjà présents à l'identique.
({int amenagementsCrees, int reperesAjoutes, int doublons}) importerReperes(Donnees d, Map<String, dynamic> j) {
  if (j['format'] != 'hydropocket-reperes') throw const FormatException('Ce fichier n\u2019est pas un fichier de repères HydroPocket.');
  String cle(String s) => s.toLowerCase().replaceAll(RegExp(r'[àâä]'), 'a').replaceAll(RegExp(r'[éèêë]'), 'e').replaceAll(RegExp(r'[îï]'), 'i')
      .replaceAll(RegExp(r'[ôö]'), 'o').replaceAll(RegExp(r'[ùûü]'), 'u').replaceAll('ç', 'c').replaceAll(RegExp(r'[^a-z0-9]'), '');
  String empreinte(RepereSite r) => '${r.categorie}|${cle(r.libelle)}|${(r.champs.entries.toList()..sort((a, b) => a.key.compareTo(b.key))).map((e) => '${e.key}=${e.value}').join(';')}';
  var crees = 0, ajoutes = 0, doublons = 0;
  for (final ja in _liste(j['amenagements'])) {
    final nom = _texte(ja['nom']).trim();
    if (nom.isEmpty) continue;
    var a = d.amenagements.where((x) => cle(x.nom) == cle(nom)).firstOrNull;
    if (a == null) {
      a = Amenagement(nouvelId(), nom);
      d.amenagements.add(a);
      crees++;
    }
    if (a.position == null) {
      a.position = Position.fromJson(ja['position']);
    }
    final existants = a.reperes.map(empreinte).toSet();
    for (final jr in _liste(ja['reperes'])) {
      final r = RepereSite.fromJson({...jr, 'id': nouvelId()});
      if (existants.add(empreinte(r))) {
        a.reperes.add(r);
        ajoutes++;
      } else {
        doublons++;
      }
    }
  }
  return (amenagementsCrees: crees, reperesAjoutes: ajoutes, doublons: doublons);
}

/// Note ou question prise au vol, pas encore rangée (« À classer »).
class NoteRapide {
  NoteRapide(this.id, this.date, this.texte, {this.question = false, this.reponse = ''});
  final String id;
  final DateTime date;
  String texte;
  bool question;
  String reponse;
  Map<String, dynamic> toJson() =>
      {'id': id, 'd': date.toIso8601String(), 't': texte, if (question) 'q': true, if (reponse.isNotEmpty) 'r': reponse};
  static NoteRapide fromJson(Map<String, dynamic> j) => NoteRapide(_texte(j['id']), _date(j['d']) ?? DateTime(2000), _texte(j['t']),
      question: j['q'] == true, reponse: _texte(j['r']));
}

// ------------------------------------------------------------------ modèles de fiches

class RubriqueModele {
  RubriqueModele(this.titre, this.type, [List<String>? elements]) : elements = elements ?? [];
  String titre;
  final String type;
  final List<String> elements;
  Map<String, dynamic> toJson() => {'titre': titre, 'type': type, if (elements.isNotEmpty) 'elements': elements};
  static RubriqueModele fromJson(Map<String, dynamic> j) => RubriqueModele(
      _texte(j['titre']), _texte(j['type']), (j['elements'] is List) ? (j['elements'] as List).map(_texte).toList() : null);
}

class Modele {
  Modele(this.id, this.nom);
  final String id;
  String nom;
  final List<RubriqueModele> rubriques = [];

  Map<String, dynamic> toJson() => {'id': id, 'nom': nom, 'rubriques': rubriques.map((r) => r.toJson()).toList()};
  static Modele fromJson(Map<String, dynamic> j) {
    final m = Modele(_texte(j['id']), _texte(j['nom']));
    m.rubriques.addAll(_liste(j['rubriques']).map(RubriqueModele.fromJson));
    return m;
  }

  /// Nouvelle fiche à partir du modèle.
  Tache creerFiche(String nom) {
    final t = Tache(nouvelId(), nom, modele: id);
    for (final rm in rubriques) {
      final r = Rubrique(nouvelId(), rm.titre, rm.type);
      r.elements.addAll(rm.elements.map((e) => Entree(id: nouvelId(), texte: e)));
      t.rubriques.add(r);
    }
    return t;
  }

  /// Modèle à partir d'une fiche : structure et listes (pas les notes ni les questions).
  static Modele depuisFiche(Tache t, String nom) {
    final m = Modele(nouvelId(), nom);
    for (final r in t.rubriques) {
      final garder = const ['cases', 'liste', 'etapes'].contains(r.type);
      m.rubriques.add(RubriqueModele(r.titre, r.type, garder ? r.elements.map((e) => e.texte).toList() : null));
    }
    return m;
  }
}

/// Modèles fournis au départ ; entièrement modifiables ensuite.
List<Modele> modelesParDefaut() {
  Modele m(String id, String nom, List<(String, String)> rs) {
    final x = Modele(id, nom);
    x.rubriques.addAll(rs.map((r) => RubriqueModele(r.$1, r.$2)));
    return x;
  }

  return [
    m('m-auscultation', 'Auscultation', [
      ('Matériel à prendre', 'cases'),
      ('À penser', 'liste'),
      ('Déroulé', 'etapes'),
      ('Notes de formation', 'notes'),
      ('Questions à poser', 'questions'),
      ('Documents de référence', 'references'),
    ]),
    m('m-ronde', 'Ronde', [
      ('Matériel à prendre', 'cases'),
      ('Parcours', 'etapes'),
      ('Points d\u2019attention', 'liste'),
      ('Notes', 'notes'),
      ('Questions à poser', 'questions'),
    ]),
    m('m-essai', 'Essai périodique', [
      ('Préparation', 'cases'),
      ('À penser', 'liste'),
      ('Déroulé', 'etapes'),
      ('Documents de référence', 'references'),
      ('Notes', 'notes'),
      ('Retours d\u2019expérience', 'rex'),
    ]),
    m('m-formation', 'Formation', [
      ('Ce que j\u2019ai appris', 'notes'),
      ('Points clés', 'liste'),
      ('Questions à poser', 'questions'),
      ('Documents de référence', 'references'),
    ]),
    m('m-rex', 'Retour d\u2019expérience', [
      ('Retours d\u2019expérience', 'rex'),
      ('Documents de référence', 'references'),
      ('Notes', 'notes'),
    ]),
    m('m-intervention', 'Préparation d\u2019intervention', [
      ('Matériel à prendre', 'cases'),
      ('Points d\u2019attention', 'liste'),
      ('Documents à consulter', 'references'),
      ('Questions à poser', 'questions'),
      ('Notes', 'notes'),
    ]),
    m('m-equipement', 'Découverte d\u2019un équipement', [
      ('Rôle et principe', 'liste'),
      ('Caractéristiques', 'liste'),
      ('Notes', 'notes'),
      ('Questions à poser', 'questions'),
      ('Documents de référence', 'references'),
    ]),
  ];
}

// ------------------------------------------------------------------ savoir personnel et révision

const kDomaines = [
  'Électrotechnique',
  'Hydraulique',
  'Mécanique',
  'Auxiliaires',
  'Protections électriques',
  'Régulation et réseau',
  'Instrumentation',
  'Automatismes',
  'Barrages et auscultation',
  'Lecture de schémas',
  'Autre',
];

/// Lien vers l'origine d'une fiche ou d'une carte (aucune copie : on garde l'identifiant).
/// type : entree (note, question, REX… d'une fiche du carnet), question (question libre), fiche.
class Lien {
  const Lien(this.type, this.id);
  final String type;
  final String id;
  Map<String, dynamic> toJson() => {'type': type, 'id': id};
  static Lien? fromJson(Object? j) =>
      j is Map && j['type'] is String && j['id'] is String ? Lien(j['type'] as String, j['id'] as String) : null;
}

/// Fiche de connaissance. Origine « personnelle » (écrite par moi) ou « pedagogique »
/// (contenu fourni avec l'appli, vérifié). Les deux ne se confondent jamais.
class FicheSavoir {
  FicheSavoir({required this.id, required this.titre, this.domaine = 'Autre', this.contenu = '', this.origine = 'personnelle', DateTime? cree, DateTime? modifie})
      : cree = cree ?? DateTime.now(),
        modifie = modifie ?? cree ?? DateTime.now();
  final String id;
  String titre;
  String domaine;
  String contenu;
  final String origine;
  final DateTime cree;
  DateTime modifie;
  final List<Lien> sources = [];

  bool get personnelle => origine != 'pedagogique';

  Map<String, dynamic> toJson() => {
        'id': id,
        'titre': titre,
        'domaine': domaine,
        'contenu': contenu,
        'origine': origine,
        'cree': cree.toIso8601String(),
        'modifie': modifie.toIso8601String(),
        'sources': sources.map((l) => l.toJson()).toList(),
      };

  static FicheSavoir fromJson(Map<String, dynamic> j) {
    final f = FicheSavoir(
      id: _texte(j['id']),
      titre: _texte(j['titre']),
      domaine: _texte(j['domaine']).isEmpty ? 'Autre' : _texte(j['domaine']),
      contenu: _texte(j['contenu']),
      origine: _texte(j['origine']).isEmpty ? 'personnelle' : _texte(j['origine']),
      cree: _date(j['cree']),
      modifie: _date(j['modifie']),
    );
    for (final l in (j['sources'] as List?) ?? const []) {
      final x = Lien.fromJson(l);
      if (x != null) f.sources.add(x);
    }
    return f;
  }
}

/// Note donnée en révision : 0 à revoir, 1 difficile, 2 bien, 3 facile.
enum NoteRevision { aRevoir, difficile, bien, facile }

/// Carte de révision espacée (algorithme dérivé de SM-2, simplifié).
class CarteRevision {
  CarteRevision({required this.id, required this.recto, required this.verso, this.ficheId, this.source, DateTime? cree, DateTime? echeance})
      : cree = cree ?? DateTime.now(),
        echeance = echeance ?? cree ?? DateTime.now();
  final String id;
  String recto;
  String verso;
  String? ficheId;
  Lien? source;
  final DateTime cree;
  DateTime echeance;
  double intervalle = 0; // jours
  double facilite = 2.5;
  int repetitions = 0;
  int revues = 0;
  int oublis = 0;
  DateTime? derniere;

  bool aRevoir(DateTime maintenant) => !echeance.isAfter(maintenant);
  bool get maitrisee => intervalle >= 21;

  static DateTime _jour(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Intervalle (en jours) que donnerait chaque note, pour l'afficher sur les boutons.
  /// Intervalle (en jours) que donnerait chaque note. Il dépend de l'historique de la carte :
  /// l'intervalle déjà atteint et la facilité, qui baisse à chaque difficulté ou oubli.
  double intervalleSi(NoteRevision n) {
    if (repetitions == 0) {
      return switch (n) {
        NoteRevision.aRevoir => 0,
        NoteRevision.difficile => 1,
        NoteRevision.bien => 2,
        NoteRevision.facile => 4,
      };
    }
    final base = intervalle < 1 ? 1.0 : intervalle;
    final v = switch (n) {
      NoteRevision.aRevoir => 0.0,
      NoteRevision.difficile => (base * 1.2 < base + 1) ? base + 1 : base * 1.2,
      NoteRevision.bien => base * facilite,
      NoteRevision.facile => base * facilite * 1.3,
    };
    return v.clamp(0, 36500).toDouble();
  }

  void noter(NoteRevision n, DateTime maintenant) {
    final suivant = intervalleSi(n);
    revues++;
    derniere = maintenant;
    switch (n) {
      case NoteRevision.aRevoir:
        oublis++;
        repetitions = 0;
        facilite = (facilite - 0.2).clamp(1.3, 3.0);
        intervalle = 0;
        echeance = maintenant; // revue de nouveau aujourd'hui
        return;
      case NoteRevision.difficile:
        facilite = (facilite - 0.15).clamp(1.3, 3.0);
      case NoteRevision.bien:
        break;
      case NoteRevision.facile:
        facilite = (facilite + 0.15).clamp(1.3, 3.0);
    }
    repetitions++;
    intervalle = suivant;
    echeance = _jour(maintenant).add(Duration(days: suivant.round()));
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'recto': recto,
        'verso': verso,
        'ficheId': ficheId,
        'source': source?.toJson(),
        'cree': cree.toIso8601String(),
        'echeance': echeance.toIso8601String(),
        'intervalle': intervalle,
        'facilite': facilite,
        'repetitions': repetitions,
        'revues': revues,
        'oublis': oublis,
        'derniere': derniere?.toIso8601String(),
      };

  static CarteRevision fromJson(Map<String, dynamic> j) {
    final c = CarteRevision(
      id: _texte(j['id']),
      recto: _texte(j['recto']),
      verso: _texte(j['verso']),
      ficheId: j['ficheId'] as String?,
      source: Lien.fromJson(j['source']),
      cree: _date(j['cree']),
      echeance: _date(j['echeance']),
    );
    c.intervalle = (j['intervalle'] as num?)?.toDouble() ?? 0;
    c.facilite = (j['facilite'] as num?)?.toDouble() ?? 2.5;
    c.repetitions = (j['repetitions'] as num?)?.toInt() ?? 0;
    c.revues = (j['revues'] as num?)?.toInt() ?? 0;
    c.oublis = (j['oublis'] as num?)?.toInt() ?? 0;
    c.derniere = _date(j['derniere']);
    return c;
  }
}

/// Mon regard sur une fiche pédagogique : validation personnelle et correction éventuelle.
/// Progression personnelle sur une fiche, indépendante de son statut technique.
enum Progression { nonLue, lue, comprise, memorisee }

const kProgressions = ['Non lue', 'Lue', 'Comprise', 'Mémorisée'];

class SuiviEncyclo {
  SuiviEncyclo({this.validee, this.correction = '', this.progression = Progression.nonLue, this.favori = false, this.epinglee = false, this.annotation = '', this.modifie});
  DateTime? validee;
  /// Erreur ou précision signalée : la fiche passe « à réviser » tant qu'elle est renseignée.
  String correction;
  Progression progression;
  bool favori;
  bool epinglee;
  /// Annotation personnelle (ce qui est propre à mon site, dans la limite de ce que j'ai le droit de conserver).
  String annotation;
  DateTime? modifie;
  Map<String, dynamic> toJson() => {
        'validee': validee?.toIso8601String(),
        'correction': correction,
        if (progression != Progression.nonLue) 'progression': progression.name,
        if (favori) 'favori': true,
        if (epinglee) 'epinglee': true,
        if (annotation.isNotEmpty) 'annotation': annotation,
        if (modifie != null) 'modifie': modifie!.toIso8601String(),
      };
  static SuiviEncyclo fromJson(Map<String, dynamic> j) => SuiviEncyclo(
        validee: _date(j['validee']),
        correction: _texte(j['correction']),
        progression: Progression.values.where((p) => p.name == j['progression']).firstOrNull ?? Progression.nonLue,
        favori: j['favori'] == true,
        epinglee: j['epinglee'] == true,
        annotation: _texte(j['annotation']),
        modifie: _date(j['modifie']),
      );
}

/// Où se trouve une entrée du carnet.
class Emplacement {
  Emplacement(this.amenagement, this.tache, this.rubrique, this.entree);
  final Amenagement amenagement;
  final Tache tache;
  final Rubrique rubrique;
  final Entree entree;
}

// ------------------------------------------------------------------ corbeille, réglages

/// Élément supprimé, conservé 30 jours pour pouvoir le récupérer.
class ElementCorbeille {
  ElementCorbeille({
    required this.id,
    required this.type,
    required this.supprimeLe,
    required this.libelle,
    required this.contenu,
    this.amenagementId,
    this.tacheId,
    this.rubriqueId,
  });
  final String id;
  final String type; // amenagement | tache | rubrique | element | note | noteRapide | modele | passage
  final DateTime supprimeLe;
  final String libelle;
  final Map<String, dynamic> contenu;
  final String? amenagementId;
  final String? tacheId;
  final String? rubriqueId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'supprimeLe': supprimeLe.toIso8601String(),
        'libelle': libelle,
        'contenu': contenu,
        'amenagementId': amenagementId,
        'tacheId': tacheId,
        if (rubriqueId != null) 'rubriqueId': rubriqueId,
      };

  static ElementCorbeille fromJson(Map<String, dynamic> j) => ElementCorbeille(
        id: _texte(j['id']),
        type: _texte(j['type']),
        supprimeLe: _date(j['supprimeLe']) ?? DateTime.now(),
        libelle: _texte(j['libelle']),
        contenu: j['contenu'] is Map ? Map<String, dynamic>.from(j['contenu'] as Map) : <String, dynamic>{},
        amenagementId: j['amenagementId'] as String?,
        tacheId: j['tacheId'] as String?,
        rubriqueId: j['rubriqueId'] as String?,
      );
}

const kRaccourcisParDefaut = ['action:noteRapide', 'outil:boucle420', 'outil:pressions', 'outil:puissances'];

/// Résultat d'un exercice ou d'un scénario de simulateur (niveau « appliqué »).
class ResultatExercice {
  ResultatExercice({required this.exercice, required this.date, required this.score});
  final String exercice;
  final DateTime date;
  /// Entre 0 et 1.
  final double score;
  bool get reussi => score >= 0.8;
  Map<String, dynamic> toJson() => {'e': exercice, 'd': date.toIso8601String(), 's': score};
  static ResultatExercice fromJson(Map<String, dynamic> j) =>
      ResultatExercice(exercice: _texte(j['e']), date: _date(j['d']) ?? DateTime(2026), score: (j['s'] as num?)?.toDouble() ?? 0);
}

class Reglages {
  List<String> raccourcis = [...kRaccourcisParDefaut];
  /// Afficher les fiches encore en développement (avec leur bandeau).
  bool afficherDev = true;
  DateTime? derniereExport;
  DateTime? rappelReporte;
  bool photosAverties = false;

  Map<String, dynamic> toJson() => {
        'raccourcis': raccourcis,
        if (photosAverties) 'photosAverties': true,
        'derniereExport': derniereExport?.toIso8601String(),
        'rappelReporte': rappelReporte?.toIso8601String(),
        if (!afficherDev) 'afficherDev': false,
      };

  static Reglages fromJson(Map<String, dynamic> j) {
    final r = Reglages();
    if (j['raccourcis'] is List) r.raccourcis = (j['raccourcis'] as List).whereType<String>().toList();
    r.derniereExport = _date(j['derniereExport']);
    r.rappelReporte = _date(j['rappelReporte']);
    r.afficherDev = j['afficherDev'] != false;
    r.photosAverties = j['photosAverties'] == true;
    return r;
  }
}

/// Toutes les données personnelles de l'appli.
class Donnees {
  final List<Amenagement> amenagements = [];
  final List<NoteRapide> aClasser = [];
  final List<Modele> modeles = [];
  final List<Entree> questions = []; // questions libres, sans fiche
  final List<FicheSavoir> fiches = [];
  final List<CarteRevision> cartes = [];
  final Map<String, SuiviEncyclo> encyclo = {};
  final List<ResultatExercice> resultats = [];
  final List<Contact> contacts = [];
  final List<PhotoSite> photos = [];
  final List<MesureFuite> mesures = [];
  final List<ElementCorbeille> corbeille = [];
  Reglages reglages = Reglages();

  bool get estVide => amenagements.isEmpty && aClasser.isEmpty && questions.isEmpty && fiches.isEmpty && cartes.isEmpty;

  Map<String, dynamic> toJson() => {
        'schema': 7,
        'amenagements': amenagements.map((a) => a.toJson()).toList(),
        'aClasser': aClasser.map((n) => n.toJson()).toList(),
        'modeles': modeles.map((m) => m.toJson()).toList(),
        'questions': questions.map((q) => q.toJson()).toList(),
        'fiches': fiches.map((f) => f.toJson()).toList(),
        'cartes': cartes.map((c) => c.toJson()).toList(),
        'encyclo': encyclo.map((k, v) => MapEntry(k, v.toJson())),
        'corbeille': corbeille.map((c) => c.toJson()).toList(),
        'reglages': reglages.toJson(),
        'resultats': resultats.map((r) => r.toJson()).toList(),
        'contacts': contacts.map((c) => c.toJson()).toList(),
        'photos': photos.map((p) => p.toJson()).toList(),
        'mesures': mesures.map((m) => m.toJson()).toList(),
      };

  /// Attend des données déjà au format actuel (voir migration.dart).
  static Donnees fromJson(Map<String, dynamic> j) {
    final d = Donnees();
    d.amenagements.addAll(_liste(j['amenagements']).map(Amenagement.fromJson));
    d.aClasser.addAll(_liste(j['aClasser']).map(NoteRapide.fromJson));
    d.modeles.addAll(_liste(j['modeles']).map(Modele.fromJson));
    d.questions.addAll(_liste(j['questions']).map(Entree.fromJson));
    d.fiches.addAll(_liste(j['fiches']).map(FicheSavoir.fromJson));
    d.cartes.addAll(_liste(j['cartes']).map(CarteRevision.fromJson));
    if (j['encyclo'] is Map) {
      (j['encyclo'] as Map).forEach((k, v) {
        if (v is Map) d.encyclo['$k'] = SuiviEncyclo.fromJson(Map<String, dynamic>.from(v));
      });
    }
    d.corbeille.addAll(_liste(j['corbeille']).map(ElementCorbeille.fromJson));
    d.resultats.addAll(_liste(j['resultats']).map(ResultatExercice.fromJson));
    d.contacts.addAll(_liste(j['contacts']).map(Contact.fromJson));
    d.photos.addAll(_liste(j['photos']).map(PhotoSite.fromJson));
    d.mesures.addAll(_liste(j['mesures']).map(MesureFuite.fromJson));
    if (j['reglages'] is Map) d.reglages = Reglages.fromJson(Map<String, dynamic>.from(j['reglages'] as Map));
    return d;
  }

  // ---------------------------------------------------------------- parcours

  /// Photos d'un aménagement, les plus récentes d'abord.
  List<PhotoSite> photosDe(Amenagement a) => photos.where((p) => p.amenagement == a.id).toList()..sort((x, y) => y.date.compareTo(x.date));

  /// Mesures de fuite d'un point, les plus récentes d'abord.
  List<MesureFuite> mesuresDe(String amenagement, String point) =>
      mesures.where((m) => m.amenagement == amenagement && m.point.trim().toLowerCase() == point.trim().toLowerCase()).toList()
        ..sort((x, y) => y.date.compareTo(x.date));

  List<Contact> contactsDe(Amenagement a) => contacts.where((c) => c.amenagements.contains(a.id)).toList();

  Iterable<(Amenagement, Tache)> get toutesTaches sync* {
    for (final a in amenagements) {
      for (final t in a.taches) {
        yield (a, t);
      }
    }
  }

  int get nbTaches => amenagements.fold(0, (s, a) => s + a.taches.length);
  int get nbNotes => toutesTaches.fold(0, (s, x) => s + x.$2.notes.length) + aClasser.where((n) => !n.question).length;
  int get nbQuestionsEnAttente =>
      toutesTaches.fold(0, (s, x) => s + x.$2.questionsEnAttente.length) + questions.where((q) => !q.repondue).length;

  // ---------------------------------------------------------------- liens

  Emplacement? emplacement(String entreeId) {
    for (final (a, t) in toutesTaches) {
      for (final r in t.rubriques) {
        for (final e in r.elements) {
          if (e.id == entreeId) return Emplacement(a, t, r, e);
        }
      }
    }
    return null;
  }

  Entree? questionLibre(String id) => questions.where((q) => q.id == id).firstOrNull;
  FicheSavoir? ficheParId(String? id) => id == null ? null : fiches.where((f) => f.id == id).firstOrNull;

  /// Texte de l'origine d'un lien, ou null si elle a disparu.
  Entree? entreeDe(Lien l) => switch (l.type) {
        'entree' => emplacement(l.id)?.entree,
        'question' => questionLibre(l.id),
        _ => null,
      };

  List<FicheSavoir> fichesIssuesDe(String id) => fiches.where((f) => f.sources.any((l) => l.id == id)).toList();
  List<CarteRevision> cartesIssuesDe(String id) => cartes.where((c) => c.source?.id == id || c.ficheId == id).toList();

  /// Cartes créées depuis une fiche de l'encyclopédie (source « encyclo », id « fiche#n »).
  List<CarteRevision> cartesEncyclo(String ficheId) =>
      cartes.where((c) => c.source?.type == 'encyclo' && c.source!.id.split('#').first == ficheId).toList();
  List<FicheSavoir> fichesPersoLieesA(String encycloId) =>
      fiches.where((f) => f.sources.any((l) => l.type == 'encyclo' && l.id == encycloId)).toList();

  Tache? tacheParId(String id) {
    for (final (_, t) in toutesTaches) {
      if (t.id == id) return t;
    }
    return null;
  }

  Amenagement? amenagementDe(Tache t) {
    for (final a in amenagements) {
      if (a.taches.contains(t)) return a;
    }
    return null;
  }

  Modele? modeleParId(String? id) => id == null ? null : modeles.where((m) => m.id == id).firstOrNull;
}
