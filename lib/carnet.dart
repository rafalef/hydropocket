// HydroPocket — carnet de terrain : aménagements › fiches de tâche › rubriques.
// Aide-mémoire personnel : il ne remplace jamais les procédures d'exploitation.

import 'package:flutter/material.dart';

import 'ecrans/photos.dart';
import 'ecrans/position.dart';
import 'ecrans/repertoire.dart';
import 'ecrans/reperes.dart';

import 'donnees/coffre.dart';
import 'donnees/modele.dart';
import 'ecrans/a_classer.dart';
import 'ecrans/donnees_page.dart';
import 'ecrans/modeles.dart';
import 'ecrans/questions.dart';
import 'ecrans/recherche.dart';
import 'ecrans/savoir_fiches.dart';
import 'theme.dart';

void ouvrirTache(BuildContext context, Tache t) {
  final a = Coffre.instance.donnees.amenagementDe(t);
  if (a == null) return;
  Navigator.push(context, MaterialPageRoute(builder: (_) => TachePage(a, t)));
}

/// Pictogramme et couleur de chaque type de rubrique.
(IconData, Color) apparence(String type) => switch (type) {
      'cases' => (Icons.checklist_rounded, kTurquoise),
      'liste' => (Icons.lightbulb_outline_rounded, kTurquoise),
      'etapes' => (Icons.format_list_numbered_rounded, kTurquoise),
      'notes' => (Icons.edit_note_rounded, kAmbre),
      'questions' => (Icons.help_outline_rounded, kBleu),
      'rex' => (Icons.history_edu_rounded, kViolet),
      'references' => (Icons.description_outlined, kBleu),
      _ => (Icons.notes_rounded, kGris),
    };

const kPeriodicites = [
  (null, 'Aucune'),
  (7, 'Chaque semaine'),
  (14, 'Toutes les deux semaines'),
  (30, 'Chaque mois'),
  (91, 'Chaque trimestre'),
  (182, 'Chaque semestre'),
  (365, 'Chaque année'),
];

String libellePeriodicite(int? jours) {
  for (final (j, nom) in kPeriodicites) {
    if (j == jours) return nom;
  }
  return 'Tous les $jours jours';
}

// ------------------------------------------------------------------ onglet Carnet

class CarnetPage extends StatelessWidget {
  const CarnetPage({super.key});

  Future<void> _ajouterAmenagement(BuildContext context) async {
    final nom = await saisir(context, 'Nouvel aménagement', aide: 'Ex. : le nom de l\u2019aménagement', valider: 'Créer');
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
          floatingActionButton: const BoutonNoteRapide(heroTag: 'note-carnet'),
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
                  PopupMenuButton<String>(
                    tooltip: 'Plus',
                    icon: const Icon(Icons.more_horiz_rounded, color: kTexte),
                    onSelected: (x) => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => switch (x) {
                                  'modeles' => const ModelesPage(),
                                  'questions' => const QuestionsPage(),
                                  'repertoire' => const RepertoirePage(),
                                  _ => const DonneesPage(),
                                })),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'repertoire', child: Text('Répertoire')),
                      PopupMenuItem(value: 'modeles', child: Text('Modèles de fiches')),
                      PopupMenuItem(value: 'questions', child: Text('Toutes mes questions')),
                      PopupMenuItem(value: 'donnees', child: Text('Données et sauvegardes')),
                    ],
                  ),
                ]),
                if (d.aClasser.isNotEmpty) ...[
                  Carte(
                    accent: kAmbre,
                    padding: const EdgeInsets.all(14),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AClasserPage())),
                    child: Row(children: [
                      const Pictogramme(Icons.inbox_rounded, couleur: kAmbre, taille: 38),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text('${d.aClasser.length} élément${d.aClasser.length > 1 ? 's' : ''} à classer',
                            style: Typo.carte),
                      ),
                      const Text('Ranger', style: TextStyle(color: kAmbre, fontWeight: FontWeight.w800)),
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
                              a.taches.isEmpty ? 'Aucune fiche' : a.taches.map((t) => t.nom).join(' · '),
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

/// Choix d'un modèle puis du nom : crée la fiche.
Future<Tache?> nouvelleFiche(BuildContext context) async {
  final d = Coffre.instance.donnees;
  final choix = await showModalBottomSheet<Object>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
        child: ListView(shrinkWrap: true, children: [
          const Padding(padding: EdgeInsets.fromLTRB(22, 0, 22, 4), child: Text('Nouvelle fiche', style: Typo.titre)),
          const Padding(
            padding: EdgeInsets.fromLTRB(22, 0, 22, 8),
            child: Text('Choisis un modèle : ses rubriques seront créées, modifiables ensuite.', style: Typo.discret),
          ),
          for (final m in d.modeles)
            LigneAction(
              icone: Icons.description_outlined,
              texte: m.nom,
              detail: m.rubriques.map((r) => r.titre).join(' · '),
              onTap: () => Navigator.pop(ctx, m),
            ),
          LigneAction(icone: Icons.add_box_outlined, texte: 'Fiche vide', onTap: () => Navigator.pop(ctx, 'vide')),
          const SizedBox(height: 8),
        ]),
      ),
    ),
  );
  if (choix == null || !context.mounted) return null;
  final m = choix is Modele ? choix : null;
  final nom = await saisir(context, 'Nom de la fiche', initial: m?.nom ?? '', aide: 'Ex. : Auscultation', valider: 'Créer');
  if (nom == null || nom.isEmpty) return null;
  return m != null ? m.creerFiche(nom) : Tache(nouvelId(), nom);
}

