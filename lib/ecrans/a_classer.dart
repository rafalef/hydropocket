// HydroPocket — note ou question rapide (accessible partout) et boîte « À classer ».

import 'package:flutter/material.dart';

import '../carnet.dart';
import '../donnees/coffre.dart';
import '../donnees/modele.dart';
import '../theme.dart';
import 'questions.dart';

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
      label: const Text('Note'),
    );
  }
}

/// Range une entrée dans une fiche : une note dans ses notes, une question dans ses questions.
void rangerDans(Tache t, String texte, {required bool question, DateTime? date, String reponse = ''}) {
  if (question) {
    t.rubriqueDeType('questions', titreSiNouvelle: 'Questions à poser').elements.add(Entree(
          id: nouvelId(),
          texte: texte,
          champs: reponse.isNotEmpty ? {'reponse': reponse} : null,
          date: reponse.isNotEmpty ? DateTime.now() : null,
        ));
  } else {
    t.rubriqueDeType('notes', titreSiNouvelle: 'Notes').elements.add(Entree(id: nouvelId(), texte: texte, date: date ?? DateTime.now()));
  }
}

/// Feuille de saisie. Sans destination, la note ou la question va dans « À classer ».
Future<void> ouvrirNoteRapide(BuildContext context, {Tache? cible, bool question = false}) async {
  final resultat = await showModalBottomSheet<(String, Tache?, bool)>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (ctx) => _FeuilleNote(cible: cible, question: question),
  );
  if (resultat == null || resultat.$1.trim().isEmpty) return;
  final c = Coffre.instance;
  final (texte, tache, estQuestion) = resultat;
  final quoi = estQuestion ? 'Question' : 'Note';
  if (tache != null) {
    await c.modifier(() => rangerDans(tache, texte.trim(), question: estQuestion));
    if (context.mounted) annoncer(context, '$quoi ajoutée à « ${tache.nom} »');
  } else {
    await c.modifier(
        () => c.donnees.aClasser.insert(0, NoteRapide(nouvelId(), DateTime.now(), texte.trim(), question: estQuestion)));
    if (context.mounted) annoncer(context, '$quoi gardée dans « À classer »');
  }
}

class _FeuilleNote extends StatefulWidget {
  const _FeuilleNote({this.cible, this.question = false});
  final Tache? cible;
  final bool question;

  @override
  State<_FeuilleNote> createState() => _FeuilleNoteState();
}

class _FeuilleNoteState extends State<_FeuilleNote> {
  final _ctrl = TextEditingController();
  Tache? _tache;
  late bool _question = widget.question;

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

  Widget _choix(String texte, IconData icone, bool actif, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(color: actif ? kCarteHaute : Colors.transparent, borderRadius: BorderRadius.circular(10)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icone, size: 17, color: actif ? kTexte : kGris),
              const SizedBox(width: 6),
              Text(texte, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: actif ? kTexte : kGris)),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final a = _tache == null ? null : Coffre.instance.donnees.amenagementDe(_tache!);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(color: kFondHaut, borderRadius: BorderRadius.circular(13), border: Border.all(color: kBordDoux)),
          child: Row(children: [
            _choix('Note', Icons.edit_note_rounded, !_question, () => setState(() => _question = false)),
            _choix('Question', Icons.help_outline_rounded, _question, () => setState(() => _question = true)),
          ]),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ctrl,
          autofocus: true,
          minLines: 4,
          maxLines: 10,
          textCapitalization: TextCapitalization.sentences,
          style: Typo.corps,
          decoration: InputDecoration(
            hintText: _question ? 'La question à poser à un collègue…' : 'Ce qu\u2019on vient de t\u2019expliquer…',
          ),
        ),
        const SizedBox(height: 6),
        const Text('Aide-mémoire personnel · ne remplace pas une procédure', style: TextStyle(color: kGrisFonce, fontSize: 12)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () async {
                final t = await choisirTache(context, titre: 'Ranger dans…');
                if (t != null) setState(() => _tache = t);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: kFondHaut, borderRadius: BorderRadius.circular(12), border: Border.all(color: kBord)),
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
            onPressed: () => Navigator.pop(context, (_ctrl.text, _tache, _question)),
            child: const Text('Enregistrer'),
          ),
        ]),
      ]),
    );
  }
}

/// Choix d'une fiche parmi tous les aménagements.
Future<Tache?> choisirTache(BuildContext context, {String titre = 'Choisir une fiche'}) {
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
              child: Text('Crée d\u2019abord un aménagement et une fiche dans le Carnet.', style: Typo.discret),
            ),
          for (final a in d.amenagements)
            if (a.taches.isNotEmpty) ...[
              Padding(padding: const EdgeInsets.fromLTRB(22, 14, 22, 2), child: Text(a.nom.toUpperCase(), style: Typo.section)),
              for (final t in a.taches)
                LigneAction(
                    icone: t.favori ? Icons.star_rounded : Icons.task_alt_rounded, texte: t.nom, onTap: () => Navigator.pop(ctx, t)),
            ],
          const SizedBox(height: 12),
        ]),
      ),
    ),
  );
}

/// Range une note ou une question « À classer » dans une fiche.
Future<void> rangerNoteRapide(BuildContext context, NoteRapide n) async {
  final c = Coffre.instance;
  final t = await choisirTache(context, titre: n.question ? 'Ranger la question dans…' : 'Ranger la note dans…');
  if (t == null) return;
  await c.modifier(() {
    c.donnees.aClasser.remove(n);
    rangerDans(t, n.texte, question: n.question, date: n.date, reponse: n.reponse);
  });
  if (context.mounted) {
    annoncer(context, 'Rangée dans « ${t.nom} »', action: 'Ouvrir', onAction: () => ouvrirTache(context, t));
  }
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
          LigneAction(icone: Icons.drive_file_move_rounded, texte: 'Ranger dans une fiche', onTap: () => Navigator.pop(ctx, 'ranger')),
          if (n.question)
            LigneAction(
                icone: Icons.check_circle_outline_rounded,
                texte: n.reponse.isEmpty ? 'Noter la réponse' : 'Modifier la réponse',
                onTap: () => Navigator.pop(ctx, 'repondre')),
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
        await rangerNoteRapide(context, n);
      case 'repondre':
        await repondreQuestionRapide(context, n);
      case 'modifier':
        final t = await saisir(context, 'Modifier', initial: n.texte, long: true);
        if (t != null && t.isNotEmpty) await c.modifier(() => n.texte = t);
      case 'supprimer':
        await c.supprimerNoteRapide(n);
        if (context.mounted) {
          annoncer(context, 'Mis à la corbeille', action: 'Annuler', onAction: () => c.recuperer(c.donnees.corbeille.first));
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
            const TitreEcran('À classer', surtitre: 'Pris au vol'),
            if (c.donnees.aClasser.isEmpty)
              const EcranVide(
                icone: Icons.inbox_rounded,
                couleur: kAmbre,
                titre: 'Tout est rangé',
                texte: 'Les notes et questions prises au vol arrivent ici. Touche-en une pour la ranger dans la bonne fiche.',
              ),
            for (final n in c.donnees.aClasser)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: n.question
                    ? QuestionRef.rapide(n).carte(context, onTap: () => _options(context, n))
                    : CarteNote(date: n.date, texte: n.texte, onTap: () => _options(context, n)),
              ),
          ],
        ),
      ),
    );
  }
}
