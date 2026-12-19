// HydroPocket — calculateurs métier : résultat immédiat, dans les deux sens, formule visible.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

double? lireNombre(String s) => double.tryParse(s.trim().replaceAll(',', '.').replaceAll(' ', ''));
String fr(double x, [int d = 2]) => x.isFinite ? x.toStringAsFixed(d).replaceAll('.', ',') : '—';

class OutilInfo {
  const OutilInfo(this.id, this.nom, this.description, this.icone, this.motsCles, this.page, {this.court});
  final String id;
  final String? court;
  final String nom;
  final String description;
  final IconData icone;
  final String motsCles;
  final Widget Function() page;
}

final kOutils = <OutilInfo>[
  OutilInfo('boucle420', 'Boucle 4–20 mA', 'Courant et grandeur mesurée, dans les deux sens', Icons.speed_rounded,
      'capteur transmetteur echelle courant milliampere boucle instrumentation', () => const Boucle420Page(), court: '4–20 mA'),
  OutilInfo('pressions', 'Pressions', 'bar, mbar, kPa, MPa, mCE, psi', Icons.compress_rounded,
      'conversion pression hauteur colonne eau metre mce bar psi pascal', () => const PressionsPage()),
  OutilInfo('puissances', 'Puissances triphasées', 'U, I, cos φ et P, Q, S, dans les deux sens', Icons.bolt_rounded,
      'puissance active reactive apparente triphase cos phi mw mvar mva courant tension', () => const PuissancesPage(), court: 'Puissances'),
];

OutilInfo? outilParId(String id) => kOutils.where((o) => o.id == id).firstOrNull;

class OutilsPage extends StatelessWidget {
  const OutilsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          children: [
            const TitreEcran('Outils', surtitre: 'Calculs et mesures'),
            for (final o in kOutils)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Carte(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => o.page())),
                  child: Row(children: [
                    Pictogramme(o.icone),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(o.nom, style: Typo.carte),
                        const SizedBox(height: 2),
                        Text(o.description, style: Typo.discret),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: kGrisFonce),
                  ]),
                ),
              ),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'Prochain lot : classement par catégories, épingles, PT100, 0–10 V, statisme, vitesse de synchronisme, '
                'TC/TT, chute de tension, puissance hydraulique, coup de bélier.',
                style: Typo.discret,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ éléments communs

class Champ extends StatelessWidget {
  const Champ({super.key, required this.label, required this.ctrl, this.unite, this.onChanged});
  final String label;
  final TextEditingController ctrl;
  final String? unite;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        onChanged: onChanged,
        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
        decoration: InputDecoration(labelText: label, suffixText: unite),
      ),
    );
  }
}

class Resultat extends StatelessWidget {
  const Resultat({super.key, required this.label, required this.valeur, this.grand = false});
  final String label;
  final String valeur;
  final bool grand;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(child: Text(label, style: const TextStyle(color: kGris, fontSize: 15))),
        Text(valeur,
            style: TextStyle(
              fontSize: grand ? 28 : 19,
              fontWeight: FontWeight.w800,
              color: grand ? kTurquoise : kTexte,
              fontFeatures: const [FontFeature.tabularFigures()],
            )),
      ]),
    );
  }
}

class Formule extends StatelessWidget {
  const Formule(this.lignes, {super.key});
  final List<String> lignes;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1A2E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBord),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('LE CALCUL', style: TextStyle(color: kGris, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1)),
        const SizedBox(height: 6),
        for (final l in lignes) Text(l, style: const TextStyle(color: kTexte, fontSize: 14, height: 1.5)),
      ]),
    );
  }
}

// ------------------------------------------------------------------ 4–20 mA

class Boucle420Page extends StatefulWidget {
  const Boucle420Page({super.key});

  @override
  State<Boucle420Page> createState() => _Boucle420PageState();
}

