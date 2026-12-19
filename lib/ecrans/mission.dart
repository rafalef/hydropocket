// « Que vas-tu faire ? » : une phrase dictée ou tapée, et l'appli rassemble ce que
// le carnet contient pour cette sortie. Tout reste sur le téléphone.

import 'package:flutter/material.dart';

import '../assistant/mission.dart';
import '../carnet.dart' show ouvrirTache;
import '../donnees/coffre.dart';
import '../donnees/encyclopedie.dart';
import '../donnees/modele.dart';
import 'encyclopedie.dart' show chercherEncyclo, LigneFicheEncyclo;
import 'photos.dart';
import 'position.dart';
import 'repertoire.dart';
import 'reperes.dart';
import '../theme.dart';

/// Champ d'entrée de l'assistant, pour l'accueil.
class CarteAssistant extends StatefulWidget {
  const CarteAssistant({super.key});
  @override
  State<CarteAssistant> createState() => _CarteAssistantState();
}

class _CarteAssistantState extends State<CarteAssistant> {
  final _ctrl = TextEditingController();

  void _lancer() {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    FocusScope.of(context).unfocus();
    Navigator.push(context, MaterialPageRoute(builder: (_) => MissionPage(t)));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Carte(
        accent: kTurquoise,
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Que vas-tu faire ?', style: Typo.carte.copyWith(fontSize: 16)),
          const SizedBox(height: 2),
          const Text('Dicte avec le micro du clavier : « je pars pour une auscultation à … »', style: Typo.discret),
          Row(children: [
            Expanded(
              child: TextField(
                key: const ValueKey('assistant-champ'),
                controller: _ctrl,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.go,
                onSubmitted: (_) => _lancer(),
                decoration: const InputDecoration(hintText: 'Activité et aménagement', border: InputBorder.none),
              ),
            ),
            IconButton.filled(
              key: const ValueKey('assistant-go'),
              tooltip: 'Préparer',
              onPressed: _lancer,
              icon: const Icon(Icons.arrow_forward_rounded),
            ),
          ]),
        ]),
      ),
    );
  }
}

class MissionPage extends StatefulWidget {
  const MissionPage(this.texte, {super.key});
  final String texte;
  @override
  State<MissionPage> createState() => _MissionPageState();
}

class _MissionPageState extends State<MissionPage> {
  Amenagement? _amForce;
  Tache? _ficheForcee;

