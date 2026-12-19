// Hors navigateur (tests) : stockage en mémoire.

final Map<String, String> _memoire = {};

/// Pour les tests : photos que renverra le prochain choix.
List<String> photosAChoisir = [];

Future<List<String>> choisirPhotos() async {
  final r = photosAChoisir;
  photosAChoisir = [];
  return r;
}

Future<void> enregistrerPhoto(String id, String dataUrl) async => _memoire[id] = dataUrl;
Future<String?> lirePhoto(String id) async => _memoire[id];
Future<void> supprimerPhoto(String id) async => _memoire.remove(id);
