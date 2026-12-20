// HydroPocket — calculateurs métier : résultat immédiat, dans les deux sens, formule visible.

import 'dart:math' as math;

import 'calculs.dart';
import 'outil_chrono.dart';
import 'outil_gray.dart';
import 'simulateurs/centrale_huile.dart';

import 'package:flutter/material.dart';

import 'theme.dart';

double? lireNombre(String s) => double.tryParse(s.trim().replaceAll(',', '.').replaceAll(' ', ''));
String fr(double x, [int d = 2]) => x.isFinite ? x.toStringAsFixed(d).replaceAll('.', ',') : '—';

class OutilInfo {
  const OutilInfo(this.id, this.nom, this.description, this.icone, this.motsCles, this.page, {this.court, this.categorie = 'Électricité'});
  final String id;
  final String categorie;
  final String? court;
  final String nom;
  final String description;
  final IconData icone;
  final String motsCles;
  final Widget Function() page;
}

final kOutils = <OutilInfo>[
  OutilInfo('boucle420', 'Boucle 4–20 mA', 'Courant et grandeur mesurée, dans les deux sens', Icons.speed_rounded,
      'capteur transmetteur echelle courant milliampere boucle instrumentation', () => const Boucle420Page(),
      court: '4–20 mA', categorie: 'Mesure et instrumentation'),
  OutilInfo('pt100', 'Sonde PT100', 'Résistance et température (CEI 60751)', Icons.thermostat_rounded,
      'pt100 sonde platine resistance temperature palier', pt100Page, court: 'PT100', categorie: 'Mesure et instrumentation'),
  OutilInfo('signal010', 'Signal 0–10 V', 'Tension et grandeur mesurée', Icons.show_chart_rounded, 'tension 0 10 volts signal analogique',
      page010, court: '0–10 V', categorie: 'Mesure et instrumentation'),
  OutilInfo('simhuile', 'Centrale d\u2019huile', 'Simulateur : pompes, accumulateur, distributeur et vannage', Icons.oil_barrel_outlined,
      'simulateur centrale huile pompe accumulateur distributeur vannage verrou limiteur pression regulation', () => const _PageSimulateurHuile(),
      court: 'Huile', categorie: 'Hydraulique'),
  OutilInfo('chronofuite', 'Chrono de fuite', 'Prélèvement chronométré : volume ÷ durée = débit', Icons.timer_outlined,
      'chrono chronometre fuite debit drain auscultation prelevement recipient seau volume temps', () => const ChronoFuitePage(),
      court: 'Chrono', categorie: 'Mesure et instrumentation'),
  OutilInfo('codegray', 'Code de Gray', 'Bits lus → valeur → grandeur', Icons.linear_scale_rounded,
      'code gray codeur position niveau cote bits binaire talon', () => const CodeGrayPage(), court: 'Gray', categorie: 'Mesure et instrumentation'),
  OutilInfo('pressions', 'Pressions', 'bar, mbar, kPa, MPa, mCE, psi', Icons.compress_rounded,
      'conversion pression hauteur colonne eau metre mce bar psi pascal', () => const PressionsPage(), categorie: 'Conversions'),
  OutilInfo('puissances', 'Puissances triphasées', 'U, I, cos φ et P, Q, S, dans les deux sens', Icons.bolt_rounded,
      'puissance active reactive apparente triphase cos phi mw mvar mva courant tension', () => const PuissancesPage(),
      court: 'Puissances', categorie: 'Électricité'),
  OutilInfo('synchronisme', 'Vitesse de synchronisme', 'Fréquence, pôles et vitesse', Icons.autorenew_rounded,
      'vitesse synchronisme poles frequence tours minute alternateur', synchronismePage, court: 'Synchronisme', categorie: 'Machines et réseau'),
  OutilInfo('statisme', 'Statisme', 'Écart de fréquence et puissance', Icons.tune_rounded, 'statisme frequence reglage primaire puissance',
      statismePage, categorie: 'Machines et réseau'),
  OutilInfo('hydraulique', 'Puissance hydraulique', 'Débit, chute et rendement', Icons.water_drop_outlined,
      'puissance hydraulique debit chute rendement turbine', hydrauliquePage, court: 'P hydraulique', categorie: 'Hydraulique'),
  OutilInfo('belier', 'Coup de bélier', 'Surpression de Joukowsky, aller-retour de l\u2019onde', Icons.waves_rounded,
      'coup belier surpression joukowsky celerite conduite forcee', belierPage, court: 'Bélier', categorie: 'Hydraulique'),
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
            for (final cat in const ['Mesure et instrumentation', 'Électricité', 'Machines et réseau', 'Hydraulique', 'Conversions']) ...[
              TitreSection(cat),
              for (final o in kOutils.where((o) => o.categorie == cat))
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
            ],
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text('Formules vérifiées par des tests sur des valeurs de référence. Résultats indicatifs : '
                  'les valeurs du site et les procédures prévalent.', style: Typo.discret),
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
        Expanded(flex: 5, child: Text(label, style: const TextStyle(color: kGris, fontSize: 15))),
        const SizedBox(width: 8),
        // La valeur se réduit plutôt que de déborder sur un écran étroit.
        Flexible(
          flex: 6,
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(valeur,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: grand ? 28 : 19,
                    fontWeight: FontWeight.w800,
                    color: grand ? kTurquoise : kTexte,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  )),
            ),
          ),
        ),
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

