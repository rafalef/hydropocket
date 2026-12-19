// HydroPocket — encyclopédie Savoir : domaines, fiches pédagogiques, questions de révision.
// Contenu pédagogique (générique, daté, à relire) clairement distinct des fiches personnelles.

import 'package:flutter/material.dart';

import '../donnees/coffre.dart';
import '../donnees/encyclopedie.dart';
import '../donnees/modele.dart';
import '../outils.dart';
import '../theme.dart';
import 'savoir_fiches.dart';

const kIconesDomaines = {
  'Électrotechnique': Icons.bolt_rounded,
  'Hydraulique': Icons.water_drop_outlined,
  'Mécanique': Icons.settings_outlined,
  'Auxiliaires': Icons.oil_barrel_outlined,
  'Protections électriques': Icons.shield_outlined,
  'Régulation et réseau': Icons.tune_rounded,
  'Instrumentation': Icons.speed_rounded,
  'Automatismes': Icons.memory_rounded,
  'Barrages et auscultation': Icons.landscape_outlined,
  'Lecture de schémas': Icons.schema_outlined,
};

const kDomainesEncyclo = [
  'Électrotechnique',
  'Hydraulique',
  'Mécanique',
  'Auxiliaires',
  'Protections électriques',
  'Régulation et réseau',
  'Instrumentation',
  'Automatismes',
  'Barrages et auscultation',
  'Lecture de schémas',
];

/// Grille des dix domaines (onglet Savoir).
class DomainesEncyclo extends StatelessWidget {
  const DomainesEncyclo({super.key});

  @override
  Widget build(BuildContext context) {
    if (Encyclopedie.fiches.isEmpty) {
      return const Text('Encyclopédie indisponible.', style: Typo.discret);
    }
    return LayoutBuilder(builder: (context, cons) {
      final largeur = (cons.maxWidth - 10) / 2;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final d in kDomainesEncyclo)
          SizedBox(
            width: largeur,
            child: Carte(
              padding: const EdgeInsets.all(14),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DomainePage(d))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Pictogramme(kIconesDomaines[d] ?? Icons.menu_book_rounded, taille: 36),
                const SizedBox(height: 10),
                SizedBox(
                  height: 38,
                  child: Text(d, maxLines: 2, overflow: TextOverflow.ellipsis, style: Typo.carte.copyWith(fontSize: 14, height: 1.3)),
                ),
                Text('${Encyclopedie.duDomaine(d).length} fiches', style: Typo.discret.copyWith(fontSize: 12)),
              ]),
            ),
          ),
      ]);
    });
  }
}

class DomainePage extends StatelessWidget {
  const DomainePage(this.domaine, {super.key});
  final String domaine;

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final fiches = Encyclopedie.duDomaine(domaine);
        final perso = c.donnees.fiches.where((f) => f.domaine == domaine).toList();
        return Scaffold(
          appBar: AppBar(),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 60),
            children: [
              TitreEcran(domaine, surtitre: 'Encyclopédie'),
              for (final f in fiches)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Carte(
                    padding: const EdgeInsets.all(14),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EncycloFichePage(f))),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(f.titre, style: Typo.carte.copyWith(fontSize: 15.5)),
                          const SizedBox(height: 4),
                          Text(f.resume, maxLines: 2, overflow: TextOverflow.ellipsis, style: Typo.discret.copyWith(fontSize: 13)),
                          const SizedBox(height: 8),
                          Wrap(spacing: 6, runSpacing: 6, children: [
                            _Statut(f.id),
                            if (c.donnees.cartesEncyclo(f.id).isNotEmpty)
                              Pastille('${c.donnees.cartesEncyclo(f.id).length} carte(s)', icone: Icons.style_outlined, couleur: kViolet),
                          ]),
                        ]),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: kGrisFonce),
                    ]),
                  ),
                ),
              if (perso.isNotEmpty) ...[
                TitreSection('Mes fiches personnelles · ${perso.length}'),
                for (final f in perso)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Carte(
                      padding: const EdgeInsets.all(14),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FicheSavoirPage(f))),
                      child: Row(children: [
                        const Icon(Icons.person_outline_rounded, color: kAmbre, size: 19),
                        const SizedBox(width: 10),
                        Expanded(child: Text(f.titre, maxLines: 2, overflow: TextOverflow.ellipsis, style: Typo.carte.copyWith(fontSize: 14.5))),
                      ]),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Étiquette de statut : à relire, ou validée par moi.
