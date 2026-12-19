// Chrono de prélèvement pour les mesures de débit de fuite : on recueille l'eau
// pendant une durée fixe (ou jusqu'à remplir un récipient), puis débit = volume ÷ durée.

import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import 'donnees/coffre.dart';
import 'donnees/modele.dart';
import 'outils.dart';
import 'plateforme/sons.dart';
import 'theme.dart';

class ChronoFuitePage extends StatefulWidget {
  const ChronoFuitePage({super.key, this.mesureDeTest});

  /// Pour les tests : une durée déjà mesurée (secondes), comme si le chrono venait de s'arrêter.
  final double? mesureDeTest;
  @override
  State<ChronoFuitePage> createState() => _ChronoFuitePageState();
}

class _ChronoFuitePageState extends State<ChronoFuitePage> {
  bool _dureeFixe = true;
  int _duree = 30;
  final _chrono = Stopwatch();
  Timer? _tic;
  bool _termine = false;
  double? _secondesMesurees;
  final _volume = TextEditingController();
  bool _millilitres = false;
  final _point = TextEditingController();
  String? _am;

  @override
  void initState() {
    super.initState();
    if (widget.mesureDeTest != null) {
      _secondesMesurees = widget.mesureDeTest;
      _termine = true;
    }
  }

  @override
  void dispose() {
    _tic?.cancel();
    super.dispose();
  }

  bool get _enCours => _chrono.isRunning;
  double get _ecoule => _chrono.elapsedMilliseconds / 1000;

