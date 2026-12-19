// HydroPocket — Réviser : cartes de révision espacée. Chaque carte revient juste avant l'oubli.

import 'package:flutter/material.dart';

import 'formation.dart';

import '../donnees/coffre.dart';
import '../donnees/encyclopedie.dart';
import '../donnees/modele.dart';
import '../theme.dart';
import 'savoir_fiches.dart';

String libelleIntervalle(double jours) {
  if (jours < 1) return 'aujourd\u2019hui';
  final j = jours.round();
  if (j < 31) return '$j j';
  if (j < 365) return '${(j / 30).round()} mois';
  return '${(j / 365).toStringAsFixed(1).replaceAll('.', ',')} an';
}

String libelleEcheance(CarteRevision k, DateTime maintenant) {
  if (k.aRevoir(maintenant)) return 'À revoir';
  final jours = DateTime(k.echeance.year, k.echeance.month, k.echeance.day)
      .difference(DateTime(maintenant.year, maintenant.month, maintenant.day))
      .inDays;
  return jours <= 1 ? 'Demain' : 'Dans $jours j';
}

/// D'où vient une carte : elle reste une carte personnelle, jamais une procédure.
String provenance(CarteRevision k, Donnees d) {
  final src = k.source;
  if (src != null && src.type == 'encyclo') {
    final e = Encyclopedie.parId(src.id.split('#').first);
    return 'Encyclopédie${e != null ? ' · ${e.titre}' : ''}';
  }
  final morceaux = <String>['Carte personnelle'];
  final f = d.ficheParId(k.ficheId);
  if (src != null && src.type == 'entree') {
    final e = d.emplacement(src.id);
    morceaux.add(e != null ? '${e.amenagement.nom} › ${e.tache.nom}' : 'origine supprimée');
  } else if (src != null && src.type == 'question') {
    morceaux.add(d.questionLibre(src.id) != null ? 'question libre' : 'question supprimée');
  }
  if (f != null) morceaux.add('fiche « ${f.titre} »');
  return morceaux.join(' · ');
}

class ReviserPage extends StatelessWidget {
  const ReviserPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final now = DateTime.now();
        final cartes = [...c.donnees.cartes]..sort((a, b) => a.echeance.compareTo(b.echeance));
        final dues = cartes.where((k) => k.aRevoir(now)).length;
        final maitrisees = cartes.where((k) => k.maitrisee).length;
        return Scaffold(
          appBar: Navigator.canPop(context) ? AppBar() : null,
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'carte',
            onPressed: () => creerCarteDepuis(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Carte'),
          ),
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
              children: [
                const TitreEcran('Réviser', surtitre: 'Mémoriser'),
                const CarteFormation(),
                const SizedBox(height: 14),
                if (cartes.isEmpty)
                  const EcranVide(
                    icone: Icons.style_rounded,
                    couleur: kViolet,
                    titre: 'Aucune carte pour l\u2019instant',
                    texte: 'Transforme une question répondue, une note ou une fiche en carte (dans leur menu), '
                        'ou crée-en une avec le bouton « Carte ». L\u2019appli te la reproposera au bon moment.',
                  )
                else ...[
                  Bloc(
                    accent: dues > 0 ? kViolet : null,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _Chiffre('$dues', 'à revoir', dues > 0 ? kViolet : kGris),
                        _Chiffre('${cartes.length}', cartes.length > 1 ? 'cartes' : 'carte', kTexte),
                        _Chiffre('$maitrisees', maitrisees > 1 ? 'maîtrisées' : 'maîtrisée', kVert),
                      ]),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: dues > 0 ? kViolet : kCarteHaute),
                          onPressed: dues > 0
                              ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SessionPage()))
                              : null,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(dues > 0 ? 'Réviser maintenant' : 'Tout est à jour'),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text('Maîtrisée : revue sans erreur jusqu\u2019à un intervalle de trois semaines.',
                          style: TextStyle(color: kGrisFonce, fontSize: 12)),
                    ]),
                  ),
                  TitreSection('Mes cartes · ${cartes.length}'),
                  for (final k in cartes) Padding(padding: const EdgeInsets.only(bottom: 8), child: CarteApercu(k)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Chiffre extends StatelessWidget {
  const _Chiffre(this.valeur, this.libelle, this.couleur);
  final String valeur;
  final String libelle;
  final Color couleur;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(valeur, style: Typo.chiffre.copyWith(fontSize: 28, color: couleur)),
          Text(libelle, style: Typo.discret),
        ]),
      );
}

