// HydroPocket — chiffrement des exports (AES-256-GCM, clé dérivée du mot de passe par PBKDF2-SHA256).
// Le mot de passe n'est jamais enregistré. Sans lui, l'export est illisible.

import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

const kFormatChiffre = 'hydropocket-chiffre';
const kIterations = 310000;

class MotDePasseIncorrect implements Exception {
  @override
  String toString() => 'Mot de passe incorrect, ou fichier abîmé.';
}

List<int> _aleatoire(int n) {
  final r = Random.secure();
  return List<int>.generate(n, (_) => r.nextInt(256));
}

Future<SecretKey> _cle(String motDePasse, List<int> sel, int iterations) {
  final kdf = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: iterations, bits: 256);
  return kdf.deriveKeyFromPassword(password: motDePasse, nonce: sel);
}

/// Chiffre un texte. Renvoie l'enveloppe JSON à enregistrer dans un fichier.
Future<String> chiffrer(String texte, String motDePasse, {int iterations = kIterations}) async {
  final sel = _aleatoire(16);
  final nonce = _aleatoire(12);
  final cle = await _cle(motDePasse, sel, iterations);
  final boite = await AesGcm.with256bits().encrypt(utf8.encode(texte), secretKey: cle, nonce: nonce);
  return const JsonEncoder.withIndent(' ').convert({
    'format': kFormatChiffre,
    'v': 1,
    'note': 'Sauvegarde chiffrée HydroPocket. Elle se restaure depuis l\u2019appli, avec son mot de passe.',
    'cree_le': DateTime.now().toIso8601String(),
    'kdf': 'PBKDF2-SHA256',
    'iterations': iterations,
    'chiffrement': 'AES-256-GCM',
    'sel': base64Encode(sel),
    'nonce': base64Encode(boite.nonce),
    'mac': base64Encode(boite.mac.bytes),
    'donnees': base64Encode(boite.cipherText),
  });
}

bool estChiffre(String texte) {
  try {
    final j = jsonDecode(texte);
    return j is Map && j['format'] == kFormatChiffre;
  } catch (_) {
    return false;
  }
}

/// Déchiffre une enveloppe. Lève MotDePasseIncorrect si le mot de passe est faux
/// ou si le fichier a été modifié (le code d'authentification ne correspond plus).
Future<String> dechiffrer(String enveloppe, String motDePasse) async {
  final j = jsonDecode(enveloppe) as Map<String, dynamic>;
  if (j['format'] != kFormatChiffre) throw const FormatException('Ce fichier n\u2019est pas une sauvegarde chiffrée HydroPocket.');
  final cle = await _cle(motDePasse, base64Decode(j['sel'] as String), j['iterations'] as int);
  final boite = SecretBox(
    base64Decode(j['donnees'] as String),
    nonce: base64Decode(j['nonce'] as String),
    mac: Mac(base64Decode(j['mac'] as String)),
  );
  try {
    final clair = await AesGcm.with256bits().decrypt(boite, secretKey: cle);
    return utf8.decode(clair);
  } on SecretBoxAuthenticationError {
    throw MotDePasseIncorrect();
  }
}
