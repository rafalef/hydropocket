// HydroPocket — encyclopédie Savoir : domaines, fiches pédagogiques, questions de révision.
// Contenu pédagogique (générique, daté, à relire) clairement distinct des fiches personnelles.

import 'package:flutter/material.dart';

import '../donnees/coffre.dart';
import '../donnees/encyclopedie.dart';
import '../donnees/modele.dart';
import '../outils.dart' hide Formule;
import '../schemas/schema_vue.dart';
import '../formation/formation.dart';
import '../illustrations/illustration_vue.dart';
import '../simulateurs/statisme.dart';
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
                Text('${Encyclopedie.duDomaine(d).where(ficheVisible).length} fiches', style: Typo.discret.copyWith(fontSize: 12)),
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
        final fiches = Encyclopedie.duDomaine(domaine).where(ficheVisible).toList()..sort((a, b) => 'FIA'.indexOf(a.niveau).compareTo('FIA'.indexOf(b.niveau)));
        final perso = c.donnees.fiches.where((f) => f.domaine == domaine).toList();
        return Scaffold(
          appBar: AppBar(),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 60),
            children: [
              TitreEcran(domaine, surtitre: 'Encyclopédie'),
              for (final f in fiches) LigneFicheEncyclo(f, avecDomaine: false),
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

/// Statut technique effectif : un signalement l'emporte ; une fiche vérifiée devient publiée
/// quand je l'ai relue et validée ; sinon elle reste en développement.
StatutTechnique statutEffectif(FicheEncyclo f) {
  final s = Coffre.instance.donnees.encyclo[f.id];
  if (s != null && s.correction.isNotEmpty) return StatutTechnique.aReviser;
  if (f.statut == StatutTechnique.verifiee && s?.validee != null) return StatutTechnique.publiee;
  return f.statut;
}

bool estPubliee(FicheEncyclo f) => statutEffectif(f) == StatutTechnique.publiee;

/// Une fiche en développement n'apparaît dans les listes que si le réglage l'autorise.
bool ficheVisible(FicheEncyclo f) => Coffre.instance.donnees.reglages.afficherDev || estPubliee(f);

const kNomsStatut = {
  StatutTechnique.brouillon: 'Brouillon',
  StatutTechnique.aVerifier: 'En développement · à vérifier',
  StatutTechnique.verifiee: 'Vérifiée · à relire',
  StatutTechnique.publiee: 'Publiée',
  StatutTechnique.aReviser: 'À réviser',
};

/// Étiquette du statut technique (justesse du contenu), distincte de la progression.
class _Statut extends StatelessWidget {
  const _Statut(this.f);
  final FicheEncyclo f;

  @override
  Widget build(BuildContext context) {
    final st = statutEffectif(f);
    final v = Coffre.instance.donnees.encyclo[f.id]?.validee;
    return switch (st) {
      StatutTechnique.publiee => Pastille('Publiée le ${dateCourte(v!)}', icone: Icons.verified_rounded, couleur: kVert),
      StatutTechnique.aReviser => const Pastille('À réviser', icone: Icons.report_outlined, couleur: kRouge),
      StatutTechnique.verifiee => const Pastille('Vérifiée · à relire', icone: Icons.fact_check_outlined, couleur: kBleu),
      _ => const Pastille('En développement', icone: Icons.construction_rounded, couleur: kAmbre),
    };
  }
}

/// Les quatre niveaux de maîtrise d'une fiche.
class BadgesMaitrise extends StatelessWidget {
  const BadgesMaitrise(this.ficheId, {super.key, this.compact = false});
  final String ficheId;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final m = maitriseDe(ficheId);
    Widget b(String nom, bool ok, IconData i, Color c) => Pastille(nom, icone: ok ? i : Icons.radio_button_unchecked, couleur: ok ? c : kGrisFonce);
    return Wrap(spacing: 6, runSpacing: 6, children: [
      b('Lu', m.lu, Icons.visibility_outlined, kGris),
      b('Compris', m.compris, Icons.lightbulb_outline_rounded, kTurquoise),
      b('Mémorisé', m.memorise, Icons.psychology_outlined, kViolet),
      if (!compact || m.exercices > 0) b('Appliqué', m.applique, Icons.task_alt_rounded, kVert),
    ]);
  }
}

