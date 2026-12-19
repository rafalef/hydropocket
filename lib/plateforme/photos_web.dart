// Version navigateur : sélection (photothèque ou appareil photo), réduction à 1600 px
// en JPEG, stockage IndexedDB. À appeler depuis un appui (exigence d'iOS).

import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

const _base = 'hydropocket-photos';
const _table = 'photos';
web.IDBDatabase? _db;

Future<web.IDBDatabase> _ouvrir() {
  if (_db != null) return Future.value(_db);
  final fin = Completer<web.IDBDatabase>();
  final req = web.window.indexedDB.open(_base, 1);
  req.onupgradeneeded = ((web.Event _) {
    final db = req.result as web.IDBDatabase;
    if (!db.objectStoreNames.contains(_table)) db.createObjectStore(_table);
  }).toJS;
  req.onsuccess = ((web.Event _) {
    _db = req.result as web.IDBDatabase;
    fin.complete(_db);
  }).toJS;
  req.onerror = ((web.Event _) => fin.completeError(StateError('Base de photos indisponible'))).toJS;
  return fin.future;
}

Future<T?> _requete<T extends JSAny?>(web.IDBRequest Function(web.IDBObjectStore s) action, {bool ecriture = false}) async {
  final db = await _ouvrir();
  final tx = db.transaction(_table.toJS, ecriture ? 'readwrite' : 'readonly');
  final req = action(tx.objectStore(_table));
  final fin = Completer<T?>();
  req.onsuccess = ((web.Event _) => fin.complete(req.result as T?)).toJS;
  req.onerror = ((web.Event _) => fin.completeError(StateError('Photo illisible'))).toJS;
  return fin.future;
}

Future<void> enregistrerPhoto(String id, String dataUrl) => _requete<JSAny?>((s) => s.put(dataUrl.toJS, id.toJS), ecriture: true);

Future<String?> lirePhoto(String id) async {
  final r = await _requete<JSString?>((s) => s.get(id.toJS));
  return r?.toDart;
}

Future<void> supprimerPhoto(String id) => _requete<JSAny?>((s) => s.delete(id.toJS), ecriture: true);

/// Réduit une image à 1600 px de côté au plus, en JPEG.
Future<String> _reduire(web.File f) async {
  final url = web.URL.createObjectURL(f);
  try {
    final img = web.HTMLImageElement()..src = url;
    await img.decode().toDart;
    final cote = math.max(img.naturalWidth, img.naturalHeight);
    final k = cote > 1600 ? 1600 / cote : 1.0;
    final w = (img.naturalWidth * k).round(), h = (img.naturalHeight * k).round();
    final canvas = web.HTMLCanvasElement()
      ..width = w
      ..height = h;
    final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
    ctx.drawImage(img, 0, 0, w.toDouble(), h.toDouble());
    return canvas.toDataURL('image/jpeg', 0.78.toJS);
  } finally {
    web.URL.revokeObjectURL(url);
  }
}

Future<List<String>> choisirPhotos() {
  final fin = Completer<List<String>>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'image/*'
    ..multiple = true;
  input.style.display = 'none';
  web.document.body!.append(input);

  void terminer(List<String> v) {
    if (!fin.isCompleted) fin.complete(v);
    input.remove();
  }

  input.addEventListener(
      'change',
      ((web.Event _) {
        final fichiers = input.files;
        if (fichiers == null || fichiers.length == 0) {
          terminer([]);
          return;
        }
        () async {
          final out = <String>[];
          for (var i = 0; i < fichiers.length; i++) {
            try {
              out.add(await _reduire(fichiers.item(i)!));
            } catch (_) {}
          }
          terminer(out);
        }();
      }).toJS);
  input.addEventListener('cancel', ((web.Event _) => terminer([])).toJS);
  input.click();
  return fin.future;
}