class AmenagementPage extends StatelessWidget {
  const AmenagementPage(this.amenagement, {super.key});
  final Amenagement amenagement;

  Future<void> _ajouterTache(BuildContext context) async {
    final t = await nouvelleFiche(context);
    if (t == null) return;
    await Coffre.instance.modifier(() => amenagement.taches.add(t));
    if (context.mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => TachePage(amenagement, t)));
  }

  Future<void> _menu(BuildContext context, String choix) async {
    final c = Coffre.instance;
    if (choix == 'renommer') {
      final n = await saisir(context, 'Renommer l\u2019aménagement', initial: amenagement.nom);
      if (n != null && n.isNotEmpty) await c.modifier(() => amenagement.nom = n);
    } else if (choix == 'supprimer') {
      final ok = await confirmer(context,
          '« ${amenagement.nom} » et ses ${amenagement.taches.length} fiche(s) iront dans la corbeille. '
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
          label: const Text('Fiche'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
          children: [
            TitreEcran(amenagement.nom, surtitre: 'Aménagement'),
            SectionPosition(amenagement),
            SectionReperes(amenagement),
            SectionContacts(amenagement),
            SectionPhotos(amenagement),
            TitreSection('Fiches · ${amenagement.taches.length}'),
            if (amenagement.taches.isEmpty)
              EcranVide(
                icone: Icons.checklist_rounded,
                titre: 'Aucune fiche pour l\u2019instant',
                texte: 'Crée une fiche par activité réalisée ici : auscultation, ronde, essai périodique…',
                action: 'Créer une fiche',
                onAction: () => _ajouterTache(context),
              ),
            for (final t in amenagement.taches) Padding(padding: const EdgeInsets.only(bottom: 10), child: _CarteTache(amenagement, t)),
          ],
        ),
      ),
    );
  }
}

class _CarteTache extends StatelessWidget {
  const _CarteTache(this.a, this.t);
  final Amenagement a;
  final Tache t;

  @override
  Widget build(BuildContext context) {
    final cases = t.elementsDeType('cases').length;
    final notes = t.notes.length;
    final questions = t.questionsEnAttente.length;
    final prochaine = t.prochaine;
    final enRetard = prochaine != null && prochaine.isBefore(DateTime.now());
    return Carte(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TachePage(a, t))),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(t.nom, style: Typo.carte.copyWith(fontSize: 17))),
              if (t.favori) ...[const SizedBox(width: 6), const Icon(Icons.star_rounded, color: kAmbre, size: 18)],
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              if (t.rubriques.every((r) => r.elements.isEmpty))
                const Pastille('Fiche à compléter', icone: Icons.edit_outlined, couleur: kGrisFonce),
              if (cases > 0) Pastille('$cases à prendre', icone: Icons.checklist_rounded),
              if (notes > 0) Pastille('$notes note${notes > 1 ? 's' : ''}', icone: Icons.edit_note_rounded, couleur: kAmbre),
              if (questions > 0)
                Pastille('$questions question${questions > 1 ? 's' : ''}', icone: Icons.help_outline_rounded, couleur: kBleu),
              if (prochaine != null)
                Pastille(enRetard ? 'À refaire' : 'Prochaine ${dateCourte(prochaine)}',
                    icone: Icons.event_repeat_rounded, couleur: enRetard ? kAmbre : kTurquoise)
              else if (t.derniere != null)
                Pastille('Faite le ${dateCourte(t.derniere!)}', icone: Icons.history_rounded, couleur: kTurquoise),
            ]),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: kGrisFonce),
      ]),
    );
  }
}