class _Boucle420PageState extends State<Boucle420Page> {
  final _min = TextEditingController(text: '0');
  final _max = TextEditingController(text: '25');
  final _unite = TextEditingController(text: 'bar');
  final _ma = TextEditingController(text: '12');
  final _val = TextEditingController();

  @override
  void initState() {
    super.initState();
    _depuisMa();
  }

  double get _xmin => lireNombre(_min.text) ?? 0;
  double get _xmax => lireNombre(_max.text) ?? 0;

  void _depuisMa() {
    final i = lireNombre(_ma.text);
    if (i == null) return;
    _val.text = fr(_xmin + (i - 4) / 16 * (_xmax - _xmin), 3);
    setState(() {});
  }

  void _depuisVal() {
    final x = lireNombre(_val.text);
    final span = _xmax - _xmin;
    if (x == null || span == 0) return;
    _ma.text = fr(4 + 16 * (x - _xmin) / span, 3);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final i = lireNombre(_ma.text);
    final u = _unite.text.trim();
    final pct = i == null ? null : (i - 4) / 16 * 100;
    final horsPlage = i != null && (i < 3.8 || i > 20.5);
    return Scaffold(
      appBar: AppBar(title: const Text('Boucle 4–20 mA')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Bloc(
          child: Column(children: [
            Row(children: [
              Expanded(child: Champ(label: 'Échelle mini (4 mA)', ctrl: _min, onChanged: (_) => _depuisMa())),
              const SizedBox(width: 10),
              Expanded(child: Champ(label: 'Échelle maxi (20 mA)', ctrl: _max, onChanged: (_) => _depuisMa())),
            ]),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _unite,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Unité de la grandeur'),
              ),
            ),
            const Divider(color: kBord),
            const SizedBox(height: 8),
            Champ(label: 'Courant', ctrl: _ma, unite: 'mA', onChanged: (_) => _depuisMa()),
            Champ(label: 'Grandeur mesurée', ctrl: _val, unite: u, onChanged: (_) => _depuisVal()),
            if (pct != null) Resultat(label: 'Position dans l\u2019échelle', valeur: '${fr(pct, 1)} %', grand: true),
            if (horsPlage)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0x26F59E0B),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFF59E0B)),
                ),
                child: const Text('Hors de la plage de mesure (3,8 – 20,5 mA) : défaut du capteur ou de la boucle possible.',
                    style: TextStyle(color: Color(0xFFFCD34D))),
              ),
            const Formule([
              'Grandeur = mini + (I − 4) ÷ 16 × (maxi − mini)',
              'Courant = 4 + 16 × (grandeur − mini) ÷ (maxi − mini)',
            ]),
          ]),
        ),
      ]),
    );
  }
}

// ------------------------------------------------------------------ pressions

class PressionsPage extends StatefulWidget {
  const PressionsPage({super.key});

  @override
  State<PressionsPage> createState() => _PressionsPageState();
}

class _PressionsPageState extends State<PressionsPage> {
  // Facteurs vers le pascal. 1 mCE = 9 806,65 Pa (eau à 4 °C, g normale).
  static const _unites = <String, double>{
    'bar': 1e5,
    'mbar': 100,
    'kPa': 1e3,
    'MPa': 1e6,
    'mCE': 9806.65,
    'psi': 6894.757,
  };
  final _ctrl = TextEditingController(text: '1');
  String _de = 'bar';

  @override
  Widget build(BuildContext context) {
    final v = lireNombre(_ctrl.text);
    final pa = v == null ? null : v * _unites[_de]!;
    return Scaffold(
      appBar: AppBar(title: const Text('Pressions')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Bloc(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Champ(label: 'Valeur', ctrl: _ctrl, onChanged: (_) => setState(() {})),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final u in _unites.keys)
                ChoiceChip(label: Text(u), selected: _de == u, onSelected: (_) => setState(() => _de = u)),
            ]),
            const SizedBox(height: 14),
            const Divider(color: kBord),
            for (final u in _unites.keys)
              if (u != _de)
                Resultat(label: u, valeur: pa == null ? '—' : fr(pa / _unites[u]!, u == 'MPa' ? 4 : 3)),
            const Formule([
              '1 bar = 100 kPa = 0,1 MPa = 1 000 mbar',
              '1 bar ≈ 10,197 mCE ≈ 14,504 psi',
              '1 mCE = 9,806 65 kPa (colonne d\u2019eau à 4 °C)',
            ]),
          ]),
        ),
      ]),
    );
  }
}

