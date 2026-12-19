// HydroPocket — Savoir : centrale virtuelle, encyclopédie, protections, phénomènes, schémas.

import 'package:flutter/material.dart';

import '../explorer.dart';
import '../theme.dart';

class SavoirPage extends StatelessWidget {
  const SavoirPage({super.key});

  static const _domaines = [
    (Icons.bolt_rounded, 'Électrotechnique'),
    (Icons.water_drop_outlined, 'Hydraulique'),
    (Icons.settings_outlined, 'Mécanique'),
    (Icons.oil_barrel_outlined, 'Auxiliaires'),
    (Icons.shield_outlined, 'Protections électriques'),
    (Icons.tune_rounded, 'Régulation et réseau'),
    (Icons.speed_rounded, 'Instrumentation'),
    (Icons.memory_rounded, 'Automatismes'),
    (Icons.landscape_outlined, 'Barrages et auscultation'),
    (Icons.schema_outlined, 'Lecture de schémas'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          children: [
            const TitreEcran('Savoir', surtitre: 'Comprendre'),
            Carte(
              accent: kViolet,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExplorerPage())),
              child: Row(children: [
                const Pictogramme(Icons.view_in_ar_rounded, couleur: kViolet, taille: 48),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Centrale virtuelle', style: Typo.carte),
                    SizedBox(height: 2),
                    Text('Groupe Francis en coupe, organes et flux', style: Typo.discret),
                    SizedBox(height: 8),
                    Pastille('Illustration provisoire', couleur: kViolet),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: kGrisFonce),
              ]),
            ),
            const TitreSection('Encyclopédie · bientôt'),
            Bloc(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Dix domaines, chacun avec ses fiches, illustrations, calculateurs et questions de révision. '
                    'Tu pourras aussi y écrire tes propres fiches.',
                    style: Typo.discret),
                const SizedBox(height: 12),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final (icone, nom) in _domaines) Pastille(nom, icone: icone, couleur: kGris),
                ]),
              ]),
            ),
            const SizedBox(height: 6),
            const Text(
              'Contenus génériques, datés et vérifiés avant d\u2019être marqués fiables. Ils ne remplacent jamais les procédures. '
              'Tes notes du Carnet pourront être reliées aux fiches.',
              style: Typo.discret,
            ),
          ],
        ),
      ),
    );
  }
}
