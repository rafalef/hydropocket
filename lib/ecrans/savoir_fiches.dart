// HydroPocket — fiches de connaissance personnelles, et passage d'une note ou d'une question
// à une fiche ou à une carte de révision (après relecture, sans recopier : l'origine reste liée).

import 'package:flutter/material.dart';

import '../carnet.dart';
import '../donnees/coffre.dart';
import '../donnees/encyclopedie.dart';
import 'encyclopedie.dart';
import '../donnees/modele.dart';
import '../theme.dart';
import 'reviser.dart';

// ------------------------------------------------------------------ transformations

/// Ouvre l'éditeur pré-rempli ; rien n'est créé tant que la fiche n'est pas relue et enregistrée.
Future<FicheSavoir?> creerFicheDepuis(BuildContext context, {String titre = '', String contenu = '', Lien? source}) {
  return Navigator.push<FicheSavoir>(
    context,
    MaterialPageRoute(builder: (_) => FicheEditeurPage(titreInitial: titre, contenuInitial: contenu, source: source)),
  );
}

/// Fenêtre de relecture d'une carte : recto (question) et verso (réponse), modifiables avant création.
Future<CarteRevision?> creerCarteDepuis(BuildContext context, {String recto = '', String verso = '', Lien? source, String? ficheId}) async {
  final v = await saisirChamps(
    context,
    'Nouvelle carte de révision',
    [
      ChampForm('recto', 'Question (recto)', long: true, initial: recto),
      ChampForm('verso', 'Réponse (verso)', long: true, initial: verso),
    ],
    note: 'Relis et corrige : une carte courte se mémorise mieux. Elle reste liée à son origine.',
    valider: 'Créer la carte',
  );
  if (v == null || v['recto']!.isEmpty || v['verso']!.isEmpty) {
    if (v != null && context.mounted) annoncer(context, 'Une carte a besoin d\u2019une question et d\u2019une réponse.');
    return null;
  }
  final c = Coffre.instance;
  final carte = CarteRevision(id: nouvelId(), recto: v['recto']!, verso: v['verso']!, source: source, ficheId: ficheId);
  await c.modifier(() => c.donnees.cartes.add(carte));
  if (context.mounted) annoncer(context, 'Carte créée : elle t\u2019attend dans Réviser.');
  return carte;
}

/// Actions « savoir » proposées sur une note, une question, un retour d'expérience.
List<Widget> actionsSavoir(BuildContext ctx, {required String id}) {
  final d = Coffre.instance.donnees;
  final fiches = d.fichesIssuesDe(id);
  final cartes = d.cartesIssuesDe(id);
  return [
    if (fiches.isNotEmpty)
      LigneAction(icone: Icons.menu_book_rounded, texte: 'Ouvrir la fiche « ${fiches.first.titre} »', onTap: () => Navigator.pop(ctx, 'voirFiche'))
    else
      LigneAction(icone: Icons.note_add_outlined, texte: 'En faire une fiche de connaissance', onTap: () => Navigator.pop(ctx, 'fiche')),
    LigneAction(
      icone: Icons.style_outlined,
      texte: 'En faire une carte de révision',
      detail: cartes.isEmpty ? null : '${cartes.length} carte(s) déjà liée(s)',
      onTap: () => Navigator.pop(ctx, 'carte'),
    ),
  ];
}

/// Traite les choix « fiche », « voirFiche », « carte ». Renvoie vrai si le choix a été traité.
Future<bool> traiterChoixSavoir(BuildContext context, String choix,
    {required Lien source, required String titre, required String contenu, String? recto, String? verso}) async {
  switch (choix) {
    case 'fiche':
      await creerFicheDepuis(context, titre: titre, contenu: contenu, source: source);
      return true;
    case 'voirFiche':
      final f = Coffre.instance.donnees.fichesIssuesDe(source.id).firstOrNull;
      if (f != null) await Navigator.push(context, MaterialPageRoute(builder: (_) => FicheSavoirPage(f)));
      return true;
    case 'carte':
      final f = Coffre.instance.donnees.fichesIssuesDe(source.id).firstOrNull;
      await creerCarteDepuis(context, recto: recto ?? titre, verso: verso ?? contenu, source: source, ficheId: f?.id);
      return true;
  }
  return false;
}

/// Petites étiquettes « fiche » et « cartes » sous une note ou une question déjà exploitée.
class BadgesSavoir extends StatelessWidget {
  const BadgesSavoir(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final d = Coffre.instance.donnees;
    final fiches = d.fichesIssuesDe(id);
    final cartes = d.cartesIssuesDe(id);
    if (fiches.isEmpty && cartes.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(spacing: 6, runSpacing: 6, children: [
        for (final f in fiches)
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FicheSavoirPage(f))),
            child: Pastille('Fiche : ${f.titre.length > 28 ? '${f.titre.substring(0, 28)}…' : f.titre}',
                icone: Icons.menu_book_rounded, couleur: kViolet),
          ),
        if (cartes.isNotEmpty)
          Pastille('${cartes.length} carte${cartes.length > 1 ? 's' : ''}', icone: Icons.style_outlined, couleur: kViolet),
      ]),
    );
  }
}

