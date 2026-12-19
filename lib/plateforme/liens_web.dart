// Version navigateur. À appeler directement depuis un appui : iOS exige un geste de l'utilisateur
// pour ouvrir une autre appli ou demander la localisation.

import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

String? dernierLienOuvert;

/// Ouvre le lien comme un vrai lien touché : sur iPhone, un lien universel Waze ouvre l'appli si elle est installée.
Future<bool> ouvrirLien(String url) async {
  dernierLienOuvert = url;
  try {
    final a = web.HTMLAnchorElement()..href = url;
    if (url.startsWith('http')) {
      a
        ..target = '_blank'
        ..rel = 'noopener';
    }
    web.document.body!.append(a);
    a.click();
    a.remove();
    return true;
  } catch (_) {
    return false;
  }
}

class PositionIndisponible implements Exception {
  const PositionIndisponible(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Position de l'appareil, demandée une fois, sans suivi ni envoi : elle reste dans l'appli.
Future<({double lat, double lon})> positionActuelle() {
  final fin = Completer<({double lat, double lon})>();
  try {
    web.window.navigator.geolocation.getCurrentPosition(
      ((web.GeolocationPosition p) {
        if (!fin.isCompleted) fin.complete((lat: p.coords.latitude, lon: p.coords.longitude));
      }).toJS,
      ((web.GeolocationPositionError e) {
        final m = switch (e.code) {
          1 => 'Localisation refusée. Autorise-la dans Réglages › Safari › Localisation, ou colle les coordonnées.',
          3 => 'Position introuvable à temps. Réessaie à découvert, ou colle les coordonnées.',
          _ => 'Position indisponible. Colle plutôt les coordonnées.',
        };
        if (!fin.isCompleted) fin.completeError(PositionIndisponible(m));
      }).toJS,
      web.PositionOptions(enableHighAccuracy: true, timeout: 20000, maximumAge: 0),
    );
  } catch (_) {
    if (!fin.isCompleted) fin.completeError(const PositionIndisponible('La localisation n\u2019est pas disponible dans ce navigateur.'));
  }
  return fin.future;
}