class _Statut extends StatelessWidget {
  const _Statut(this.id);
  final String id;

  @override
  Widget build(BuildContext context) {
    final v = Coffre.instance.donnees.encyclo[id]?.validee;
    return v != null
        ? Pastille('Validée le ${dateCourte(v)}', icone: Icons.verified_rounded, couleur: kVert)
        : const Pastille('À relire', icone: Icons.rate_review_outlined, couleur: kAmbre);
  }
}

class EncycloFichePage extends StatefulWidget {
  const EncycloFichePage(this.f, {super.key});
  final FicheEncyclo f;

  @override
  State<EncycloFichePage> createState() => _EncycloFichePageState();
}

class _EncycloFichePageState extends State<EncycloFichePage> {
  bool _approfondir = false;
  final Set<int> _reponsesVisibles = {};

  FicheEncyclo get f => widget.f;

  Future<void> _ajouterCarte(int i) async {
    final c = Coffre.instance;
    final q = f.questions[i];
    final id = '${f.id}#$i';
    if (c.donnees.cartes.any((k) => k.source?.type == 'encyclo' && k.source?.id == id)) {
      annoncer(context, 'Cette question est déjà dans tes révisions.');
      return;
    }
    await c.modifier(() => c.donnees.cartes.add(CarteRevision(id: nouvelId(), recto: q.q, verso: q.r, source: Lien('encyclo', id))));
    if (mounted) annoncer(context, 'Ajoutée à tes révisions');
  }

  Future<void> _toutAjouter() async {
    final c = Coffre.instance;
    var n = 0;
    await c.modifier(() {
      for (var i = 0; i < f.questions.length; i++) {
        final id = '${f.id}#$i';
        if (c.donnees.cartes.any((k) => k.source?.type == 'encyclo' && k.source?.id == id)) continue;
        c.donnees.cartes.add(CarteRevision(id: nouvelId(), recto: f.questions[i].q, verso: f.questions[i].r, source: Lien('encyclo', id)));
        n++;
      }
    });
    if (mounted) annoncer(context, n == 0 ? 'Toutes ces questions sont déjà dans tes révisions.' : '$n carte(s) ajoutée(s) à tes révisions');
  }

  Future<void> _correction() async {
    final c = Coffre.instance;
    final s = c.donnees.encyclo[f.id];
    final t = await saisir(context, 'Ma correction ou précision', initial: s?.correction ?? '', long: true,
        aide: 'Ce qui est différent chez toi, une erreur repérée, une précision d\u2019un collègue…');
    if (t == null) return;
    await c.modifier(() => (c.donnees.encyclo[f.id] ??= SuiviEncyclo()).correction = t);
  }

  Future<void> _valider() async {
    final c = Coffre.instance;
    final s = c.donnees.encyclo[f.id];
    if (s?.validee != null) {
      await c.modifier(() => s!.validee = null);
      return;
    }
    final ok = await confirmer(context,
        'Tu confirmes avoir relu cette fiche et la juger juste pour ton usage ? Elle reste un contenu générique, '
        'qui ne remplace pas les procédures du site.',
        titre: 'Valider la fiche', action: 'Valider');
    if (ok) await c.modifier(() => (c.donnees.encyclo[f.id] ??= SuiviEncyclo()).validee = DateTime.now());
  }

