// HydroPocket — modèles de fiches : rubriques personnalisables, réutilisables à chaque nouvelle fiche.

import 'package:flutter/material.dart';

import '../carnet.dart';
import '../donnees/coffre.dart';
import '../donnees/modele.dart';
import '../theme.dart';

class ModelesPage extends StatelessWidget {
  const ModelesPage({super.key});

  Future<void> _nouveau(BuildContext context) async {
    final n = await saisir(context, 'Nouveau modèle', aide: 'Ex. : Visite de vanne', valider: 'Créer');
    if (n == null || n.isEmpty) return;
    final c = Coffre.instance;
    final m = Modele(nouvelId(), n);
    await c.modifier(() => c.donnees.modeles.add(m));
    if (context.mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => ModelePage(m)));
  }

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Scaffold(
        appBar: AppBar(),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'modele',
          onPressed: () => _nouveau(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Modèle'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
          children: [
            const TitreEcran('Modèles', surtitre: 'Fiches réutilisables'),
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 12),
              child: Text(
                'Un modèle définit les rubriques d\u2019une nouvelle fiche. Le modifier ne change pas les fiches déjà créées.',
                style: Typo.discret,
              ),
            ),
            if (c.donnees.modeles.isEmpty)
              EcranVide(
                icone: Icons.description_outlined,
                titre: 'Aucun modèle',
                texte: 'Crée un modèle, ou enregistre une fiche existante comme modèle depuis son menu.',
                action: 'Créer un modèle',
                onAction: () => _nouveau(context),
              ),
            for (final m in c.donnees.modeles)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Carte(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ModelePage(m))),
                  child: Row(children: [
                    const Pictogramme(Icons.description_outlined),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(m.nom, style: Typo.carte),
                        const SizedBox(height: 2),
                        Text(m.rubriques.isEmpty ? 'Aucune rubrique' : m.rubriques.map((r) => r.titre).join(' · '),
                            maxLines: 2, overflow: TextOverflow.ellipsis, style: Typo.discret.copyWith(fontSize: 12.5)),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: kGrisFonce),
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class ModelePage extends StatelessWidget {
  const ModelePage(this.m, {super.key});
  final Modele m;

  Future<void> _ajouterRubrique(BuildContext context) async {
    final type = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ColonneFeuille(mainAxisSize: MainAxisSize.min, children: [
          const Padding(padding: EdgeInsets.fromLTRB(22, 0, 22, 8), child: Text('Ajouter une rubrique', style: Typo.titre)),
          for (final t in kTypesRubriques)
            LigneAction(icone: apparence(t.id).$1, texte: t.nom, detail: t.description, onTap: () => Navigator.pop(ctx, t.id)),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (type == null || !context.mounted) return;
    final titre = await saisir(context, 'Titre de la rubrique', initial: typeRubrique(type).nom, valider: 'Ajouter');
    if (titre == null || titre.isEmpty) return;
    await Coffre.instance.modifier(() => m.rubriques.add(RubriqueModele(titre, type)));
  }

  Future<void> _optionsRubrique(BuildContext context, RubriqueModele r) async {
    final c = Coffre.instance;
    final i = m.rubriques.indexOf(r);
    final avecListe = const ['cases', 'liste', 'etapes'].contains(r.type);
    final choix = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ColonneFeuille(mainAxisSize: MainAxisSize.min, children: [
          Padding(padding: const EdgeInsets.fromLTRB(22, 0, 22, 8), child: Text(r.titre, style: Typo.carte)),
          LigneAction(icone: Icons.edit_rounded, texte: 'Renommer', onTap: () => Navigator.pop(ctx, 'renommer')),
          if (avecListe)
            LigneAction(
                icone: Icons.playlist_add_rounded,
                texte: 'Lignes proposées d\u2019office',
                detail: '${r.elements.length} ligne(s)',
                onTap: () => Navigator.pop(ctx, 'lignes')),
          if (i > 0) LigneAction(icone: Icons.arrow_upward_rounded, texte: 'Monter', onTap: () => Navigator.pop(ctx, 'monter')),
          if (i < m.rubriques.length - 1)
            LigneAction(icone: Icons.arrow_downward_rounded, texte: 'Descendre', onTap: () => Navigator.pop(ctx, 'descendre')),
          LigneAction(icone: Icons.remove_circle_outline_rounded, texte: 'Retirer du modèle', couleur: kRouge, onTap: () => Navigator.pop(ctx, 'retirer')),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (!context.mounted || choix == null) return;
    switch (choix) {
      case 'renommer':
        final n = await saisir(context, 'Renommer la rubrique', initial: r.titre);
        if (n != null && n.isNotEmpty) await c.modifier(() => r.titre = n);
      case 'lignes':
        final t = await saisir(context, 'Lignes proposées (une par ligne)', initial: r.elements.join('\n'), long: true);
        if (t != null) {
          await c.modifier(() => r.elements
            ..clear()
            ..addAll(t.split('\n').map((x) => x.trim()).where((x) => x.isNotEmpty)));
        }
      case 'monter':
        await c.modifier(() => m.rubriques.insert(i - 1, m.rubriques.removeAt(i)));
      case 'descendre':
        await c.modifier(() => m.rubriques.insert(i + 1, m.rubriques.removeAt(i)));
      case 'retirer':
        await c.modifier(() => m.rubriques.remove(r));
        if (context.mounted) {
          annoncer(context, 'Rubrique retirée', action: 'Annuler', onAction: () => c.modifier(() => m.rubriques.insert(i, r)));
        }
    }
  }

  Future<void> _menu(BuildContext context, String x) async {
    final c = Coffre.instance;
    switch (x) {
      case 'renommer':
        final n = await saisir(context, 'Renommer le modèle', initial: m.nom);
        if (n != null && n.isNotEmpty) await c.modifier(() => m.nom = n);
      case 'dupliquer':
        final copie = Modele.fromJson({...m.toJson(), 'id': nouvelId(), 'nom': '${m.nom} (copie)'});
        await c.modifier(() => c.donnees.modeles.add(copie));
        if (context.mounted) annoncer(context, 'Modèle dupliqué');
      case 'supprimer':
        await c.supprimerModele(m);
        if (!context.mounted) return;
        Navigator.pop(context);
        annoncer(context, 'Modèle mis à la corbeille', action: 'Annuler', onAction: () => c.recuperer(c.donnees.corbeille.first));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Coffre.instance,
      builder: (context, _) => Scaffold(
        appBar: AppBar(actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz_rounded),
            onSelected: (x) => _menu(context, x),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'renommer', child: Text('Renommer')),
              PopupMenuItem(value: 'dupliquer', child: Text('Dupliquer')),
              PopupMenuItem(value: 'supprimer', child: Text('Mettre à la corbeille')),
            ],
          ),
        ]),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'rubrique-modele',
          onPressed: () => _ajouterRubrique(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Rubrique'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
          children: [
            TitreEcran(m.nom, surtitre: 'Modèle de fiche'),
            if (m.rubriques.isEmpty)
              const Text('Ajoute les rubriques que tu veux retrouver dans chaque nouvelle fiche.', style: Typo.discret),
            for (final r in m.rubriques)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Carte(
                  padding: const EdgeInsets.all(14),
                  onTap: () => _optionsRubrique(context, r),
                  child: Row(children: [
                    Pictogramme(apparence(r.type).$1, couleur: apparence(r.type).$2, taille: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(r.titre, style: Typo.carte.copyWith(fontSize: 15)),
                        Text(
                          '${typeRubrique(r.type).nom}${r.elements.isNotEmpty ? ' · ${r.elements.length} ligne(s) proposée(s)' : ''}',
                          style: Typo.discret.copyWith(fontSize: 12.5),
                        ),
                      ]),
                    ),
                    const Icon(Icons.more_vert_rounded, color: kGrisFonce, size: 20),
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