/// Étiquette de progression personnelle.
class PastilleProgression extends StatelessWidget {
  const PastilleProgression(this.p, {super.key});
  final Progression p;

  @override
  Widget build(BuildContext context) => switch (p) {
        Progression.nonLue => const Pastille('Non lue', couleur: kGrisFonce),
        Progression.lue => const Pastille('Lue', icone: Icons.visibility_outlined, couleur: kGris),
        Progression.comprise => const Pastille('Comprise', icone: Icons.lightbulb_outline_rounded, couleur: kTurquoise),
        Progression.memorisee => const Pastille('Mémorisée', icone: Icons.psychology_outlined, couleur: kViolet),
      };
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

  @override
  void initState() {
    super.initState();
    // Ouvrir une fiche la marque « lue » ; « comprise » et « mémorisée » restent ton choix.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = Coffre.instance;
      final s = c.donnees.encyclo[f.id];
      if (mounted && (s == null || s.progression == Progression.nonLue)) {
        c.modifier(() => _suivi(c).progression = Progression.lue);
      }
    });
  }

  SuiviEncyclo _suivi(Coffre c) => (c.donnees.encyclo[f.id] ??= SuiviEncyclo())..modifie = DateTime.now();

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
    final t = await saisir(context, 'Signaler une erreur ou une imprécision', initial: s?.correction ?? '', long: true,
        aide: 'La fiche passe « à réviser » tant que ce signalement existe. Efface le texte pour le retirer.');
    if (t == null) return;
    await c.modifier(() => _suivi(c).correction = t.trim());
  }

  Future<void> _annoter() async {
    final c = Coffre.instance;
    final s = c.donnees.encyclo[f.id];
    final t = await saisir(context, 'Mon annotation', initial: s?.annotation ?? '', long: true,
        aide: 'Repère personnel, gardé sur ton téléphone. N\u2019y mets que ce que tu as le droit de conserver.');
    if (t == null) return;
    await c.modifier(() => _suivi(c).annotation = t.trim());
  }

  Future<void> _valider() async {
    final c = Coffre.instance;
    final s = c.donnees.encyclo[f.id];
    if (s?.validee != null) {
      await c.modifier(() => s!.validee = null);
      return;
    }
    final ok = await confirmer(context,
        'Tu confirmes avoir relu cette fiche et vérifié ses points clés dans les sources indiquées ? Elle reste un contenu générique, '
        'qui ne remplace pas les procédures du site.${f.statut == StatutTechnique.verifiee ? ' Ses affirmations étant toutes vérifiées, elle sera publiée.' : ' Elle restera en développement tant que ses affirmations ne sont pas toutes vérifiées.'}',
        titre: 'Valider la fiche', action: 'Valider');
    if (ok) await c.modifier(() => _suivi(c).validee = DateTime.now());
  }

  void _ouvrir(String id) {
    final l = Encyclopedie.parId(id);
    if (l != null) Navigator.push(context, MaterialPageRoute(builder: (_) => EncycloFichePage(l)));
  }

  Widget _section(String titre, List<Widget> enfants, {IconData? icone, Color couleur = kTurquoise, Key? key}) => Padding(
        key: key,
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

  Widget _affirmation(Affirmation a) {
    final (icone, couleur) = switch (a.etat) {
      'verifiee' || 'verifiee2' => (Icons.check_circle_rounded, kVert),
      'demontree' => (Icons.calculate_rounded, kBleu),
      'contestee' => (Icons.cancel_rounded, kRouge),
      'pratique_site' => (Icons.home_work_outlined, kGris),
      _ => (Icons.help_outline_rounded, kAmbre),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 2, right: 8), child: Icon(icone, size: 18, color: couleur)),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.texte, style: Typo.corps.copyWith(fontSize: 13.5)),
            Text(
              [kEtatsAffirmation[a.etat] ?? a.etat, for (final r in a.refs) '${Encyclopedie.sources[r.source]?.auteur ?? r.source}, ${r.localisation}'].join(' · '),
              style: Typo.discret.copyWith(fontSize: 12, color: couleur.withValues(alpha: 0.9)),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _lienFiche(FicheEncyclo l) => ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        leading: Icon(kIconesDomaines[l.domaine] ?? Icons.menu_book_rounded, color: kTurquoise, size: 20),
        title: Text(l.titre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
        subtitle: Text('${l.domaine} · ${l.nomNiveau}', style: Typo.discret.copyWith(fontSize: 12)),
        onTap: () => _ouvrir(l.id),
      );

  Widget _formule(Formule fo) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: kFondHaut, borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(fo.expression, style: Typo.carte.copyWith(fontSize: 16.5, color: kTurquoise, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final v in fo.variables)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: v.symbole, style: const TextStyle(fontWeight: FontWeight.w800, color: kTexte)),
                for (final (g, nom) in const [('ρ', 'rhô'), ('η', 'êta'), ('φ', 'phi')])
                  if (v.symbole.contains(g)) TextSpan(text: ' ($nom)', style: const TextStyle(color: kGris)),
                TextSpan(text: ' : ${v.nom}'),
                TextSpan(text: v.unite == '—' ? ' (sans unité)' : ' (${v.unite})', style: const TextStyle(color: kGris)),
              ]), style: Typo.corps.copyWith(fontSize: 13.5)),
            ),
          const SizedBox(height: 6),
          Text('Exemple : ${fo.exemple}', style: Typo.discret.copyWith(color: const Color(0xFFC9D8EA))),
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
        final prerequis = [for (final id in f.prerequis) Encyclopedie.parId(id)].whereType<FicheEncyclo>().toList();
        final outils = [for (final id in f.outils) outilParId(id)].whereType<OutilInfo>().toList();
        final cartes = c.donnees.cartesEncyclo(f.id);
        final progression = suivi?.progression ?? Progression.nonLue;
        return Scaffold(
          appBar: AppBar(actions: [
            IconButton(
              tooltip: suivi?.epinglee == true ? 'Désépingler' : 'Épingler en haut de Savoir',
              onPressed: () => c.modifier(() => _suivi(c).epinglee = !(suivi?.epinglee ?? false)),
              icon: Icon(suivi?.epinglee == true ? Icons.push_pin_rounded : Icons.push_pin_outlined, color: suivi?.epinglee == true ? kTurquoise : null),
            ),
            IconButton(
              tooltip: suivi?.favori == true ? 'Retirer des favoris' : 'Ajouter aux favoris',
              onPressed: () => c.modifier(() => _suivi(c).favori = !(suivi?.favori ?? false)),
              icon: Icon(suivi?.favori == true ? Icons.star_rounded : Icons.star_outline_rounded, color: suivi?.favori == true ? kAmbre : null),
            ),
          ]),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 60),
            children: [
              TitreEcran(f.titre, surtitre: f.domaine),
              Wrap(spacing: 6, runSpacing: 6, children: [
                Pastille(f.nomNiveau, icone: Icons.signal_cellular_alt_rounded, couleur: kBleu),
                _Statut(f),
              ]),
              if (!estPubliee(f)) ...[
                const SizedBox(height: 10),
                Container(
                  key: const ValueKey('bandeau-dev'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (statutEffectif(f) == StatutTechnique.aReviser ? kRouge : kAmbre).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: (statutEffectif(f) == StatutTechnique.aReviser ? kRouge : kAmbre).withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    switch (statutEffectif(f)) {
                      StatutTechnique.aReviser => 'À réviser : une erreur a été signalée sur cette fiche.',
                      StatutTechnique.verifiee => 'Affirmations vérifiées. Relis-la et valide-la en bas de page pour la publier.',
                      _ => 'Version de développement : toutes ses affirmations ne sont pas encore vérifiées.',
                    },
                    style: Typo.corps.copyWith(fontSize: 13.5, color: statutEffectif(f) == StatutTechnique.aReviser ? const Color(0xFFFFC2C2) : kAmbre),
                  ),
                ),
              ],
              if (prerequis.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, runSpacing: 4, children: [
                  Text('À connaître avant :', style: Typo.discret.copyWith(fontSize: 12.5)),
                  for (final p in prerequis)
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(p.titre, style: const TextStyle(fontSize: 12.5)),
                      onPressed: () => _ouvrir(p.id),
                    ),
                ]),
              ],
              _section('Simplement', [
                Text(f.resume, style: Typo.corps.copyWith(fontSize: 16, height: 1.5)),
              ], icone: Icons.chat_bubble_outline_rounded),
              if (f.role.isNotEmpty)
                _section('Rôle dans la centrale', [Text(f.role, style: Typo.corps.copyWith(fontSize: 14.5))], icone: Icons.factory_outlined, couleur: kBleu),
              if (f.illustrations.isNotEmpty)
                _section(f.illustrations.length > 1 ? 'Illustrations' : 'Illustration', [
                  for (final (i, il) in f.illustrations.indexed) ...[
                    if (i > 0) const SizedBox(height: 16),
                    IllustrationVue(il, key: ValueKey('illustration-$il'), ficheCourante: f.id, ouvrirFiche: _ouvrir),
                  ],
                ], icone: Icons.image_outlined, key: const ValueKey('section-illustration')),
              for (final id in f.simulateurs)
                if (kSimulateurs[id] != null)
                  _section('Simulateur · ${kSimulateurs[id]!.$1.titre}', [kSimulateurs[id]!.$2()], icone: Icons.tune_rounded, couleur: kViolet, key: ValueKey('section-sim-$id')),
              if (f.schema != null)
                _section('Schéma interactif', [SchemaVue(f.schema!, ficheCourante: f.id, ouvrirFiche: _ouvrir)],
                    icone: Icons.touch_app_outlined, key: const ValueKey('section-schema')),
              _section('L\u2019essentiel', [for (final e in f.essentiel) _puce(e)], icone: Icons.bolt_rounded),
              _section('Comprendre en profondeur', [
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
              if (f.formules.isNotEmpty)
                _section(f.formules.length > 1 ? 'Formules' : 'Formule', [for (final fo in f.formules) _formule(fo)], icone: Icons.functions_rounded, couleur: kBleu),
              if (f.ordres.isNotEmpty)
                _section('Ordres de grandeur', [for (final o in f.ordres) _puce(o, couleur: kBleu)], icone: Icons.straighten_rounded, couleur: kBleu),
              if (f.terrain.isNotEmpty)
                _section('Sur le terrain', [for (final o in f.terrain) _puce(o, couleur: kEau)], icone: Icons.hearing_outlined, couleur: kEau),
              if (f.erreurs.isNotEmpty)
                _section('Erreurs fréquentes', [for (final o in f.erreurs) _puce(o, couleur: kRouge)], icone: Icons.error_outline_rounded, couleur: kRouge),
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
              _section('Ma maîtrise', [
                BadgesMaitrise(f.id),
                const SizedBox(height: 10),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final p in const [Progression.nonLue, Progression.lue, Progression.comprise])
                    ChoiceChip(
                      label: Text(kProgressions[p.index]),
                      selected: progression == p || (p == Progression.comprise && progression == Progression.memorisee),
                      onSelected: (_) => c.modifier(() => _suivi(c).progression = p),
                    ),
                ]),
                const SizedBox(height: 8),
                Text(
                  '« Lu » et « Compris », c\u2019est toi qui le dis. « Mémorisé » se calcule : toutes les cartes de la fiche révisées à 21 jours ou plus'
                  '${cartes.isEmpty ? ' (aucune carte pour l\u2019instant)' : ' (${cartes.where((k) => k.maitrisee).length} sur ${cartes.length})'}. '
                  '« Appliqué » aussi : un exercice ou un simulateur lié réussi à 80 % ou plus.',
                  style: Typo.discret.copyWith(fontSize: 12.5),
                ),
              ], icone: Icons.flag_outlined, couleur: kViolet),
              _section('Mon annotation', [
                if (suivi != null && suivi.annotation.isNotEmpty)
                  Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(suivi.annotation, style: Typo.corps.copyWith(fontSize: 14.5)))
                else
                  const Padding(
                    padding: EdgeInsets.only(bottom: 6),
                    child: Text('Un repère à toi, à côté du contenu générique, sans le modifier.', style: Typo.discret),
                  ),
                Wrap(spacing: 8, runSpacing: 4, children: [
                  TextButton.icon(
                    onPressed: _annoter,
                    icon: const Icon(Icons.edit_note_rounded, size: 20),
                    label: Text(suivi?.annotation.isNotEmpty == true ? 'Modifier mon annotation' : 'Annoter'),
                  ),
                  TextButton.icon(
                    onPressed: () => creerFicheDepuis(context, titre: f.titre, contenu: '', source: Lien('encyclo', f.id)),
                    icon: const Icon(Icons.note_add_outlined, size: 19),
                    label: const Text('Écrire ma fiche'),
                  ),
                ]),
                for (final p in perso)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(Icons.person_outline_rounded, color: kAmbre, size: 20),
                    title: Text(p.titre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                    subtitle: Text('Fiche personnelle · ${dateCourte(p.modifie)}', style: Typo.discret.copyWith(fontSize: 12)),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FicheSavoirPage(p))),
                  ),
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
              if (liees.isNotEmpty) _section('Notions liées', [for (final l in liees) _lienFiche(l)], icone: Icons.link_rounded),
              _section('Sources et vérification', [
                if (f.affirmations.isEmpty)
                  for (final src in f.sources) _puce(src, couleur: kGris)
                else ...[
                  Text('${f.affirmations.where((a) => a.verifiee).length} connaissance(s) générique(s) vérifiée(s) sur ${f.affirmations.where((a) => !a.pratiqueSite).length}', style: Typo.carte.copyWith(fontSize: 14.5)),
                  if (f.affirmations.any((a) => a.pratiqueSite))
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('${f.affirmations.where((a) => a.pratiqueSite).length} pratique(s) d\u2019exploitation propre(s) à chaque aménagement : jamais validée(s) ici, voir les consignes du site.', style: Typo.discret.copyWith(fontSize: 12.5)),
                    ),
                  const SizedBox(height: 8),
                  for (final a in f.affirmations) _affirmation(a),
                  const SizedBox(height: 6),
                  for (final id in f.sources)
                    if (Encyclopedie.sources[id] != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text('${Encyclopedie.sources[id]!.libelle}${Encyclopedie.sources[id]!.url.isEmpty ? '' : ' — ${Encyclopedie.sources[id]!.url}'} (${Encyclopedie.sources[id]!.acces})',
                            style: Typo.discret.copyWith(fontSize: 12)),
                      ),
                ],
                const SizedBox(height: 4),
                Text(
                  'Statut : ${kNomsStatut[statutEffectif(f)]}. Rédigée le ${Encyclopedie.date.split('-').reversed.join('/')}, '
                  'corrigée après l\u2019audit du ${Encyclopedie.audit.split('-').reversed.join('/')}.',
                  style: Typo.discret,
                ),
                if (suivi != null && suivi.correction.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: kRouge.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
                    child: Text('Signalé : ${suivi.correction}', style: Typo.corps.copyWith(fontSize: 14, color: const Color(0xFFFFC2C2))),
                  ),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 4, children: [
                  TextButton.icon(
                    onPressed: _correction,
                    icon: const Icon(Icons.report_outlined, size: 19),
                    label: Text(suivi?.correction.isNotEmpty == true ? 'Modifier le signalement' : 'Signaler une erreur'),
                  ),
                ]),
                const SizedBox(height: 4),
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
                    label: Text(suivi?.validee != null
                        ? 'Retirer ma validation'
                        : (f.statut == StatutTechnique.verifiee ? 'Je l\u2019ai relue : je la publie' : 'Je l\u2019ai relue : je la valide')),
                  ),
                ),
              ], icone: Icons.fact_check_outlined, couleur: kGris),
              const SizedBox(height: 12),
              Text(Encyclopedie.avertissement, style: const TextStyle(color: kGrisFonce, fontSize: 12.5, height: 1.4)),
            ],
          ),
        );
      },
    );
  }
}