// ------------------------------------------------------------------ une fiche

class TachePage extends StatelessWidget {
  const TachePage(this.amenagement, this.tache, {super.key});
  final Amenagement amenagement;
  final Tache tache;

  Future<void> _faite(BuildContext context) async {
    final c = Coffre.instance;
    final aDecocher = tache.elementsDeType('cases').any((e) => e.coche);
    final r = await showDialog<(String, bool)>(
      context: context,
      builder: (_) => _DialogueFaite(aDecocher: aDecocher),
    );
    if (r == null) return;
    await c.modifier(() {
      tache.historique.add(Passage(DateTime.now(), r.$1));
      if (r.$2) {
        for (final e in tache.elementsDeType('cases')) {
          e.coche = false;
        }
      }
    });
    if (context.mounted) {
      final p = tache.prochaine;
      annoncer(context, p != null ? 'Noté. Prochaine fois vers le ${dateCourte(p)}.' : 'Passage noté dans l\u2019historique.');
    }
  }

  Future<void> _periodicite(BuildContext context) async {
    final c = Coffre.instance;
    final choix = await showModalBottomSheet<Object>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ColonneFeuille(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.fromLTRB(22, 0, 22, 4), child: Text('Périodicité', style: Typo.titre)),
          const Padding(
            padding: EdgeInsets.fromLTRB(22, 0, 22, 8),
            child: Text('Rappel personnel, facultatif : il ne remplace pas le planning officiel.', style: Typo.discret),
          ),
          for (final (j, nom) in kPeriodicites)
            LigneAction(
              icone: tache.periodiciteJours == j ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              texte: nom,
              onTap: () => Navigator.pop(ctx, j ?? 0),
            ),
          LigneAction(icone: Icons.tune_rounded, texte: 'Autre (en jours)…', onTap: () => Navigator.pop(ctx, 'autre')),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (choix == null || !context.mounted) return;
    int? jours;
    if (choix == 'autre') {
      final t = await saisir(context, 'Tous les combien de jours ?', initial: '${tache.periodiciteJours ?? ''}');
      jours = int.tryParse(t ?? '');
      if (jours == null || jours <= 0) return;
    } else {
      jours = (choix as int) == 0 ? null : choix;
    }
    await c.modifier(() => tache.periodiciteJours = jours);
  }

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
    await Coffre.instance.modifier(() => tache.rubriques.add(Rubrique(nouvelId(), titre, type)));
  }

  Future<void> _menu(BuildContext context, String choix) async {
    final c = Coffre.instance;
    switch (choix) {
      case 'faite':
        await _faite(context);
      case 'periodicite':
        await _periodicite(context);
      case 'historique':
        await Navigator.push(context, MaterialPageRoute(builder: (_) => HistoriquePage(tache)));
      case 'rubrique':
        await _ajouterRubrique(context);
      case 'modele':
        final n = await saisir(context, 'Enregistrer comme modèle', initial: tache.nom, valider: 'Enregistrer');
        if (n == null || n.isEmpty) return;
        await c.modifier(() => c.donnees.modeles.add(Modele.depuisFiche(tache, n)));
        if (context.mounted) annoncer(context, 'Modèle « $n » créé : rubriques et listes, sans les notes.');
      case 'renommer':
        final n = await saisir(context, 'Renommer la fiche', initial: tache.nom);
        if (n != null && n.isNotEmpty) await c.modifier(() => tache.nom = n);
      case 'supprimer':
        final ok = await confirmer(context, '« ${tache.nom} » ira dans la corbeille. Tu pourras la récupérer pendant 30 jours.',
            action: 'Mettre à la corbeille');
        if (!ok) return;
        await c.supprimerTache(amenagement, tache);
        if (!context.mounted) return;
        Navigator.pop(context);
        annoncer(context, 'Fiche mise à la corbeille', action: 'Annuler', onAction: () {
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
                tooltip: 'Plus',
                icon: const Icon(Icons.more_horiz_rounded),
                onSelected: (x) => _menu(context, x),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'faite', child: Text('Faite aujourd\u2019hui…')),
                  PopupMenuItem(value: 'periodicite', child: Text('Périodicité')),
                  PopupMenuItem(value: 'historique', child: Text('Historique')),
                  PopupMenuItem(value: 'rubrique', child: Text('Ajouter une rubrique')),
                  PopupMenuItem(value: 'modele', child: Text('Enregistrer comme modèle')),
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
              const SizedBox(height: 10),
              _Recurrence(tache, onFaite: () => _faite(context), onPeriodicite: () => _periodicite(context)),
              const SizedBox(height: 12),
              for (final r in tache.rubriques) ...[
                _RubriqueVue(amenagement, tache, r, key: ValueKey(r.id)),
                const SizedBox(height: 12),
              ],
              if (tache.rubriques.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('Cette fiche n\u2019a pas encore de rubrique.', style: Typo.discret),
                ),
              Center(
                child: TextButton.icon(
                  onPressed: () => _ajouterRubrique(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Ajouter une rubrique'),
                ),
              ),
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
    return Bandeau(
      icone: Icons.info_outline_rounded,
      couleur: kAmbre,
      texte: 'Aide-mémoire personnel · ne remplace pas les procédures',
      onTap: () => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Aide-mémoire personnel'),
          content: const Text(
            'Cette fiche contient tes notes personnelles. Elle ne remplace ni les procédures ni les consignes '
            'd\u2019exploitation, qui restent les seules références. Les cases cochées et l\u2019historique '
            'ne valent pas validation de l\u2019intervention.',
            style: Typo.corps,
          ),
          actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Compris'))],
        ),
      ),
    );
  }
}

