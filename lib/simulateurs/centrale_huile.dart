// HydroPocket — simulateur générique de centrale d'huile de régulation.
// Deux pompes (principale et secours), un accumulateur air-huile, un limiteur de pression,
// un distributeur trois positions, le vérin de vannage et son verrou. Repères et valeurs fictifs :
// le simulateur explique un principe, il ne reproduit aucune installation.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../donnees/coffre.dart';
import '../donnees/modele.dart';
import '../theme.dart';
import 'socle.dart';

enum ModePompe { arret, auto, marche }

/// Modèle pas à pas, sans écran : volumes en litres, débits en L/s, pressions en bar.
class ModeleCentraleHuile {
  // Constantes fictives d'ordre de grandeur.
  static const volumeAccu = 400.0; // volume total de l'accumulateur
  static const constanteGaz = 12000.0; // p × V du gaz (isotherme) : 30 bar de précharge
  static const huileTotale = 700.0;
  static const debitPompe = 2.0;
  static const fuiteNormale = 0.05;
  static const fuiteDefaut = 1.5;
  static const consoVerin = 1.2; // pendant que le vérin bouge
  static const vitesseVerin = 0.05; // fraction de course par seconde : course complète en 20 s
  static const demarrageA = 54.0, arretA = 60.0;
  static const demarrageB = 50.0, arretB = 58.0;
  static const tarageLimiteur = 66.0;
  static const pressionManoeuvre = 35.0;
  static const alarmeBasse = 50.0;
  static const tresBasse = 42.0;
  static const bacheMini = 120.0;

  double huileAccu = 200; // 60 bar au départ
  double vannage = 0; // 0 fermé, 1 ouvert
  bool verrou = true;
  int distributeur = 0; // −1 fermer, 0 neutre, +1 ouvrir
  final modes = [ModePompe.auto, ModePompe.auto];
  final enMarche = [false, false];
  bool defautPompeA = false;
  bool fuite = false;
  bool limiteurOuvert = false;
  bool verinBouge = false;
  double temps = 0;

  static double pressionPour(double huile) => huile <= 0 ? 0 : constanteGaz / (volumeAccu - huile);
  static double get huileMaxi => volumeAccu - constanteGaz / tarageLimiteur;

  double get pression => pressionPour(huileAccu);
  double get bache => huileTotale - huileAccu;
  double get niveauAccu => huileAccu / volumeAccu;
  bool get bacheBasse => bache < bacheMini;
  bool get pressionBasse => pression < alarmeBasse;
  bool get pressionTresBasse => pression < tresBasse;
  bool get secoursEnMarche => enMarche[1] && modes[1] == ModePompe.auto;

  List<String> get alarmes => [
        if (pressionTresBasse) 'Pression très basse : sur un vrai groupe, arrêt d\u2019urgence',
        if (pressionBasse && !pressionTresBasse) 'Pression basse',
        if (secoursEnMarche) 'Pompe de secours démarrée',
        if (defautPompeA) 'Pompe A en défaut',
        if (limiteurOuvert) 'Limiteur ouvert : l\u2019huile retourne à la bâche',
        if (bacheBasse) 'Niveau bâche bas',
        if (verrou && distributeur != 0) 'Vannage verrouillé : il ne bouge pas',
        if (!verrou && distributeur != 0 && pression < pressionManoeuvre) 'Pression insuffisante pour manœuvrer',
      ];

  bool basculerVerrou() {
    if (!verrou) {
      if (vannage > 0.01) return false; // on ne verrouille que vannage fermé
      verrou = true;
      return true;
    }
    if (pression < pressionManoeuvre) return false; // le retrait du verrou est hydraulique
    verrou = false;
    huileAccu = math.max(0, huileAccu - 1.5);
    return true;
  }