/// Recherche dans l'encyclopédie : tous les mots, dans le texte ou mon annotation ; titres d'abord.
List<FicheEncyclo> chercherEncyclo(String texte, String filtre) {
  final suivis = Coffre.instance.donnees.encyclo;
  final mots = normaliser(texte).split(RegExp(r'\s+')).where((m) => m.isNotEmpty).toList();
  final r = <(int, FicheEncyclo)>[];
  for (final f in Encyclopedie.fiches) {
    if (!ficheVisible(f)) continue;
    final s = suivis[f.id];
    final garde = switch (filtre) {
      'favoris' => s?.favori == true,
      'epinglees' => s?.epinglee == true,
      'a_apprendre' => (s?.progression ?? Progression.nonLue).index < Progression.comprise.index,
      'a_reviser' => statutEffectif(f) == StatutTechnique.aReviser,
    'publiees' => estPubliee(f),
      _ => true,
    };
    if (!garde) continue;
    if (mots.isEmpty) {
      r.add((0, f));
      continue;
    }
    final titre = normaliser(f.titre);
    final tout = normaliser('${f.texteComplet} ${s?.annotation ?? ''}');
    if (!mots.every(tout.contains)) continue;
    r.add((mots.every(titre.contains) ? 0 : 1, f));
  }
  r.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.titre.compareTo(b.$2.titre));
  return [for (final x in r) x.$2];
}