class _Recurrence extends StatelessWidget {
  const _Recurrence(this.t, {required this.onFaite, required this.onPeriodicite});
  final Tache t;
  final VoidCallback onFaite;
  final VoidCallback onPeriodicite;

  @override
  Widget build(BuildContext context) {
    final derniere = t.derniere;
    final prochaine = t.prochaine;
    final retard = prochaine != null && prochaine.isBefore(DateTime.now());
    final detail = t.periodiciteJours == null
        ? 'Sans périodicité · ${t.historique.length} passage${t.historique.length > 1 ? 's' : ''}'
        : '${libellePeriodicite(t.periodiciteJours)}'
            '${prochaine != null ? (retard ? ' · à refaire' : ' · vers le ${dateCourte(prochaine)}') : ''}';
    return Bloc(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      accent: retard ? kAmbre : null,
      child: Row(children: [
        Icon(Icons.event_repeat_rounded, color: retard ? kAmbre : kTurquoise, size: 21),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HistoriquePage(t))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(derniere == null ? 'Jamais faite' : 'Dernière fois : ${dateCourte(derniere)}',
                  style: Typo.carte.copyWith(fontSize: 14.5)),
              Text(detail, style: Typo.discret.copyWith(fontSize: 12.5, color: retard ? kAmbre : kGris)),
            ]),
          ),
        ),
        IconButton(
          tooltip: 'Périodicité',
          onPressed: onPeriodicite,
          icon: const Icon(Icons.tune_rounded, color: kGris, size: 20),
        ),
        FilledButton.tonal(
          onPressed: onFaite,
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14), minimumSize: const Size(0, 38)),
          child: const Text('Faite'),
        ),
      ]),
    );
  }
}

class _DialogueFaite extends StatefulWidget {
  const _DialogueFaite({required this.aDecocher});
  final bool aDecocher;

  @override
  State<_DialogueFaite> createState() => _DialogueFaiteState();
}

class _DialogueFaiteState extends State<_DialogueFaite> {
  final _ctrl = TextEditingController();
  late bool _decocher = widget.aDecocher;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Faite aujourd\u2019hui'),
      content: SizedBox(
        width: 420,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: _ctrl,
            minLines: 2,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            style: Typo.corps,
            decoration: const InputDecoration(hintText: 'Commentaire personnel (facultatif)'),
          ),
          if (widget.aDecocher)
            CheckboxListTile(
              value: _decocher,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Décocher les listes pour la prochaine fois', style: TextStyle(fontSize: 14.5)),
              onChanged: (v) => setState(() => _decocher = v ?? false),
            ),
          const SizedBox(height: 4),
          const Text('Historique personnel : il ne vaut pas compte rendu officiel.',
              style: TextStyle(color: kGrisFonce, fontSize: 12)),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler', style: TextStyle(color: kGris))),
        FilledButton(onPressed: () => Navigator.pop(context, (_ctrl.text.trim(), _decocher)), child: const Text('Noter')),
      ],
    );
  }
}

// ------------------------------------------------------------------ rubriques

class _RubriqueVue extends StatelessWidget {
  const _RubriqueVue(this.a, this.t, this.r, {super.key});
  final Amenagement a;
  final Tache t;
  final Rubrique r;