  Widget _section(String titre, List<Widget> enfants, {IconData? icone, Color couleur = kTurquoise}) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Bloc(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (icone != null) ...[Icon(icone, color: couleur, size: 19), const SizedBox(width: 8)],
              Expanded(child: Text(titre, style: Typo.carte.copyWith(fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 10),
            ...enfants,
          ]),
        ),
      );

  Widget _puce(String t, {Color couleur = kTurquoise}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, right: 10),
            child: Container(width: 6, height: 6, decoration: BoxDecoration(color: couleur, shape: BoxShape.circle)),
          ),
          Expanded(child: Text(t, style: Typo.corps.copyWith(fontSize: 14.5))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final suivi = c.donnees.encyclo[f.id];
        final perso = c.donnees.fichesPersoLieesA(f.id);
        final liees = [for (final id in f.liees) Encyclopedie.parId(id)].whereType<FicheEncyclo>().toList();
        final outils = [for (final id in f.outils) outilParId(id)].whereType<OutilInfo>().toList();
        return Scaffold(
          appBar: AppBar(),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 60),
            children: [
              TitreEcran(f.titre, surtitre: f.domaine),
              Wrap(spacing: 6, runSpacing: 6, children: [
                const Pastille('Contenu pédagogique', icone: Icons.school_outlined, couleur: kBleu),
                Pastille('Rédigé le ${Encyclopedie.date.split('-').reversed.join('/')}', couleur: kGris),
                _Statut(f.id),
              ]),
              const SizedBox(height: 14),
              Text(f.resume, style: Typo.corps.copyWith(fontSize: 16.5, height: 1.5)),
              _section('L\u2019essentiel', [for (final e in f.essentiel) _puce(e)], icone: Icons.bolt_rounded),
              _section('Comprendre', [
                for (var i = 0; i < f.comprendre.length; i++)
                  if (i == 0 || _approfondir)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(f.comprendre[i], style: Typo.corps.copyWith(fontSize: 14.5)),
                    ),
                if (f.comprendre.length > 1)
                  TextButton.icon(
                    onPressed: () => setState(() => _approfondir = !_approfondir),
                    icon: Icon(_approfondir ? Icons.expand_less_rounded : Icons.expand_more_rounded),
                    label: Text(_approfondir ? 'Réduire' : 'Approfondir'),
                  ),
              ], icone: Icons.lightbulb_outline_rounded),
              if (f.ordres.isNotEmpty)
                _section('Ordres de grandeur', [for (final o in f.ordres) _puce(o, couleur: kBleu)], icone: Icons.straighten_rounded, couleur: kBleu),
              if (f.vigilance.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: kAmbre.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kAmbre.withValues(alpha: 0.35)),
                  ),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.warning_amber_rounded, color: kAmbre, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text(f.vigilance.join('\n'), style: Typo.corps.copyWith(fontSize: 14, color: kAmbre))),
                  ]),
                ),
              if (suivi != null && suivi.correction.isNotEmpty)
                _section('Ma correction / précision', [
                  Text(suivi.correction, style: Typo.corps.copyWith(fontSize: 14.5)),
                ], icone: Icons.person_outline_rounded, couleur: kAmbre),
              _section('Questions de révision', [
                for (var i = 0; i < f.questions.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _reponsesVisibles.contains(i) ? _reponsesVisibles.remove(i) : _reponsesVisibles.add(i)),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: kFondHaut, borderRadius: BorderRadius.circular(12)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(f.questions[i].q, style: Typo.corps.copyWith(fontWeight: FontWeight.w700, fontSize: 14.5)),
                          const SizedBox(height: 6),
                          if (_reponsesVisibles.contains(i))
                            Text(f.questions[i].r, style: Typo.corps.copyWith(fontSize: 14.5, color: const Color(0xFFC9D8EA)))
                          else
                            const Text('Toucher pour voir la réponse', style: TextStyle(color: kGrisFonce, fontSize: 12.5)),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => _ajouterCarte(i),
                              icon: const Icon(Icons.style_outlined, size: 18),
                              label: Text(c.donnees.cartes.any((k) => k.source?.id == '${f.id}#$i') ? 'Dans mes révisions' : 'Réviser'),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: kViolet),
                    onPressed: _toutAjouter,
                    icon: const Icon(Icons.style_rounded),
                    label: const Text('Tout ajouter à mes révisions'),
                  ),
                ),
              ], icone: Icons.quiz_outlined, couleur: kViolet),
              if (outils.isNotEmpty)
                _section('Calculateurs', [
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final o in outils)
                      ActionChip(
                        avatar: Icon(o.icone, size: 18, color: kBleu),
                        label: Text(o.nom),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => o.page())),
                      ),
                  ]),
                ], icone: Icons.calculate_outlined, couleur: kBleu),
              if (liees.isNotEmpty)
                _section('Pour aller plus loin', [
                  for (final l in liees)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(kIconesDomaines[l.domaine] ?? Icons.menu_book_rounded, color: kTurquoise, size: 20),
                      title: Text(l.titre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                      subtitle: Text(l.domaine, style: Typo.discret.copyWith(fontSize: 12)),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EncycloFichePage(l))),
                    ),
                ], icone: Icons.link_rounded),
              _section('Mes notes sur ce sujet', [
                for (final p in perso)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(Icons.person_outline_rounded, color: kAmbre, size: 20),
                    title: Text(p.titre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                    subtitle: Text('Fiche personnelle · ${dateCourte(p.modifie)}', style: Typo.discret.copyWith(fontSize: 12)),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FicheSavoirPage(p))),
                  ),
                Wrap(spacing: 8, runSpacing: 4, children: [
                  TextButton.icon(
                    onPressed: () => creerFicheDepuis(context, titre: f.titre, contenu: '', source: Lien('encyclo', f.id)),
                    icon: const Icon(Icons.note_add_outlined, size: 19),
                    label: const Text('Écrire ma fiche'),
                  ),
                  TextButton.icon(
                    onPressed: _correction,
                    icon: const Icon(Icons.edit_outlined, size: 19),
                    label: Text(suivi?.correction.isNotEmpty == true ? 'Modifier ma correction' : 'Signaler une correction'),
                  ),
                ]),
              ], icone: Icons.person_outline_rounded, couleur: kAmbre),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: suivi?.validee != null ? kGris : kVert,
                    side: BorderSide(color: (suivi?.validee != null ? kGris : kVert).withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _valider,
                  icon: Icon(suivi?.validee != null ? Icons.undo_rounded : Icons.verified_outlined),
                  label: Text(suivi?.validee != null ? 'Retirer ma validation' : 'Je l\u2019ai relue : je la valide'),
                ),
              ),
              const SizedBox(height: 12),
              Text(Encyclopedie.avertissement, style: const TextStyle(color: kGrisFonce, fontSize: 12.5, height: 1.4)),
            ],
          ),
        );
      },
    );
  }
}

