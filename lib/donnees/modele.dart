// HydroPocket — modèle de données du carnet (format 2).
// Fichier sans dépendance à Flutter : il est testé seul, hors de l'appli.

String nouvelId() => DateTime.now().microsecondsSinceEpoch.toRadixString(36);

DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v) : null;
String _texte(Object? v) => v is String ? v : (v == null ? '' : '$v');
List<Map<String, dynamic>> _liste(Object? v) =>
    v is List ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : <Map<String, dynamic>>[];

/// Ligne de liste : matériel, point à penser, étape du déroulé.
class Item {
  Item(this.texte, {this.coche = false});
  String texte;
  bool coche;
  Map<String, dynamic> toJson() => {'t': texte, 'c': coche};
  static Item fromJson(Map<String, dynamic> j) => Item(_texte(j['t']), coche: j['c'] == true);
}

/// Note personnelle datée, rattachée à une tâche.
class Note {
  Note(this.id, this.date, this.texte, {this.favori = false});
  final String id;
  DateTime date;
  String texte;
  bool favori;
  Map<String, dynamic> toJson() => {'id': id, 'd': date.toIso8601String(), 't': texte, 'f': favori};
  static Note fromJson(Map<String, dynamic> j) =>
      Note(_texte(j['id']), _date(j['d']) ?? DateTime(2000), _texte(j['t']), favori: j['f'] == true);
}

class Tache {
  Tache(this.id, this.nom, {this.favori = false});
  final String id;
  String nom;
  bool favori;
  final List<Item> materiel = [];
  final List<Item> aPenser = [];
  final List<Item> deroule = [];
  final List<Note> notes = [];
  DateTime? derniere;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'favori': favori,
        'materiel': materiel.map((e) => e.toJson()).toList(),
        'aPenser': aPenser.map((e) => e.toJson()).toList(),
        'deroule': deroule.map((e) => e.toJson()).toList(),
        'notes': notes.map((e) => e.toJson()).toList(),
        'derniere': derniere?.toIso8601String(),
      };

  static Tache fromJson(Map<String, dynamic> j) {
    final t = Tache(_texte(j['id']), _texte(j['nom']), favori: j['favori'] == true);
    t.materiel.addAll(_liste(j['materiel']).map(Item.fromJson));
    t.aPenser.addAll(_liste(j['aPenser']).map(Item.fromJson));
    t.deroule.addAll(_liste(j['deroule']).map(Item.fromJson));
    t.notes.addAll(_liste(j['notes']).map(Note.fromJson));
    t.derniere = _date(j['derniere']);
    return t;
  }
}

class Amenagement {
  Amenagement(this.id, this.nom);
  final String id;
  String nom;
  final List<Tache> taches = [];

  Map<String, dynamic> toJson() => {'id': id, 'nom': nom, 'taches': taches.map((t) => t.toJson()).toList()};

  static Amenagement fromJson(Map<String, dynamic> j) {
    final a = Amenagement(_texte(j['id']), _texte(j['nom']));
    a.taches.addAll(_liste(j['taches']).map(Tache.fromJson));
    return a;
  }
}

/// Note prise au vol, pas encore rangée (« À classer »).
class NoteRapide {
  NoteRapide(this.id, this.date, this.texte);
  final String id;
  final DateTime date;
  String texte;
  Map<String, dynamic> toJson() => {'id': id, 'd': date.toIso8601String(), 't': texte};
  static NoteRapide fromJson(Map<String, dynamic> j) =>
      NoteRapide(_texte(j['id']), _date(j['d']) ?? DateTime(2000), _texte(j['t']));
}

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
  });
  final String id;
  final String type; // amenagement | tache | note | noteRapide
  final DateTime supprimeLe;
  final String libelle;
  final Map<String, dynamic> contenu;
  final String? amenagementId;
  final String? tacheId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'supprimeLe': supprimeLe.toIso8601String(),
        'libelle': libelle,
        'contenu': contenu,
        'amenagementId': amenagementId,
        'tacheId': tacheId,
      };

  static ElementCorbeille fromJson(Map<String, dynamic> j) => ElementCorbeille(
        id: _texte(j['id']),
        type: _texte(j['type']),
        supprimeLe: _date(j['supprimeLe']) ?? DateTime.now(),
        libelle: _texte(j['libelle']),
        contenu: j['contenu'] is Map ? Map<String, dynamic>.from(j['contenu'] as Map) : <String, dynamic>{},
        amenagementId: j['amenagementId'] as String?,
        tacheId: j['tacheId'] as String?,
      );
}

const kRaccourcisParDefaut = ['action:noteRapide', 'outil:boucle420', 'outil:pressions', 'outil:puissances'];

class Reglages {
  List<String> raccourcis = [...kRaccourcisParDefaut];
  DateTime? derniereExport;
  DateTime? rappelReporte;

  Map<String, dynamic> toJson() => {
        'raccourcis': raccourcis,
        'derniereExport': derniereExport?.toIso8601String(),
        'rappelReporte': rappelReporte?.toIso8601String(),
      };

  static Reglages fromJson(Map<String, dynamic> j) {
    final r = Reglages();
    if (j['raccourcis'] is List) r.raccourcis = (j['raccourcis'] as List).whereType<String>().toList();
    r.derniereExport = _date(j['derniereExport']);
    r.rappelReporte = _date(j['rappelReporte']);
    return r;
  }
}

/// Toutes les données personnelles de l'appli.
class Donnees {
  final List<Amenagement> amenagements = [];
  final List<NoteRapide> aClasser = [];
  final List<ElementCorbeille> corbeille = [];
  Reglages reglages = Reglages();

  bool get estVide => amenagements.isEmpty && aClasser.isEmpty;

  Map<String, dynamic> toJson() => {
        'schema': 2,
        'amenagements': amenagements.map((a) => a.toJson()).toList(),
        'aClasser': aClasser.map((n) => n.toJson()).toList(),
        'corbeille': corbeille.map((c) => c.toJson()).toList(),
        'reglages': reglages.toJson(),
      };

  /// Attend des données déjà au format 2 (voir migration.dart).
  static Donnees fromJson(Map<String, dynamic> j) {
    final d = Donnees();
    d.amenagements.addAll(_liste(j['amenagements']).map(Amenagement.fromJson));
    d.aClasser.addAll(_liste(j['aClasser']).map(NoteRapide.fromJson));
    d.corbeille.addAll(_liste(j['corbeille']).map(ElementCorbeille.fromJson));
    if (j['reglages'] is Map) d.reglages = Reglages.fromJson(Map<String, dynamic>.from(j['reglages'] as Map));
    return d;
  }

  // ---------------------------------------------------------------- statistiques

  int get nbTaches => amenagements.fold(0, (s, a) => s + a.taches.length);
  int get nbNotes => amenagements.fold(0, (s, a) => s + a.taches.fold(0, (s2, t) => s2 + t.notes.length)) + aClasser.length;

  Tache? tacheParId(String id) {
    for (final a in amenagements) {
      for (final t in a.taches) {
        if (t.id == id) return t;
      }
    }
    return null;
  }

  Amenagement? amenagementDe(Tache t) {
    for (final a in amenagements) {
      if (a.taches.contains(t)) return a;
    }
    return null;
  }
}