  Future<void> _menu(BuildContext context, String choix) async {
    final c = Coffre.instance;
    final i = t.rubriques.indexOf(r);
    switch (choix) {
      case 'renommer':
        final n = await saisir(context, 'Renommer la rubrique', initial: r.titre);
        if (n != null && n.isNotEmpty) await c.modifier(() => r.titre = n);
      case 'monter':
        if (i > 0) await c.modifier(() => t.rubriques.insert(i - 1, t.rubriques.removeAt(i)));
      case 'descendre':
        if (i < t.rubriques.length - 1) await c.modifier(() => t.rubriques.insert(i + 1, t.rubriques.removeAt(i)));
      case 'supprimer':
        final ok = r.elements.isEmpty ||
            await confirmer(context, 'La rubrique « ${r.titre} » et ses ${r.elements.length} élément(s) iront dans la corbeille.',
                action: 'Mettre à la corbeille');
        if (!ok) return;
        await c.supprimerRubrique(a, t, r);
        if (context.mounted) {
          annoncer(context, 'Rubrique mise à la corbeille', action: 'Annuler', onAction: () => c.recuperer(c.donnees.corbeille.first));
        }
    }
  }

  Future<void> _ajouter(BuildContext context) async {
    final c = Coffre.instance;
    switch (r.type) {
      case 'notes':
        final x = await saisir(context, 'Nouvelle note', long: true, aide: 'Ce que tu as appris, une astuce, une explication…');
        if (x != null && x.isNotEmpty) await c.modifier(() => r.elements.add(Entree(id: nouvelId(), texte: x, date: DateTime.now())));
      case 'questions':
        final x = await saisir(context, 'Question à poser', long: true, aide: 'Ex. : pourquoi cet ordre de relevé ?');
        if (x != null && x.isNotEmpty) await c.modifier(() => r.elements.add(Entree(id: nouvelId(), texte: x)));
      case 'rex':
        final v = await formulaireRex(context);
        if (v != null) await c.modifier(() => r.elements.add(v));
      case 'references':
        final v = await formulaireReference(context);
        if (v != null) await c.modifier(() => r.elements.add(v));
      default:
        final x = await saisir(context, r.titre, valider: 'Ajouter');
        if (x != null && x.isNotEmpty) await c.modifier(() => r.elements.add(Entree(id: nouvelId(), texte: x)));
    }
  }