  Future<void> _choisirAmenagement() async {
    final d = Coffre.instance.donnees;
    final a = await showModalBottomSheet<Amenagement>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: ListView(shrinkWrap: true, children: [
            for (final a in d.amenagements)
              ListTile(leading: const Icon(Icons.water_rounded, color: kTurquoise), title: Text(a.nom), onTap: () => Navigator.pop(ctx, a)),
          ]),
        ),
      ),
    );
    if (a != null) {
      setState(() {
        _amForce = a;
        _ficheForcee = null;
      });
    }
  }

  Future<void> _choisirFiche(Amenagement a) async {
    final t = await showModalBottomSheet<Tache>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final t in a.taches)
            ListTile(leading: const Icon(Icons.task_alt_rounded, color: kTurquoise), title: Text(t.nom), onTap: () => Navigator.pop(ctx, t)),
        ]),
      ),
    );
    if (t != null) setState(() => _ficheForcee = t);
  }

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final d = c.donnees;
        final m = analyserMission(d, widget.texte);
        final a = _amForce ?? m.amenagement;
        Tache? fiche = _ficheForcee ?? (_amForce != null ? null : m.fiche);
        if (_amForce != null && _ficheForcee == null && m.fiche != null) {
          // Même activité, autre aménagement : chercher une fiche du même nom.
          fiche = a!.taches.where((t) => normaliser(t.nom) == normaliser(m.fiche!.nom)).firstOrNull;
        }
        final ficheAilleurs = fiche != null && a != null && !a.taches.contains(fiche);
        final titre = [
          if (fiche != null) fiche.nom else if (m.modele != null) m.modele!.nom else if (m.activite != null) _majuscule(m.activite!),
          if (a != null) a.nom,
        ].join(' · ');
        final savoir = m.activite == null ? const <FicheEncyclo>[] : chercherEncyclo(m.activite!, 'tout').take(3).toList();

        return Scaffold(
          appBar: AppBar(),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 60),
            children: [
              TitreEcran(titre.isEmpty ? 'Préparation' : titre, surtitre: 'Préparer ma sortie'),
              Text('« ${widget.texte} »', key: const ValueKey('mission-texte'), style: Typo.discret.copyWith(fontStyle: FontStyle.italic)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                ActionChip(
                  key: const ValueKey('mission-amenagement'),
                  avatar: const Icon(Icons.water_rounded, size: 18),
                  label: Text(a == null ? 'Choisir l\u2019aménagement' : 'Autre aménagement'),
                  onPressed: d.amenagements.isEmpty ? null : _choisirAmenagement,
                ),
                if (a != null && a.taches.isNotEmpty)
                  ActionChip(
                    avatar: const Icon(Icons.task_alt_rounded, size: 18),
                    label: Text(fiche == null ? 'Choisir la fiche' : 'Autre fiche'),
                    onPressed: () => _choisirFiche(a),
                  ),
              ]),
              if (m.rien && a == null)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: Bandeau(
                    icone: Icons.help_outline_rounded,
                    texte: 'Je n\u2019ai reconnu ni aménagement ni activité. Dis le nom de l\u2019aménagement tel qu\u2019il est dans ton carnet, '
                        'et l\u2019activité comme le nom de sa fiche.',
                  ),
                ),
              if (a != null && m.autresAmenagements.isNotEmpty && _amForce == null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text('J\u2019ai compris « ${a.nom} ». Autre possibilité : ${m.autresAmenagements.map((x) => x.nom).join(', ')}.', style: Typo.discret),
                ),
              if (a != null) ...[
                const TitreSection('Itinéraire'),
                SectionPosition(a),
              ],
              const TitreSection('À prendre'),
              _AprendreSection(fiche: fiche, modele: fiche == null ? m.modele : null, amenagement: a),
              if (fiche != null) ..._contenuFiche(context, fiche, ficheAilleurs),
              if (a != null) ...[
                SectionPhotos(a, tache: fiche),
                SectionReperes(a),
                SectionContacts(a),
              ],
              if (savoir.isNotEmpty) ...[
                const TitreSection('Pour réviser avant de partir'),
                for (final f in savoir) LigneFicheEncyclo(f),
              ],
            ],
          ),
        );
      },
    );
  }

  static String _majuscule(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  List<Widget> _contenuFiche(BuildContext context, Tache t, bool ailleurs) {
    final points = t.elementsDeType('liste').toList();
    final etapes = t.elementsDeType('etapes').toList();
    final questions = t.questionsEnAttente.toList();
    final derniers = [...t.historique]..sort((x, y) => y.date.compareTo(x.date));
    final dernier = derniers.firstOrNull;
    // Notes prises autour du dernier passage (deux jours avant ou après).
    final notesDernier = dernier == null
        ? const <Entree>[]
        : t.notes.where((n) => n.date != null && n.date!.difference(dernier.date).inHours.abs() <= 48).toList();
    return [
      const TitreSection('La dernière fois'),
      if (dernier == null)
        const Text('Aucun compte rendu pour l’instant. Écris-le en fin de sortie : il s’affichera ici la prochaine fois.', style: Typo.discret)
      else
        Carte(
          key: const ValueKey('dernier-compte-rendu'),
          accent: kAmbre,
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(dateRelative(dernier.date), style: Typo.discret),
            const SizedBox(height: 4),
            Text(dernier.commentaire.isEmpty ? 'Passage noté, sans compte rendu.' : dernier.commentaire,
                style: Typo.corps.copyWith(fontSize: 14.5, color: dernier.commentaire.isEmpty ? kGris : kTexte)),
            for (final n in notesDernier) ...[
              const SizedBox(height: 6),
              Text('Note : ${n.texte}', style: Typo.corps.copyWith(fontSize: 14)),
            ],
          ]),
        ),
      if (ailleurs)
        const Padding(padding: EdgeInsets.only(top: 6), child: Text('Fiche d\u2019un autre aménagement.', style: Typo.discret)),
      if (points.isNotEmpty) ...[
        const TitreSection('Points d\u2019attention'),
        for (final e in points) _puce(e.texte, kAmbre),
      ],
      if (etapes.isNotEmpty) ...[
        const TitreSection('Déroulé'),
        for (final (i, e) in etapes.indexed) _puce('${i + 1}. ${e.texte}', kBleu),
      ],
      if (questions.isNotEmpty) ...[
        const TitreSection('Questions à poser sur place'),
        for (final q in questions) _puce(q.texte, kBleu),
      ],
      Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Row(children: [
          Expanded(
            child: FilledButton.icon(
              key: const ValueKey('compte-rendu'),
              onPressed: () => _compteRendu(context, t),
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text('Compte rendu'),
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton(onPressed: () => ouvrirTache(context, t), child: const Text('Ouvrir la fiche')),
        ]),
      ),
    ];
  }

  Future<void> _compteRendu(BuildContext context, Tache t) async {
    final texte = await saisir(context, 'Compte rendu · ${t.nom}',
        long: true, aide: 'Ce qui a été fait, relevé, constaté, ce qu’il faudra penser la prochaine fois…', valider: 'Enregistrer');
    if (texte == null || !context.mounted) return;
    final co = Coffre.instance;
    final cases = t.elementsDeType('cases').toList();
    await co.modifier(() {
      t.historique.add(Passage(DateTime.now(), texte));
      for (final e in cases) {
        e.coche = false; // la liste repart à zéro pour la prochaine sortie
      }
    });
    if (context.mounted) annoncer(context, 'Compte rendu enregistré, liste « À prendre » remise à zéro');
  }

  static Widget _puce(String t, Color couleur) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 7, right: 10),
            child: Container(width: 6, height: 6, decoration: BoxDecoration(color: couleur, shape: BoxShape.circle)),
          ),
          Expanded(child: Text(t, style: Typo.corps.copyWith(fontSize: 14.5))),
        ]),
      );
}

