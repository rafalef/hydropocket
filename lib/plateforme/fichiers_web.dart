// Version navigateur : feuille de partage iOS (« Enregistrer dans Fichiers », AirDrop, mail…)
// ou téléchargement classique ; sélection d'un fichier à restaurer.

import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

enum ResultatPartage { enregistre, annule, impossible }

/// À appeler directement depuis un appui : Safari exige un geste de l'utilisateur.
Future<ResultatPartage> enregistrerFichier(String nom, String contenu) async {
  final parties = [contenu.toJS].toJS;
  final fichier = web.File(parties, nom, web.FilePropertyBag(type: 'application/json'));
  try {
    final data = web.ShareData(files: [fichier].toJS, title: nom);
    if (web.window.navigator.canShare(data)) {
      await web.window.navigator.share(data).toDart;
      return ResultatPartage.enregistre;
    }
  } catch (e) {
    final texte = e.toString();
    if (texte.contains('AbortError') || texte.contains('abort')) return ResultatPartage.annule;
  }
  try {
    final url = web.URL.createObjectURL(fichier);
    final a = web.HTMLAnchorElement()
      ..href = url
      ..download = nom;
    web.document.body!.append(a);
    a.click();
    a.remove();
    Timer(const Duration(seconds: 30), () => web.URL.revokeObjectURL(url));
    return ResultatPartage.enregistre;
  } catch (_) {
    return ResultatPartage.impossible;
  }
}

/// Ouvre le sélecteur de fichiers. Renvoie le texte du fichier, ou null si annulé.
Future<String?> choisirFichier() {
  final fin = Completer<String?>();
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = '.json,.txt,application/json,text/plain';
  input.style.display = 'none';
  web.document.body!.append(input);

  void terminer(String? v) {
    if (!fin.isCompleted) fin.complete(v);
    input.remove();
  }

  input.addEventListener(
      'change',
      ((web.Event _) {
        final f = input.files?.item(0);
        if (f == null) {
          terminer(null);
          return;
        }
        f.text().toDart.then((t) => terminer(t.toDart), onError: (_) => terminer(null));
      }).toJS);
  input.addEventListener('cancel', ((web.Event _) => terminer(null)).toJS);
  input.click();
  return fin.future;
}

/// Demande au navigateur de ne pas effacer les données de l'appli pour libérer de la place.
Future<bool> demanderStockagePersistant() async {
  try {
    return (await web.window.navigator.storage.persist().toDart).toDart;
  } catch (_) {
    return false;
  }
}