  Future<void> _options(BuildContext context, Entree e) async {
    final c = Coffre.instance;
    final i = r.elements.indexOf(e);
    final simple = const ['cases', 'liste', 'etapes'].contains(r.type);
    final choix = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ColonneFeuille(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
            child: Text(e.texte, style: Typo.carte, maxLines: 3, overflow: TextOverflow.ellipsis),
          ),
          if (r.type == 'questions')
            LigneAction(
                icone: Icons.check_circle_outline_rounded,
                texte: e.repondue ? 'Modifier la réponse' : 'Noter la réponse',
                onTap: () => Navigator.pop(ctx, 'repondre')),
          LigneAction(icone: Icons.edit_rounded, texte: 'Modifier', onTap: () => Navigator.pop(ctx, 'modifier')),
          if (r.type == 'notes' || r.type == 'rex' || (r.type == 'questions' && e.repondue)) ...actionsSavoir(ctx, id: e.id),
          if (r.type == 'notes' || r.type == 'rex' || r.type == 'questions')
            LigneAction(
              icone: e.favori ? Icons.star_outline_rounded : Icons.star_rounded,
              texte: e.favori ? 'Retirer des favoris' : 'Ajouter aux favoris',
              onTap: () => Navigator.pop(ctx, 'favori'),
            ),
          if (simple && i > 0) LigneAction(icone: Icons.arrow_upward_rounded, texte: 'Monter', onTap: () => Navigator.pop(ctx, 'monter')),
          if (simple && i < r.elements.length - 1)
            LigneAction(icone: Icons.arrow_downward_rounded, texte: 'Descendre', onTap: () => Navigator.pop(ctx, 'descendre')),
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
    final rex = [e.champs['contexte'], e.champs['faits'], e.champs['enseignement']].whereType<String>().join('\n\n');
    if (await traiterChoixSavoir(
      context,
      choix,
      source: Lien('entree', e.id),
      titre: r.type == 'notes' ? (e.texte.split('\n').first.length > 70 ? '${e.texte.substring(0, 70)}…' : e.texte.split('\n').first) : e.texte,
      contenu: switch (r.type) { 'questions' => e.reponse, 'rex' => rex, _ => e.texte },
      recto: r.type == 'questions' ? e.texte : (r.type == 'rex' ? 'Enseignement : ${e.texte} ?' : ''),
      verso: switch (r.type) { 'questions' => e.reponse, 'rex' => e.champs['enseignement'] ?? rex, _ => e.texte },
    )) {
      return;
    }
    if (!context.mounted) return;
    switch (choix) {
      case 'repondre':
        await repondreQuestion(context, e, lien: Lien('entree', e.id));
      case 'modifier':
        if (r.type == 'rex') {
          final v = await formulaireRex(context, initial: e);
          if (v != null) {
            await c.modifier(() {
              e.texte = v.texte;
              e.date = v.date;
              e.champs
                ..clear()
                ..addAll(v.champs);
            });
          }
        } else if (r.type == 'references') {
          final v = await formulaireReference(context, initial: e);
          if (v != null) {
            await c.modifier(() {
              e.texte = v.texte;
              e.champs
                ..clear()
                ..addAll(v.champs);
            });
          }
        } else {
          final x = await saisir(context, 'Modifier', initial: e.texte, long: r.type == 'notes' || r.type == 'questions');
          if (x != null && x.isNotEmpty) await c.modifier(() => e.texte = x);
        }
      case 'favori':
        await c.modifier(() => e.favori = !e.favori);
      case 'monter':
        await c.modifier(() => r.elements.insert(i - 1, r.elements.removeAt(i)));
      case 'descendre':
        await c.modifier(() => r.elements.insert(i + 1, r.elements.removeAt(i)));
      case 'supprimer':
        await c.supprimerElement(a, t, r, e);
        if (context.mounted) {
          annoncer(context, 'Mis à la corbeille', action: 'Annuler', onAction: () => c.recuperer(c.donnees.corbeille.first));
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    final (icone, couleur) = apparence(r.type);
    String? sousTitre;
    if (r.type == 'cases' && r.elements.isNotEmpty) {
      final n = r.elements.where((e) => e.coche).length;
      sousTitre = '$n / ${r.elements.length} prêt${n > 1 ? 's' : ''}';
    } else if (r.type == 'questions' && r.elements.isNotEmpty) {
      final n = r.elements.where((e) => !e.repondue).length;
      sousTitre = n == 0 ? 'Toutes répondues' : '$n en attente';
    }
    final i = t.rubriques.indexOf(r);

    return Bloc(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icone, color: couleur, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.titre, style: Typo.carte.copyWith(fontSize: 16.5, fontWeight: FontWeight.w800)),
              if (sousTitre != null) Text(sousTitre, style: Typo.discret.copyWith(fontSize: 12.5)),
            ]),
          ),
          if (r.type == 'cases' && r.elements.any((e) => e.coche))
            TextButton(
              onPressed: () => c.modifier(() {
                for (final e in r.elements) {
                  e.coche = false;
                }
              }),
              child: const Text('Réinitialiser'),
            ),
          PopupMenuButton<String>(
            tooltip: 'Rubrique',
            icon: const Icon(Icons.more_vert_rounded, color: kGrisFonce, size: 20),
            onSelected: (x) => _menu(context, x),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'renommer', child: Text('Renommer')),
              if (i > 0) const PopupMenuItem(value: 'monter', child: Text('Monter')),
              if (i < t.rubriques.length - 1) const PopupMenuItem(value: 'descendre', child: Text('Descendre')),
              const PopupMenuItem(value: 'supprimer', child: Text('Mettre à la corbeille')),
            ],
          ),
        ]),
        if (r.type == 'references')
          const Padding(
            padding: EdgeInsets.only(left: 31, top: 2, right: 12),
            child: Text('Titre et référence uniquement : le contenu fait foi dans le document officiel.',
                style: TextStyle(color: kGrisFonce, fontSize: 12, height: 1.3)),
          ),
        const SizedBox(height: 6),
        if (r.elements.isEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 31, bottom: 2),
            child: Text('Rien pour l\u2019instant.', style: Typo.discret.copyWith(color: kGrisFonce)),
          ),
        ..._contenu(context),
        TextButton.icon(
          onPressed: () => _ajouter(context),
          icon: const Icon(Icons.add_rounded, size: 20),
          label: Text(switch (r.type) {
            'notes' => 'Ajouter une note',
            'questions' => 'Ajouter une question',
            'rex' => 'Ajouter un retour d\u2019expérience',
            'references' => 'Ajouter un document',
            _ => 'Ajouter',
          }),
        ),
      ]),
    );
  }

  List<Widget> _contenu(BuildContext context) {
    final c = Coffre.instance;
    switch (r.type) {
      case 'notes':
        final notes = [...r.elements]..sort((x, y) => (y.date ?? DateTime(2000)).compareTo(x.date ?? DateTime(2000)));
        return [
          for (final n in notes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10, right: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CarteNote(date: n.date ?? DateTime(2000), texte: n.texte, favori: n.favori, onTap: () => _options(context, n)),
                BadgesSavoir(n.id),
              ]),
            ),
        ];
      case 'questions':
        return [
          for (final q in r.elements)
            Padding(padding: const EdgeInsets.only(bottom: 8, right: 12), child: LigneQuestion(q, onTap: () => _options(context, q))),
        ];
      case 'rex':
        return [
          for (final x in r.elements)
            Padding(
              padding: const EdgeInsets.only(bottom: 10, right: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CarteRex(x, onTap: () => _options(context, x)),
                BadgesSavoir(x.id),
              ]),
            ),
        ];
      case 'references':
        return [
          for (final x in r.elements)
            Padding(
                padding: const EdgeInsets.only(bottom: 8, right: 12), child: CarteReference(x, onTap: () => _options(context, x))),
        ];
      default:
        return [
          for (var i = 0; i < r.elements.length; i++)
            _Ligne(
              element: r.elements[i],
              index: i,
              cases: r.type == 'cases',
              numerote: r.type == 'etapes',
              onOptions: () => _options(context, r.elements[i]),
              onCocher: (v) => c.modifier(() => r.elements[i].coche = v),
            ),
        ];
    }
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

  final Entree element;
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
                      decoration:
                          BoxDecoration(color: kTurquoise.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(7)),
                      child: Text('${index + 1}', style: const TextStyle(color: kTurquoise, fontWeight: FontWeight.w800, fontSize: 12)),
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

