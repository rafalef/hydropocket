// HydroPocket — Accueil : recherche, raccourcis, rappels, favoris, dernières notes.

import 'package:flutter/material.dart';

import '../carnet.dart';
import '../donnees/coffre.dart';
import '../donnees/modele.dart';
import '../outils.dart';
import '../theme.dart';
import 'a_classer.dart';
import 'donnees_page.dart';
import 'recherche.dart';

const _jours = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
const _mois = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];

String dateLongue(DateTime d) => '${_jours[d.weekday - 1]} ${d.day} ${_mois[d.month - 1]}';

/// Un raccourci de l'accueil : action, page, outil ou tâche.
class Raccourci {
  Raccourci(this.id, this.libelle, this.icone, this.couleur, this.ouvrir);
  final String id;
  final String libelle;
  final IconData icone;
  final Color couleur;
  final void Function(BuildContext) ouvrir;
}

List<Raccourci> raccourcisDisponibles() {
  final d = Coffre.instance.donnees;
  return [
    Raccourci('action:noteRapide', 'Note rapide', Icons.edit_rounded, kAmbre, (c) => ouvrirNoteRapide(c)),
    Raccourci('page:aClasser', 'À classer', Icons.inbox_rounded, kAmbre,
        (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const AClasserPage()))),
    Raccourci('page:recherche', 'Rechercher', Icons.search_rounded, kTurquoise,
        (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const RecherchePage()))),
    for (final o in kOutils)
      Raccourci('outil:${o.id}', o.court ?? o.nom, o.icone, kBleu, (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => o.page()))),
    for (final a in d.amenagements)
      for (final t in a.taches)
        Raccourci('tache:${t.id}', '${t.nom} · ${a.nom}', Icons.task_alt_rounded, kTurquoise, (c) => ouvrirTache(c, t)),
  ];
}

class AccueilPage extends StatelessWidget {
  const AccueilPage({super.key});

  Future<void> _modifierRaccourcis(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (ctx) => const _EditeurRaccourcis(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final d = c.donnees;
        final dispo = {for (final r in raccourcisDisponibles()) r.id: r};
        final raccourcis = d.reglages.raccourcis.map((id) => dispo[id]).whereType<Raccourci>().toList();

        final favorisTaches = [for (final a in d.amenagements) for (final t in a.taches) if (t.favori) (a, t)];
        final notes = <(DateTime, String, String?, Note?, Amenagement?, Tache?)>[
          for (final a in d.amenagements)
            for (final t in a.taches)
              for (final n in t.notes) (n.date, n.texte, '${a.nom} › ${t.nom}', n, a, t),
          for (final n in d.aClasser) (n.date, n.texte, 'À classer', null, null, null),
        ]..sort((x, y) => y.$1.compareTo(x.$1));
        final favorisNotes = notes.where((n) => n.$4?.favori ?? false).toList();

        return Scaffold(
          floatingActionButton: const BoutonNoteRapide(heroTag: 'note-accueil'),
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
              children: [
                TitreEcran('Bonjour', surtitre: dateLongue(DateTime.now()), actions: [
                  IconButton(
                    tooltip: 'Données et sauvegardes',
                    icon: const Icon(Icons.shield_outlined, color: kTexte),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DonneesPage())),
                  ),
                ]),
                _BarreRecherche(),
                if (c.alerte != null) ...[
                  const SizedBox(height: 14),
                  Bloc(
                    accent: kBleu,
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.info_outline_rounded, color: kBleu),
                      const SizedBox(width: 12),
                      Expanded(child: Text(c.alerte!, style: Typo.corps.copyWith(fontSize: 14))),
                      GestureDetector(
                        onTap: c.effacerAlerte,
                        child: const Icon(Icons.close_rounded, color: kGris, size: 20),
                      ),
                    ]),
                  ),
                ],
                if (c.exportConseille) ...[
                  const SizedBox(height: 14),
                  _RappelExport(),
                ],
                TitreSection('Raccourcis', action: 'Modifier', onAction: () => _modifierRaccourcis(context)),
                _GrilleRaccourcis(raccourcis),
                if (d.aClasser.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Carte(
                    accent: kAmbre,
                    padding: const EdgeInsets.all(14),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AClasserPage())),
                    child: Row(children: [
                      const Pictogramme(Icons.inbox_rounded, couleur: kAmbre, taille: 38),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('${d.aClasser.length} note${d.aClasser.length > 1 ? 's' : ''} à classer',
                            style: Typo.carte),
                      ),
                      const Text('Ranger', style: TextStyle(color: kAmbre, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                ],
                if (favorisTaches.isNotEmpty || favorisNotes.isNotEmpty) ...[
                  const TitreSection('Favoris'),
                  SizedBox(
                    height: 96,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      children: [
                        for (final (a, t) in favorisTaches)
                          Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: SizedBox(
                              width: 168,
                              child: Carte(
                                padding: const EdgeInsets.all(14),
                                onTap: () => ouvrirTache(context, t),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  const Icon(Icons.star_rounded, color: kAmbre, size: 18),
                                  const Spacer(),
                                  Text(t.nom, maxLines: 1, overflow: TextOverflow.ellipsis, style: Typo.carte),
                                  Text(a.nom, maxLines: 1, overflow: TextOverflow.ellipsis, style: Typo.discret.copyWith(fontSize: 12.5)),
                                ]),
                              ),
                            ),
                          ),
                        for (final n in favorisNotes)
                          Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: SizedBox(
                              width: 220,
                              child: Carte(
                                padding: const EdgeInsets.all(14),
                                accent: kAmbre,
                                onTap: () => ouvrirTache(context, n.$6!),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Row(children: [
                                    const Icon(Icons.edit_note_rounded, color: kAmbre, size: 18),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(n.$6!.nom,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(color: kAmbre, fontSize: 12, fontWeight: FontWeight.w800)),
                                    ),
                                  ]),
                                  const SizedBox(height: 6),
                                  Expanded(
                                    child: Text(n.$2,
                                        maxLines: 2, overflow: TextOverflow.ellipsis, style: Typo.corps.copyWith(fontSize: 13.5)),
                                  ),
                                ]),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const TitreSection('Dernières notes'),
                if (notes.isEmpty)
                  Bloc(
                    child: Row(children: [
                      const Pictogramme(Icons.edit_note_rounded, couleur: kAmbre),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          d.amenagements.isEmpty
                              ? 'Crée ton premier aménagement dans le Carnet, ou prends une note rapide : elle t\u2019attendra dans « À classer ».'
                              : 'Tes notes de formation apparaîtront ici, les plus récentes en premier.',
                          style: Typo.discret.copyWith(fontSize: 14),
                        ),
                      ),
                    ]),
                  ),
                for (final n in notes.take(4))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: CarteNote(
                      date: n.$1,
                      texte: n.$2,
                      contexte: n.$3,
                      favori: n.$4?.favori ?? false,
                      lignes: 3,
                      onTap: () => n.$6 != null
                          ? ouvrirTache(context, n.$6!)
                          : Navigator.push(context, MaterialPageRoute(builder: (_) => const AClasserPage())),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BarreRecherche extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecherchePage())),
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: kFondHaut,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBord),
        ),
        child: const Row(children: [
          Icon(Icons.search_rounded, color: kTurquoise),
          SizedBox(width: 12),
          Expanded(child: Text('Rechercher partout…', style: TextStyle(color: kGris, fontSize: 15))),
        ]),
      ),
    );
  }
}

