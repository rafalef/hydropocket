// HydroPocket — affichage d'un schéma interactif : zones touchables, flux animés, états.
// Une seule horloge d'animation, arrêtée hors écran (TickerMode) et quand les animations sont réduites.

import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/material.dart';

import '../theme.dart';
import 'schema.dart';

final Map<String, Future<Schema>> _cache = {};

/// Les tests désactivent l'horloge (une animation sans fin empêcherait d'attendre la stabilité).
bool animerSchemas = true;

/// Chargement à la demande depuis les fichiers embarqués, gardé en mémoire ensuite.
final Map<String, Schema> _prets = {};

Future<Schema> chargerSchema(String id) => _cache[id] ??= rootBundle.loadString('assets/schemas/$id.json').then((j) => _prets[id] = Schema.lire(j));

class SchemaVue extends StatefulWidget {
  const SchemaVue(this.id, {super.key, this.ouvrirFiche, this.ficheCourante});
  final String id;
  final String? ficheCourante;
  final void Function(String ficheId)? ouvrirFiche;

  @override
  State<SchemaVue> createState() => _SchemaVueState();
}

class _SchemaVueState extends State<SchemaVue> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _temps = ValueNotifier<double>(0);
  String? _etat;
  String? _zone;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) => _temps.value = d.inMicroseconds / 1e6);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduit = !animerSchemas || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (reduit && _ticker.isActive) _ticker.stop();
    if (!reduit && !_ticker.isActive) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _temps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Schema>(
      future: _prets.containsKey(widget.id) ? null : chargerSchema(widget.id),
      builder: (context, snap) {
        if (snap.hasError) return const Text('Schéma indisponible.', style: Typo.discret);
        final s = _prets[widget.id] ?? snap.data;
        if (s == null) return const SizedBox(height: 160);
        final etat = _etat ?? s.etats.first.id;
        final zone = s.zone(_zone);
        final legende = s.etats.firstWhere((e) => e.id == etat).legende;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (s.etats.length > 1)
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [for (final e in s.etats) ButtonSegment(value: e.id, label: Text(e.nom, maxLines: 1, overflow: TextOverflow.ellipsis))],
              selected: {etat},
              onSelectionChanged: (v) => setState(() => _etat = v.first),
            ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: ColoredBox(
              color: kFondHaut,
              child: AspectRatio(
                aspectRatio: s.vue.width / s.vue.height,
                child: LayoutBuilder(builder: (context, cons) {
                  final echelle = cons.maxWidth / s.vue.width;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) => setState(() {
                      final z = s.zoneEn(d.localPosition / echelle, etat);
                      _zone = z?.id == _zone ? null : z?.id;
                    }),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        key: const ValueKey('schema-dessin'),
                        size: Size.infinite,
                        painter: _Peintre(s, etat, _zone, _temps),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(legende, style: Typo.discret),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.topCenter,
            child: zone == null
                ? const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text('Touche une partie du schéma pour l\u2019expliquer.', style: TextStyle(color: kGrisFonce, fontSize: 12.5)),
                  )
                : Container(
                    key: ValueKey(zone.id),
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: kTurquoise.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: kTurquoise.withValues(alpha: 0.4)),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(zone.nom, style: Typo.carte.copyWith(fontSize: 15)),
                      const SizedBox(height: 4),
                      Text(zone.texte, style: Typo.corps.copyWith(fontSize: 14)),
                      if (widget.ouvrirFiche != null && zone.fiche != widget.ficheCourante)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(onPressed: () => widget.ouvrirFiche!(zone.fiche), child: const Text('Voir la fiche')),
                        ),
                    ]),
                  ),
          ),
        ]);
      },
    );
  }
}

class _Peintre extends CustomPainter {
  _Peintre(this.s, this.etat, this.zone, this.temps) : super(repaint: temps);
  final Schema s;
  final String etat;
  final String? zone;
  final ValueNotifier<double> temps;

  static const _eau = Color(0xFF3D8BFF);
  static const _metal = Color(0xFF8DA2BD);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / s.vue.width;
    canvas.save();
    canvas.scale(k);
    final t = temps.value;
    var rang = 0;
    for (final f in s.formes) {
      if (!f.visible(etat)) continue;
      final choisie = zone != null && f.zone == zone;
      switch (f.role) {
        case 'eau':
          canvas.drawPath(f.trace, Paint()..color = _eau.withValues(alpha: choisie ? 0.42 : 0.24));
        case 'metal':
          canvas.drawPath(f.trace, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.2..color = _metal);
        case 'niveau':
          canvas.drawPath(f.trace, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.6..color = kTurquoise);
        case 'vapeur':
          final a = 0.45 + 0.4 * (0.5 + 0.5 * math.sin(t * 6 + rang++ * 1.7));
          canvas.drawPath(f.trace, Paint()..color = Colors.white.withValues(alpha: a));
        default:
          canvas.drawPath(f.trace, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.8..strokeCap = StrokeCap.round..color = kTexte.withValues(alpha: 0.85));
      }
      if (choisie) {
        canvas.drawPath(f.trace, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.4..color = kTurquoise);
      }
    }
    // Flux : tirets qui avancent le long du trajet.
    final d = decalageFlux(t);
    final trait = Paint()..style = PaintingStyle.stroke..strokeWidth = 2.4..strokeCap = StrokeCap.round..color = kEau;
    for (final f in s.flux) {
      if (!f.visible(etat)) continue;
      for (final m in f.trace.computeMetrics()) {
        for (var x = d - 18; x < m.length; x += 18) {
          final a = math.max(0.0, x), b = math.min(m.length, x + 8);
          if (b > a) canvas.drawPath(m.extractPath(a, b), trait);
        }
      }
    }
    for (final e in s.etiquettes) {
      if (!e.visible(etat)) continue;
      final tp = TextPainter(
        text: TextSpan(text: e.texte, style: const TextStyle(fontFamily: 'Manrope', fontSize: 10.5, fontWeight: FontWeight.w700, color: kTexte)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, e.position);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Peintre old) => old.etat != etat || old.zone != zone || old.s != s;
}