  void _pilotePompes() {
    final p = pression;
    for (var i = 0; i < 2; i++) {
      if (i == 0 && defautPompeA) {
        enMarche[0] = false;
        continue;
      }
      switch (modes[i]) {
        case ModePompe.arret:
          enMarche[i] = false;
        case ModePompe.marche:
          enMarche[i] = true;
        case ModePompe.auto:
          final dem = i == 0 ? demarrageA : demarrageB;
          final arr = i == 0 ? arretA : arretB;
          if (p < dem) enMarche[i] = true;
          if (p >= arr) enMarche[i] = false;
      }
    }
  }

  void pas(double dt) {
    temps += dt;
    _pilotePompes();
    final aspiration = bache > 20;
    final qPompes = aspiration ? enMarche.where((m) => m).length * debitPompe : 0.0;
    verinBouge = false;
    var qVerin = 0.0;
    if (distributeur != 0 && !verrou && pression >= pressionManoeuvre) {
      final avant = vannage;
      vannage = (vannage + distributeur * vitesseVerin * dt).clamp(0.0, 1.0);
      if (vannage != avant) {
        verinBouge = true;
        qVerin = consoVerin;
      }
    }
    final qFuite = huileAccu > 0 ? fuiteNormale + (fuite ? fuiteDefaut : 0) : 0.0;
    var h = huileAccu + (qPompes - qVerin - qFuite) * dt;
    limiteurOuvert = false;
    if (h > huileMaxi) {
      h = huileMaxi;
      limiteurOuvert = qPompes > 0;
    }
    huileAccu = math.max(0, h);
  }
}

const kInfoCentraleHuile = InfoModele(
  id: 'centrale-huile',
  titre: 'Centrale d\u2019huile de régulation',
  equations: [
    'Gaz de l\u2019accumulateur à température constante : p × V(gaz) = constante (précharge 30 bar)',
    'Variation d\u2019huile = (débit des pompes − consommation des vérins − fuites) × durée',
    'Le limiteur plafonne la pression à son tarage en renvoyant l\u2019excédent à la bâche',
  ],
  hypotheses: [
    'Pompe A principale : démarre à 54 bar, s\u2019arrête à 60 bar ; pompe B secours : 50 et 58 bar',
    'Vérin de vannage : course complète en 20 s, 1,2 L/s consommés pendant le mouvement',
    'Manœuvre et retrait du verrou impossibles sous 35 bar',
  ],
  limites: [
    'Valeurs et repères fictifs : chaque installation a ses propres seuils et sa propre logique',
    'Ni régulateur de vitesse, ni efforts hydrauliques sur le vannage, ni appoint d\u2019air de l\u2019accumulateur',
    'Gaz supposé parfait et à température constante ; pertes de charge négligées',
  ],
  sources: ['Principes généraux d\u2019oléohydraulique (accumulateurs, limiteurs, distributeurs)'],
);

class _Scenario {
  const _Scenario(this.question, this.options, this.bonne, this.explication, this.preparer);
  final String question;
  final List<String> options;
  final int bonne;
  final String explication;
  final void Function(ModeleCentraleHuile) preparer;
}

final _scenarios = [
  _Scenario('Les deux pompes sont à l\u2019arrêt et on ouvre le vannage. Que se passe-t-il ?',
      ['Rien ne bouge', 'Le vannage s\u2019ouvre grâce à l\u2019accumulateur', 'La pression monte'], 1,
      'L\u2019accumulateur stocke assez d\u2019huile sous pression pour plusieurs manœuvres sans pompe : c\u2019est sa raison d\u2019être.',
      (m) {
    m.modes[0] = ModePompe.arret;
    m.modes[1] = ModePompe.arret;
    m.verrou = false;
    m.distributeur = 1;
  }),
  _Scenario('Pompe A en défaut, la pression baisse. Qui reprend la main ?',
      ['Personne : le groupe s\u2019arrête', 'La pompe B, en secours automatique', 'Le limiteur'], 1,
      'La pompe de secours démarre sur un seuil plus bas que la principale. L\u2019alarme « secours démarré » signale qu\u2019il faut chercher pourquoi la principale ne suffit plus.',
      (m) {
    m.defautPompeA = true;
    m.huileAccu = 165;
  }),
  _Scenario('Pompe A forcée en marche, aucune consommation. Où va l\u2019huile une fois l\u2019accumulateur plein ?',
      ['La pression monte sans limite', 'Elle retourne à la bâche par le limiteur', 'La pompe s\u2019arrête seule'], 1,
      'En marche forcée, la pompe ne s\u2019arrête plus sur la pression : c\u2019est le limiteur qui protège le circuit. L\u2019huile y chauffe, d\u2019où l\u2019intérêt du mode automatique.',
      (m) => m.modes[0] = ModePompe.marche),
];

