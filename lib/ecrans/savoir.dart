// HydroPocket — Savoir : mes fiches de connaissance, centrale virtuelle, encyclopédie (à venir).

import 'package:flutter/material.dart';

import '../donnees/coffre.dart';
import '../donnees/encyclopedie.dart';
import 'encyclopedie.dart';
import '../explorer.dart';
import '../theme.dart';
import 'savoir_fiches.dart';

class SavoirPage extends StatelessWidget {
  const SavoirPage({super.key});


  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final epinglees = Encyclopedie.fiches.where((f) => c.donnees.encyclo[f.id]?.epinglee == true && ficheVisible(f)).toList();
        return Scaffold(
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
            children: [
              const TitreEcran('Savoir', surtitre: 'Comprendre'),
              Carte(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RechercheEncycloPage())),
                child: const Row(children: [
                  Icon(Icons.search_rounded, color: kGris),
                  SizedBox(width: 10),
                  Expanded(child: Text('Chercher dans l\u2019encyclopédie', style: TextStyle(color: kGris, fontSize: 15))),
                ]),
              ),
              if (epinglees.isNotEmpty) ...[
                TitreSection('Épinglées · ${epinglees.length}'),
                for (final f in epinglees) LigneFicheEncyclo(f),
              ],
              TitreSection('Encyclopédie · ${Encyclopedie.fiches.length} fiches'),
              const DomainesEncyclo(),
              TitreSection('Mes fiches · ${c.donnees.fiches.length}', action: 'Nouvelle fiche', onAction: () => creerFicheDepuis(context)),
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
              const SizedBox(height: 14),
              const Text(
                'Encyclopédie : contenu pédagogique générique, daté, à relire et valider par toi. Tes fiches personnelles restent distinctes. '
                'Ni l\u2019une ni les autres ne remplacent les procédures.',
                style: Typo.discret,
              ),
            ],
          ),
        ),
      );
      },
    );
  }
}