// ------------------------------------------------------------------ cartes réutilisables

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
            Text(texte, maxLines: lignes, overflow: lignes != null ? TextOverflow.ellipsis : null, style: Typo.corps),
          ]),
        ),
      ),
    );
  }
}

class CarteRex extends StatelessWidget {
  const CarteRex(this.e, {super.key, this.onTap});
  final Entree e;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Widget partie(String titre, String? texte) => (texte == null || texte.isEmpty)
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titre.toUpperCase(), style: Typo.section.copyWith(fontSize: 10.5, color: kViolet)),
              const SizedBox(height: 2),
              Text(texte, style: Typo.corps.copyWith(fontSize: 14.5)),
            ]),
          );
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
            border: const Border(left: BorderSide(color: kViolet, width: 3)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(e.texte, style: Typo.carte.copyWith(fontSize: 15))),
              if (e.favori) const Icon(Icons.star_rounded, color: kAmbre, size: 16),
            ]),
            if (e.date != null)
              Text(dateCourte(e.date!), style: const TextStyle(color: kViolet, fontSize: 12, fontWeight: FontWeight.w800)),
            partie('Contexte', e.champs['contexte']),
            partie('Ce qui s\u2019est passé', e.champs['faits']),
            partie('Enseignement', e.champs['enseignement']),
          ]),
        ),
      ),
    );
  }
}

