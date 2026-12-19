// HydroPocket — Réviser : cartes de révision, révision espacée, quiz, scénarios.

import 'package:flutter/material.dart';

import '../theme.dart';

class ReviserPage extends StatelessWidget {
  const ReviserPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          children: [
            const TitreEcran('Réviser', surtitre: 'Mémoriser'),
            const EcranVide(
              icone: Icons.style_rounded,
              couleur: kViolet,
              titre: 'Tes cartes arriveront ici',
              texte: 'Une question, sa réponse : ce que tes collègues t\u2019apprennent deviendra une carte, '
                  'que l\u2019appli te reproposera au bon moment pour que tu la retiennes durablement.',
            ),
          ],
        ),
      ),
    );
  }
}
