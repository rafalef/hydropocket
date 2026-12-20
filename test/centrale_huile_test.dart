// Simulateur générique de centrale d'huile : modèle et écran.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydropocket_pilote/donnees/coffre.dart';
import 'package:hydropocket_pilote/simulateurs/centrale_huile.dart';

void avancer(ModeleCentraleHuile m, double s) {
  for (var t = 0.0; t < s; t += 0.1) {
    m.pas(0.1);
  }
}

void main() {
  test('pression de départ et précharge', () {
    final m = ModeleCentraleHuile();
    expect(m.pression, closeTo(60, 1e-9));
    expect(ModeleCentraleHuile.pressionPour(1), closeTo(30.08, 0.01));
  });

  test('la pompe A démarre à 54 bar et recharge jusqu\'à 60 bar', () {
    final m = ModeleCentraleHuile()..huileAccu = 170; // 52,2 bar
    m.pas(0.1);
    expect(m.enMarche[0], isTrue);
    expect(m.enMarche[1], isFalse);
    avancer(m, 60);
    expect(m.pression, inInclusiveRange(54, 60.5));
  });

  test('pompe A en défaut : la pompe B prend le relais sous 50 bar', () {
    final m = ModeleCentraleHuile()
      ..defautPompeA = true
      ..huileAccu = 155; // 49 bar
    m.pas(0.1);
    expect(m.enMarche[0], isFalse);
    expect(m.enMarche[1], isTrue);
    expect(m.secoursEnMarche, isTrue);
  });

  test('marche forcée : le limiteur plafonne la pression', () {
    final m = ModeleCentraleHuile()..modes[0] = ModePompe.marche;
    avancer(m, 120);
    expect(m.pression, closeTo(ModeleCentraleHuile.tarageLimiteur, 0.01));
    expect(m.limiteurOuvert, isTrue);
  });

  test('vannage verrouillé : il ne bouge pas ; verrou retiré : il s\'ouvre et consomme', () {
    final m = ModeleCentraleHuile()
      ..modes[0] = ModePompe.arret
      ..modes[1] = ModePompe.arret
      ..distributeur = 1;
    avancer(m, 5);
    expect(m.vannage, 0);
    expect(m.basculerVerrou(), isTrue);
    final avant = m.huileAccu;
    avancer(m, 20.1);
    expect(m.vannage, 1);
    expect(m.huileAccu, lessThan(avant - 20));
    expect(m.basculerVerrou(), isFalse); // on ne verrouille pas vannage ouvert
  });

  test('sans pompe, l\'accumulateur finit par manquer de pression', () {
    final m = ModeleCentraleHuile()
      ..modes[0] = ModePompe.arret
      ..modes[1] = ModePompe.arret
      ..fuite = true;
    avancer(m, 200);
    expect(m.pressionTresBasse, isTrue);
    m.verrou = false;
    m.distributeur = 1;
    avancer(m, 5);
    expect(m.vannage, 0);
  });

  test('l\'huile est conservée entre bâche et accumulateur', () {
    final m = ModeleCentraleHuile()..huileAccu = 150;
    avancer(m, 10);
    expect(m.bache + m.huileAccu, closeTo(ModeleCentraleHuile.huileTotale, 1e-9));
  });

  testWidgets('écran : on retire le verrou et on ouvre le vannage', (t) async {
    t.view.physicalSize = const Size(1170, 2532);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final c = Coffre(StockageMemoire());
    Coffre.instance = c;
    await c.charger();
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: SimulateurCentraleHuile()))));
    await t.pump();
    expect(find.text('60,0 bar'), findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('verrou')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('verrou')));
    await t.pump();
    expect(find.textContaining('Verrou retiré'), findsOneWidget);
    await t.ensureVisible(find.text('Ouvrir'));
    await t.pump();
    await t.tap(find.text('Ouvrir'));
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    final v = t.widget<Text>(find.byKey(const ValueKey('sim-huile-vannage'))).data!;
    expect(int.parse(v.replaceAll(' %', '')), greaterThan(20));
    await t.pumpWidget(const SizedBox());
  });
}
