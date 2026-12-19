// HydroPocket — questions à poser aux collègues : libres ou rangées dans une fiche,
// puis réponse conservée, et passage possible en fiche de connaissance ou en carte de révision.

import 'package:flutter/material.dart';

import '../carnet.dart';
import '../donnees/coffre.dart';
import '../donnees/modele.dart';
import '../theme.dart';
import 'a_classer.dart';
import 'savoir_fiches.dart';

/// Note la réponse d'une question. Propose ensuite d'en faire une fiche ou une carte.
Future<void> repondreQuestion(BuildContext context, Entree q, {Lien? lien}) async {
  final r = await saisir(context, 'Réponse', initial: q.reponse, long: true, aide: 'Ce qu\u2019on t\u2019a répondu…');
  if (r == null) return;
  final avant = q.repondue;
  await Coffre.instance.modifier(() {
    if (r.isEmpty) {
      q.champs.remove('reponse');
      q.date = null;
    } else {
      q.champs['reponse'] = r;
      q.date = DateTime.now();
    }
  });
  if (!avant && r.isNotEmpty && lien != null && context.mounted) {
    annoncer(context, 'Réponse notée', action: 'En faire une carte', onAction: () {
      final f = Coffre.instance.donnees.fichesIssuesDe(lien.id).firstOrNull;
      creerCarteDepuis(context, recto: q.texte, verso: r, source: lien, ficheId: f?.id);
    });
  }
}

/// Saisie express d'une question libre (sans aménagement ni fiche).
Future<void> nouvelleQuestion(BuildContext context) async {
  final t = await saisir(context, 'Question à poser', long: true, aide: 'Ex. : pourquoi ferme-t-on la vanne avant la pompe ?', valider: 'Enregistrer');
  if (t == null || t.isEmpty) return;
  final c = Coffre.instance;
  await c.modifier(() => c.donnees.questions.insert(0, Entree(id: nouvelId(), texte: t, cree: DateTime.now())));
  if (context.mounted) annoncer(context, 'Question enregistrée');
}

class LigneQuestion extends StatelessWidget {
  const LigneQuestion(this.q, {super.key, this.onTap, this.contexte});
  final Entree q;
  final VoidCallback? onTap;
  final String? contexte;

  @override
  Widget build(BuildContext context) => CarteQuestion(
        id: q.id,
        question: q.texte,
        reponse: q.reponse,
        dateReponse: q.date,
        favori: q.favori,
        contexte: contexte,
        onTap: onTap,
      );
}

class CarteQuestion extends StatelessWidget {
  const CarteQuestion(
      {super.key, required this.id, required this.question, required this.reponse, this.dateReponse, this.favori = false, this.contexte, this.onTap});
  final String id;
  final String question;
  final String reponse;
  final DateTime? dateReponse;
  final bool favori;
  final String? contexte;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final repondue = reponse.trim().isNotEmpty;
    final couleur = repondue ? kVert : kBleu;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: kFondHaut,
            borderRadius: BorderRadius.circular(14),
            border: Border(left: BorderSide(color: couleur, width: 3)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(repondue ? Icons.check_circle_rounded : Icons.help_outline_rounded, color: couleur, size: 19),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (contexte != null)
                  Text(contexte!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: couleur, fontSize: 12, fontWeight: FontWeight.w800)),
                Text(question, style: Typo.corps.copyWith(fontWeight: FontWeight.w700)),
                if (repondue) ...[
                  const SizedBox(height: 6),
                  Text(reponse, style: Typo.corps.copyWith(fontSize: 14.5, color: const Color(0xFFC9D8EA))),
                  if (dateReponse != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('Répondue le ${dateCourte(dateReponse!)}', style: Typo.discret.copyWith(fontSize: 12)),
                    ),
                ] else
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text('En attente de réponse', style: TextStyle(color: kBleu, fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ),
                BadgesSavoir(id),
              ]),
            ),
            if (favori) const Icon(Icons.star_rounded, color: kAmbre, size: 16),
          ]),
        ),
      ),
    );
  }
}

/// Une question, libre ou rangée dans une fiche du carnet.
class QuestionRef {
  QuestionRef.fiche(Emplacement e)
      : emplacement = e,
        entree = e.entree;
  QuestionRef.libre(this.entree) : emplacement = null;
  final Emplacement? emplacement;
  final Entree entree;

  bool get repondue => entree.repondue;
  Lien get lien => emplacement != null ? Lien('entree', entree.id) : Lien('question', entree.id);
  String get contexte =>
      emplacement != null ? '${emplacement!.amenagement.nom} › ${emplacement!.tache.nom}' : 'Question libre';

  Widget carte(BuildContext context, {VoidCallback? onTap}) => CarteQuestion(
        id: entree.id,
        question: entree.texte,
        reponse: entree.reponse,
        dateReponse: entree.date,
        favori: entree.favori,
        contexte: contexte,
        onTap: onTap ?? () => optionsQuestion(context, this),
      );
}