// ------------------------------------------------------------------ calculateur générique (formules dans calculs.dart)

class ChampCalcul {
  const ChampCalcul(this.cle, this.label, this.unite, this.defaut);
  final String cle;
  final String label;
  final String unite;
  final String defaut;
}

class ModeCalcul {
  const ModeCalcul({required this.nom, required this.champs, required this.calcul, required this.formule});
  final String nom;
  final List<ChampCalcul> champs;

  /// Renvoie les résultats (libellé, valeur formatée, mis en avant) ; null si une entrée manque.
  final List<(String, String, bool)>? Function(Map<String, double> v) calcul;
  final List<String> Function(Map<String, double> v) formule;
}

class CalculateurPage extends StatefulWidget {
  const CalculateurPage({super.key, required this.titre, required this.modes, this.note});
  final String titre;
  final List<ModeCalcul> modes;
  final String? note;

  @override
  State<CalculateurPage> createState() => _CalculateurPageState();
}

class _CalculateurPageState extends State<CalculateurPage> {
  int _mode = 0;
  final Map<String, TextEditingController> _ctrl = {};

  TextEditingController _c(ChampCalcul ch) => _ctrl.putIfAbsent(ch.cle, () => TextEditingController(text: ch.defaut));

  @override
  void dispose() {
    for (final c in _ctrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.modes[_mode];
    final valeurs = <String, double>{};
    var complet = true;
    for (final ch in m.champs) {
      final v = lireNombre(_c(ch).text);
      if (v == null) {
        complet = false;
      } else {
        valeurs[ch.cle] = v;
      }
    }
    List<(String, String, bool)>? res;
    if (complet) {
      try {
        res = m.calcul(valeurs);
      } catch (_) {
        res = null;
      }
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.titre)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          if (widget.modes.length > 1) ...[
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < widget.modes.length; i++)
                ChoiceChip(label: Text(widget.modes[i].nom), selected: i == _mode, onSelected: (_) => setState(() => _mode = i)),
            ]),
            const SizedBox(height: 14),
          ],
          for (final ch in m.champs) Champ(label: ch.label, ctrl: _c(ch), unite: ch.unite, onChanged: (_) => setState(() {})),
          Bloc(
            child: res == null
                ? const Text('Renseigne toutes les valeurs.', style: Typo.discret)
                : Column(children: [for (final (l, v, grand) in res) Resultat(label: l, valeur: v, grand: grand)]),
          ),
          if (res != null) Formule(m.formule(valeurs)),
          if (widget.note != null)
            Padding(padding: const EdgeInsets.only(top: 12), child: Text(widget.note!, style: Typo.discret.copyWith(fontSize: 12.5))),
        ],
      ),
    );
  }
}

