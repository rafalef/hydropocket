// HydroPocket — illustration technique détaillée avec repères touchables.
// L'image ne contient aucun texte : les repères, leurs noms et leurs explications sont posés
// par l'appli (assets/illustrations/<id>.json), relus et reliés aux fiches.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../theme.dart';

class Repere {
  const Repere(this.n, this.x, this.y, this.nom, this.texte, this.fiche);
  final int n;
  final double x; // 0..1
  final double y; // 0..1
  final String nom;
  final String texte;
  final String? fiche;
}

class Illustration {
  Illustration.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        titre = j['titre'] as String,
        image = j['image'] as String,
        largeur = (j['largeur'] as num).toDouble(),
        hauteur = (j['hauteur'] as num).toDouble(),
        origine = j['origine'] as String? ?? '',
        reperes = [
          for (final r in j['reperes'] as List)
            Repere(r['n'] as int, (r['x'] as num).toDouble(), (r['y'] as num).toDouble(), r['nom'] as String, r['texte'] as String, r['fiche'] as String?)
        ];
  final String id;
  final String titre;
  final String image;
  final double largeur;
  final double hauteur;
  final String origine;
  final List<Repere> reperes;
}

final Map<String, Illustration> _pretes = {};
final Map<String, Future<Illustration>> _enCours = {};

Future<Illustration> chargerIllustration(String id) => _enCours[id] ??=
    rootBundle.loadString('assets/illustrations/$id.json').then((j) => _pretes[id] = Illustration.fromJson(jsonDecode(j) as Map<String, dynamic>));

class IllustrationVue extends StatefulWidget {
  const IllustrationVue(this.id, {super.key, this.ouvrirFiche, this.ficheCourante});
  final String id;
  final void Function(String)? ouvrirFiche;
  final String? ficheCourante;

  @override
  State<IllustrationVue> createState() => _IllustrationVueState();
}

class _IllustrationVueState extends State<IllustrationVue> {
  int? _choisi;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Illustration>(
      future: _pretes.containsKey(widget.id) ? null : chargerIllustration(widget.id),
      builder: (context, snap) {
        if (snap.hasError) return const Text('Illustration indisponible.', style: Typo.discret);
        final il = _pretes[widget.id] ?? snap.data;
        if (il == null) return const SizedBox(height: 240);
        final r = il.reperes.where((x) => x.n == _choisi).firstOrNull;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: ColoredBox(
              color: const Color(0xFF081423),
              child: InteractiveViewer(
                maxScale: 4,
                child: AspectRatio(
                  aspectRatio: il.largeur / il.hauteur,
                  child: LayoutBuilder(builder: (context, c) {
                    return Stack(children: [
                      Positioned.fill(
                        child: Image.asset(il.image, fit: BoxFit.contain, filterQuality: FilterQuality.medium,
                            errorBuilder: (_, __, ___) => const ColoredBox(color: kFondHaut)),
                      ),
                      for (final p in il.reperes)
                        Positioned(
                          left: p.x * c.maxWidth - 15,
                          top: p.y * c.maxHeight - 15,
                          child: GestureDetector(
                            key: ValueKey('repere-${p.n}'),
                            onTap: () => setState(() => _choisi = _choisi == p.n ? null : p.n),
                            child: Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _choisi == p.n ? kAmbre : kTurquoise,
                                shape: BoxShape.circle,
                                border: Border.all(color: kFond, width: 2.5),
                              ),
                              child: Text('${p.n}', style: const TextStyle(color: kFond, fontWeight: FontWeight.w800, fontSize: 13)),
                            ),
                          ),
                        ),
                    ]);
                  }),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.topCenter,
            child: r == null
                ? Text('Touche un repère pour savoir ce que c\u2019est. Écarte deux doigts pour zoomer.', style: Typo.discret.copyWith(fontSize: 12.5))
                : Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: kTurquoise.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: kTurquoise.withValues(alpha: 0.4)),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${r.n}. ${r.nom}', style: Typo.carte.copyWith(fontSize: 15)),
                      const SizedBox(height: 4),
                      Text(r.texte, style: Typo.corps.copyWith(fontSize: 14)),
                      if (r.fiche != null && r.fiche != widget.ficheCourante && widget.ouvrirFiche != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(onPressed: () => widget.ouvrirFiche!(r.fiche!), child: const Text('Voir la fiche')),
                        ),
                    ]),
                  ),
          ),
          const SizedBox(height: 6),
          Text(il.origine, style: const TextStyle(color: kGrisFonce, fontSize: 11.5)),
        ]);
      },
    );
  }
}
