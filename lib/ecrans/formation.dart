// HydroPocket — formation : parcours en modules, exercices fictifs, niveaux de maîtrise.

import 'package:flutter/material.dart';

import '../donnees/coffre.dart';
import '../donnees/encyclopedie.dart';
import '../donnees/modele.dart';
import '../formation/formation.dart';
import '../outils.dart' hide Formule;
import '../simulateurs/statisme.dart';
import '../theme.dart';
import 'encyclopedie.dart';

/// Carte d'accès à la formation (onglet Réviser).
class CarteFormation extends StatelessWidget {
  const CarteFormation({super.key});

  @override
  Widget build(BuildContext context) {
    if (Formation.modules.isEmpty) return const SizedBox.shrink();
    final total = Formation.modules.map(avancementModule).fold(0.0, (a, b) => a + b) / Formation.modules.length;
    return Carte(
      accent: kTurquoise,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FormationPage())),
      child: Row(children: [
        const Pictogramme(Icons.school_rounded, taille: 44),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Ma formation', style: Typo.carte),
            const SizedBox(height: 2),
            Text('${Formation.modules.length} modules · ${(total * 100).round()} % acquis', style: Typo.discret),
            const SizedBox(height: 8),
            _Barre(total),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: kGrisFonce),
      ]),
    );
  }
}

class _Barre extends StatelessWidget {
  const _Barre(this.v);
  final double v;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(value: v.clamp(0, 1), minHeight: 5, backgroundColor: kBord, color: kTurquoise),
      );
}

class FormationPage extends StatelessWidget {
  const FormationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final total = Formation.modules.map(avancementModule).fold(0.0, (a, b) => a + b) / Formation.modules.length;
        return Scaffold(
          appBar: AppBar(),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 60),
            children: [
              TitreEcran(Formation.titre, surtitre: 'Mon parcours'),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${(total * 100).round()} %', style: Typo.chiffre.copyWith(fontSize: 36, color: kTurquoise)),
                const SizedBox(width: 10),
                const Expanded(child: Padding(padding: EdgeInsets.only(bottom: 7), child: Text('acquis sur l\u2019ensemble', style: Typo.discret))),
              ]),
              const SizedBox(height: 8),
              _Barre(total),
              const SizedBox(height: 16),
              for (final m in Formation.modules) _CarteModule(m),
              const SizedBox(height: 8),
              Text(Formation.avertissement, style: const TextStyle(color: kGrisFonce, fontSize: 12.5, height: 1.4)),
            ],
          ),
        );
      },
    );
  }
}

class _CarteModule extends StatelessWidget {
  const _CarteModule(this.m);
  final ModuleFormation m;

  @override
  Widget build(BuildContext context) {
    final v = avancementModule(m);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Carte(
        padding: const EdgeInsets.all(14),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ModulePage(m))),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: kCarteHaute, borderRadius: BorderRadius.circular(12)),
            child: v >= 0.999
                ? const Icon(Icons.check_circle_outline_rounded, color: kVert)
                : Text(m.numero.toString().padLeft(2, '0'), style: Typo.chiffre.copyWith(color: kTurquoise, fontSize: 17)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m.titre, style: Typo.carte.copyWith(fontSize: 15.5)),
              const SizedBox(height: 2),
              Text(m.sousTitre, maxLines: 2, overflow: TextOverflow.ellipsis, style: Typo.discret.copyWith(fontSize: 13)),
              const SizedBox(height: 8),
              _Barre(v),
            ]),
          ),
          const SizedBox(width: 10),
          Text('${(v * 100).round()} %', style: Typo.chiffre.copyWith(fontSize: 14, color: kGris)),
        ]),
      ),
    );
  }
}

class ModulePage extends StatelessWidget {
  const ModulePage(this.m, {super.key});
  final ModuleFormation m;

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Scaffold(
        appBar: AppBar(),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 60),
          children: [
            TitreEcran(m.titre, surtitre: 'Module ${m.numero}'),
            Text(m.sousTitre, style: Typo.discret),
            if (m.prerequis.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('Conseillé après :', style: Typo.discret.copyWith(fontSize: 12.5)),
                for (final p in m.prerequis)
                  if (Formation.module(p) != null)
                    Pastille('${Formation.module(p)!.numero}. ${Formation.module(p)!.titre}',
                        couleur: avancementModule(Formation.module(p)!) >= 0.75 ? kVert : kGris),
              ]),
            ],
            const TitreSection('Objectifs'),
            Bloc(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('À la fin du module, tu sais :', style: Typo.discret),
                const SizedBox(height: 6),
                for (final o in m.objectifs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Padding(padding: EdgeInsets.only(top: 3, right: 8), child: Icon(Icons.check_rounded, size: 16, color: kTurquoise)),
                      Expanded(child: Text(o, style: Typo.corps.copyWith(fontSize: 14.5))),
                    ]),
                  ),
              ]),
            ),
            TitreSection('Étapes · ${m.etapes.length}'),
            for (final e in m.etapes) _LigneEtape(e),
          ],
        ),
      ),
    );
  }
}

