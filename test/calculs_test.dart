// Calculateurs vérifiés sur des valeurs de référence avant d'être considérés fiables.

import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/calculs.dart';

void main() {
  test('PT100 — valeurs de la table CEI 60751', () {
    expect(pt100Resistance(0), closeTo(100.000, 1e-3));
    expect(pt100Resistance(20), closeTo(107.794, 1e-3));
    expect(pt100Resistance(100), closeTo(138.506, 1e-3));
    expect(pt100Resistance(-100), closeTo(60.256, 1e-3));
    expect(pt100Resistance(200), closeTo(175.856, 1e-3));
    for (final t in [-150.0, -40.0, -0.5, 0.0, 37.0, 85.0, 250.0, 600.0]) {
      expect(pt100Temperature(pt100Resistance(t)), closeTo(t, 1e-6), reason: 'aller-retour à $t °C');
    }
  });

  test('vitesse de synchronisme', () {
    expect(vitesseSynchronisme(50, 10), 300);
    expect(vitesseSynchronisme(50, 6), 500);
    expect(vitesseSynchronisme(50, 20), 150);
    expect(paresDePolesPour(50, 375), 8);
  });

  test('puissance hydraulique', () {
    expect(puissanceHydraulique(1, 100), closeTo(980665, 1e-6));
    expect(puissanceHydraulique(10, 200, rendement: 0.9) / 1e6, closeTo(17.652, 1e-3));
  });

  test('coup de bélier', () {
    expect(surpressionJoukowsky(1000, 1) / 1e5, closeTo(10, 1e-9));
    expect(tempsAllerRetour(1000, 1000), 2);
  });

  test('statisme — exemple de la fiche', () {
    expect(deltaPuissanceStatisme(pn: 100, fn: 50, deltaF: -0.1, statismePct: 4), closeTo(5, 1e-9));
    expect(deltaPuissanceStatisme(pn: 100, fn: 50, deltaF: 0.2, statismePct: 5), closeTo(-8, 1e-9));
  });

  test('0–10 V', () {
    expect(grandeurDepuis010(5, 0, 100), 50);
    expect(grandeurDepuis010(2.5, -10, 30), 0);
  });
}
