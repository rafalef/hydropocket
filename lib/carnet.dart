// HydroPocket — carnet de terrain : aménagements › tâches › matériel, à penser, déroulé, notes.
// Notes personnelles : elles ne remplacent jamais les procédures d'exploitation.

import 'package:flutter/material.dart';

import 'donnees/coffre.dart';
import 'donnees/modele.dart';
import 'ecrans/a_classer.dart';
import 'ecrans/donnees_page.dart';
import 'ecrans/recherche.dart';
import 'theme.dart';

const kModelesTaches = [
  'Auscultation',
  'Ronde',
  'Relevés',
  'Essais périodiques',
  'Consignation',
  'Visite d\u2019installation',
  'Astreinte',
  'Formation',
];

void ouvrirTache(BuildContext context, Tache t) {
  final a = Coffre.instance.donnees.amenagementDe(t);
  if (a == null) return;
  Navigator.push(context, MaterialPageRoute(builder: (_) => TachePage(a, t)));
}

// ------------------------------------------------------------------ onglet Carnet

class CarnetPage extends StatelessWidget {
  const CarnetPage({super.key});

  Future<void> _ajouterAmenagement(BuildContext context) async {
    final nom = await saisir(context, 'Nouvel aménagement', aide: 'Ex. : Les Combes', valider: 'Créer');
    if (nom == null || nom.isEmpty) return;
    final c = Coffre.instance;
    await c.modifier(() => c.donnees.amenagements.add(Amenagement(nouvelId(), nom)));
  }

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final d = c.donnees;
        return Scaffold(
          floatingActionButton: BoutonNoteRapide(heroTag: 'note-carnet'),
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
              children: [
                TitreEcran('Carnet', surtitre: 'Mes notes de terrain', actions: [
                  IconButton(
                    tooltip: 'Rechercher',
                    icon: const Icon(Icons.search_rounded, color: kTexte),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecherchePage())),
                  ),
                  IconButton(
                    tooltip: 'Données et sauvegardes',
                    icon: const Icon(Icons.shield_outlined, color: kTexte),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DonneesPage())),
                  ),
                ]),
                if (d.aClasser.isNotEmpty) ...[
                  Carte(
                    accent: kAmbre,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AClasserPage())),
                    child: Row(children: [
                      const Pictogramme(Icons.inbox_rounded, couleur: kAmbre),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('À classer', style: Typo.carte),
                          Text('${d.aClasser.length} note${d.aClasser.length > 1 ? 's' : ''} rapide${d.aClasser.length > 1 ? 's' : ''} à ranger',
                              style: Typo.discret),
                        ]),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: kGrisFonce),
                    ]),
                  ),
                  const SizedBox(height: 4),
                ],
                TitreSection('Aménagements', action: '+ Ajouter', onAction: () => _ajouterAmenagement(context)),
                if (d.amenagements.isEmpty)
                  EcranVide(
                    icone: Icons.water_rounded,
                    titre: 'Ton carnet commence ici',
                    texte: 'Ajoute un aménagement, puis les tâches que tu y réalises : '
                        'matériel à prendre, points à penser, notes de formation.',
                    action: 'Ajouter un aménagement',
                    onAction: () => _ajouterAmenagement(context),
                  ),
                for (final a in d.amenagements)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Carte(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AmenagementPage(a))),
                      child: Row(children: [
                        const Pictogramme(Icons.water_rounded),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(a.nom, style: Typo.carte.copyWith(fontSize: 17)),
                            const SizedBox(height: 2),
                            Text(
                              a.taches.isEmpty ? 'Aucune tâche' : a.taches.map((t) => t.nom).join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Typo.discret,
                            ),
                          ]),
                        ),
                        const SizedBox(width: 8),
                        Pastille('${a.taches.length}', couleur: kTurquoise),
                        const Icon(Icons.chevron_right_rounded, color: kGrisFonce),
                      ]),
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

// ------------------------------------------------------------------ un aménagement

class AmenagementPage extends StatelessWidget {
  const AmenagementPage(this.amenagement, {super.key});
  final Amenagement amenagement;

