// HydroPocket — questions à poser aux collègues : en attente, puis réponse conservée.

import 'package:flutter/material.dart';

import '../carnet.dart';
import '../donnees/coffre.dart';
import '../donnees/modele.dart';
import '../theme.dart';
import 'a_classer.dart';

/// Note la réponse d'une question rattachée à une fiche.
Future<void> repondreQuestion(BuildContext context, Entree q) async {
  final r = await saisir(context, 'Réponse', initial: q.reponse, long: true, aide: 'Ce qu\u2019on t\u2019a répondu…');
  if (r == null) return;
  await Coffre.instance.modifier(() {
    if (r.isEmpty) {
      q.champs.remove('reponse');
      q.date = null;
    } else {
      q.champs['reponse'] = r;
      q.date = DateTime.now();
    }
  });
}

/// Note la réponse d'une question prise au vol (« À classer »).
Future<void> repondreQuestionRapide(BuildContext context, NoteRapide n) async {
  final r = await saisir(context, 'Réponse', initial: n.reponse, long: true, aide: 'Ce qu\u2019on t\u2019a répondu…');
  if (r == null) return;
  await Coffre.instance.modifier(() => n.reponse = r);
}

class LigneQuestion extends StatelessWidget {
  const LigneQuestion(this.q, {super.key, this.onTap, this.contexte});
  final Entree q;
  final VoidCallback? onTap;
  final String? contexte;

  @override
  Widget build(BuildContext context) => _CarteQuestion(
        question: q.texte,
        reponse: q.reponse,
        dateReponse: q.date,
        favori: q.favori,
        contexte: contexte,
        onTap: onTap,
      );
}

class _CarteQuestion extends StatelessWidget {
  const _CarteQuestion({required this.question, required this.reponse, this.dateReponse, this.favori = false, this.contexte, this.onTap});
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
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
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
                  Text(contexte!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: couleur, fontSize: 12, fontWeight: FontWeight.w800)),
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
              ]),
            ),
            if (favori) const Icon(Icons.star_rounded, color: kAmbre, size: 16),
          ]),
        ),
      ),
    );
  }
}

/// Une question, où qu'elle soit rangée.
class QuestionRef {
  QuestionRef.fiche(this.amenagement, this.tache, this.entree) : rapide = null;
  QuestionRef.rapide(this.rapide)
      : amenagement = null,
        tache = null,
        entree = null;
  final Amenagement? amenagement;
  final Tache? tache;
  final Entree? entree;
  final NoteRapide? rapide;

  String get texte => entree?.texte ?? rapide!.texte;
  String get reponse => entree?.reponse ?? rapide!.reponse;
  bool get repondue => reponse.trim().isNotEmpty;
  String get contexte => tache != null ? '${amenagement!.nom} › ${tache!.nom}' : 'À classer';

  Future<void> repondre(BuildContext context) =>
      entree != null ? repondreQuestion(context, entree!) : repondreQuestionRapide(context, rapide!);

  Widget carte(BuildContext context, {VoidCallback? onTap}) => _CarteQuestion(
        question: texte,
        reponse: reponse,
        dateReponse: entree?.date,
        favori: entree?.favori ?? false,
        contexte: contexte,
        onTap: onTap ?? () => ouvrir(context),
      );

  /// Ouvre la fiche, ou propose de répondre pour une question non rangée.
  void ouvrir(BuildContext context) {
    if (tache != null) {
      ouvrirTache(context, tache!);
    } else {
      repondre(context);
    }
  }
}

List<QuestionRef> toutesQuestions(Donnees d) => [
      for (final (a, t) in d.toutesTaches)
        for (final q in t.elementsDeType('questions')) QuestionRef.fiche(a, t, q),
      for (final n in d.aClasser)
        if (n.question) QuestionRef.rapide(n),
    ];

class QuestionsPage extends StatelessWidget {
  const QuestionsPage({super.key});

  Future<void> _options(BuildContext context, QuestionRef q) async {
    final choix = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
            child: Text(q.texte, style: Typo.carte, maxLines: 3, overflow: TextOverflow.ellipsis),
          ),
          LigneAction(
              icone: Icons.check_circle_outline_rounded,
              texte: q.repondue ? 'Modifier la réponse' : 'Noter la réponse',
              onTap: () => Navigator.pop(ctx, 'repondre')),
          if (q.tache != null)
            LigneAction(icone: Icons.open_in_new_rounded, texte: 'Ouvrir la fiche', onTap: () => Navigator.pop(ctx, 'ouvrir'))
          else
            LigneAction(
                icone: Icons.drive_file_move_rounded, texte: 'Ranger dans une fiche', onTap: () => Navigator.pop(ctx, 'ranger')),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (!context.mounted || choix == null) return;
    switch (choix) {
      case 'repondre':
        await q.repondre(context);
      case 'ouvrir':
        q.ouvrir(context);
      case 'ranger':
        await rangerNoteRapide(context, q.rapide!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final qs = toutesQuestions(c.donnees);
        final attente = qs.where((q) => !q.repondue).toList();
        final repondues = qs.where((q) => q.repondue).toList();
        return Scaffold(
          appBar: AppBar(),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 60),
            children: [
              const TitreEcran('Questions', surtitre: 'À poser aux collègues'),
              if (qs.isEmpty)
                const EcranVide(
                  icone: Icons.help_outline_rounded,
                  couleur: kBleu,
                  titre: 'Aucune question',
                  texte: 'Note une question au vol avec le bouton « Note », ou dans la rubrique « Questions à poser » d\u2019une fiche. '
                      'Tu y noteras la réponse quand tu l\u2019auras.',
                ),
              if (attente.isNotEmpty) TitreSection('En attente · ${attente.length}'),
              for (final q in attente)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: q.carte(context, onTap: () => _options(context, q))),
              if (repondues.isNotEmpty) TitreSection('Répondues · ${repondues.length}'),
              for (final q in repondues)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: q.carte(context, onTap: () => _options(context, q))),
            ],
          ),
        );
      },
    );
  }
}