// ------------------------------------------------------------------ puissances triphasées

class PuissancesPage extends StatefulWidget {
  const PuissancesPage({super.key});

  @override
  State<PuissancesPage> createState() => _PuissancesPageState();
}

class _PuissancesPageState extends State<PuissancesPage> {
  bool _depuisUI = true;
  final _u = TextEditingController(text: '10,5');
  final _i = TextEditingController(text: '2500');
  final _cos = TextEditingController(text: '0,9');
  final _p = TextEditingController(text: '40');
  final _q = TextEditingController(text: '15');

  @override
  Widget build(BuildContext context) {
    final u = lireNombre(_u.text);
    double? s, p, q, i, cos;
    if (_depuisUI) {
      i = lireNombre(_i.text);
      cos = lireNombre(_cos.text);
      if (u != null && i != null && cos != null && cos.abs() <= 1) {
        s = math.sqrt(3) * u * i / 1000; // MVA (kV × A / 1000)
        p = s * cos;
        q = s * math.sqrt(1 - cos * cos);
      }
    } else {
      p = lireNombre(_p.text);
      q = lireNombre(_q.text);
      if (p != null && q != null) {
        s = math.sqrt(p * p + q * q);
        cos = s == 0 ? null : p / s;
        if (u != null && u > 0) i = s * 1000 / (math.sqrt(3) * u);
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Puissances triphasées')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Bloc(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('U, I, cos φ')),
                ButtonSegment(value: false, label: Text('P, Q, U')),
              ],
              selected: {_depuisUI},
              onSelectionChanged: (v) => setState(() => _depuisUI = v.first),
            ),
            const SizedBox(height: 16),
            Champ(label: 'Tension entre phases U', ctrl: _u, unite: 'kV', onChanged: (_) => setState(() {})),
            if (_depuisUI) ...[
              Champ(label: 'Courant I', ctrl: _i, unite: 'A', onChanged: (_) => setState(() {})),
              Champ(label: 'cos φ', ctrl: _cos, onChanged: (_) => setState(() {})),
            ] else ...[
              Champ(label: 'Puissance active P', ctrl: _p, unite: 'MW', onChanged: (_) => setState(() {})),
              Champ(label: 'Puissance réactive Q', ctrl: _q, unite: 'Mvar', onChanged: (_) => setState(() {})),
            ],
            const Divider(color: kBord),
            Resultat(label: 'Apparente S', valeur: s == null ? '—' : '${fr(s)} MVA', grand: true),
            if (_depuisUI) ...[
              Resultat(label: 'Active P', valeur: p == null ? '—' : '${fr(p)} MW'),
              Resultat(label: 'Réactive Q', valeur: q == null ? '—' : '${fr(q)} Mvar'),
            ] else ...[
              Resultat(label: 'cos φ', valeur: cos == null ? '—' : fr(cos, 3)),
              Resultat(label: 'Courant I', valeur: i == null ? '—' : '${fr(i, 0)} A'),
            ],
            const Formule([
              'S = √3 × U × I',
              'P = S × cos φ     Q = S × sin φ',
              'S = √(P² + Q²)     cos φ = P ÷ S',
            ]),
            const SizedBox(height: 8),
            const Text('Le signe de Q (fourni ou absorbé) n\u2019est pas déduit du cos φ seul.',
                style: TextStyle(color: kGris, fontSize: 12)),
          ]),
        ),
      ]),
    );
  }
}