  Future<void> _ajouterTache(BuildContext context) async {
    final nom = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
          child: ListView(shrinkWrap: true, children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(22, 0, 22, 8),
              child: Text('Nouvelle tâche', style: Typo.titre),
            ),
            for (final m in kModelesTaches)
              LigneAction(icone: Icons.task_alt_rounded, texte: m, onTap: () => Navigator.pop(ctx, m)),
            LigneAction(
              icone: Icons.edit_rounded,
              texte: 'Autre…',
              onTap: () async {
                final n = await saisir(ctx, 'Nom de la tâche', valider: 'Créer');
                if (ctx.mounted) Navigator.pop(ctx, n);
              },
            ),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
    if (nom == null || nom.isEmpty) return;
    await Coffre.instance.modifier(() => amenagement.taches.add(Tache(nouvelId(), nom)));
  }

  Future<void> _menu(BuildContext context, String choix) async {
    final c = Coffre.instance;
    if (choix == 'renommer') {
      final n = await saisir(context, 'Renommer l\u2019aménagement', initial: amenagement.nom);
      if (n != null && n.isNotEmpty) await c.modifier(() => amenagement.nom = n);
    } else if (choix == 'supprimer') {
      final ok = await confirmer(context,
          '« ${amenagement.nom} » et ses ${amenagement.taches.length} tâche(s) iront dans la corbeille. '
          'Tu pourras les récupérer pendant 30 jours.',
          action: 'Mettre à la corbeille');
      if (!ok) return;
      await c.supprimerAmenagement(amenagement);
      if (!context.mounted) return;
      Navigator.pop(context);
      annoncer(context, 'Aménagement mis à la corbeille', action: 'Annuler', onAction: () {
        c.recuperer(c.donnees.corbeille.first);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Coffre.instance,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          actions: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz_rounded),
              onSelected: (c) => _menu(context, c),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'renommer', child: Text('Renommer')),
                PopupMenuItem(value: 'supprimer', child: Text('Mettre à la corbeille')),
              ],
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'tache',
          onPressed: () => _ajouterTache(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Tâche', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
          children: [
            TitreEcran(amenagement.nom, surtitre: 'Aménagement'),
            if (amenagement.taches.isEmpty)
              EcranVide(
                icone: Icons.checklist_rounded,
                titre: 'Aucune tâche pour l\u2019instant',
                texte: 'Ajoute les activités que tu réalises ici : auscultation, rondes, essais…',
                action: 'Ajouter une tâche',
                onAction: () => _ajouterTache(context),
              ),
            for (final t in amenagement.taches)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Carte(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TachePage(amenagement, t))),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Flexible(child: Text(t.nom, style: Typo.carte.copyWith(fontSize: 17))),
                          if (t.favori) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.star_rounded, color: kAmbre, size: 18),
                          ],
                        ]),
                        const SizedBox(height: 8),
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          if (t.materiel.isEmpty && t.aPenser.isEmpty && t.notes.isEmpty)
                            const Pastille('Fiche à compléter', icone: Icons.edit_outlined, couleur: kGrisFonce),
                          if (t.materiel.isNotEmpty) Pastille('${t.materiel.length} matériel', icone: Icons.backpack_outlined),
                          if (t.aPenser.isNotEmpty)
                            Pastille('${t.aPenser.length} à penser', icone: Icons.lightbulb_outline_rounded),
                          if (t.notes.isNotEmpty)
                            Pastille('${t.notes.length} note${t.notes.length > 1 ? 's' : ''}',
                                icone: Icons.edit_note_rounded, couleur: kAmbre),
                          if (t.derniere != null)
                            Pastille('Faite le ${dateCourte(t.derniere!)}', icone: Icons.history_rounded, couleur: kTurquoise),
                        ]),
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

// ------------------------------------------------------------------ une tâche

class TachePage extends StatelessWidget {
  const TachePage(this.amenagement, this.tache, {super.key});
  final Amenagement amenagement;
  final Tache tache;

