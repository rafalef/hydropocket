// HydroPocket — note rapide (accessible partout) et boîte « À classer ».

import 'package:flutter/material.dart';

import '../carnet.dart';
import '../donnees/coffre.dart';
import '../donnees/modele.dart';
import '../theme.dart';

class BoutonNoteRapide extends StatelessWidget {
  const BoutonNoteRapide({super.key, required this.heroTag, this.cible});
  final String heroTag;
  final Tache? cible;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      heroTag: heroTag,
      onPressed: () => ouvrirNoteRapide(context, cible: cible),
      icon: const Icon(Icons.edit_rounded),
      label: const Text('Note', style: TextStyle(fontWeight: FontWeight.w800)),
    );
  }
}

/// Feuille de saisie d'une note. Sans destination, la note va dans « À classer ».
Future<void> ouvrirNoteRapide(BuildContext context, {Tache? cible}) async {
  final resultat = await showModalBottomSheet<(String, Tache?)>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (ctx) => _FeuilleNote(cible: cible),
  );
  if (resultat == null || resultat.$1.trim().isEmpty) return;
  final c = Coffre.instance;
  final (texte, tache) = resultat;
  if (tache != null) {
    await c.modifier(() => tache.notes.add(Note(nouvelId(), DateTime.now(), texte.trim())));
    if (context.mounted) annoncer(context, 'Note ajoutée à « ${tache.nom} »');
  } else {
    await c.modifier(() => c.donnees.aClasser.insert(0, NoteRapide(nouvelId(), DateTime.now(), texte.trim())));
    if (context.mounted) annoncer(context, 'Note gardée dans « À classer »');
  }
}

class _FeuilleNote extends StatefulWidget {
  const _FeuilleNote({this.cible});
  final Tache? cible;

  @override
  State<_FeuilleNote> createState() => _FeuilleNoteState();
}

class _FeuilleNoteState extends State<_FeuilleNote> {
  final _ctrl = TextEditingController();
  Tache? _tache;

  @override
  void initState() {
    super.initState();
    _tache = widget.cible;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = _tache == null ? null : Coffre.instance.donnees.amenagementDe(_tache!);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Note rapide', style: Typo.titre),
        const SizedBox(height: 4),
        const Text('Note personnelle — ne remplace pas une procédure.', style: TextStyle(color: kAmbre, fontSize: 12.5)),
        const SizedBox(height: 14),
        TextField(
          controller: _ctrl,
          autofocus: true,
          minLines: 4,
          maxLines: 10,
          textCapitalization: TextCapitalization.sentences,
          style: Typo.corps,
          decoration: const InputDecoration(hintText: 'Ce qu\u2019on vient de t\u2019expliquer…'),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () async {
                final t = await choisirTache(context, titre: 'Ranger la note dans…');
                if (t != null) setState(() => _tache = t);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: kFondHaut,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: kBord),
                ),
                child: Row(children: [
                  Icon(_tache == null ? Icons.inbox_rounded : Icons.folder_open_rounded,
                      size: 18, color: _tache == null ? kAmbre : kTurquoise),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _tache == null ? 'À classer' : '${a?.nom ?? ''} › ${_tache!.nom}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ),
                  const Icon(Icons.unfold_more_rounded, size: 18, color: kGris),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: () => Navigator.pop(context, (_ctrl.text, _tache)),
            child: const Text('Enregistrer'),
          ),
        ]),
      ]),
    );
  }
}

/// Choix d'une tâche parmi tous les aménagements.
Future<Tache?> choisirTache(BuildContext context, {String titre = 'Choisir une tâche'}) {
  final d = Coffre.instance.donnees;
  return showModalBottomSheet<Tache>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
        child: ListView(shrinkWrap: true, children: [
          Padding(padding: const EdgeInsets.fromLTRB(22, 0, 22, 6), child: Text(titre, style: Typo.titre)),
          if (d.nbTaches == 0)
            const Padding(
              padding: EdgeInsets.all(22),
              child: Text('Crée d\u2019abord un aménagement et une tâche dans le Carnet.', style: Typo.discret),
            ),
          for (final a in d.amenagements)
            if (a.taches.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 2),
                child: Text(a.nom.toUpperCase(), style: Typo.section),
              ),
              for (final t in a.taches)
                LigneAction(
                  icone: t.favori ? Icons.star_rounded : Icons.task_alt_rounded,
                  texte: t.nom,
                  onTap: () => Navigator.pop(ctx, t),
                ),
            ],
          const SizedBox(height: 12),
        ]),
      ),
    ),
  );
}

class AClasserPage extends StatelessWidget {
  const AClasserPage({super.key});

  Future<void> _options(BuildContext context, NoteRapide n) async {
    final c = Coffre.instance;
    final choix = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          LigneAction(
              icone: Icons.drive_file_move_rounded,
              texte: 'Ranger dans une tâche',
              onTap: () => Navigator.pop(ctx, 'ranger')),
          LigneAction(icone: Icons.edit_rounded, texte: 'Modifier', onTap: () => Navigator.pop(ctx, 'modifier')),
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
      case 'ranger':
        final t = await choisirTache(context, titre: 'Ranger la note dans…');
        if (t == null) return;
        await c.modifier(() {
          c.donnees.aClasser.remove(n);
          t.notes.add(Note(nouvelId(), n.date, n.texte));
        });
        if (context.mounted) {
          annoncer(context, 'Note rangée dans « ${t.nom} »', action: 'Ouvrir', onAction: () => ouvrirTache(context, t));
        }
      case 'modifier':
        final t = await saisir(context, 'Modifier la note', initial: n.texte, long: true);
        if (t != null && t.isNotEmpty) await c.modifier(() => n.texte = t);
      case 'supprimer':
        await c.supprimerNoteRapide(n);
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
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Scaffold(
        appBar: AppBar(),
        floatingActionButton: const BoutonNoteRapide(heroTag: 'note-classer'),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
          children: [
            const TitreEcran('À classer', surtitre: 'Notes rapides'),
            if (c.donnees.aClasser.isEmpty)
              const EcranVide(
                icone: Icons.inbox_rounded,
                couleur: kAmbre,
                titre: 'Tout est rangé',
                texte: 'Les notes prises au vol arrivent ici. Touche une note pour la ranger dans la bonne tâche.',
              ),
            for (final n in c.donnees.aClasser)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: CarteNote(date: n.date, texte: n.texte, onTap: () => _options(context, n)),
              ),
          ],
        ),
      ),
    );
  }
}
