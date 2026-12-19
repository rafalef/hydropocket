// Assistant de terrain, hors connexion : à partir d'une phrase dictée ou tapée
// (« je pars pour une auscultation à … »), retrouve l'aménagement et l'activité
// dans le carnet. Aucune donnée ne quitte le téléphone : c'est une reconnaissance
// de mots, pas une IA. Elle ne propose que ce que l'utilisateur a lui-même noté.

import '../donnees/modele.dart';
import '../theme.dart' show normaliser;

/// Activités courantes, pour reconnaître le mot même sans fiche correspondante
/// et proposer les fiches de savoir liées. Mots génériques uniquement.
const kActivitesConnues = {
  'auscultation': ['auscultation', 'auscult', 'piezometre', 'pendule', 'releve', 'mesure'],
  'ronde': ['ronde', 'tournee'],
  'essai': ['essai', 'test', 'periodique'],
  'consignation': ['consignation', 'consigner', 'deconsignation', 'deconsigner', 'condamnation'],
  'visite': ['visite', 'inspection', 'controle'],
  'manoeuvre': ['manoeuvre', 'vanne', 'vannage'],
  'maintenance': ['maintenance', 'entretien', 'depannage', 'intervention', 'reparation', 'graissage'],
};

class Mission {
  Mission({required this.texte, this.amenagement, this.fiche, this.modele, this.activite, this.autresAmenagements = const []});
  final String texte;
  final Amenagement? amenagement;
  final Tache? fiche;
  final Modele? modele;

  /// Activité reconnue (clé de kActivitesConnues ou nom de fiche), pour le savoir lié.
  final String? activite;

  /// Autres aménagements possibles quand la phrase est ambiguë.
  final List<Amenagement> autresAmenagements;

  bool get rien => amenagement == null && fiche == null && modele == null && activite == null;
}

String _compact(String s) => normaliser(s).replaceAll(RegExp(r'[^a-z0-9]'), '');
List<String> _mots(String s) => normaliser(s).split(RegExp(r'[^a-z0-9]+')).where((m) => m.isNotEmpty).toList();

/// Distance d'édition (Levenshtein), bornée pour rester rapide.
int distance(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prec = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cour = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cout = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      cour[j] = [prec[j] + 1, cour[j - 1] + 1, prec[j - 1] + cout].reduce((x, y) => x < y ? x : y);
    }
    prec = cour;
  }
  return prec[b.length];
}

/// Note de ressemblance entre un nom et la phrase : 0 = absent, plus c'est haut, plus c'est sûr.
/// Tolère la dictée qui coupe ou déforme un nom (« la stioule » pour un nom en un mot).
int noteNom(String nom, String phrase) {
  final n = _compact(nom);
  if (n.length < 3) return 0;
  final p = _compact(phrase);
  if (p.contains(n)) return 100 + n.length;
  // Sans l'article : « Les Combes » reconnu dans « aux Combes ».
  const articles = {'le', 'la', 'les', 'l', 'du', 'de', 'des', 'd', 'au', 'aux'};
  final sansArticle = _mots(nom).where((m) => !articles.contains(m)).join();
  if (sansArticle.length >= 4 && sansArticle != n && p.contains(sansArticle)) return 90 + sansArticle.length;
  // Fenêtres de la phrase compactée, de longueur proche du nom.
  final tolerance = n.length >= 10 ? 2 : (n.length >= 6 ? 1 : 0);
  if (tolerance == 0) return 0;
  var meilleure = 99;
  for (var l = n.length - tolerance; l <= n.length + tolerance; l++) {
    if (l <= 0 || l > p.length) continue;
    for (var i = 0; i + l <= p.length; i++) {
      final d = distance(n, p.substring(i, i + l));
      if (d < meilleure) meilleure = d;
    }
  }
  return meilleure <= tolerance ? 50 + n.length - meilleure * 10 : 0;
}

/// Note de ressemblance d'un nom d'activité : le nom entier, ou ses mots significatifs.
int noteActivite(String nom, String phrase) {
  final entier = noteNom(nom, phrase);
  if (entier > 0) return entier;
  final mots = _mots(phrase);
  var note = 0;
  for (final m in _mots(nom).where((m) => m.length >= 5)) {
    final racine = m.substring(0, m.length >= 7 ? 6 : m.length - 1);
    if (mots.any((x) => x.startsWith(racine))) note += 20 + racine.length;
  }
  return note;
}

String? activiteConnue(String phrase) {
  final mots = _mots(phrase);
  for (final e in kActivitesConnues.entries) {
    if (e.value.any((cle) => mots.any((m) => m.startsWith(cle)))) return e.key;
  }
  return null;
}

Mission analyserMission(Donnees d, String texte) {
  // 1. Aménagement : le nom le mieux reconnu.
  final notes = [for (final a in d.amenagements) (a, noteNom(a.nom, texte))]..removeWhere((x) => x.$2 == 0);
  notes.sort((x, y) => y.$2.compareTo(x.$2));
  final amenagement = notes.isEmpty ? null : notes.first.$1;
  final autres = [for (final x in notes.skip(1)) if (x.$2 >= notes.first.$2 - 5) x.$1];

  // 2. Fiche du carnet : d'abord dans l'aménagement reconnu, sinon partout.
  Tache? fiche;
  var meilleure = 0;
  final candidates = amenagement != null ? amenagement.taches.map((t) => (amenagement, t)) : d.toutesTaches;
  for (final (_, t) in candidates) {
    final n = noteActivite(t.nom, texte);
    if (n > meilleure) {
      meilleure = n;
      fiche = t;
    }
  }

  // 3. Modèle de fiche, si aucune fiche n'existe encore pour cette activité.
  Modele? modele;
  if (fiche == null) {
    var mm = 0;
    for (final m in d.modeles) {
      final n = noteActivite(m.nom, texte);
      if (n > mm) {
        mm = n;
        modele = m;
      }
    }
  }

  final activite = activiteConnue(texte) ?? (fiche != null ? activiteConnue(fiche.nom) : null) ?? (modele != null ? activiteConnue(modele.nom) : null);
  return Mission(texte: texte, amenagement: amenagement, fiche: fiche, modele: modele, activite: activite, autresAmenagements: autres);
}
