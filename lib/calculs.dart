// HydroPocket — formules des calculateurs, sans interface : testées seules (test/calculs_test.dart).

import 'dart:math' as math;

const g = 9.80665; // m/s²
const rhoEau = 1000.0; // kg/m³

// PT100 — CEI 60751 (Callendar–Van Dusen), R0 = 100 Ω.
const _a = 3.9083e-3;
const _b = -5.775e-7;
const _c = -4.183e-12;

double pt100Resistance(double t, {double r0 = 100}) {
  if (t >= 0) return r0 * (1 + _a * t + _b * t * t);
  return r0 * (1 + _a * t + _b * t * t + _c * (t - 100) * t * t * t);
}

/// Température d'une PT100 à partir de sa résistance (inversion numérique, de −200 à 850 °C).
double pt100Temperature(double r, {double r0 = 100}) {
  if (r >= r0) {
    // Solution exacte de l'équation du second degré pour t ≥ 0.
    return (-_a + math.sqrt(_a * _a - 4 * _b * (1 - r / r0))) / (2 * _b);
  }
  var t = (r / r0 - 1) / _a;
  for (var i = 0; i < 30; i++) {
    final f = pt100Resistance(t, r0: r0) - r;
    const h = 1e-4;
    final d = (pt100Resistance(t + h, r0: r0) - pt100Resistance(t - h, r0: r0)) / (2 * h);
    t -= f / d;
  }
  return t;
}

/// Vitesse de synchronisme (tr/min) : n = 60 × f / p.
double vitesseSynchronisme(double frequence, double pairesDePoles) => 60 * frequence / pairesDePoles;
double paresDePolesPour(double frequence, double vitesse) => 60 * frequence / vitesse;

/// Puissance hydraulique (W) : P = ρ g Q H, et utile avec le rendement.
double puissanceHydraulique(double debit, double chute, {double rendement = 1}) => rhoEau * g * debit * chute * rendement;

/// Coup de bélier, fermeture instantanée (Joukowsky) : ΔP = ρ a Δv (Pa).
double surpressionJoukowsky(double celerite, double deltaV) => rhoEau * celerite * deltaV;

/// Temps d'aller-retour de l'onde (s) : 2L / a.
double tempsAllerRetour(double longueur, double celerite) => 2 * longueur / celerite;

/// Statisme : variation de puissance (même unité que pn) pour un écart de fréquence.
/// s en % ; une baisse de fréquence (deltaF < 0) donne une hausse de puissance.
double deltaPuissanceStatisme({required double pn, required double fn, required double deltaF, required double statismePct}) =>
    -(deltaF / fn) / (statismePct / 100) * pn;

/// Signal 0–10 V ↔ grandeur (linéaire).
double grandeurDepuis010(double tension, double debut, double fin) => debut + tension / 10 * (fin - debut);

// ------------------------------------------------------------------ code de Gray

/// Bits « 0 »/« 1 » valides (1 à 24 bits) ?
bool bitsValides(String bits) => RegExp(r'^[01]{1,24}$').hasMatch(bits);

/// Décodage classique : chaque bit binaire = bit binaire précédent XOR bit de Gray.
int grayVersBinaire(int gray) {
  var b = gray;
  for (var s = gray >> 1; s != 0; s >>= 1) {
    b ^= s;
  }
  return b;
}

/// Méthode équivalente « poids alternés » : du poids fort vers le poids faible, chaque bit à 1
/// vaut 2^k − 1 (k = rang depuis la droite, à partir de 1), compté alternativement + et −.
/// Renvoie les termes signés, dans l'ordre de lecture.
List<int> termesGrayAlternes(String bits) {
  final n = bits.length;
  final termes = <int>[];
  var signe = 1;
  for (var i = 0; i < n; i++) {
    if (bits[i] == '1') {
      termes.add(signe * ((1 << (n - i)) - 1));
      signe = -signe;
    }
  }
  return termes;
}