class SimulateurCentraleHuile extends StatefulWidget {
  const SimulateurCentraleHuile({super.key});
  @override
  State<SimulateurCentraleHuile> createState() => _SimulateurCentraleHuileState();
}

class _SimulateurCentraleHuileState extends State<SimulateurCentraleHuile> {
  var _m = ModeleCentraleHuile();
  Timer? _tic;
  int _vitesse = 2;
  bool _pause = false;
  final Map<int, int> _reponses = {};

  @override
  void initState() {
    super.initState();
    _tic = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (_pause || !mounted) return;
      setState(() {
        for (var i = 0; i < _vitesse; i++) {
          _m.pas(0.1);
        }
      });
    });
  }

  @override
  void dispose() {
    _tic?.cancel();
    super.dispose();
  }

  String _b(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

  Future<void> _repondre(int i, int choix) async {
    setState(() {
      _reponses[i] = choix;
      _m = ModeleCentraleHuile();
      _scenarios[i].preparer(_m);
      _pause = false;
    });
    if (_reponses.length == _scenarios.length) {
      final bonnes = [for (final e in _reponses.entries) if (_scenarios[e.key].bonne == e.value) 1].length;
      final c = Coffre.instance;
      await c.modifier(() => c.donnees.resultats.add(ResultatExercice(exercice: 'sim-centrale-huile', date: DateTime.now(), score: bonnes / _scenarios.length)));
    }
  }

  Widget _mesure(String label, String valeur, {Color couleur = kTexte, Key? key}) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: kGris, fontSize: 12.5)),
          FittedBox(child: Text(valeur, key: key, style: Typo.chiffre.copyWith(fontSize: 21, color: couleur))),
        ]),
      );

  Widget _pompe(int i) {
    final nom = i == 0 ? 'Pompe A (principale)' : 'Pompe B (secours)';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(Icons.circle, size: 12, color: _m.enMarche[i] ? kVert : (i == 0 && _m.defautPompeA ? kRouge : kGrisFonce)),
          const SizedBox(width: 8),
          Expanded(child: Text(nom, style: const TextStyle(fontSize: 14))),
          Text(_m.enMarche[i] ? 'en marche' : 'à l\u2019arrêt', style: TextStyle(fontSize: 12.5, color: _m.enMarche[i] ? kVert : kGris)),
        ]),
        const SizedBox(height: 4),
        SegmentedButton<ModePompe>(
          key: ValueKey('mode-pompe-$i'),
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
          segments: const [
            ButtonSegment(value: ModePompe.arret, label: Text('Arrêt')),
            ButtonSegment(value: ModePompe.auto, label: Text('Auto')),
            ButtonSegment(value: ModePompe.marche, label: Text('Marche')),
          ],
          selected: {_m.modes[i]},
          onSelectionChanged: (s) => setState(() => _m.modes[i] = s.first),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = _m;
    final p = m.pression;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const BandeauSimulation(),
      const SizedBox(height: 10),
      Row(children: [
        _mesure('Pression', '${_b(p)} bar', key: const ValueKey('sim-huile-pression'),
            couleur: m.pressionTresBasse ? kRouge : (m.pressionBasse ? kAmbre : kTexte)),
        _mesure('Huile accu', '${m.huileAccu.round()} L'),
        _mesure('Bâche', '${m.bache.round()} L', couleur: m.bacheBasse ? kAmbre : kTexte),
        _mesure('Vannage', '${(m.vannage * 100).round()} %', key: const ValueKey('sim-huile-vannage')),
      ]),
      const SizedBox(height: 8),
      AspectRatio(
        aspectRatio: 1.18,
        child: CustomPaint(painter: _Synoptique(m)),
      ),
      const SizedBox(height: 6),
      for (final a in m.alarmes)
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Row(children: [
            Icon(Icons.warning_amber_rounded, size: 16, color: a.startsWith('Pression très') ? kRouge : kAmbre),
            const SizedBox(width: 6),
            Expanded(child: Text(a, style: TextStyle(fontSize: 13.5, color: a.startsWith('Pression très') ? kRouge : kAmbre))),
          ]),
        ),
      const SizedBox(height: 8),
      const Text('POMPES', style: Typo.section),
      _pompe(0),
      _pompe(1),
      const SizedBox(height: 14),
      const Text('DISTRIBUTEUR DU VANNAGE', style: Typo.section),
      const SizedBox(height: 6),
      SegmentedButton<int>(
        key: const ValueKey('distributeur'),
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: -1, label: Text('Fermer'), icon: Icon(Icons.chevron_left_rounded)),
          ButtonSegment(value: 0, label: Text('Neutre')),
          ButtonSegment(value: 1, label: Text('Ouvrir'), icon: Icon(Icons.chevron_right_rounded)),
        ],
        selected: {m.distributeur},
        onSelectionChanged: (s) => setState(() => m.distributeur = s.first),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        key: const ValueKey('verrou'),
        onPressed: () {
          final ok = setStateRetour(m.basculerVerrou);
          if (!ok) {
            annoncer(context, m.verrou ? 'Pression insuffisante pour retirer le verrou' : 'On ne verrouille que vannage fermé');
          }
        },
        icon: Icon(m.verrou ? Icons.lock_rounded : Icons.lock_open_rounded, color: m.verrou ? kAmbre : kVert),
        label: Text(m.verrou ? 'Verrou engagé : le retirer' : 'Verrou retiré : l\u2019engager'),
      ),
      const SizedBox(height: 14),
      const Text('DÉFAUTS ET VITESSE', style: Typo.section),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: const Text('Pompe A en défaut'),
        value: m.defautPompeA,
        onChanged: (v) => setState(() => m.defautPompeA = v),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: const Text('Fuite importante sur le circuit'),
        value: m.fuite,
        onChanged: (v) => setState(() => m.fuite = v),
      ),
      Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        for (final v in const [1, 2, 5])
          ChoiceChip(label: Text('× $v'), selected: _vitesse == v, onSelected: (_) => setState(() => _vitesse = v)),
        IconButton(
          tooltip: _pause ? 'Reprendre' : 'Pause',
          onPressed: () => setState(() => _pause = !_pause),
          icon: Icon(_pause ? Icons.play_arrow_rounded : Icons.pause_rounded),
        ),
        TextButton.icon(
          onPressed: () => setState(() => _m = ModeleCentraleHuile()),
          icon: const Icon(Icons.restart_alt_rounded),
          label: const Text('Remettre à zéro'),
        ),
      ]),
      const SizedBox(height: 14),
      const Text('PRÉDIS, PUIS OBSERVE', style: Typo.section),
      for (var i = 0; i < _scenarios.length; i++) _carteScenario(i),
      const SizedBox(height: 4),
      const FicheModele(kInfoCentraleHuile),
    ]);
  }

  bool setStateRetour(bool Function() f) {
    late bool r;
    setState(() => r = f());
    return r;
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
          Text('${r == sc.bonne ? 'Juste.' : 'Pas tout à fait.'} ${sc.explication} Le synoptique rejoue la situation.',
              style: Typo.corps.copyWith(fontSize: 14, color: r == sc.bonne ? kVert : kAmbre)),
        ],
      ]),
    );
  }
}

