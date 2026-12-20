// HydroPocket — simulateur de statisme : variation de puissance d'un groupe fictif selon la fréquence.

import 'package:flutter/material.dart';

import '../donnees/coffre.dart';
import '../donnees/modele.dart';
import '../theme.dart';
import 'centrale_huile.dart';
import 'socle.dart';

/// Modèle statique du réglage primaire (régime établi).
class ModeleStatisme {
  const ModeleStatisme({required this.pn, required this.p0, this.fn = 50});
  final double pn; // MW
  final double p0; // MW, puissance de consigne à fn
  final double fn; // Hz

  /// ΔP = − Pn · (Δf / fn) / s, sans bornes.
  double variation(double f, double s) => -pn * ((f - fn) / fn) / s;

  /// Puissance résultante, bornée entre 0 et Pn.
  double puissance(double f, double s) => (p0 + variation(f, s)).clamp(0, pn).toDouble();

  bool enButee(double f, double s) {
    final p = p0 + variation(f, s);
    return p < 0 || p > pn;
  }
}

const kInfoStatisme = InfoModele(
  id: 'statisme',
  titre: 'Statisme et fréquence',
  equations: ['ΔP = − Pn · (Δf / fn) / s', 'P = P0 + ΔP, bornée entre 0 et Pn'],
  hypotheses: ['Réseau qui impose sa fréquence', 'Régime établi : on regarde le résultat, pas le chemin pour y arriver'],
  limites: [
    'Ni bande morte, ni dynamique de la conduite et du régulateur',
    'Ni limiteur d\u2019ouverture ni réglage secondaire',
    'Groupe fictif : 6 MW nominaux, 3 MW de consigne',
  ],
  sources: ['EDF SEI, SEI REF 05 (V2, 2018), § 3.2 : définition du statisme'],
);

class _Scenario {
  const _Scenario(this.question, this.options, this.bonne, this.f, this.s, this.explication);
  final String question;
  final List<String> options;
  final int bonne;
  final double f;
  final double s;
  final String explication;
}

const _scenarios = [
  _Scenario('Statisme 4 % : la fréquence descend à 49,90 Hz. Que fait la puissance de ce groupe de 6 MW ?', ['+ 0,30 MW', '+ 0,12 MW', '− 0,30 MW'], 0, 49.90, 0.04,
      '0,10 / 50 = 0,2 % ; 0,2 % / 4 % = 5 % de 6 MW, soit + 0,30 MW.'),
  _Scenario('Même baisse de fréquence, mais statisme 8 %. La variation de puissance est…', ['doublée', 'divisée par deux', 'identique'], 1, 49.90, 0.08,
      'Le statisme est au dénominateur : 8 % au lieu de 4 % divise la réaction par deux, soit + 0,15 MW.'),
];

class SimulateurStatisme extends StatefulWidget {
  const SimulateurStatisme({super.key});

  @override
  State<SimulateurStatisme> createState() => _SimulateurStatismeState();
}

class _SimulateurStatismeState extends State<SimulateurStatisme> {
  static const _modele = ModeleStatisme(pn: 6, p0: 3);
  double _f = 50;
  double _s = 0.04;
  final Map<int, int> _reponses = {};

  String _mw(double v) => '${v >= 0 ? '+' : '−'} ${v.abs().toStringAsFixed(2).replaceAll('.', ',')} MW';