  void _demarrer() {
    preparerSon(); // iOS : le son doit être autorisé par un geste
    _chrono
      ..reset()
      ..start();
    _termine = false;
    _secondesMesurees = null;
    _tic?.cancel();
    _tic = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (_dureeFixe && _ecoule >= _duree) {
        _arreter(fin: true);
      } else {
        setState(() {});
      }
    });
    setState(() {});
  }

  void _arreter({bool fin = false}) {
    _chrono.stop();
    _tic?.cancel();
    _secondesMesurees = _dureeFixe && fin ? _duree.toDouble() : _ecoule;
    _termine = true;
    if (fin) bip(repetitions: 3);
    setState(() {});
  }

  void _reinitialiser() {
    _tic?.cancel();
    _chrono
      ..stop()
      ..reset();
    _termine = false;
    _secondesMesurees = null;
    setState(() {});
  }

  double? get _litres {
    final v = lireNombre(_volume.text);
    if (v == null || v <= 0) return null;
    return _millilitres ? v / 1000 : v;
  }

  double? get _debitLmin {
    final l = _litres, s = _secondesMesurees;
    if (l == null || s == null || s <= 0) return null;
    return l / s * 60;
  }

  Future<void> _enregistrer() async {
    final co = Coffre.instance;
    final l = _litres, s = _secondesMesurees;
    if (_am == null || _point.text.trim().isEmpty || l == null || s == null) return;
    await co.modifier(() => co.donnees.mesures.add(
        MesureFuite(id: nouvelId(), amenagement: _am!, point: _point.text.trim(), date: DateTime.now(), litres: l, secondes: s)));
    if (!mounted) return;
    annoncer(context, 'Mesure enregistrée');
    _volume.clear();
    _reinitialiser();
  }

  String _temps(double s) => _dureeFixe && !_termine ? fr((_duree - s).clamp(0, _duree).toDouble(), 1) : fr(s, 1);

  @override
  Widget build(BuildContext context) {
    final d = Coffre.instance.donnees;
    final amenagements = d.amenagements;
    _am ??= amenagements.firstOrNull?.id;
    final debit = _debitLmin;
    final points = _am == null
        ? <String>[]
        : {for (final m in d.mesures.where((m) => m.amenagement == _am)) m.point}.toList();
    final precedentes = _am == null || _point.text.trim().isEmpty ? const <MesureFuite>[] : d.mesuresDe(_am!, _point.text);
    final precedente = precedentes.firstOrNull;
    final affiche = _termine ? _secondesMesurees ?? 0 : _ecoule;

    return Scaffold(
      appBar: AppBar(title: const Text('Chrono de fuite')),
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Bloc(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              ChoiceChip(
                  label: const Text('Durée fixe'),
                  selected: _dureeFixe,
                  onSelected: _enCours ? null : (_) {
                    _dureeFixe = true;
                    _reinitialiser();
                  }),
              ChoiceChip(
                  label: const Text('Jusqu\u2019à remplir'),
                  selected: !_dureeFixe,
                  onSelected: _enCours ? null : (_) {
                    _dureeFixe = false;
                    _reinitialiser();
                  }),
            ]),
            if (_dureeFixe) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 8, children: [
                for (final s in const [10, 15, 30, 60, 120])
                  ChoiceChip(
                    key: ValueKey('duree-$s'),
                    label: Text(s < 60 ? '$s s' : '${s ~/ 60} min'),
                    selected: _duree == s,
                    onSelected: _enCours ? null : (_) => setState(() => _duree = s),
                  ),
              ]),
            ],
            const SizedBox(height: 18),
            Center(
              child: Text(
                '${_temps(affiche)} s',
                key: const ValueKey('chrono-affichage'),
                style: Typo.ecran.copyWith(fontSize: 64, fontFeatures: const [FontFeature.tabularFigures()], color: _termine ? kVert : kTexte),
              ),
            ),
            Center(
              child: Text(
                _termine
                    ? (_dureeFixe ? 'Terminé : retire le récipient et lis le volume' : 'Arrêté : lis le volume recueilli')
                    : _enCours
                        ? (_dureeFixe ? 'Prélèvement en cours…' : 'Touche « Arrêter » quand le récipient est plein')
                        : (_dureeFixe ? 'Place le récipient sous l\u2019écoulement, puis démarre' : 'Démarre en même temps que le remplissage'),
                textAlign: TextAlign.center,
                style: Typo.discret,
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: _enCours
                    ? FilledButton.icon(
                        key: const ValueKey('chrono-arreter'),
                        style: FilledButton.styleFrom(backgroundColor: kRouge, minimumSize: const Size.fromHeight(56)),
                        onPressed: () => _arreter(),
                        icon: const Icon(Icons.stop_rounded),
                        label: const Text('Arrêter'),
                      )
                    : FilledButton.icon(
                        key: const ValueKey('chrono-demarrer'),
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                        onPressed: _demarrer,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(_termine ? 'Recommencer' : 'Démarrer'),
                      ),
              ),
              if (_termine && !_enCours) ...[
                const SizedBox(width: 10),
                IconButton(tooltip: 'Remettre à zéro', onPressed: _reinitialiser, icon: const Icon(Icons.restart_alt_rounded)),
              ],
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        Bloc(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Champ(label: 'Volume recueilli', ctrl: _volume, unite: _millilitres ? 'mL' : 'L', onChanged: (_) => setState(() {})),
            Wrap(spacing: 8, children: [
              ChoiceChip(label: const Text('litres'), selected: !_millilitres, onSelected: (_) => setState(() => _millilitres = false)),
              ChoiceChip(label: const Text('millilitres'), selected: _millilitres, onSelected: (_) => setState(() => _millilitres = true)),
            ]),
            const SizedBox(height: 12),
            const Divider(color: kBord),
            Resultat(label: 'Débit', valeur: debit == null ? '—' : '${fr(debit, 2)} l/min', grand: true),
            Resultat(label: 'soit', valeur: debit == null ? '—' : '${fr(debit / 60, 3)} l/s · ${fr(debit * 60, 0)} l/h'),
            Formule([
              'Débit = volume ÷ durée',
              if (_secondesMesurees != null && _litres != null)
                '${fr(_litres!, 3)} L ÷ ${fr(_secondesMesurees!, 1)} s × 60 = ${fr(debit!, 2)} l/min',
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        if (amenagements.isEmpty)
          const Text('Crée un aménagement dans le Carnet pour enregistrer tes mesures et suivre leur évolution.', style: Typo.discret)
        else
          Bloc(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Enregistrer la mesure', style: Typo.carte.copyWith(fontSize: 15)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _am,
                decoration: const InputDecoration(labelText: 'Aménagement'),
                items: [for (final a in amenagements) DropdownMenuItem(value: a.id, child: Text(a.nom))],
                onChanged: (v) => setState(() => _am = v),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey('chrono-point'),
                controller: _point,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Point de mesure (ex. : drain D3, déversoir rive gauche)'),
                onChanged: (_) => setState(() {}),
              ),
              if (points.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final p in points)
                    ActionChip(label: Text(p), onPressed: () => setState(() => _point.text = p)),
                ]),
              ],
              if (precedente != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Dernière mesure ici : ${fr(precedente.litresParMinute, 2)} l/min le ${dateCourte(precedente.date)}'
                  '${debit != null && precedente.litresParMinute > 0 ? ' (${debit >= precedente.litresParMinute ? '+' : ''}${fr((debit / precedente.litresParMinute - 1) * 100, 0)} %)' : ''}',
                  key: const ValueKey('chrono-precedente'),
                  style: Typo.discret,
                ),
              ],
              const SizedBox(height: 12),
              FilledButton(
                key: const ValueKey('chrono-enregistrer'),
                onPressed: debit == null || _point.text.trim().isEmpty ? null : _enregistrer,
                child: const Text('Enregistrer'),
              ),
              if (precedentes.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Historique de ce point', style: Typo.discret),
                for (final m in precedentes.take(8))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(children: [
                      Expanded(child: Text(dateCourte(m.date), style: Typo.corps.copyWith(fontSize: 14))),
                      Text('${fr(m.litresParMinute, 2)} l/min', style: Typo.corps.copyWith(fontSize: 14)),
                    ]),
                  ),
              ],
            ]),
          ),
      ])),
    );
  }
}