/// Synoptique : bâche, pompes, clapets, limiteur, accumulateur, distributeur, vérin et verrou.
class _Synoptique extends CustomPainter {
  _Synoptique(this.m);
  final ModeleCentraleHuile m;

  static const _huile = Color(0xFFF5B455);
  static const _gaz = Color(0xFF3D8BFF);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 360;
    Offset o(double x, double y) => Offset(x * k, y * k);
    final sousPression = m.pression >= ModeleCentraleHuile.pressionManoeuvre;
    final hp = Paint()
      ..color = (sousPression ? kRouge : kGrisFonce)
      ..strokeWidth = 2.6 * k
      ..style = PaintingStyle.stroke;
    final retour = Paint()
      ..color = kVert.withValues(alpha: 0.7)
      ..strokeWidth = 2 * k
      ..style = PaintingStyle.stroke;
    final trait = Paint()
      ..color = kGris
      ..strokeWidth = 1.4 * k
      ..style = PaintingStyle.stroke;

    void texte(String t, Offset p, {double taille = 10.5, Color c = kGris, bool centre = true}) {
      final tp = TextPainter(
        text: TextSpan(text: t, style: TextStyle(fontFamily: 'Manrope', color: c, fontSize: taille * k, fontWeight: FontWeight.w600)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, centre ? p - Offset(tp.width / 2, tp.height / 2) : p);
    }

    // Bâche.
    final bache = Rect.fromLTWH(12 * k, 228 * k, 150 * k, 56 * k);
    final fracB = (m.bache / ModeleCentraleHuile.huileTotale).clamp(0.0, 1.0);
    canvas.drawRect(Rect.fromLTRB(bache.left, bache.bottom - bache.height * fracB, bache.right, bache.bottom), Paint()..color = _huile.withValues(alpha: 0.55));
    canvas.drawRect(bache, trait);
    texte('Bâche', o(87, 297), c: m.bacheBasse ? kAmbre : kGris);

    // Pompes et clapets.
    for (var i = 0; i < 2; i++) {
      final x = i == 0 ? 50.0 : 124.0;
      canvas.drawLine(o(x, 228), o(x, 196), m.enMarche[i] ? retour : trait);
      final c = o(x, 182);
      final couleur = m.enMarche[i] ? kVert : (i == 0 && m.defautPompeA ? kRouge : kGrisFonce);
      canvas.drawCircle(c, 14 * k, Paint()..color = couleur.withValues(alpha: 0.25));
      canvas.drawCircle(c, 14 * k, trait..color = couleur);
      final tri = Path()
        ..moveTo(c.dx, c.dy - 9 * k)
        ..lineTo(c.dx - 6 * k, c.dy + 2 * k)
        ..lineTo(c.dx + 6 * k, c.dy + 2 * k)
        ..close();
      canvas.drawPath(tri, Paint()..color = couleur);
      trait.color = kGris;
      texte(i == 0 ? 'A' : 'B', o(x + 22, 186), c: couleur, taille: 12);
      canvas.drawLine(o(x, 168), o(x, 120), hp);
      // Clapet anti-retour : bille sur son siège.
      final cl = o(x, 146);
      canvas.drawCircle(cl, 4.5 * k, Paint()..color = kFond);
      canvas.drawCircle(cl, 4.5 * k, trait);
      canvas.drawLine(cl + Offset(-6 * k, 6 * k), cl + Offset(0, 0), trait);
      canvas.drawLine(cl + Offset(6 * k, 6 * k), cl + Offset(0, 0), trait);
    }

    // Collecteur haute pression.
    canvas.drawLine(o(50, 120), o(300, 120), hp);

    // Limiteur de pression, retour à la bâche.
    final lim = Rect.fromCenter(center: o(178, 165), width: 22 * k, height: 26 * k);
    canvas.drawLine(o(178, 120), o(178, lim.top / k), hp);
    canvas.drawRect(lim, Paint()..color = (m.limiteurOuvert ? kAmbre : kFond));
    canvas.drawRect(lim, trait);
    canvas.drawLine(o(170, 172), o(186, 158), Paint()
      ..color = m.limiteurOuvert ? kFond : kGris
      ..strokeWidth = 1.6 * k);
    canvas.drawLine(o(178, lim.bottom / k), o(178, 210), retour);
    canvas.drawLine(o(178, 210), o(150, 210), retour);
    canvas.drawLine(o(150, 210), o(150, 228), retour);
    texte('Limiteur', o(212, 165), c: m.limiteurOuvert ? kAmbre : kGris, taille: 9.5);

    // Accumulateur air-huile.
    final acc = RRect.fromRectAndRadius(Rect.fromLTWH(206 * k, 14 * k, 50 * k, 92 * k), Radius.circular(22 * k));
    canvas.save();
    canvas.clipRRect(acc);
    canvas.drawRect(acc.outerRect, Paint()..color = _gaz.withValues(alpha: 0.35));
    final hh = acc.height * m.niveauAccu;
    canvas.drawRect(Rect.fromLTRB(acc.left, acc.bottom - hh, acc.right, acc.bottom), Paint()..color = _huile.withValues(alpha: 0.85));
    canvas.restore();
    canvas.drawRRect(acc, trait);
    canvas.drawLine(o(231, 106), o(231, 120), hp);
    texte('Air', o(231, 30), c: kTexte, taille: 10);
    texte('${m.pression.toStringAsFixed(0)} bar', o(160, 40), c: m.pressionBasse ? kAmbre : kTexte, taille: 13);
    texte('Accumulateur', o(160, 56), taille: 9);

    // Distributeur trois positions.
    canvas.drawLine(o(300, 120), o(300, 112), hp);
    for (var c = 0; c < 3; c++) {
      final r = Rect.fromLTWH((272 + c * 20) * k, 92 * k, 20 * k, 20 * k);
      final actif = m.distributeur == c - 1;
      canvas.drawRect(r, Paint()..color = actif ? kTurquoise.withValues(alpha: 0.35) : kFond);
      canvas.drawRect(r, trait);
    }
    texte('◀', o(282, 102), c: kTexte, taille: 9);
    texte('—', o(302, 102), c: kTexte, taille: 9);
    texte('▶', o(322, 102), c: kTexte, taille: 9);
    texte('Distributeur', o(302, 82), taille: 9);
    // Liaisons vers les deux chambres du vérin.
    final alimOuvre = m.distributeur == 1 && sousPression;
    final alimFerme = m.distributeur == -1 && sousPression;
    // Ouvrir : pression côté fond (gauche), la tige sort ; l'autre chambre retourne à la bâche.
    final bouge = m.verinBouge;
    canvas.drawLine(o(286, 112), o(286, 232), alimOuvre ? hp : (alimFerme && bouge ? retour : trait));
    canvas.drawLine(o(318, 112), o(318, 232), alimFerme ? hp : (alimOuvre && bouge ? retour : trait));

    // Vérin de vannage : la tige sort vers la droite à l'ouverture.
    final cyl = Rect.fromLTWH(270 * k, 232 * k, 64 * k, 26 * k);
    canvas.drawRect(cyl, Paint()..color = _huile.withValues(alpha: 0.3));
    canvas.drawRect(cyl, trait);
    final xp = cyl.left + (8 + 44 * m.vannage) * k;
    canvas.drawRect(Rect.fromLTWH(xp, cyl.top + 2 * k, 6 * k, cyl.height - 4 * k), Paint()..color = kGris);
    canvas.drawRect(Rect.fromLTWH(xp + 6 * k, cyl.center.dy - 3 * k, cyl.right - xp - 6 * k + 14 * k, 6 * k), Paint()..color = const Color(0xFFCBD5E1));
    texte('Vérin de vannage · ${(m.vannage * 100).round()} %', o(296, 270), taille: 9.5, c: m.verinBouge ? kTurquoise : kGris);

    // Verrou.
    final ver = Rect.fromLTWH(338 * k, 236 * k, 16 * k, 18 * k);
    canvas.drawRect(ver, Paint()..color = m.verrou ? kAmbre : kVert.withValues(alpha: 0.4));
    texte(m.verrou ? 'Verrou' : 'Libre', o(346, 292), taille: 9, c: m.verrou ? kAmbre : kVert);
  }

  @override
  bool shouldRepaint(_Synoptique old) => true;
}