class _RappelExport extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    final jamais = c.donnees.reglages.derniereExport == null;
    return Bloc(
      accent: kAmbre,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Pictogramme(Icons.cloud_upload_outlined, couleur: kAmbre, taille: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Sauvegarde externe conseillée', style: Typo.carte),
              Text(jamais ? 'Aucun export pour l\u2019instant' : 'Dernier export il y a plus d\u2019un mois',
                  style: Typo.discret.copyWith(fontSize: 12.5)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton(onPressed: c.reporterRappel, child: const Text('Plus tard', style: TextStyle(color: kGris))),
          const SizedBox(width: 4),
          FilledButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DonneesPage())),
            child: const Text('Exporter'),
          ),
        ]),
      ]),
    );
  }
}

class _GrilleRaccourcis extends StatelessWidget {
  const _GrilleRaccourcis(this.raccourcis);
  final List<Raccourci> raccourcis;

  @override
  Widget build(BuildContext context) {
    if (raccourcis.isEmpty) {
      return const Text('Aucun raccourci. Touche « Modifier » pour en choisir.', style: Typo.discret);
    }
    return LayoutBuilder(builder: (context, cons) {
      final largeur = (cons.maxWidth - 3 * 10) / 4;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final r in raccourcis)
            SizedBox(
              width: largeur,
              child: Carte(
                padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
                onTap: () => r.ouvrir(context),
                child: Column(children: [
                  Pictogramme(r.icone, couleur: r.couleur, taille: 40),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 30,
                    child: Center(child: _Libelle(r.libelle.split(' · ').first)),
                  ),
                ]),
              ),
            ),
        ],
      );
    });
  }
}

/// Libellé de raccourci : deux lignes au plus, sans couper un mot au milieu.
class _Libelle extends StatelessWidget {
  const _Libelle(this.texte);
  final String texte;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kTexte, height: 1.2);
    final t = Text(texte, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: style);
    // Un seul mot long : réduit plutôt que coupé.
    return texte.contains(' ') ? t : FittedBox(fit: BoxFit.scaleDown, child: Text(texte, maxLines: 1, style: style));
  }
}

class _EditeurRaccourcis extends StatelessWidget {
  const _EditeurRaccourcis();

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final choisis = c.donnees.reglages.raccourcis;
        final dispo = raccourcisDisponibles();
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
            child: ListView(shrinkWrap: true, children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(22, 0, 22, 4),
                child: Text('Raccourcis de l\u2019accueil', style: Typo.titre),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(22, 0, 22, 8),
                child: Text('Huit au maximum, dans l\u2019ordre où tu les coches.', style: Typo.discret),
              ),
              for (final r in dispo)
                CheckboxListTile(
                  value: choisis.contains(r.id),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                  secondary: Icon(r.icone, color: r.couleur, size: 20),
                  title: Text(r.libelle, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  onChanged: (v) {
                    if (v == true && choisis.length >= 8) {
                      annoncer(context, 'Huit raccourcis au maximum.');
                      return;
                    }
                    c.modifier(() {
                      if (v == true) {
                        choisis.add(r.id);
                      } else {
                        choisis.remove(r.id);
                      }
                    });
                  },
                ),
              const SizedBox(height: 12),
            ]),
          ),
        );
      },
    );
  }
}
