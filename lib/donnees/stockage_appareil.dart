// Stockage de l'appareil : localStorage sur la version web, préférences sur mobile.

import 'package:shared_preferences/shared_preferences.dart';

import 'coffre.dart';

class StockageAppareil implements Stockage {
  StockageAppareil._(this._p);
  final SharedPreferences _p;

  static Future<StockageAppareil> ouvrir() async => StockageAppareil._(await SharedPreferences.getInstance());

  @override
  String? lire(String cle) => _p.getString(cle);

  @override
  Future<void> ecrire(String cle, String valeur) async {
    final ok = await _p.setString(cle, valeur);
    if (!ok) throw Exception('Écriture refusée par le stockage de l\u2019appareil.');
  }

  @override
  Future<void> effacer(String cle) async => _p.remove(cle);
}