  Future<void> _menu(BuildContext context, String choix) async {
    final c = Coffre.instance;
    if (choix == 'renommer') {
      final n = await saisir(context, 'Renommer la tâche', initial: tache.nom);
      if (n != null && n.isNotEmpty) await c.modifier(() => tache.nom = n);
    } else if (choix == 'faite') {
      await c.modifier(() => tache.derniere = DateTime.now());
      if (context.mounted) annoncer(context, 'Date de dernière réalisation notée');
    } else if (choix == 'supprimer') {
      final ok = await confirmer(context, '« ${tache.nom} » ira dans la corbeille. Tu pourras la récupérer pendant 30 jours.',
          action: 'Mettre à la corbeille');
      if (!ok) return;
      await c.supprimerTache(amenagement, tache);
      if (!context.mounted) return;
      Navigator.pop(context);
      annoncer(context, 'Tâche mise à la corbeille', action: 'Annuler', onAction: () {
        c.recuperer(c.donnees.corbeille.first);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final prets = tache.materiel.where((e) => e.coche).length;
        return Scaffold(
          appBar: AppBar(
            actions: [
              IconButton(
                tooltip: tache.favori ? 'Retirer des favoris' : 'Ajouter aux favoris',
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (w, a) => ScaleTransition(scale: a, child: w),
                  child: Icon(tache.favori ? Icons.star_rounded : Icons.star_outline_rounded,
                      key: ValueKey(tache.favori), color: tache.favori ? kAmbre : kTexte),
                ),
                onPressed: () => c.modifier(() => tache.favori = !tache.favori),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz_rounded),
                onSelected: (x) => _menu(context, x),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'faite', child: Text('Faite aujourd\u2019hui')),
                  PopupMenuItem(value: 'renommer', child: Text('Renommer')),
                  PopupMenuItem(value: 'supprimer', child: Text('Mettre à la corbeille')),
                ],
              ),
            ],
          ),
          floatingActionButton: BoutonNoteRapide(heroTag: 'note-tache', cible: tache),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
            children: [
              TitreEcran(tache.nom, surtitre: amenagement.nom),
              const _Avertissement(),
              if (tache.derniere != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12, left: 4),
                  child: Row(children: [
                    const Icon(Icons.history_rounded, size: 16, color: kGris),
                    const SizedBox(width: 6),
                    Text('Dernière fois : ${dateCourte(tache.derniere!)}', style: Typo.discret),
                  ]),
                ),
              const SizedBox(height: 14),
              _Section(
                titre: 'Matériel à prendre',
                icone: Icons.backpack_outlined,
                sousTitre: tache.materiel.isEmpty ? null : '$prets / ${tache.materiel.length} prêt${prets > 1 ? 's' : ''}',
                elements: tache.materiel,
                cases: true,
                actionTitre: tache.materiel.any((e) => e.coche)
                    ? TextButton(
                        onPressed: () => c.modifier(() {
                          for (final e in tache.materiel) {
                            e.coche = false;
                          }
                        }),
                        child: const Text('Réinitialiser'),
                      )
                    : null,
                aide: 'Ex. : sonde piézométrique, lampe frontale',
              ),
              const SizedBox(height: 12),
              _Section(
                titre: 'À penser',
                icone: Icons.lightbulb_outline_rounded,
                elements: tache.aPenser,
                aide: 'Ex. : prévenir le chef de quart avant de descendre',
              ),
              const SizedBox(height: 12),
              _Section(
                titre: 'Déroulé',
                icone: Icons.format_list_numbered_rounded,
                elements: tache.deroule,
                numerote: true,
                aide: 'Une étape, dans l\u2019ordre',
              ),
              const SizedBox(height: 12),
              _Notes(amenagement, tache),
            ],
          ),
        );
      },
    );
  }
}

