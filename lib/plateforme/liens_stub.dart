// Hors navigateur (tests) : rien n'est ouvert, aucune position n'est lue.

/// Dernier lien demandé, pour les tests.
String? dernierLienOuvert;

Future<bool> ouvrirLien(String url) async {
  dernierLienOuvert = url;
  return false;
}

/// Position de l'appareil (lat, lon), ou une erreur lisible.
Future<({double lat, double lon})> positionActuelle() async => throw const PositionIndisponible('La localisation n\u2019est pas disponible ici.');

class PositionIndisponible implements Exception {
  const PositionIndisponible(this.message);
  final String message;
  @override
  String toString() => message;
}