  Future<void> _repondre(int i, int choix) async {
    final sc = _scenarios[i];
    setState(() {
      _reponses[i] = choix;
      _f = sc.f;
      _s = sc.s;
    });
    if (_reponses.length == _scenarios.length) {
      final bonnes = [for (final e in _reponses.entries) if (_scenarios[e.key].bonne == e.value) 1].length;
      final c = Coffre.instance;
      await c.modifier(() => c.donnees.resultats.add(ResultatExercice(exercice: 'sim-statisme', date: DateTime.now(), score: bonnes / _scenarios.length)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final dp = _modele.variation(_f, _s);
    final p = _modele.puissance(_f, _s);
    final butee = _modele.enButee(_f, _s);
    final message = (_f - 50).abs() < 0.005
        ? 'Fréquence nominale : le groupe reste à sa consigne de 3 MW.'
        : _f < 50
            ? 'La fréquence baisse : le régulateur augmente la puissance.'
            : 'La fréquence monte : le régulateur diminue la puissance.';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const BandeauSimulation(),
      const SizedBox(height: 12),
      Row(children: [
        const Expanded(child: Text('Fréquence du réseau', style: TextStyle(color: kGris, fontSize: 14))),
        Text('${_f.toStringAsFixed(2).replaceAll('.', ',')} Hz',
            key: const ValueKey('sim-frequence'),
            style: Typo.chiffre.copyWith(fontSize: 26, color: _f < 49.995 ? kAmbre : (_f > 50.005 ? kBleu : kTexte))),
      ]),
      Slider(
        value: _f,
        min: 49.5,
        max: 50.5,
        divisions: 100,
        label: '${_f.toStringAsFixed(2)} Hz',
        onChanged: (v) => setState(() => _f = (v * 100).round() / 100),
      ),
      const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('49,5 Hz', style: TextStyle(color: kGrisFonce, fontSize: 12)),
        Text('50 Hz', style: TextStyle(color: kGrisFonce, fontSize: 12)),
        Text('50,5 Hz', style: TextStyle(color: kGrisFonce, fontSize: 12)),
      ]),
      const SizedBox(height: 10),
      const Text('Statisme', style: TextStyle(color: kGris, fontSize: 14)),
      const SizedBox(height: 6),
      Wrap(spacing: 6, children: [
        for (final s in const [0.02, 0.04, 0.06, 0.08])
          ChoiceChip(label: Text('${(s * 100).round()} %'), selected: _s == s, onSelected: (_) => setState(() => _s = s)),
      ]),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Variation', style: TextStyle(color: kGris, fontSize: 13)),
            FittedBox(child: Text(_mw(dp), key: const ValueKey('sim-variation'), style: Typo.chiffre.copyWith(fontSize: 24, color: dp >= 0 ? kVert : kAmbre))),
          ]),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Puissance du groupe', style: TextStyle(color: kGris, fontSize: 13)),
            FittedBox(child: Text('${p.toStringAsFixed(2).replaceAll('.', ',')} MW', style: Typo.chiffre.copyWith(fontSize: 24))),
          ]),
        ),
      ]),
      const SizedBox(height: 10),
      SizedBox(height: 150, child: CustomPaint(painter: _Courbe(_modele, _f, _s))),
      const SizedBox(height: 8),
      Text(message, style: Typo.corps.copyWith(fontSize: 14.5)),
      if (butee)
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text('Butée : le groupe ne peut ni dépasser 6 MW ni descendre sous 0.', style: TextStyle(color: kAmbre, fontSize: 13)),
        ),
      const SizedBox(height: 14),
      const Text('PRÉDIS, PUIS OBSERVE', style: Typo.section),
      for (var i = 0; i < _scenarios.length; i++) _carteScenario(i),
      const SizedBox(height: 4),
      const FicheModele(kInfoStatisme),
    ]);
  }

  Widget _carteScenario(int i) {
    final sc = _scenarios[i];
    final r = _reponses[i];
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: kFondHaut, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(sc.question, style: Typo.corps.copyWith(fontSize: 14.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (var k = 0; k < sc.options.length; k++)
            ChoiceChip(
              label: Text(sc.options[k]),
              selected: r == k,
              selectedColor: r == null ? null : (k == sc.bonne ? kVert : kRouge).withValues(alpha: 0.25),
              onSelected: r == null ? (_) => _repondre(i, k) : null,
            ),
        ]),
        if (r != null) ...[
          const SizedBox(height: 8),
          Text(r == sc.bonne ? 'Juste. ${sc.explication}' : 'Pas tout à fait. ${sc.explication}',
              style: Typo.corps.copyWith(fontSize: 14, color: r == sc.bonne ? kVert : kAmbre)),
        ],
      ]),
    );
  }
}

/// Droite de statisme P(f), avec le point de fonctionnement.
class _Courbe extends CustomPainter {
  _Courbe(this.m, this.f, this.s);
  final ModeleStatisme m;
  final double f;
  final double s;

  @override
  void paint(Canvas canvas, Size size) {
    const g = 8.0, b = 18.0;
    final w = size.width - g * 2, h = size.height - b - g;
    Offset pt(double fx, double p) => Offset(g + (fx - 49.5) / 1.0 * w, g + h - p / m.pn * h);
    final axe = Paint()..color = kBord..strokeWidth = 1;
    canvas.drawLine(pt(49.5, 0), pt(50.5, 0), axe);
    canvas.drawLine(pt(50, 0), pt(50, m.pn), axe);
    canvas.drawLine(pt(49.5, m.pn), pt(50.5, m.pn), axe..color = kBord.withValues(alpha: 0.6));
    final ligne = Path();
    for (var i = 0; i <= 100; i++) {
      final fx = 49.5 + i / 100;
      final o = pt(fx, m.puissance(fx, s));
      i == 0 ? ligne.moveTo(o.dx, o.dy) : ligne.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(ligne, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.4..color = kTurquoise);
    final o = pt(f, m.puissance(f, s));
    canvas.drawCircle(o, 7, Paint()..color = kAmbre);
    canvas.drawCircle(o, 3, Paint()..color = kFond);
    final tp = TextPainter(
      text: const TextSpan(text: 'P en fonction de f · 0 à 6 MW', style: TextStyle(fontFamily: 'Manrope', color: kGrisFonce, fontSize: 11)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(g, size.height - tp.height));
  }

  @override
  bool shouldRepaint(_Courbe o) => o.f != f || o.s != s;
}

/// Registre des simulateurs intégrables dans une fiche.
final Map<String, (InfoModele, Widget Function())> kSimulateurs = {
  'statisme': (kInfoStatisme, () => const SimulateurStatisme()),
  'centrale-huile': (kInfoCentraleHuile, () => const SimulateurCentraleHuile()),
};