class _Avertissement extends StatelessWidget {
  const _Avertissement();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: kAmbre.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kAmbre.withValues(alpha: 0.25)),
      ),
      child: const Row(children: [
        Icon(Icons.info_outline_rounded, color: kAmbre, size: 18),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Aide-mémoire personnel : ne remplace ni les procédures ni les consignes. '
            'Les cases cochées ne valident pas l\u2019intervention.',
            style: TextStyle(color: kAmbre, fontSize: 12.5, height: 1.35, fontWeight: FontWeight.w600),
          ),
        ),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.titre,
    required this.icone,
    required this.elements,
    this.cases = false,
    this.numerote = false,
    this.sousTitre,
    this.actionTitre,
    this.aide,
  });

  final String titre;
  final IconData icone;
  final List<Item> elements;
  final bool cases;
  final bool numerote;
  final String? sousTitre;
  final Widget? actionTitre;
  final String? aide;

  Future<void> _options(BuildContext context, int i) async {
    final c = Coffre.instance;
    final e = elements[i];
    final choix = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
            child: Text(e.texte, style: Typo.carte, maxLines: 3, overflow: TextOverflow.ellipsis),
          ),
          LigneAction(icone: Icons.edit_rounded, texte: 'Modifier', onTap: () => Navigator.pop(ctx, 'modifier')),
          if (i > 0)
            LigneAction(icone: Icons.arrow_upward_rounded, texte: 'Monter', onTap: () => Navigator.pop(ctx, 'monter')),
          if (i < elements.length - 1)
            LigneAction(icone: Icons.arrow_downward_rounded, texte: 'Descendre', onTap: () => Navigator.pop(ctx, 'descendre')),
          LigneAction(
              icone: Icons.delete_outline_rounded, texte: 'Supprimer', couleur: kRouge, onTap: () => Navigator.pop(ctx, 'supprimer')),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (!context.mounted || choix == null) return;
    switch (choix) {
      case 'modifier':
        final t = await saisir(context, 'Modifier', initial: e.texte);
        if (t != null && t.isNotEmpty) await c.modifier(() => e.texte = t);
      case 'monter':
        await c.modifier(() => elements.insert(i - 1, elements.removeAt(i)));
      case 'descendre':
        await c.modifier(() => elements.insert(i + 1, elements.removeAt(i)));
      case 'supprimer':
        await c.modifier(() => elements.removeAt(i));
        if (context.mounted) {
          annoncer(context, 'Ligne supprimée', action: 'Annuler', onAction: () {
            c.modifier(() => elements.insert(i.clamp(0, elements.length), e));
          });
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return Bloc(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icone, color: kTurquoise, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titre, style: Typo.carte.copyWith(fontSize: 16.5, fontWeight: FontWeight.w800)),
              if (sousTitre != null) Text(sousTitre!, style: Typo.discret.copyWith(fontSize: 12.5)),
            ]),
          ),
          if (actionTitre != null) actionTitre!,
        ]),
        const SizedBox(height: 6),
        if (elements.isEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 31, bottom: 2),
            child: Text('Rien pour l\u2019instant.', style: Typo.discret.copyWith(color: kGrisFonce)),
          ),
        for (var i = 0; i < elements.length; i++)
          _Ligne(
            element: elements[i],
            index: i,
            cases: cases,
            numerote: numerote,
            onOptions: () => _options(context, i),
            onCocher: (v) => c.modifier(() => elements[i].coche = v),
          ),
        TextButton.icon(
          onPressed: () async {
            final t = await saisir(context, titre, aide: aide, valider: 'Ajouter');
            if (t != null && t.isNotEmpty) await c.modifier(() => elements.add(Item(t)));
          },
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text('Ajouter'),
        ),
      ]),
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne({
    required this.element,
    required this.index,
    required this.cases,
    required this.numerote,
    required this.onOptions,
    required this.onCocher,
  });

  final Item element;
  final int index;
  final bool cases;
  final bool numerote;
  final VoidCallback onOptions;
  final ValueChanged<bool> onCocher;

  @override
  Widget build(BuildContext context) {
    final Widget debut = cases
        ? Checkbox(value: element.coche, onChanged: (v) => onCocher(v ?? false))
        : SizedBox(
            width: 40,
            child: Center(
              child: numerote
                  ? Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: kTurquoise.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(7)),
                      child: Text('${index + 1}',
                          style: const TextStyle(color: kTurquoise, fontWeight: FontWeight.w800, fontSize: 12)),
                    )
                  : Container(width: 6, height: 6, decoration: const BoxDecoration(color: kTurquoise, shape: BoxShape.circle)),
            ),
          );
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: cases ? () => onCocher(!element.coche) : onOptions,
      onLongPress: onOptions,
      child: Row(children: [
        debut,
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 180),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 15,
                height: 1.35,
                color: element.coche ? kGrisFonce : kTexte,
                decoration: element.coche ? TextDecoration.lineThrough : null,
                decorationColor: kGrisFonce,
              ),
              child: Text(element.texte),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Options',
          onPressed: onOptions,
          icon: const Icon(Icons.more_vert_rounded, size: 18, color: kGrisFonce),
        ),
      ]),
    );
  }
}