List<QuestionRef> toutesQuestions(Donnees d) => [
      for (final q in d.questions) QuestionRef.libre(q),
      for (final (a, t) in d.toutesTaches)
        for (final r in t.rubriques)
          if (r.type == 'questions')
            for (final q in r.elements) QuestionRef.fiche(Emplacement(a, t, r, q)),
    ];

/// Menu complet d'une question : répondre, ranger, transformer, supprimer.
Future<void> optionsQuestion(BuildContext context, QuestionRef q) async {
  final c = Coffre.instance;
  final choix = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
            child: Text(q.entree.texte, style: Typo.carte, maxLines: 3, overflow: TextOverflow.ellipsis),
          ),
          LigneAction(
              icone: Icons.check_circle_outline_rounded,
              texte: q.repondue ? 'Modifier la réponse' : 'Noter la réponse',
              onTap: () => Navigator.pop(ctx, 'repondre')),
          if (q.repondue) ...actionsSavoir(ctx, id: q.entree.id),
          if (q.emplacement != null)
            LigneAction(icone: Icons.open_in_new_rounded, texte: 'Ouvrir la fiche de terrain', onTap: () => Navigator.pop(ctx, 'ouvrir'))
          else
            LigneAction(icone: Icons.drive_file_move_rounded, texte: 'Ranger dans une fiche de terrain', onTap: () => Navigator.pop(ctx, 'ranger')),
          LigneAction(icone: Icons.edit_rounded, texte: 'Modifier la question', onTap: () => Navigator.pop(ctx, 'modifier')),
          LigneAction(
              icone: Icons.delete_outline_rounded, texte: 'Mettre à la corbeille', couleur: kRouge, onTap: () => Navigator.pop(ctx, 'supprimer')),
          const SizedBox(height: 8),
        ]),
      ),
    ),
  );
  if (!context.mounted || choix == null) return;
  if (await traiterChoixSavoir(context, choix,
      source: q.lien, titre: q.entree.texte, contenu: q.entree.reponse, recto: q.entree.texte, verso: q.entree.reponse)) {
    return;
  }
  if (!context.mounted) return;
  switch (choix) {
    case 'repondre':
      await repondreQuestion(context, q.entree, lien: q.lien);
    case 'ouvrir':
      ouvrirTache(context, q.emplacement!.tache);
    case 'ranger':
      final t = await choisirTache(context, titre: 'Ranger la question dans…');
      if (t == null) return;
      await c.modifier(() {
        c.donnees.questions.remove(q.entree);
        // Même entrée, même identifiant : les fiches et cartes liées suivent.
        t.rubriqueDeType('questions', titreSiNouvelle: 'Questions à poser').elements.add(q.entree);
        for (final f in c.donnees.fichesIssuesDe(q.entree.id)) {
          for (var i = 0; i < f.sources.length; i++) {
            if (f.sources[i].id == q.entree.id) f.sources[i] = Lien('entree', q.entree.id);
          }
        }
        for (final k in c.donnees.cartesIssuesDe(q.entree.id)) {
          if (k.source?.id == q.entree.id) k.source = Lien('entree', q.entree.id);
        }
      });
      if (context.mounted) annoncer(context, 'Question rangée dans « ${t.nom} »');
    case 'modifier':
      final x = await saisir(context, 'Modifier la question', initial: q.entree.texte, long: true);
      if (x != null && x.isNotEmpty) await c.modifier(() => q.entree.texte = x);
    case 'supprimer':
      if (q.emplacement != null) {
        final e = q.emplacement!;
        await c.supprimerElement(e.amenagement, e.tache, e.rubrique, e.entree);
      } else {
        await c.supprimerQuestionLibre(q.entree);
      }
      if (context.mounted) {
        annoncer(context, 'Question mise à la corbeille', action: 'Annuler', onAction: () => c.recuperer(c.donnees.corbeille.first));
      }
  }
}

class QuestionsPage extends StatelessWidget {
  const QuestionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final qs = toutesQuestions(c.donnees);
        final attente = qs.where((q) => !q.repondue).toList();
        final repondues = qs.where((q) => q.repondue).toList()
          ..sort((a, b) => (b.entree.date ?? DateTime(2000)).compareTo(a.entree.date ?? DateTime(2000)));
        return Scaffold(
          appBar: AppBar(),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'question',
            onPressed: () => nouvelleQuestion(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Question'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
            children: [
              const TitreEcran('Questions', surtitre: 'À poser aux collègues'),
              if (qs.isEmpty)
                const EcranVide(
                  icone: Icons.help_outline_rounded,
                  couleur: kBleu,
                  titre: 'Aucune question',
                  texte: 'Note une question en un geste, sans la ranger nulle part. Quand on t\u2019a répondu, '
                      'note la réponse, puis fais-en une fiche ou une carte de révision.',
                ),
              if (attente.isNotEmpty) TitreSection('En attente · ${attente.length}'),
              for (final q in attente) Padding(padding: const EdgeInsets.only(bottom: 8), child: q.carte(context)),
              if (repondues.isNotEmpty) TitreSection('Répondues · ${repondues.length}'),
              for (final q in repondues) Padding(padding: const EdgeInsets.only(bottom: 8), child: q.carte(context)),
            ],
          ),
        );
      },
    );
  }
}