/// Aperçu d'une carte (liste, fiche) avec ses options.
class CarteApercu extends StatelessWidget {
  const CarteApercu(this.k, {super.key});
  final CarteRevision k;

  Future<void> _options(BuildContext context) async {
    final c = Coffre.instance;
    final fiche = c.donnees.ficheParId(k.ficheId);
    final choix = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ColonneFeuille(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 4),
            child: Text(k.recto, style: Typo.carte, maxLines: 3, overflow: TextOverflow.ellipsis),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
            child: Text(k.verso, style: Typo.discret, maxLines: 4, overflow: TextOverflow.ellipsis),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 4),
            child: Text(provenance(k, c.donnees), style: const TextStyle(color: kAmbre, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
            child: Text(
              'Revue ${k.revues} fois · ${k.oublis} oubli(s) · intervalle ${libelleIntervalle(k.intervalle)} · prochaine : ${dateCourte(k.echeance)}',
              style: const TextStyle(color: kGrisFonce, fontSize: 12),
            ),
          ),
          LigneAction(icone: Icons.edit_rounded, texte: 'Modifier', onTap: () => Navigator.pop(ctx, 'modifier')),
          if (fiche != null)
            LigneAction(icone: Icons.menu_book_rounded, texte: 'Ouvrir la fiche « ${fiche.titre} »', onTap: () => Navigator.pop(ctx, 'fiche')),
          LigneAction(icone: Icons.restart_alt_rounded, texte: 'Revoir dès aujourd\u2019hui', onTap: () => Navigator.pop(ctx, 'maintenant')),
          LigneAction(
              icone: Icons.delete_outline_rounded, texte: 'Mettre à la corbeille', couleur: kRouge, onTap: () => Navigator.pop(ctx, 'supprimer')),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (!context.mounted || choix == null) return;
    switch (choix) {
      case 'modifier':
        final v = await saisirChamps(context, 'Modifier la carte', [
          ChampForm('recto', 'Question (recto)', long: true, initial: k.recto),
          ChampForm('verso', 'Réponse (verso)', long: true, initial: k.verso),
        ]);
        if (v != null && v['recto']!.isNotEmpty && v['verso']!.isNotEmpty) {
          await c.modifier(() {
            k.recto = v['recto']!;
            k.verso = v['verso']!;
          });
        }
      case 'fiche':
        await Navigator.push(context, MaterialPageRoute(builder: (_) => FicheSavoirPage(fiche!)));
      case 'maintenant':
        await c.modifier(() => k.echeance = DateTime.now());
      case 'supprimer':
        await c.supprimerCarte(k);
        if (context.mounted) {
          annoncer(context, 'Carte mise à la corbeille', action: 'Annuler', onAction: () => c.recuperer(c.donnees.corbeille.first));
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final due = k.aRevoir(now);
    return Carte(
      padding: const EdgeInsets.all(14),
      onTap: () => _options(context),
      child: Row(children: [
        Icon(k.maitrisee ? Icons.verified_rounded : Icons.style_outlined, color: k.maitrisee ? kVert : kViolet, size: 20),
        const SizedBox(width: 12),
        Expanded(child: Text(k.recto, maxLines: 2, overflow: TextOverflow.ellipsis, style: Typo.carte.copyWith(fontSize: 14.5))),
        const SizedBox(width: 8),
        Pastille(libelleEcheance(k, now), couleur: due ? kViolet : kGris),
      ]),
    );
  }
}

// ------------------------------------------------------------------ séance de révision

class SessionPage extends StatefulWidget {
  const SessionPage({super.key});

  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  late final List<CarteRevision> _file;
  bool _retournee = false;
  int _faites = 0;
  int _oublis = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _file = Coffre.instance.donnees.cartes.where((k) => k.aRevoir(now)).toList()..sort((a, b) => a.echeance.compareTo(b.echeance));
  }

  Future<void> _noter(NoteRevision n) async {
    final k = _file.removeAt(0);
    await Coffre.instance.modifier(() => k.noter(n, DateTime.now()));
    setState(() {
      _faites++;
      if (n == NoteRevision.aRevoir) {
        _oublis++;
        _file.add(k); // revient en fin de séance
      }
      _retournee = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_file.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: EcranVide(
            icone: Icons.check_circle_outline_rounded,
            couleur: kVert,
            titre: 'Séance terminée',
            texte: '$_faites réponse${_faites > 1 ? 's' : ''}${_oublis > 0 ? ', dont $_oublis à revoir' : ''}. '
                'Les prochaines cartes reviendront au bon moment.',
            action: 'Terminer',
            onAction: () => Navigator.pop(context),
          ),
        ),
      );
    }
    final k = _file.first;
    final d = Coffre.instance.donnees;
    final fiche = d.ficheParId(k.ficheId);
    return Scaffold(
      appBar: AppBar(title: Text('${_file.length} carte${_file.length > 1 ? 's' : ''} restante${_file.length > 1 ? 's' : ''}')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Flexible(
              child: GestureDetector(
                onTap: () => setState(() => _retournee = true),
                child: Bloc(
                  accent: kViolet,
                  padding: const EdgeInsets.all(20),
                  child: SingleChildScrollView(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text(
                        [if (fiche != null) fiche.domaine.toUpperCase(), provenance(k, d)].join('  ·  '),
                        style: Typo.section.copyWith(color: kViolet, letterSpacing: 0.6),
                      ),
                      const SizedBox(height: 10),
                      Text(k.recto, style: Typo.titre.copyWith(fontSize: 20, height: 1.3)),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                        alignment: Alignment.topLeft,
                        child: _retournee
                            ? Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  const Divider(),
                                  const SizedBox(height: 12),
                                  Text(k.verso, style: Typo.corps.copyWith(fontSize: 16.5)),
                                ]),
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (!_retournee)
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: kViolet, padding: const EdgeInsets.symmetric(vertical: 16)),
                onPressed: () => setState(() => _retournee = true),
                child: const Text('Voir la réponse'),
              )
            else
              LayoutBuilder(builder: (context, cons) {
                final boutons = [
                  for (final (n, nom, couleur) in const [
                    (NoteRevision.aRevoir, 'À revoir', kRouge),
                    (NoteRevision.difficile, 'Difficile', kAmbre),
                    (NoteRevision.bien, 'Bien', kTurquoise),
                    (NoteRevision.facile, 'Facile', kVert),
                  ])
                    _BoutonNote(nom: nom, delai: libelleIntervalle(k.intervalleSi(n)), couleur: couleur, onTap: () => _noter(n)),
                ];
                // Quatre boutons côte à côte s'ils ont chacun au moins 84 points, sinon grille 2 × 2.
                if (cons.maxWidth / 4 >= 84) {
                  return Row(children: [for (final b in boutons) Expanded(child: b)]);
                }
                return Column(children: [
                  Row(children: [Expanded(child: boutons[0]), Expanded(child: boutons[1])]),
                  const SizedBox(height: 6),
                  Row(children: [Expanded(child: boutons[2]), Expanded(child: boutons[3])]),
                ]);
              }),
          ]),
        ),
      ),
    );
  }
}

class _BoutonNote extends StatelessWidget {
  const _BoutonNote({required this.nom, required this.delai, required this.couleur, required this.onTap});
  final String nom;
  final String delai;
  final Color couleur;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: couleur,
            side: BorderSide(color: couleur.withValues(alpha: 0.5)),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: onTap,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text(nom, maxLines: 1, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
            FittedBox(fit: BoxFit.scaleDown, child: Text(delai, maxLines: 1, style: const TextStyle(fontSize: 12, color: kGris))),
          ]),
        ),
      );
}