class CarteReference extends StatelessWidget {
  const CarteReference(this.e, {super.key, this.onTap});
  final Entree e;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ref = e.champs['ref'] ?? '';
    final ou = e.champs['ou'] ?? '';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: kBleu.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: kBleu.withValues(alpha: 0.3)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.verified_outlined, color: kBleu, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.texte, style: Typo.carte.copyWith(fontSize: 14.5)),
                if (ref.isNotEmpty) Text(ref, style: const TextStyle(color: kBleu, fontSize: 12.5, fontWeight: FontWeight.w700)),
                if (ou.isNotEmpty) Text(ou, style: Typo.discret.copyWith(fontSize: 12.5)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

Future<Entree?> formulaireRex(BuildContext context, {Entree? initial}) async {
  final v = await saisirChamps(
    context,
    'Retour d\u2019expérience',
    [
      ChampForm('titre', 'Titre', initial: initial?.texte ?? ''),
      ChampForm('date', 'Date (JJ/MM/AAAA)', initial: dateCourte(initial?.date ?? DateTime.now())),
      ChampForm('contexte', 'Contexte', long: true, initial: initial?.champs['contexte'] ?? ''),
      ChampForm('faits', 'Ce qui s\u2019est passé', long: true, initial: initial?.champs['faits'] ?? ''),
      ChampForm('enseignement', 'Enseignement', long: true, initial: initial?.champs['enseignement'] ?? ''),
    ],
    note: 'Retour personnel : il ne remplace pas le circuit officiel de retour d\u2019expérience.',
  );
  if (v == null || v['titre']!.isEmpty) return null;
  return Entree(
    id: initial?.id ?? nouvelId(),
    texte: v['titre']!,
    date: lireDate(v['date']!) ?? initial?.date ?? DateTime.now(),
    favori: initial?.favori ?? false,
    champs: {
      if (v['contexte']!.isNotEmpty) 'contexte': v['contexte']!,
      if (v['faits']!.isNotEmpty) 'faits': v['faits']!,
      if (v['enseignement']!.isNotEmpty) 'enseignement': v['enseignement']!,
    },
  );
}

Future<Entree?> formulaireReference(BuildContext context, {Entree? initial}) async {
  final v = await saisirChamps(
    context,
    'Document de référence',
    [
      ChampForm('titre', 'Titre du document', initial: initial?.texte ?? ''),
      ChampForm('ref', 'Référence / indice', initial: initial?.champs['ref'] ?? '', aide: 'Ex. : n° et indice du document'),
      ChampForm('ou', 'Où le trouver', initial: initial?.champs['ou'] ?? '', aide: 'Ex. : classeur salle de commande'),
    ],
    note: 'Note uniquement le titre et la référence. Le contenu reste dans le document officiel.',
  );
  if (v == null || v['titre']!.isEmpty) return null;
  return Entree(
    id: initial?.id ?? nouvelId(),
    texte: v['titre']!,
    champs: {if (v['ref']!.isNotEmpty) 'ref': v['ref']!, if (v['ou']!.isNotEmpty) 'ou': v['ou']!},
  );
}

// ------------------------------------------------------------------ historique

class HistoriquePage extends StatelessWidget {
  const HistoriquePage(this.t, {super.key});
  final Tache t;

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final passages = [...t.historique]..sort((a, b) => b.date.compareTo(a.date));
        return Scaffold(
          appBar: AppBar(),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'passage',
            icon: const Icon(Icons.add_rounded),
            label: const Text('Passage'),
            onPressed: () async {
              final v = await saisirChamps(context, 'Ajouter un passage', [
                ChampForm('date', 'Date (JJ/MM/AAAA)', initial: dateCourte(DateTime.now())),
                const ChampForm('commentaire', 'Commentaire (facultatif)', long: true),
              ]);
              if (v == null) return;
              final d = lireDate(v['date']!);
              if (d == null) {
                if (context.mounted) annoncer(context, 'Date non reconnue. Format attendu : JJ/MM/AAAA.');
                return;
              }
              await c.modifier(() => t.historique.add(Passage(d, v['commentaire']!)));
            },
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
            children: [
              TitreEcran('Historique', surtitre: t.nom),
              if (passages.isEmpty)
                const EcranVide(
                  icone: Icons.history_rounded,
                  titre: 'Aucun passage noté',
                  texte: 'Touche « Faite » sur la fiche après chaque réalisation : tu retrouveras ici tes dates et tes commentaires.',
                ),
              for (final p in passages)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Carte(
                    padding: const EdgeInsets.all(14),
                    onTap: () async {
                      final v = await saisirChamps(context, 'Passage', [
                        ChampForm('date', 'Date (JJ/MM/AAAA)', initial: dateCourte(p.date)),
                        ChampForm('commentaire', 'Commentaire', long: true, initial: p.commentaire),
                      ]);
                      if (v == null) return;
                      await c.modifier(() {
                        p.date = lireDate(v['date']!) ?? p.date;
                        p.commentaire = v['commentaire']!;
                      });
                    },
                    onLongPress: () async {
                      if (!await confirmer(context, 'Retirer ce passage de l\u2019historique ?', action: 'Retirer')) return;
                      final i = t.historique.indexOf(p);
                      await c.modifier(() => t.historique.remove(p));
                      if (context.mounted) {
                        annoncer(context, 'Passage retiré',
                            action: 'Annuler', onAction: () => c.modifier(() => t.historique.insert(i, p)));
                      }
                    },
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.check_circle_rounded, color: kTurquoise, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(dateCourte(p.date), style: Typo.carte.copyWith(fontSize: 15)),
                          if (p.commentaire.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(p.commentaire, style: Typo.corps.copyWith(fontSize: 14.5)),
                          ],
                        ]),
                      ),
                    ]),
                  ),
                ),
              if (passages.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 6, left: 4),
                  child: Text('Appui long sur un passage pour le retirer.', style: TextStyle(color: kGrisFonce, fontSize: 12.5)),
                ),
            ],
          ),
        );
      },
    );
  }
}