// ------------------------------------------------------------------ étiquette d'origine

class EtiquetteOrigine extends StatelessWidget {
  const EtiquetteOrigine(this.f, {super.key});
  final FicheSavoir f;

  @override
  Widget build(BuildContext context) => f.personnelle
      ? const Pastille('Fiche personnelle', icone: Icons.person_outline_rounded, couleur: kAmbre)
      : const Pastille('Contenu vérifié', icone: Icons.verified_outlined, couleur: kVert);
}

// ------------------------------------------------------------------ éditeur

class FicheEditeurPage extends StatefulWidget {
  const FicheEditeurPage({super.key, this.fiche, this.titreInitial = '', this.contenuInitial = '', this.source});
  final FicheSavoir? fiche;
  final String titreInitial;
  final String contenuInitial;
  final Lien? source;

  @override
  State<FicheEditeurPage> createState() => _FicheEditeurPageState();
}

class _FicheEditeurPageState extends State<FicheEditeurPage> {
  late final _titre = TextEditingController(text: widget.fiche?.titre ?? widget.titreInitial);
  late final _contenu = TextEditingController(text: widget.fiche?.contenu ?? widget.contenuInitial);
  late String _domaine = widget.fiche?.domaine ?? 'Autre';

  @override
  void dispose() {
    _titre.dispose();
    _contenu.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    final titre = _titre.text.trim();
    if (titre.isEmpty) {
      annoncer(context, 'Donne un titre à la fiche.');
      return;
    }
    final c = Coffre.instance;
    FicheSavoir f;
    if (widget.fiche != null) {
      f = widget.fiche!;
      await c.modifier(() {
        f.titre = titre;
        f.contenu = _contenu.text.trim();
        f.domaine = _domaine;
        f.modifie = DateTime.now();
      });
    } else {
      f = FicheSavoir(id: nouvelId(), titre: titre, contenu: _contenu.text.trim(), domaine: _domaine);
      if (widget.source != null) f.sources.add(widget.source!);
      await c.modifier(() => c.donnees.fiches.add(f));
    }
    if (!mounted) return;
    Navigator.pop(context, f);
    if (widget.fiche == null) annoncer(context, 'Fiche « ${f.titre} » enregistrée dans Savoir.');
  }

  @override
  Widget build(BuildContext context) {
    final nouvelle = widget.fiche == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(nouvelle ? 'Nouvelle fiche' : 'Modifier la fiche'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(onPressed: _enregistrer, child: const Text('Enregistrer')),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          if (nouvelle && widget.source != null)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Bandeau(
                icone: Icons.rate_review_outlined,
                couleur: kAmbre,
                texte: 'Relis et corrige avant d\u2019enregistrer. L\u2019origine reste liée à la fiche.',
              ),
            ),
          TextField(
            controller: _titre,
            textCapitalization: TextCapitalization.sentences,
            style: Typo.titre,
            decoration: const InputDecoration(labelText: 'Titre', hintText: 'Ex. : Aération de la roue Francis'),
          ),
          const SizedBox(height: 14),
          const Text('DOMAINE', style: Typo.section),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final d in kDomaines)
              ChoiceChip(
                label: Text(d, style: const TextStyle(fontSize: 12.5)),
                selected: _domaine == d,
                onSelected: (_) => setState(() => _domaine = d),
              ),
          ]),
          const SizedBox(height: 16),
          TextField(
            controller: _contenu,
            minLines: 8,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            style: Typo.corps,
            decoration: const InputDecoration(
              labelText: 'Contenu',
              alignLabelWithHint: true,
              hintText: 'Ce qu\u2019il faut retenir, avec tes mots : principe, cause, effet, ordre de grandeur…',
            ),
          ),
          const SizedBox(height: 10),
          const Text('Fiche personnelle : elle ne remplace pas les procédures ni la documentation officielle.',
              style: TextStyle(color: kGrisFonce, fontSize: 12.5)),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ consultation