/// Question du jour, tirée de l'encyclopédie (Accueil).
class QuestionDuJour extends StatefulWidget {
  const QuestionDuJour({super.key});

  @override
  State<QuestionDuJour> createState() => _QuestionDuJourState();
}

class _QuestionDuJourState extends State<QuestionDuJour> {
  bool _reponse = false;

  @override
  Widget build(BuildContext context) {
    final qj = Encyclopedie.questionDuJour(DateTime.now());
    if (qj == null) return const SizedBox.shrink();
    final (f, q) = qj;
    return Carte(
      accent: kBleu,
      onTap: () => setState(() => _reponse = !_reponse),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(kIconesDomaines[f.domaine] ?? Icons.quiz_outlined, color: kBleu, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(f.domaine.toUpperCase(), style: Typo.section.copyWith(color: kBleu))),
        ]),
        const SizedBox(height: 8),
        Text(q.q, style: Typo.carte.copyWith(fontSize: 16, height: 1.35)),
        const SizedBox(height: 8),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topLeft,
          child: _reponse
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(q.r, style: Typo.corps.copyWith(fontSize: 14.5, color: const Color(0xFFC9D8EA))),
                  TextButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EncycloFichePage(f))),
                    child: Text('Lire la fiche « ${f.titre} »'),
                  ),
                ])
              : const Text('Toucher pour voir la réponse', style: TextStyle(color: kGrisFonce, fontSize: 12.5)),
        ),
      ]),
    );
  }
}
