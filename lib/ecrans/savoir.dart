// HydroPocket — Savoir : mes fiches de connaissance, centrale virtuelle, encyclopédie (à venir).

import 'package:flutter/material.dart';

import '../donnees/coffre.dart';
import '../explorer.dart';
import '../theme.dart';
import 'savoir_fiches.dart';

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
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'fiche-savoir',
          onPressed: () => creerFicheDepuis(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Fiche'),
        ),
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
            children: [
              const TitreEcran('Savoir', surtitre: 'Comprendre'),
              TitreSection('Mes fiches · ${c.donnees.fiches.length}'),
              const MesFiches(),
              const TitreSection('Centrale virtuelle'),
              Carte(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExplorerPage())),
                child: const Row(children: [
                  Pictogramme(Icons.view_in_ar_rounded, couleur: kViolet, taille: 44),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Groupe Francis', style: Typo.carte),
                      SizedBox(height: 2),
                      Text('Vue en coupe, organes et flux · illustration provisoire', style: Typo.discret),
                    ]),
                  ),
                  Icon(Icons.chevron_right_rounded, color: kGrisFonce),
                ]),
              ),
              const TitreSection('Encyclopédie · à venir'),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final (icone, nom) in _domaines) Pastille(nom, icone: icone, couleur: kGrisFonce),
              ]),
              const SizedBox(height: 10),
              const Text(
                'Fiches vérifiées et datées, distinctes de tes fiches personnelles. Elles ne remplacent jamais les procédures.',
                style: Typo.discret,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