/// Recherche interne à l'encyclopédie, avec filtres personnels.
class RechercheEncycloPage extends StatefulWidget {
  const RechercheEncycloPage({super.key});

  @override
  State<RechercheEncycloPage> createState() => _RechercheEncycloPageState();
}

class _RechercheEncycloPageState extends State<RechercheEncycloPage> {
  String _texte = '';
  String _filtre = 'toutes';

  @override
  Widget build(BuildContext context) {
    final res = chercherEncyclo(_texte, _filtre);
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Chercher une notion…', border: InputBorder.none, filled: false),
          onChanged: (v) => setState(() => _texte = v),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 60),
        children: [
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final (id, nom) in const [('toutes', 'Toutes'), ('favoris', 'Favoris'), ('epinglees', 'Épinglées'), ('a_apprendre', 'À apprendre'), ('publiees', 'Publiées'), ('a_reviser', 'À réviser')])
              ChoiceChip(label: Text(nom), selected: _filtre == id, onSelected: (_) => setState(() => _filtre = id)),
          ]),
          const SizedBox(height: 12),
          if (res.isEmpty) const EcranVide(icone: Icons.search_off_rounded, titre: 'Aucune fiche', texte: 'Essaie un autre mot ou un autre filtre.'),
          for (final f in res) LigneFicheEncyclo(f),
        ],
      ),
    );
  }
}

