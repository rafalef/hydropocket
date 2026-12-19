// HydroPocket — Accueil, tableau de bord personnel : recherche, raccourcis, questions en attente,
// fiches à refaire, favoris, dernières notes.

import 'mission.dart';
import 'repertoire.dart';
import 'package:flutter/material.dart';

import 'reperes.dart';

import '../carnet.dart';
import '../donnees/coffre.dart';
import '../donnees/modele.dart';
import '../outils.dart';
import '../theme.dart';
import 'a_classer.dart';
import 'donnees_page.dart';
import 'encyclopedie.dart';
import 'questions.dart';
import 'recherche.dart';
import 'reviser.dart';
import 'savoir_fiches.dart';

const _jours = ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'];
const _mois = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];

String dateLongue(DateTime d) => '${_jours[d.weekday - 1]} ${d.day} ${_mois[d.month - 1]}';

/// Un raccourci de l'accueil : action, page, outil ou fiche.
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
    Raccourci('action:question', 'Question', Icons.help_outline_rounded, kBleu, (c) => ouvrirNoteRapide(c, question: true)),
    Raccourci('page:aClasser', 'À classer', Icons.inbox_rounded, kAmbre,
        (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const AClasserPage()))),
    Raccourci('action:fiche', 'Fiche de savoir', Icons.note_add_outlined, kAmbre, (c) => creerFicheDepuis(c)),
    Raccourci('page:questions', 'Questions', Icons.forum_outlined, kBleu,
        (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const QuestionsPage()))),
    Raccourci('page:repertoire', 'Répertoire', Icons.contact_phone_outlined, kVert,
        (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const RepertoirePage()))),
    Raccourci('page:recherche', 'Rechercher', Icons.search_rounded, kTurquoise,
        (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const RecherchePage()))),
    for (final o in kOutils)
      Raccourci('outil:${o.id}', o.court ?? o.nom, o.icone, kBleu, (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => o.page()))),
    for (final (a, t) in d.toutesTaches)
      Raccourci('tache:${t.id}', '${t.nom} · ${a.nom}', Icons.task_alt_rounded, kTurquoise, (c) => ouvrirTache(c, t)),
  ];
}

class AccueilPage extends StatelessWidget {
  const AccueilPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final d = c.donnees;
        final dispo = {for (final r in raccourcisDisponibles()) r.id: r};
        final raccourcis = d.reglages.raccourcis.map((id) => dispo[id]).whereType<Raccourci>().toList();
        final maintenant = DateTime.now();