/// Liste « à prendre » : les cases à cocher de la fiche, ou celles du modèle.
class _AprendreSection extends StatelessWidget {
  const _AprendreSection({this.fiche, this.modele, this.amenagement});
  final Tache? fiche;
  final Modele? modele;
  final Amenagement? amenagement;

  @override
  Widget build(BuildContext context) {
    final co = Coffre.instance;
    final f = fiche;
    if (f != null) {
      final cases = f.elementsDeType('cases').toList();
      if (cases.isEmpty) {
        return const Text('La fiche n\u2019a pas encore de liste à cocher. Ajoute-lui une rubrique « Liste à cocher » avec ton matériel.', style: Typo.discret);
      }
      final faits = cases.where((e) => e.coche).length;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('$faits / ${cases.length} prêts', style: Typo.discret)),
          if (faits > 0)
            TextButton(
              onPressed: () => co.modifier(() {
                for (final e in cases) {
                  e.coche = false;
                }
              }),
              child: const Text('Tout décocher'),
            ),
        ]),
        for (final e in cases)
          CheckboxListTile(
            key: ValueKey('a-prendre-${e.id}'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: e.coche,
            onChanged: (v) => co.modifier(() => e.coche = v ?? false),
            title: Text(e.texte, style: Typo.corps.copyWith(fontSize: 14.5)),
          ),
      ]);
    }
    final m = modele;
    if (m != null) {
      final cases = m.rubriques.where((r) => r.type == 'cases').expand((r) => r.elements).toList();
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('D\u2019après ton modèle « ${m.nom} » :', style: Typo.discret),
        for (final e in cases) _MissionPageState._puce(e, kTurquoise),
        if (amenagement != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: FilledButton.tonal(
              onPressed: () async {
                final t = m.creerFiche(m.nom);
                await co.modifier(() => amenagement!.taches.add(t));
              },
              child: Text('Créer la fiche « ${m.nom} » pour ${amenagement!.nom}'),
            ),
          ),
      ]);
    }
    return const Text(
        'Aucune fiche ne correspond. Crée dans l\u2019aménagement une fiche au nom de l\u2019activité (ex. « Auscultation ») '
        'avec une liste à cocher : la prochaine fois, elle s\u2019affichera ici.',
        style: Typo.discret);
  }
}