Widget pt100Page() => CalculateurPage(
      titre: 'Sonde PT100',
      note: 'Norme CEI 60751 (R0 = 100 Ω). Mesure 2 fils : la résistance des câbles s\u2019ajoute (≈ 0,385 Ω par °C).',
      modes: [
        ModeCalcul(
          nom: 'Résistance → température',
          champs: const [ChampCalcul('r', 'Résistance mesurée', 'Ω', '107,79')],
          calcul: (v) => [('Température', '${fr(pt100Temperature(v['r']!), 2)} °C', true)],
          formule: (v) => ['R = R0 (1 + A·t + B·t²)  (t ≥ 0 °C)', 'A = 0,0039083 ; B = −0,0000005775', 'Inversion pour R = ${fr(v['r']!, 2)} Ω'],
        ),
        ModeCalcul(
          nom: 'Température → résistance',
          champs: const [ChampCalcul('t', 'Température', '°C', '20')],
          calcul: (v) => [('Résistance', '${fr(pt100Resistance(v['t']!), 3)} Ω', true)],
          formule: (v) => ['R = 100 × (1 + A·t + B·t²${v['t']! < 0 ? ' + C·(t − 100)·t³' : ''})', 't = ${fr(v['t']!, 1)} °C'],
        ),
      ],
    );

Widget synchronismePage() => CalculateurPage(
      titre: 'Vitesse de synchronisme',
      modes: [
        ModeCalcul(
          nom: 'Pôles → vitesse',
          champs: const [ChampCalcul('f', 'Fréquence', 'Hz', '50'), ChampCalcul('p', 'Paires de pôles', 'p', '10')],
          calcul: (v) => v['p']! <= 0
              ? null
              : [
                  ('Vitesse', '${fr(vitesseSynchronisme(v['f']!, v['p']!), 1)} tr/min', true),
                  ('Fréquence de rotation', '${fr(vitesseSynchronisme(v['f']!, v['p']!) / 60, 2)} Hz', false),
                ],
          formule: (v) => ['n = 60 × f / p', 'n = 60 × ${fr(v['f']!, 1)} / ${fr(v['p']!, 0)}'],
        ),
        ModeCalcul(
          nom: 'Vitesse → pôles',
          champs: const [ChampCalcul('f', 'Fréquence', 'Hz', '50'), ChampCalcul('n', 'Vitesse', 'tr/min', '300')],
          calcul: (v) => v['n']! <= 0 ? null : [('Paires de pôles', fr(paresDePolesPour(v['f']!, v['n']!), 2), true)],
          formule: (v) => ['p = 60 × f / n'],
        ),
      ],
    );

Widget hydrauliquePage() => CalculateurPage(
      titre: 'Puissance hydraulique',
      note: 'Chute nette (pertes de charge déduites). ρ = 1000 kg/m³ ; g = 9,80665 m/s².',
      modes: [
        ModeCalcul(
          nom: 'Q, H → P',
          champs: const [
            ChampCalcul('q', 'Débit', 'm³/s', '10'),
            ChampCalcul('h', 'Chute nette', 'm', '100'),
            ChampCalcul('r', 'Rendement global', '%', '90'),
          ],
          calcul: (v) => [
            ('Puissance utile', '${fr(puissanceHydraulique(v['q']!, v['h']!, rendement: v['r']! / 100) / 1e6, 2)} MW', true),
            ('Puissance hydraulique', '${fr(puissanceHydraulique(v['q']!, v['h']!) / 1e6, 2)} MW', false),
          ],
          formule: (v) => ['P = ρ × g × Q × H × η', '= 1000 × 9,81 × ${fr(v['q']!, 2)} × ${fr(v['h']!, 1)} × ${fr(v['r']! / 100, 2)}'],
        ),
      ],
    );

