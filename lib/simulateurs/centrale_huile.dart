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
  static const constanteGaz = 12000.0; // p × V du gaz (isotherme) au départ : 30 bar de précharge
  static const niveauHaut = 240.0; // contact NH : ouvre l'appoint d'air
  static const finAppoint = 205.0; // l'appoint se referme sous ce volume d'huile
  static const niveauBas = 40.0; // en dessous, risque de passage d'air dans le circuit
  static const debitAppoint = 60.0; // bar·L/s d'air ajoutés
  static const fuiteAir = 15.0; // bar·L/s perdus en cas de défaut
  static const pressionAppointMaxi = 62.0; // pas d'appoint au-dessus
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
  static const alarmeFiltre = 3.0; // ΔP du filtre qui fait basculer le pressostat différentiel

  double huileAccu = 200; // 60 bar au départ
  double vannage = 0; // 0 fermé, 1 ouvert
  bool verrou = true;
  int distributeur = 0; // −1 fermer, 0 neutre, +1 ouvrir
  final modes = [ModePompe.marche, ModePompe.auto];
  final enMarche = [false, false];
  bool defautPompeA = false;
  bool fuite = false;
  // Intermittence : la pompe A tourne en continu ; une électrovanne la met « à vide »
  // (refoulement renvoyé à la bâche) au-dessus de 60 bar et « en charge » sous 54 bar.
  bool enCharge = true;
  bool intermittenceBloquee = false; // défaut : reste en charge
  double colmatage = 0; // 0 propre, 1 très colmaté
  bool regulateur = false;
  double consigne = 0; // ouverture demandée au régulateur, 0 à 1
  bool limiteurOuvert = false;
  bool verinBouge = false;
  double temps = 0;

  /// Quantité d'air dans l'accumulateur (p × V du gaz) : elle baisse si l'air fuit, monte à l'appoint.
  double gaz = constanteGaz;
  bool fuiteAirAccu = false;
  bool appointHorsService = false;
  bool appointOuvert = false;

  double pressionPour(double huile) => huile <= 0 ? 0 : gaz / (volumeAccu - huile);
  double get huileMaxi => volumeAccu - gaz / tarageLimiteur;
  double get precharge => gaz / volumeAccu;
  bool get niveauAccuHaut => huileAccu > niveauHaut;
  bool get niveauAccuBas => huileAccu < niveauBas;

  /// Huile utilisable entre la pression actuelle et le seuil de manœuvre : la réserve pour manœuvrer.
  double get reserve => math.max(0, huileAccu - (volumeAccu - gaz / pressionManoeuvre));

  double get pression => pressionPour(huileAccu);
  double get bache => huileTotale - huileAccu;
  double get niveauAccu => huileAccu / volumeAccu;
  bool get bacheBasse => bache < bacheMini;
  bool get pressionBasse => pression < alarmeBasse;
  bool get pressionTresBasse => pression < tresBasse;
  bool get secoursEnMarche => enMarche[1] && modes[1] == ModePompe.auto;
  double get deltaPFiltre => (enMarche.any((e) => e) ? 0.4 + 6 * colmatage * colmatage : 0);
  bool get filtreColmate => deltaPFiltre >= alarmeFiltre;
  bool get pompeAVide => enMarche[0] && !intermittenceBloquee && !enCharge;

  /// Pressostats fictifs : nom, rôle, seuil et état du contact (vrai = seuil franchi).
  List<(String, String, String, bool)> get pressostats => [
        ('PS1', 'Intermittence pompe A', 'à vide ≥ 60 · en charge < 54 bar', !enCharge),
        ('PS2', 'Démarrage du secours', '< 50 bar', pression < demarrageB),
        ('PS3', 'Pression très basse', '< 42 bar', pressionTresBasse),
        ('PSD', 'Colmatage du filtre (différentiel)', 'ΔP ≥ 3 bar', filtreColmate),
        ('NH', 'Niveau haut accumulateur : appoint d\u2019air', '> 240 L d\u2019huile', niveauAccuHaut),
      ];

  List<String> get alarmes => [
        if (pressionTresBasse) 'Pression très basse : sur un vrai groupe, arrêt d\u2019urgence',
        if (pressionBasse && !pressionTresBasse) 'Pression basse',
        if (secoursEnMarche) 'Pompe de secours démarrée',
        if (defautPompeA) 'Pompe A en défaut',
        if (limiteurOuvert) 'Limiteur ouvert : l\u2019huile retourne à la bâche',
        if (intermittenceBloquee) 'Intermittence bloquée en charge',
        if (filtreColmate) 'Filtre colmaté',
        if (appointOuvert) 'Niveau haut accumulateur : appoint d\u2019air en cours',
        if (niveauAccuHaut && !appointOuvert) 'Niveau haut accumulateur : manque d\u2019air',
        if (niveauAccuBas && huileAccu > 0) 'Niveau bas accumulateur : risque d\u2019air dans le circuit',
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
    final p = pression;
    if (p < demarrageA) enCharge = true;
    if (p >= arretA) enCharge = false;
    final aspiration = bache > 20;
    final filtre = 1 - 0.7 * colmatage;
    final chargeA = enMarche[0] && (intermittenceBloquee || enCharge);
    final qPompes = aspiration ? ((chargeA ? 1 : 0) + (enMarche[1] ? 1 : 0)) * debitPompe * filtre : 0.0;
    if (regulateur && !verrou) {
      final e = consigne - vannage;
      distributeur = e > 0.01 ? 1 : (e < -0.01 ? -1 : 0);
    } else if (regulateur) {
      distributeur = 0;
    }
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
    // Air de l'accumulateur : fuite éventuelle, appoint automatique sur niveau haut.
    if (fuiteAirAccu) gaz = math.max(2000, gaz - fuiteAir * dt);
    if (huileAccu > niveauHaut) appointOuvert = true;
    if (huileAccu < finAppoint) appointOuvert = false;
    if (appointHorsService) appointOuvert = false;
    if (appointOuvert && pression < pressionAppointMaxi) gaz += debitAppoint * dt;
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
    'Pompe A en marche continue avec intermittence : en charge sous 54 bar, à vide à 60 bar (PS1)',
    'Pompe B en secours automatique : démarre sous 50 bar (PS2), s\u2019arrête à 58 bar',
    'Filtre au refoulement : sa perte de charge croît avec le colmatage et réduit le débit utile',
    'Régulateur : il commande le distributeur pour amener le vannage à la consigne',
    'Appoint d\u2019air : s\u2019ouvre sur niveau haut (240 L), se ferme sous 205 L, jamais au-dessus de 62 bar',
    'Vérin de vannage : course complète en 20 s, 1,2 L/s consommés pendant le mouvement',
    'Manœuvre et retrait du verrou impossibles sous 35 bar',
  ],
  limites: [
    'Valeurs et repères fictifs : chaque installation a ses propres seuils et sa propre logique',
    'Ni régulateur de vitesse réel, ni efforts hydrauliques sur le vannage',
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
  _Scenario('L\u2019intermittence reste bloquée en charge. Où va l\u2019huile une fois l\u2019accumulateur plein ?',
      ['La pression monte sans limite', 'Elle retourne à la bâche par le limiteur', 'La pompe s\u2019arrête seule'], 1,
      'Sans mise à vide, la pompe débite en permanence et c\u2019est le limiteur qui protège le circuit. L\u2019huile y chauffe : d\u2019où l\u2019alarme.',
      (m) => m.intermittenceBloquee = true),
  _Scenario('L\u2019accumulateur perd son air et l\u2019appoint est hors service. Que devient la réserve pour manœuvrer ?',
      ['Elle augmente : il y a plus d\u2019huile', 'Elle diminue : moins d\u2019air, moins d\u2019huile restituée', 'Elle ne change pas'], 1,
      'À pression égale, moins d\u2019air veut dire plus d\u2019huile dans l\u2019accumulateur, mais c\u2019est la détente de l\u2019air qui chasse l\u2019huile : avec moins d\u2019air, la pression chute plus vite pendant une manœuvre. D\u2019où le contact de niveau haut qui déclenche l\u2019appoint.',
      (m) {
    m.fuiteAirAccu = true;
    m.appointHorsService = true;
  }),
  _Scenario('Filtre très colmaté, on ouvre le vannage. Que remarque-t-on ?',
      ['Rien de particulier', 'ΔP du filtre en alarme, la pression baisse et le secours finit par démarrer', 'Le vannage s\u2019ouvre plus vite'], 1,
      'Le filtre colmaté freine le débit de la pompe : elle ne compense plus la consommation du vérin. Le pressostat différentiel signale le colmatage avant que la pression ne s\u2019effondre.',
      (m) {
    m.colmatage = 0.85;
    m.verrou = false;
    m.distributeur = 1;
  }),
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
          Text(
              !_m.enMarche[i]
                  ? 'à l\u2019arrêt'
                  : i == 0
                      ? (_m.pompeAVide ? 'en marche · à vide' : 'en marche · en charge')
                      : 'en marche',
              key: ValueKey('etat-pompe-$i'),
              style: TextStyle(fontSize: 12.5, color: _m.enMarche[i] ? kVert : kGris)),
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
        _mesure('Huile accu', '${m.huileAccu.round()} L', couleur: m.niveauAccuHaut || m.niveauAccuBas ? kAmbre : kTexte),
        _mesure('Réserve', '${m.reserve.round()} L', key: const ValueKey('sim-huile-reserve')),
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
      const Text('PRESSOSTATS ET NIVEAU', style: Typo.section),
      const SizedBox(height: 4),
      for (final ps in m.pressostats)
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Row(children: [
            Container(
              width: 34,
              padding: const EdgeInsets.symmetric(vertical: 3),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: (ps.$4 ? kAmbre : kGrisFonce).withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(ps.$1, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: ps.$4 ? kAmbre : kGris)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(ps.$2, style: const TextStyle(fontSize: 13.5)),
                Text(ps.$3, style: const TextStyle(fontSize: 12, color: kGris)),
              ]),
            ),
            Text(ps.$4 ? 'basculé' : 'repos', style: TextStyle(fontSize: 12.5, color: ps.$4 ? kAmbre : kGris)),
          ]),
        ),
      const SizedBox(height: 14),
      const Text('COMMANDE DU VANNAGE', style: Typo.section),
      const SizedBox(height: 6),
      SegmentedButton<bool>(
        key: const ValueKey('mode-commande'),
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: false, label: Text('Manuel')),
          ButtonSegment(value: true, label: Text('Régulateur')),
        ],
        selected: {m.regulateur},
        onSelectionChanged: (s) => setState(() {
          m.regulateur = s.first;
          m.consigne = m.vannage;
          if (!m.regulateur) m.distributeur = 0;
        }),
      ),
      if (m.regulateur) ...[
        const SizedBox(height: 8),
        Row(children: [
          const Expanded(child: Text('Consigne d\u2019ouverture', style: TextStyle(color: kGris, fontSize: 14))),
          Text('${(m.consigne * 100).round()} %', style: Typo.chiffre.copyWith(fontSize: 18)),
        ]),
        Slider(
          key: const ValueKey('consigne'),
          value: m.consigne,
          divisions: 20,
          onChanged: (v) => setState(() => m.consigne = v),
        ),
        const Text('Le régulateur pilote le distributeur jusqu\u2019à ce que le vannage rejoigne la consigne.', style: Typo.discret),
      ],
      const SizedBox(height: 10),
      SegmentedButton<int>(
        key: const ValueKey('distributeur'),
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: -1, label: Text('Fermer'), icon: Icon(Icons.chevron_left_rounded)),
          ButtonSegment(value: 0, label: Text('Neutre')),
          ButtonSegment(value: 1, label: Text('Ouvrir'), icon: Icon(Icons.chevron_right_rounded)),
        ],
        selected: {m.distributeur},
        onSelectionChanged: m.regulateur ? null : (s) => setState(() => m.distributeur = s.first),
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
        title: const Text('Intermittence bloquée en charge'),
        value: m.intermittenceBloquee,
        onChanged: (v) => setState(() => m.intermittenceBloquee = v),
      ),
      Row(children: [
        const Expanded(child: Text('Colmatage du filtre', style: TextStyle(fontSize: 14))),
        Text('ΔP ${_b(m.deltaPFiltre)} bar', style: TextStyle(fontSize: 13, color: m.filtreColmate ? kAmbre : kGris)),
      ]),
      Slider(value: m.colmatage, divisions: 20, onChanged: (v) => setState(() => m.colmatage = v)),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: const Text('Fuite d\u2019air sur l\u2019accumulateur'),
        value: m.fuiteAirAccu,
        onChanged: (v) => setState(() => m.fuiteAirAccu = v),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: const Text('Appoint d\u2019air hors service'),
        value: m.appointHorsService,
        onChanged: (v) => setState(() => m.appointHorsService = v),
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

    // Électrovanne d'intermittence de la pompe A : à vide, le refoulement retourne à la bâche.
    final aVide = m.pompeAVide;
    canvas.drawLine(o(50, 160), o(80, 160), m.enMarche[0] ? (aVide ? retour : hp) : trait);
    final iv = Rect.fromCenter(center: o(86, 160), width: 14 * k, height: 14 * k);
    canvas.drawRect(iv, Paint()..color = aVide ? kVert.withValues(alpha: 0.5) : (m.intermittenceBloquee ? kRouge.withValues(alpha: 0.5) : kFond));
    canvas.drawRect(iv, trait);
    canvas.drawLine(o(86, 167), o(86, 228), aVide ? retour : trait);
    texte('Interm.', o(86, 147), taille: 8.5, c: aVide ? kVert : kGris);

    // Filtre au refoulement : losange qui vire à l'ambre quand il colmate.
    final fc = o(150, 120);
    final los = Path()
      ..moveTo(fc.dx, fc.dy - 9 * k)
      ..lineTo(fc.dx + 9 * k, fc.dy)
      ..lineTo(fc.dx, fc.dy + 9 * k)
      ..lineTo(fc.dx - 9 * k, fc.dy)
      ..close();
    canvas.drawPath(los, Paint()..color = Color.lerp(kFond, kAmbre, m.colmatage)!);
    canvas.drawPath(los, trait);
    canvas.drawLine(fc + Offset(-9 * k, 0), fc + Offset(9 * k, 0), Paint()
      ..color = kGris
      ..strokeWidth = 1 * k
      ..style = PaintingStyle.stroke);
    texte('Filtre', o(150, 104), taille: 8.5, c: m.filtreColmate ? kAmbre : kGris);

    // Pressostats sur le collecteur.
    final ps = o(262, 136);
    canvas.drawLine(o(262, 120), o(262, 128), trait);
    canvas.drawCircle(ps, 8 * k, Paint()..color = m.pressostats.any((x) => x.$4) ? kAmbre.withValues(alpha: 0.4) : kFond);
    canvas.drawCircle(ps, 8 * k, trait);
    texte('PS', ps, taille: 8, c: kTexte);

    // Régulateur : signal (tirets) vers le distributeur.
    final reg = Rect.fromLTWH(272 * k, 26 * k, 60 * k, 22 * k);
    canvas.drawRRect(RRect.fromRectAndRadius(reg, Radius.circular(5 * k)), Paint()..color = m.regulateur ? kTurquoise.withValues(alpha: 0.25) : kFond);
    canvas.drawRRect(RRect.fromRectAndRadius(reg, Radius.circular(5 * k)), trait);
    texte('Régulateur', reg.center, taille: 8.5, c: m.regulateur ? kTurquoise : kGris);
    final sig = Paint()
      ..color = m.regulateur ? kTurquoise : kGrisFonce
      ..strokeWidth = 1.2 * k;
    for (var y = 48.0; y < 76; y += 6) {
      canvas.drawLine(o(302, y), o(302, y + 3), sig);
    }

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
    texte('${m.pression.toStringAsFixed(0)} bar', o(160, 60), c: m.pressionBasse ? kAmbre : kTexte, taille: 13);
    texte('Accumulateur', o(160, 76), taille: 9);
    // Repères de niveau NH (appoint) et NB.
    for (final (v, nom) in [(ModeleCentraleHuile.niveauHaut, 'NH'), (ModeleCentraleHuile.niveauBas, 'NB')]) {
      final y = acc.bottom - acc.height * v / ModeleCentraleHuile.volumeAccu;
      canvas.drawLine(Offset(acc.right - 6 * k, y), Offset(acc.right + 4 * k, y), Paint()
        ..color = kTexte
        ..strokeWidth = 1.2 * k);
      texte(nom, Offset(acc.right + 12 * k, y), taille: 8, c: kGris);
    }
    // Arrivée d'air comprimé et électrovanne d'appoint.
    final air = Paint()
      ..color = m.appointOuvert ? _gaz : kGrisFonce
      ..strokeWidth = 2 * k
      ..style = PaintingStyle.stroke;
    canvas.drawLine(o(110, 24), o(212, 24), air);
    final ev = Rect.fromCenter(center: o(180, 24), width: 14 * k, height: 12 * k);
    canvas.drawRect(ev, Paint()..color = m.appointOuvert ? _gaz : (m.appointHorsService ? kRouge.withValues(alpha: 0.5) : kFond));
    canvas.drawRect(ev, trait);
    texte('Air comprimé', o(130, 12), taille: 8.5, c: m.appointOuvert ? _gaz : kGris);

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
    texte('Distributeur', o(334, 82), taille: 8.5);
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