class _LigneEtape extends StatelessWidget {
  const _LigneEtape(this.e);
  final EtapeModule e;

  @override
  Widget build(BuildContext context) {
    final d = Coffre.instance.donnees;
    late final IconData icone;
    late final String titre;
    late final String detail;
    Widget? badges;
    VoidCallback? ouvrir;
    switch (e.type) {
      case 'fiche':
        final f = Encyclopedie.parId(e.id);
        if (f == null) return const SizedBox.shrink();
        icone = Icons.menu_book_rounded;
        titre = f.titre;
        detail = 'Fiche · ${f.nomNiveau}${estPubliee(f) ? '' : ' · en développement'}';
        badges = BadgesMaitrise(f.id, compact: true);
        ouvrir = () => Navigator.push(context, MaterialPageRoute(builder: (_) => EncycloFichePage(f)));
      case 'exercice':
        final x = Formation.exercice(e.id);
        if (x == null) return const SizedBox.shrink();
        final r = dernierResultat(d, x.id);
        icone = Icons.assignment_outlined;
        titre = x.titre;
        detail = 'Exercice fictif · ${x.duree} min${r == null ? '' : ' · dernier score ${(r.score * 100).round()} %'}';
        badges = r == null ? null : Pastille(r.reussi ? 'Réussi' : 'À refaire', icone: r.reussi ? Icons.task_alt_rounded : Icons.replay_rounded, couleur: r.reussi ? kVert : kAmbre);
        ouvrir = () => Navigator.push(context, MaterialPageRoute(builder: (_) => ExercicePage(x)));
      case 'simulateur':
        final s = kSimulateurs[e.id];
        if (s == null) return const SizedBox.shrink();
        final r = dernierResultat(d, 'sim-${e.id}');
        icone = Icons.tune_rounded;
        titre = s.$1.titre;
        detail = 'Simulateur · prédis, puis observe';
        badges = r == null ? null : Pastille(r.reussi ? 'Réussi' : 'À refaire', icone: r.reussi ? Icons.task_alt_rounded : Icons.replay_rounded, couleur: r.reussi ? kVert : kAmbre);
        ouvrir = () => Navigator.push(context, MaterialPageRoute(builder: (_) => SimulateurPage(e.id)));
      case 'outil':
        final o = outilParId(e.id);
        if (o == null) return const SizedBox.shrink();
        icone = o.icone;
        titre = o.nom;
        detail = 'Calculateur';
        ouvrir = () => Navigator.push(context, MaterialPageRoute(builder: (_) => o.page()));
      default:
        return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Carte(
        padding: const EdgeInsets.all(12),
        onTap: ouvrir,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icone, color: kTurquoise, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titre, style: Typo.carte.copyWith(fontSize: 15)),
              const SizedBox(height: 2),
              Text(detail, style: Typo.discret.copyWith(fontSize: 12.5)),
              if (badges != null) ...[const SizedBox(height: 8), badges],
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: kGrisFonce),
        ]),
      ),
    );
  }
}

class SimulateurPage extends StatelessWidget {
  const SimulateurPage(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final s = kSimulateurs[id]!;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 60),
        children: [TitreEcran(s.$1.titre, surtitre: 'Simulateur'), Bloc(child: s.$2())],
      ),
    );
  }
}

class ExercicePage extends StatefulWidget {
  const ExercicePage(this.x, {super.key});
  final Exercice x;

  @override
  State<ExercicePage> createState() => _ExercicePageState();
}

class _ExercicePageState extends State<ExercicePage> {
  final Map<int, TextEditingController> _saisies = {};
  final Map<int, int> _choix = {};
  bool _corrige = false;
  double _score = 0;

  Exercice get x => widget.x;