Widget belierPage() => CalculateurPage(
      titre: 'Coup de bélier',
      note: 'Majorant pour une fermeture plus rapide qu\u2019un aller-retour de l\u2019onde. Ordre de grandeur pédagogique : '
          'il ne remplace pas les études de l\u2019ouvrage.',
      modes: [
        ModeCalcul(
          nom: 'Surpression',
          champs: const [
            ChampCalcul('a', 'Célérité de l\u2019onde', 'm/s', '1000'),
            ChampCalcul('dv', 'Variation de vitesse de l\u2019eau', 'm/s', '1'),
            ChampCalcul('l', 'Longueur de conduite', 'm', '1000'),
          ],
          calcul: (v) => v['a']! <= 0
              ? null
              : [
                  ('Surpression maximale', '${fr(surpressionJoukowsky(v['a']!, v['dv']!) / 1e5, 1)} bar', true),
                  ('Soit', '${fr(surpressionJoukowsky(v['a']!, v['dv']!) / (rhoEau * g), 0)} mCE', false),
                  ('Aller-retour de l\u2019onde (2L/a)', '${fr(tempsAllerRetour(v['l']!, v['a']!), 2)} s', false),
                ],
          formule: (v) => ['ΔP = ρ × a × Δv  (Joukowsky)', 'T = 2L / a'],
        ),
      ],
    );

Widget statismePage() => CalculateurPage(
      titre: 'Statisme',
      modes: [
        ModeCalcul(
          nom: 'Écart de fréquence → puissance',
          champs: const [
            ChampCalcul('pn', 'Puissance nominale', 'MW', '100'),
            ChampCalcul('s', 'Statisme', '%', '4'),
            ChampCalcul('df', 'Écart de fréquence', 'Hz', '-0,1'),
            ChampCalcul('fn', 'Fréquence nominale', 'Hz', '50'),
          ],
          calcul: (v) => v['s']! <= 0 || v['fn']! <= 0
              ? null
              : [
                  ('Variation de puissance', '${fr(deltaPuissanceStatisme(pn: v['pn']!, fn: v['fn']!, deltaF: v['df']!, statismePct: v['s']!), 2)} MW', true),
                  ('En % de Pn', '${fr(deltaPuissanceStatisme(pn: 100, fn: v['fn']!, deltaF: v['df']!, statismePct: v['s']!), 2)} %', false),
                ],
          formule: (v) => ['ΔP / Pn = −(Δf / fn) / s', 'Une baisse de fréquence augmente la puissance.'],
        ),
      ],
    );

Widget page010() => CalculateurPage(
      titre: 'Signal 0–10 V',
      modes: [
        ModeCalcul(
          nom: 'Tension → grandeur',
          champs: const [
            ChampCalcul('debut', 'Début d\u2019échelle', '', '0'),
            ChampCalcul('fin', 'Fin d\u2019échelle', '', '100'),
            ChampCalcul('u', 'Tension mesurée', 'V', '5'),
          ],
          calcul: (v) => [('Grandeur', fr(grandeurDepuis010(v['u']!, v['debut']!, v['fin']!), 3), true), ('Échelle', '${fr(v['u']! * 10, 1)} %', false)],
          formule: (v) => ['x = début + U / 10 × (fin − début)', 'Pas de zéro vivant : 0 V ne distingue pas le minimum d\u2019un câble coupé.'],
        ),
      ],
    );


class _PageSimulateurHuile extends StatelessWidget {
  const _PageSimulateurHuile();
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Centrale d\u2019huile')),
        body: ListView(padding: const EdgeInsets.all(16), children: const [Bloc(child: SimulateurCentraleHuile())]),
      );
}