class FicheSavoirPage extends StatelessWidget {
  const FicheSavoirPage(this.f, {super.key});
  final FicheSavoir f;

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final d = c.donnees;
        final cartes = d.cartesIssuesDe(f.id);
        return Scaffold(
          appBar: AppBar(actions: [
            IconButton(
              tooltip: 'Modifier',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FicheEditeurPage(fiche: f))),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz_rounded),
              onSelected: (x) async {
                if (x == 'supprimer') {
                  await c.supprimerFiche(f);
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  annoncer(context, 'Fiche mise à la corbeille', action: 'Annuler', onAction: () => c.recuperer(c.donnees.corbeille.first));
                }
              },
              itemBuilder: (_) => const [PopupMenuItem(value: 'supprimer', child: Text('Mettre à la corbeille'))],
            ),
          ]),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'carte-fiche',
            icon: const Icon(Icons.style_outlined),
            label: const Text('Carte'),
            onPressed: () => creerCarteDepuis(context, recto: f.titre, verso: f.contenu, ficheId: f.id, source: f.sources.firstOrNull),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
            children: [
              TitreEcran(f.titre, surtitre: f.domaine),
              Wrap(spacing: 6, runSpacing: 6, children: [
                EtiquetteOrigine(f),
                Pastille('Créée le ${dateCourte(f.cree)}', couleur: kGris),
                if (f.modifie.difference(f.cree).inMinutes > 0) Pastille('Modifiée le ${dateCourte(f.modifie)}', couleur: kGris),
              ]),
              const SizedBox(height: 14),
              Bloc(child: Text(f.contenu.isEmpty ? 'Fiche vide : touche le crayon pour l\u2019écrire.' : f.contenu, style: Typo.corps)),
              if (f.sources.isNotEmpty) ...[
                const TitreSection('Origine'),
                for (final l in f.sources) _Origine(l),
              ],
              TitreSection('Cartes de révision · ${cartes.length}'),
              if (cartes.isEmpty)
                const Text('Crée une carte pour mémoriser l\u2019essentiel de cette fiche.', style: Typo.discret),
              for (final k in cartes) Padding(padding: const EdgeInsets.only(bottom: 8), child: CarteApercu(k)),
            ],
          ),
        );
      },
    );
  }
}

/// Affiche l'origine d'une fiche (note ou question), sans la recopier.
class _Origine extends StatelessWidget {
  const _Origine(this.l);
  final Lien l;

  @override
  Widget build(BuildContext context) {
    final d = Coffre.instance.donnees;
    if (l.type == 'encyclo') {
      final fe = Encyclopedie.parId(l.id);
      if (fe == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Carte(
          padding: const EdgeInsets.all(14),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EncycloFichePage(fe))),
          child: Row(children: [
            const Icon(Icons.school_outlined, color: kBleu, size: 19),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Encyclopédie', style: TextStyle(color: kBleu, fontSize: 12, fontWeight: FontWeight.w800)),
                Text(fe.titre, style: Typo.corps.copyWith(fontSize: 14.5)),
              ]),
            ),
          ]),
        ),
      );
    }
    final e = d.entreeDe(l);
    if (e == null) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Text('Origine supprimée (voir la corbeille).', style: Typo.discret),
      );
    }
    final emp = l.type == 'entree' ? d.emplacement(l.id) : null;
    final ou = emp != null ? '${emp.amenagement.nom} › ${emp.tache.nom} › ${emp.rubrique.titre}' : 'Question libre';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Carte(
        padding: const EdgeInsets.all(14),
        onTap: emp != null ? () => ouvrirTache(context, emp.tache) : null,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(e.champs.containsKey('reponse') || l.type == 'question' ? Icons.help_outline_rounded : Icons.edit_note_rounded,
              color: kAmbre, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ou, style: const TextStyle(color: kAmbre, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(e.texte, maxLines: 3, overflow: TextOverflow.ellipsis, style: Typo.corps.copyWith(fontSize: 14.5)),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ------------------------------------------------------------------ liste dans Savoir

class MesFiches extends StatelessWidget {
  const MesFiches({super.key});

  @override
  Widget build(BuildContext context) {
    final d = Coffre.instance.donnees;
    if (d.fiches.isEmpty) {
      return const Bloc(
        child: Text(
          'Écris tes propres fiches, ou transforme une question répondue ou une note du carnet en fiche '
          '(menu de la note ou de la question).',
          style: Typo.discret,
        ),
      );
    }
    final parDomaine = <String, List<FicheSavoir>>{};
    for (final f in d.fiches) {
      parDomaine.putIfAbsent(f.domaine, () => []).add(f);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final dom in kDomaines)
        if (parDomaine[dom] != null) ...[
          Padding(padding: const EdgeInsets.fromLTRB(4, 8, 0, 8), child: Text(dom, style: Typo.carte.copyWith(color: kGris, fontSize: 14))),
          for (final f in parDomaine[dom]!..sort((a, b) => b.modifie.compareTo(a.modifie)))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Carte(
                padding: const EdgeInsets.all(14),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FicheSavoirPage(f))),
                child: Row(children: [
                  Pictogramme(Icons.menu_book_rounded, couleur: f.personnelle ? kAmbre : kVert, taille: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(f.titre, maxLines: 2, overflow: TextOverflow.ellipsis, style: Typo.carte.copyWith(fontSize: 15)),
                      Text(
                        '${f.personnelle ? 'Personnelle' : 'Vérifiée'} · ${dateCourte(f.modifie)}'
                        '${d.cartesIssuesDe(f.id).isNotEmpty ? ' · ${d.cartesIssuesDe(f.id).length} carte(s)' : ''}',
                        style: Typo.discret.copyWith(fontSize: 12.5),
                      ),
                    ]),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: kGrisFonce),
                ]),
              ),
            ),
        ],
    ]);
  }
}
