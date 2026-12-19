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
            const TitreSection('Au programme'),
            for (final (icone, titre, texte) in const [
              (Icons.swap_horiz_rounded, 'Note → carte', 'Transformer une note du carnet en carte de révision'),
              (Icons.event_repeat_rounded, 'Révision espacée', 'Revoir juste avant d\u2019oublier'),
              (Icons.quiz_outlined, 'Quiz', 'Questions générées depuis les fiches Savoir'),
              (Icons.nightlight_round, 'Nuit d\u2019astreinte', 'Scénarios « Que se passe-t-il si… ? »'),
            ])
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
          ],
        ),
      ),
    );
  }
}
