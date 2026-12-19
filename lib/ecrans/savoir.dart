// HydroPocket — Savoir : centrale virtuelle, encyclopédie, protections, phénomènes, schémas.

import 'package:flutter/material.dart';

import '../explorer.dart';
import '../theme.dart';

class SavoirPage extends StatelessWidget {
  const SavoirPage({super.key});

  static const _aVenir = [
    (Icons.menu_book_rounded, 'Encyclopédie', 'Fiches courtes à trois niveaux, avec le « Pourquoi ? »'),
    (Icons.shield_moon_outlined, 'Protections électriques', 'Rôle, principe, réglages types, chronologie'),
    (Icons.waves_rounded, 'Phénomènes', 'Coup de bélier, cavitation, survitesse, résonance…'),
    (Icons.schema_outlined, 'Lire un schéma', 'Symboles, repères et circuits, électriques et hydrauliques'),
    (Icons.translate_rounded, 'Dictionnaire métier', 'Sigles et vocabulaire de l\u2019exploitation'),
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
            const TitreSection('En préparation'),
            for (final (icone, titre, texte) in _aVenir)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Opacity(
                  opacity: 0.6,
                  child: Bloc(
                    child: Row(children: [
                      Pictogramme(icone, couleur: kGris),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(titre, style: Typo.carte),
                          const SizedBox(height: 2),
                          Text(texte, style: Typo.discret),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            const SizedBox(height: 6),
            const Text(
              'Contenus génériques uniquement. Chaque fiche sera vérifiée avant d\u2019être marquée fiable. '
              'Tes notes du Carnet pourront être reliées aux fiches.',
              style: Typo.discret,
            ),
          ],
        ),
      ),
    );
  }
}
