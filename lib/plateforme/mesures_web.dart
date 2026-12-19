// Mesures dans le navigateur. Rien ne sort de l'appareil : poids.json est servi par l'appli elle-même.

import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// Millisecondes écoulées depuis l'ouverture de la page (chargement compris).
double? msDepuisOuverture() {
  try {
    return web.window.performance.now();
  } catch (_) {
    return null;
  }
}

/// Mémoire JavaScript utilisée. Safari ne la fournit pas : renvoie null.
int? memoireJsOctets() {
  try {
    final m = web.window.performance.getProperty<JSObject?>('memory'.toJS);
    if (m == null) return null;
    return m.getProperty<JSNumber>('usedJSHeapSize'.toJS).toDartInt;
  } catch (_) {
    return null;
  }
}

/// Poids de la version installée, écrit par la chaîne de compilation.
Future<Map<String, dynamic>?> lirePoids() async {
  try {
    final r = await web.window.fetch('poids.json'.toJS).toDart;
    if (!r.ok) return null;
    final t = (await r.text().toDart).toDart;
    return jsonDecode(t) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}