        final enAttente = toutesQuestions(d).where((q) => !q.repondue).toList();
        final aRefaire = [
          for (final (a, t) in d.toutesTaches)
            if (t.prochaine != null && t.prochaine!.isBefore(maintenant.add(const Duration(days: 14)))) (a, t),
        ]..sort((x, y) => x.$2.prochaine!.compareTo(y.$2.prochaine!));
        final favorisFiches = [for (final (a, t) in d.toutesTaches) if (t.favori) (a, t)];
        final notes = <(DateTime, String, String, Entree?, Tache?)>[
          for (final (a, t) in d.toutesTaches)
            for (final n in t.notes) (n.date ?? DateTime(2000), n.texte, '${a.nom} › ${t.nom}', n, t),
          for (final n in d.aClasser)
            if (!n.question) (n.date, n.texte, 'À classer', null, null),
        ]..sort((x, y) => y.$1.compareTo(x.$1));
        final favorisNotes = notes.where((n) => n.$4?.favori ?? false).toList();

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
              children: [
                TitreEcran('Bonjour', surtitre: dateLongue(maintenant), actions: [
                  IconButton(
                    tooltip: 'Données et sauvegardes',
                    icon: const Icon(Icons.shield_outlined, color: kTexte),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DonneesPage())),
                  ),
                ]),
                const _BarreRecherche(),
                const CarteAssistant(),
                if (c.alerte != null) ...[
                  const SizedBox(height: 10),
                  Bandeau(
                    icone: Icons.info_outline_rounded,
                    texte: c.alerte!,
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        content: Text(c.alerte ?? '', style: Typo.corps),
                        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
                      ),
                    ),
                    onFermer: c.effacerAlerte,
                  ),
                ],
                if (c.exportConseille) ...[
                  const SizedBox(height: 10),
                  Bandeau(
                    icone: Icons.cloud_upload_outlined,
                    couleur: kAmbre,
                    texte: d.reglages.derniereExport == null ? 'Aucune sauvegarde externe' : 'Sauvegarde externe à refaire',
                    action: 'Exporter',
                    onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DonneesPage())),
                    onFermer: c.reporterRappel,
                  ),
                ],
                TitreSection('Raccourcis', action: 'Modifier', onAction: () => _modifierRaccourcis(context)),
                _GrilleRaccourcis(raccourcis),
                if (d.aClasser.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Bandeau(
                    icone: Icons.inbox_rounded,
                    couleur: kAmbre,
                    texte: '${d.aClasser.length} élément${d.aClasser.length > 1 ? 's' : ''} à classer',
                    action: 'Ranger',
                    onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AClasserPage())),
                  ),
                ],
                if (enAttente.isNotEmpty) ...[
                  TitreSection('Questions en attente · ${enAttente.length}',
                      action: 'Tout voir',
                      onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QuestionsPage()))),
                  for (final q in enAttente.take(3))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: q.carte(context, onTap: () => repondreQuestion(context, q.entree, lien: q.lien)),
                    ),
                ],
                const DebitsReservesDuJour(),
                const TitreSection('Question du jour'),
                const QuestionDuJour(),
                if (d.cartes.isNotEmpty || d.fiches.isNotEmpty) ...[
                  const TitreSection('Ma progression'),
                  _Progression(d),
                ],
                if (aRefaire.isNotEmpty) ...[
                  const TitreSection('À refaire bientôt'),
                  for (final (a, t) in aRefaire.take(4))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Carte(
                        padding: const EdgeInsets.all(14),
                        onTap: () => ouvrirTache(context, t),
                        child: Row(children: [
                          Icon(Icons.event_repeat_rounded,
                              color: t.prochaine!.isBefore(maintenant) ? kAmbre : kTurquoise, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(t.nom, style: Typo.carte.copyWith(fontSize: 15)),
                              Text(a.nom, style: Typo.discret.copyWith(fontSize: 12.5)),
                            ]),
                          ),
                          Text(
                            t.prochaine!.isBefore(maintenant) ? 'À refaire' : 'Vers le ${dateCourte(t.prochaine!)}',
                            style: TextStyle(
                                color: t.prochaine!.isBefore(maintenant) ? kAmbre : kGris, fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                        ]),
                      ),
                    ),
                ],
                if (favorisFiches.isNotEmpty || favorisNotes.isNotEmpty) ...[
                  const TitreSection('Favoris'),
                  SizedBox(
                    height: 108,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      children: [
                        for (final (a, t) in favorisFiches)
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
                                  Text(a.nom,
                                      maxLines: 1, overflow: TextOverflow.ellipsis, style: Typo.discret.copyWith(fontSize: 12.5)),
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
                                onTap: () => ouvrirTache(context, n.$5!),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Row(children: [
                                    const Icon(Icons.edit_note_rounded, color: kAmbre, size: 18),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(n.$5!.nom,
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
                for (final n in notes.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: CarteNote(
                      date: n.$1,
                      texte: n.$2,
                      contexte: n.$3,
                      favori: n.$4?.favori ?? false,
                      lignes: 3,
                      onTap: () => n.$5 != null
                          ? ouvrirTache(context, n.$5!)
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

  Future<void> _modifierRaccourcis(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        isScrollControlled: true,
        builder: (ctx) => const _EditeurRaccourcis(),
      );
}

class _Progression extends StatelessWidget {
  const _Progression(this.d);
  final Donnees d;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dues = d.cartes.where((k) => k.aRevoir(now)).length;
    final maitrisees = d.cartes.where((k) => k.maitrisee).length;
    final repondues = toutesQuestions(d).where((q) => q.repondue).length;
    // Chiffres alignés sur une même ligne, libellés sur deux lignes fixes.
    Widget chiffre(int v, String un, String plusieurs, Color c) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text('$v', style: Typo.chiffre.copyWith(fontSize: 24, color: c, height: 1.1))),
            const SizedBox(height: 2),
            SizedBox(
              height: 32,
              child: Text(v > 1 ? plusieurs : un,
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: Typo.discret.copyWith(fontSize: 12, height: 1.3)),
            ),
          ]),
        );
    return Bloc(
      accent: dues > 0 ? kViolet : null,
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          chiffre(repondues, 'réponse\nobtenue', 'réponses\nobtenues', kVert),
          chiffre(d.fiches.length, 'fiche\nécrite', 'fiches\nécrites', kAmbre),
          chiffre(d.cartes.length, 'carte\nde révision', 'cartes\nde révision', kTexte),
          chiffre(maitrisees, 'carte\nmaîtrisée', 'cartes\nmaîtrisées', kVert),
        ]),
        if (d.cartes.isNotEmpty) ...[
          const SizedBox(height: 12),
          Row(children: [
            Icon(Icons.style_rounded, color: dues > 0 ? kViolet : kGris, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(dues > 0 ? '$dues carte${dues > 1 ? 's' : ''} à revoir aujourd\u2019hui' : 'Révisions à jour',
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: Typo.carte.copyWith(fontSize: 14.5)),
            ),
            const SizedBox(width: 8),
            if (dues > 0)
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: kViolet, minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 16)),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SessionPage())),
                child: const Text('Réviser'),
              ),
          ]),
        ],
      ]),
    );
  }
}

class _BarreRecherche extends StatelessWidget {
  const _BarreRecherche();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecherchePage())),
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: kFondHaut, borderRadius: BorderRadius.circular(16), border: Border.all(color: kBord)),
        child: const Row(children: [
          Icon(Icons.search_rounded, color: kTurquoise),
          SizedBox(width: 12),
          Expanded(child: Text('Rechercher partout…', style: TextStyle(color: kGris, fontSize: 15))),
        ]),
      ),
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
                  SizedBox(height: 30, child: Center(child: _Libelle(r.libelle.split(' · ').first))),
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
              const Padding(padding: EdgeInsets.fromLTRB(22, 0, 22, 4), child: Text('Raccourcis de l\u2019accueil', style: Typo.titre)),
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
