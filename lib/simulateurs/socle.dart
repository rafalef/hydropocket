// HydroPocket — socle commun des mini-simulateurs pédagogiques.
// Un simulateur = un modèle de calcul pur (testé sans écran) + sa fiche de modèle (équations,
// hypothèses, limites, sources) + une vue. Valeurs toujours fictives.

import 'package:flutter/material.dart';

import '../theme.dart';

class InfoModele {
  const InfoModele({
    required this.id,
    required this.titre,
    required this.equations,
    required this.hypotheses,
    required this.limites,
    required this.sources,
  });
  final String id;
  final String titre;
  final List<String> equations;
  final List<String> hypotheses;
  final List<String> limites;
  final List<String> sources;
}

/// Fiche du modèle, affichée sous chaque simulateur.
class FicheModele extends StatelessWidget {
  const FicheModele(this.info, {super.key});
  final InfoModele info;

  @override
  Widget build(BuildContext context) {
    Widget liste(String titre, List<String> l) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titre, style: Typo.section),
            const SizedBox(height: 4),
            for (final x in l) Padding(padding: const EdgeInsets.only(bottom: 3), child: Text('· $x', style: Typo.discret)),
          ]),
        );
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        title: const Text('Le modèle et ses limites', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              liste('Équations', info.equations),
              liste('Hypothèses', info.hypotheses),
              liste('Limites', info.limites),
              liste('Références', info.sources),
            ]),
          ),
        ],
      ),
    );
  }
}

/// Bandeau commun : un simulateur explique un principe, il ne représente aucune machine réelle.
class BandeauSimulation extends StatelessWidget {
  const BandeauSimulation({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: kViolet.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
        child: const Text('Simulation pédagogique · valeurs fictives · ne représente aucune machine réelle',
            style: TextStyle(color: kViolet, fontSize: 12.5, fontWeight: FontWeight.w600)),
      );
}