  @override
  void dispose() {
    for (final c in _saisies.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctrl(int i) => _saisies[i] ??= TextEditingController();

  bool _juste(int i) {
    final q = x.questions[i];
    return q.corriger(q.type == 'choix' ? _choix[i] : _ctrl(i).text);
  }

  Future<void> _corriger() async {
    FocusScope.of(context).unfocus();
    final bonnes = [for (var i = 0; i < x.questions.length; i++) if (_juste(i)) i].length;
    _score = bonnes / x.questions.length;
    setState(() => _corrige = true);
    final c = Coffre.instance;
    await c.modifier(() => c.donnees.resultats.add(ResultatExercice(exercice: x.id, date: DateTime.now(), score: _score)));
  }

  void _recommencer() => setState(() {
        _corrige = false;
        _choix.clear();
        for (final c in _saisies.values) {
          c.clear();
        }
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 60),
        children: [
          TitreEcran(x.titre, surtitre: 'Exercice · ${x.duree} min'),
          Container(
            key: const ValueKey('bandeau-fictif'),
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kAmbre.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kAmbre.withValues(alpha: 0.35)),
            ),
            child: Text(Formation.avertissementExercices, style: Typo.corps.copyWith(fontSize: 13.5, color: kAmbre)),
          ),
          const SizedBox(height: 14),
          Text(x.contexte, style: Typo.corps),
          const SizedBox(height: 12),
          Bloc(
            child: Column(children: [
              for (final (nom, valeur) in x.donnees)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(flex: 5, child: Text(nom, style: Typo.discret.copyWith(fontSize: 14))),
                    Expanded(flex: 6, child: Text(valeur, textAlign: TextAlign.right, style: Typo.corps.copyWith(fontSize: 14, fontWeight: FontWeight.w700))),
                  ]),
                ),
            ]),
          ),
          for (var i = 0; i < x.questions.length; i++) _question(i),
          const SizedBox(height: 16),
          if (!_corrige)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(onPressed: _corriger, icon: const Icon(Icons.fact_check_rounded), label: const Text('Corriger')),
            )
          else ...[
            Bloc(
              accent: _score >= 0.8 ? kVert : kAmbre,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Score : ${(_score * 100).round()} %', key: const ValueKey('score-exercice'), style: Typo.titre.copyWith(color: _score >= 0.8 ? kVert : kAmbre)),
                const SizedBox(height: 4),
                Text(_score >= 0.8 ? 'Réussi : les fiches liées passent au niveau « appliqué ».' : 'Relis les fiches liées, puis recommence.', style: Typo.discret),
                const SizedBox(height: 8),
                for (final id in x.fiches)
                  if (Encyclopedie.parId(id) != null)
                    TextButton.icon(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EncycloFichePage(Encyclopedie.parId(id)!))),
                      icon: const Icon(Icons.menu_book_rounded, size: 18),
                      label: Text(Encyclopedie.parId(id)!.titre),
                    ),
              ]),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(onPressed: _recommencer, icon: const Icon(Icons.replay_rounded), label: const Text('Recommencer')),
            ),
          ],
        ],
      ),
    );
  }

  Widget _question(int i) {
    final q = x.questions[i];
    final juste = _corrige ? _juste(i) : null;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Bloc(
        accent: juste == null ? null : (juste ? kVert : kRouge),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${i + 1}. ${q.enonce}', style: Typo.carte.copyWith(fontSize: 15)),
          const SizedBox(height: 10),
          if (q.type == 'choix')
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (var k = 0; k < q.options.length; k++)
                ChoiceChip(label: Text(q.options[k]), selected: _choix[i] == k, onSelected: _corrige ? null : (_) => setState(() => _choix[i] = k)),
            ])
          else
            TextField(
              key: ValueKey('reponse-$i'),
              controller: _ctrl(i),
              enabled: !_corrige,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(hintText: 'Ta réponse', suffixText: q.unite),
            ),
          if (juste != null) ...[
            const SizedBox(height: 10),
            Text(
              '${juste ? 'Juste.' : 'Pas tout à fait.'}${q.type == 'calcul' ? ' Attendu : ${q.reponse!.toStringAsFixed(1).replaceAll('.', ',')} ${q.unite}.' : ''} ${q.explication}',
              style: Typo.corps.copyWith(fontSize: 14, color: juste ? kVert : kAmbre),
            ),
          ],
        ]),
      ),
    );
  }
}