class _Notes extends StatelessWidget {
  const _Notes(this.amenagement, this.tache);
  final Amenagement amenagement;
  final Tache tache;

  Future<void> _options(BuildContext context, Note n) async {
    final c = Coffre.instance;
    final choix = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          LigneAction(icone: Icons.edit_rounded, texte: 'Modifier', onTap: () => Navigator.pop(ctx, 'modifier')),
          LigneAction(
            icone: n.favori ? Icons.star_outline_rounded : Icons.star_rounded,
            texte: n.favori ? 'Retirer des favoris' : 'Ajouter aux favoris',
            onTap: () => Navigator.pop(ctx, 'favori'),
          ),
          LigneAction(
              icone: Icons.delete_outline_rounded,
              texte: 'Mettre à la corbeille',
              couleur: kRouge,
              onTap: () => Navigator.pop(ctx, 'supprimer')),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (!context.mounted || choix == null) return;
    switch (choix) {
      case 'modifier':
        final t = await saisir(context, 'Modifier la note', initial: n.texte, long: true);
        if (t != null && t.isNotEmpty) await c.modifier(() => n.texte = t);
      case 'favori':
        await c.modifier(() => n.favori = !n.favori);
      case 'supprimer':
        await c.supprimerNote(amenagement, tache, n);
        if (context.mounted) {
          annoncer(context, 'Note mise à la corbeille', action: 'Annuler', onAction: () {
            c.recuperer(c.donnees.corbeille.first);
          });
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    final notes = [...tache.notes]..sort((a, b) => b.date.compareTo(a.date));
    return Bloc(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.edit_note_rounded, color: kAmbre, size: 22),
          const SizedBox(width: 10),
          Text('Notes de formation', style: Typo.carte.copyWith(fontSize: 16.5, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 10),
        if (notes.isEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 32, bottom: 4),
            child: Text('Ce qu\u2019on t\u2019explique, une astuce, un piège à éviter…',
                style: Typo.discret.copyWith(color: kGrisFonce)),
          ),
        for (final n in notes)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: CarteNote(date: n.date, texte: n.texte, favori: n.favori, onTap: () => _options(context, n)),
          ),
        TextButton.icon(
          onPressed: () async {
            final t = await saisir(context, 'Nouvelle note', long: true, aide: 'Ce que tu as appris, une astuce, une explication…');
            if (t != null && t.isNotEmpty) {
              await c.modifier(() => tache.notes.add(Note(nouvelId(), DateTime.now(), t)));
            }
          },
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text('Ajouter une note'),
        ),
      ]),
    );
  }
}

/// Note personnelle : liseré ambre, date, texte.
class CarteNote extends StatelessWidget {
  const CarteNote({super.key, required this.date, required this.texte, this.favori = false, this.contexte, this.onTap, this.lignes});
  final DateTime date;
  final String texte;
  final bool favori;
  final String? contexte;
  final VoidCallback? onTap;
  final int? lignes;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            color: kFondHaut,
            borderRadius: BorderRadius.circular(14),
            border: const Border(left: BorderSide(color: kAmbre, width: 3)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(
                  contexte != null ? '$contexte · ${dateRelative(date)}' : dateRelative(date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: kAmbre, fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
              if (favori) const Icon(Icons.star_rounded, color: kAmbre, size: 16),
            ]),
            const SizedBox(height: 5),
            Text(texte,
                maxLines: lignes,
                overflow: lignes != null ? TextOverflow.ellipsis : null,
                style: Typo.corps),
          ]),
        ),
      ),
    );
  }
}
