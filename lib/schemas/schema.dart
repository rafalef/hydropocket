// HydroPocket — schémas vectoriels interactifs et animés, entièrement hors connexion.
// Format maison (assets/schemas/*.json) : tracés SVG standard, calques à rôle de couleur,
// zones touchables, flux animés, états à comparer, étiquettes. Aucun moteur ni dépendance externe.

import 'dart:convert';
import 'dart:ui';

// ------------------------------------------------------------------ tracés SVG

/// Convertit l'attribut `d` d'un tracé SVG (M L H V C Q A Z, absolus et relatifs) en Path.
Path lireTrace(String d) {
  final jetons = RegExp(r'-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?|[A-Za-z]').allMatches(d).map((m) => m[0]!).toList();
  final p = Path();
  var i = 0;
  var cmd = '';
  var x = 0.0, y = 0.0, debutX = 0.0, debutY = 0.0;
  bool estCommande(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
  double n() {
    if (i >= jetons.length || estCommande(jetons[i])) throw FormatException('Tracé incomplet : $d');
    return double.parse(jetons[i++]);
  }

  while (i < jetons.length) {
    if (estCommande(jetons[i])) {
      cmd = jetons[i++];
    } else if (cmd.isEmpty) {
      throw FormatException('Tracé sans commande : $d');
    }
    final rel = cmd == cmd.toLowerCase();
    final ox = rel ? x : 0.0, oy = rel ? y : 0.0;
    switch (cmd.toUpperCase()) {
      case 'M':
        x = ox + n();
        y = oy + n();
        p.moveTo(x, y);
        debutX = x;
        debutY = y;
        cmd = rel ? 'l' : 'L'; // les paires suivantes sont des lignes
      case 'L':
        x = ox + n();
        y = oy + n();
        p.lineTo(x, y);
      case 'H':
        x = ox + n();
        p.lineTo(x, y);
      case 'V':
        y = oy + n();
        p.lineTo(x, y);
      case 'C':
        final x1 = ox + n(), y1 = oy + n(), x2 = ox + n(), y2 = oy + n();
        x = ox + n();
        y = oy + n();
        p.cubicTo(x1, y1, x2, y2, x, y);
      case 'Q':
        final x1 = ox + n(), y1 = oy + n();
        x = ox + n();
        y = oy + n();
        p.quadraticBezierTo(x1, y1, x, y);
      case 'A':
        final rx = n(), ry = n(), rot = n(), grand = n() != 0, horaire = n() != 0;
        x = ox + n();
        y = oy + n();
        p.arcToPoint(Offset(x, y), radius: Radius.elliptical(rx, ry), rotation: rot, largeArc: grand, clockwise: horaire);
      case 'Z':
        p.close();
        x = debutX;
        y = debutY;
        cmd = '';
      default:
        throw FormatException('Commande non prise en charge : $cmd');
    }
  }
  return p;
}

// ------------------------------------------------------------------ modèle

class EtatSchema {
  const EtatSchema(this.id, this.nom, this.legende);
  final String id;
  final String nom;
  final String legende;
}

class ZoneSchema {
  const ZoneSchema(this.id, this.nom, this.texte, this.fiche);
  final String id;
  final String nom;
  final String texte;
  final String fiche;
}

class FormeSchema {
  FormeSchema(this.trace, this.role, this.zone, this.etats);
  final Path trace;
  final String role;
  final String? zone;
  final List<String> etats;
  bool visible(String etat) => etats.isEmpty || etats.contains(etat);
}

class EtiquetteSchema {
  const EtiquetteSchema(this.position, this.texte, this.etats);
  final Offset position;
  final String texte;
  final List<String> etats;
  bool visible(String etat) => etats.isEmpty || etats.contains(etat);
}

class Schema {
  Schema.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        titre = j['titre'] as String,
        vue = Size((j['vue'][0] as num).toDouble(), (j['vue'][1] as num).toDouble()),
        etats = [for (final e in j['etats'] as List) EtatSchema(e['id'] as String, e['nom'] as String, e['legende'] as String? ?? '')],
        zones = [for (final z in j['zones'] as List) ZoneSchema(z['id'] as String, z['nom'] as String, z['texte'] as String, z['fiche'] as String)],
        formes = [for (final f in j['formes'] as List) _forme(f)],
        flux = [for (final f in j['flux'] as List) _forme(f)],
        etiquettes = [
          for (final e in j['etiquettes'] as List)
            EtiquetteSchema(Offset((e['x'] as num).toDouble(), (e['y'] as num).toDouble()), e['t'] as String, List<String>.from((e['etats'] as List?) ?? const []))
        ];

  static FormeSchema _forme(dynamic f) =>
      FormeSchema(lireTrace(f['d'] as String), f['role'] as String? ?? 'trait', f['zone'] as String?, List<String>.from((f['etats'] as List?) ?? const []));

  static Schema lire(String json) => Schema.fromJson(jsonDecode(json) as Map<String, dynamic>);

  final String id;
  final String titre;
  final Size vue;
  final List<EtatSchema> etats;
  final List<ZoneSchema> zones;
  final List<FormeSchema> formes;
  final List<FormeSchema> flux;
  final List<EtiquetteSchema> etiquettes;

  ZoneSchema? zone(String? id) => zones.where((z) => z.id == id).firstOrNull;

  /// Zone touchée (point en coordonnées du schéma) : la forme visible la plus haute l'emporte.
  ZoneSchema? zoneEn(Offset point, String etat) {
    for (final f in formes.reversed) {
      if (f.zone == null || !f.visible(etat)) continue;
      final b = f.trace.getBounds();
      if (f.role == 'trait' || f.role == 'vapeur') {
        if (b.inflate(4).contains(point)) return zone(f.zone);
      } else if (f.trace.contains(point)) {
        return zone(f.zone);
      }
    }
    return null;
  }
}

/// Distance animée le long d'un flux, pour un temps donné (en secondes).
double decalageFlux(double secondes, {double vitesse = 28}) => (secondes * vitesse) % 18;