/// Ligne de liste d'une fiche de l'encyclopédie.
class LigneFicheEncyclo extends StatelessWidget {
  const LigneFicheEncyclo(this.f, {super.key, this.avecDomaine = true});
  final FicheEncyclo f;
  final bool avecDomaine;

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    final s = c.donnees.encyclo[f.id];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Carte(
        padding: const EdgeInsets.all(14),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EncycloFichePage(f))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(f.titre, style: Typo.carte.copyWith(fontSize: 15.5))),
                if (s?.epinglee == true) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.push_pin_rounded, size: 16, color: kTurquoise)),
                if (s?.favori == true) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.star_rounded, size: 17, color: kAmbre)),
              ]),
              const SizedBox(height: 4),
              Text(avecDomaine ? '${f.domaine} · ${f.nomNiveau}' : f.resume,
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: Typo.discret.copyWith(fontSize: 13)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                if (!avecDomaine) Pastille(f.nomNiveau, couleur: kBleu),
                _Statut(f),
                BadgesMaitrise(f.id, compact: true),
                if (c.donnees.cartesEncyclo(f.id).isNotEmpty)
                  Pastille('${c.donnees.cartesEncyclo(f.id).length} carte(s)', icone: Icons.style_outlined, couleur: kViolet),
              ]),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: kGrisFonce),
        ]),
      ),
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
