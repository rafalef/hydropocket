// HydroPocket — recherche universelle : carnet, outils et savoir dans une seule barre.

import 'package:flutter/material.dart';

import '../carnet.dart';
import '../donnees/coffre.dart';
import '../donnees/encyclopedie.dart';
import '../donnees/modele.dart';
import 'encyclopedie.dart';
import '../explorer.dart';
import '../outils.dart';
import '../theme.dart';
import 'a_classer.dart';
import 'questions.dart';
import 'reviser.dart';
import 'savoir_fiches.dart';
import 'reperes.dart';

class Resultat {
  Resultat(this.groupe, this.titre, this.chemin, this.extrait, this.icone, this.couleur, this.ouvrir, this.score);
  final String groupe;
  final String titre;
  final String chemin;
  final String? extrait;
  final IconData icone;
  final Color couleur;
  final void Function(BuildContext) ouvrir;
  final int score;
}

/// Contenus de « Savoir » disponibles aujourd'hui.
final _savoir = [
  (
    'Centrale virtuelle — groupe Francis',
    'Explorer · vue en coupe interactive',
    'turbine francis groupe roue directrices bache spirale aspirateur conduite forcee robinet arbre paliers pivot '
        'alternateur excitation fut ${kRoles.values.join(' ')}',
  ),
];

List<Resultat> rechercher(String requete) {
  final q = normaliser(requete.trim());
  if (q.length < 2) return [];
  final mots = q.split(RegExp(r'\s+')).where((m) => m.isNotEmpty).toList();
  bool trouve(String s) {
    final n = normaliser(s);
    return mots.every(n.contains);
  }

  String? extrait(String s) {
    final n = normaliser(s);
    final i = n.indexOf(mots.first);
    if (i < 0) return null;
    final debut = (i - 30).clamp(0, s.length);
    final fin = (i + 90).clamp(0, s.length);
    return '${debut > 0 ? '…' : ''}${s.substring(debut, fin).replaceAll('\n', ' ')}${fin < s.length ? '…' : ''}';
  }

  final r = <Resultat>[];
  final d = Coffre.instance.donnees;

  for (final a in d.amenagements) {
    if (trouve(a.nom)) {
      r.add(Resultat('Carnet', a.nom, 'Aménagement', null, Icons.water_rounded, kTurquoise,
          (ctx) => Navigator.push(ctx, MaterialPageRoute(builder: (_) => AmenagementPage(a))), 3));
    }
    for (final rp in a.reperes) {
      final tout = '${rp.libelle} ${a.nom} ${kCategoriesReperes[rp.categorie] ?? ''} ${rp.champs.values.join(' ')} ${rp.source}';
      if (!trouve(tout)) continue;
      r.add(Resultat('Repères', '${a.nom} · ${rp.libelle}', kCategoriesReperes[rp.categorie] ?? '', resumeRepere(rp), Icons.push_pin_outlined,
          kTurquoise, (ctx) => Navigator.push(ctx, MaterialPageRoute(builder: (_) => AmenagementPage(a))), 4));
    }
    for (final t in a.taches) {
      void ouvrir(BuildContext ctx) => Navigator.push(ctx, MaterialPageRoute(builder: (_) => TachePage(a, t)));
      if (trouve('${t.nom} ${a.nom}')) {
        r.add(Resultat('Carnet', t.nom, a.nom, null, Icons.task_alt_rounded, kTurquoise, ouvrir, t.favori ? 4 : 3));
      }
      for (final ru in t.rubriques) {
        final (icone, couleur) = apparence(ru.type);
        for (final e in ru.elements) {
          final tout = '${e.texte} ${e.champs.values.join(' ')}';
          if (!trouve(tout)) continue;
          final chemin = '${a.nom} › ${t.nom} › ${ru.titre}';
          switch (ru.type) {
            case 'notes':
            case 'rex':
              r.add(Resultat('Notes', ru.type == 'rex' ? e.texte : '${a.nom} › ${t.nom}',
                  ru.type == 'rex' ? chemin : dateRelative(e.date ?? DateTime(2000)), extrait(tout), icone, couleur, ouvrir, e.favori ? 3 : 2));
            case 'questions':
              r.add(Resultat('Questions', e.texte, chemin, e.repondue ? extrait(e.reponse) ?? e.reponse : 'En attente de réponse',
                  icone, e.repondue ? kVert : kBleu, ouvrir, 2));
            default:
              r.add(Resultat('Carnet', e.texte, chemin, null, icone, couleur, ouvrir, 2));
          }
        }
      }
    }
  }
  for (final n in d.aClasser) {
    if (trouve('${n.texte} ${n.reponse}')) {
      r.add(Resultat(n.question ? 'Questions' : 'Notes', 'À classer', dateRelative(n.date), extrait(n.texte), Icons.inbox_rounded, kAmbre,
          (ctx) => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const AClasserPage())), 2));
    }
  }
  for (final q in d.questions) {
    if (trouve('${q.texte} ${q.reponse}')) {
      r.add(Resultat('Questions', q.texte, 'Question libre', q.repondue ? q.reponse : 'En attente de réponse', Icons.help_outline_rounded,
          q.repondue ? kVert : kBleu, (ctx) => optionsQuestion(ctx, QuestionRef.libre(q)), 3));
    }
  }
  for (final f in Encyclopedie.fiches) {
    if (trouve(f.texteComplet)) {
      r.add(Resultat('Savoir', f.titre, '${f.domaine} · encyclopédie', f.resume, Icons.school_outlined, kBleu,
          (ctx) => Navigator.push(ctx, MaterialPageRoute(builder: (_) => EncycloFichePage(f))), trouve(f.titre) ? 5 : 3));
    }
  }
  for (final f in d.fiches) {
    if (trouve('${f.titre} ${f.contenu} ${f.domaine}')) {
      r.add(Resultat('Savoir', f.titre, '${f.domaine} · ${f.personnelle ? 'fiche personnelle' : 'contenu vérifié'}', extrait(f.contenu),
          Icons.menu_book_rounded, f.personnelle ? kAmbre : kVert,
          (ctx) => Navigator.push(ctx, MaterialPageRoute(builder: (_) => FicheSavoirPage(f))), 4));
    }
  }
  for (final k in d.cartes) {
    if (trouve('${k.recto} ${k.verso}')) {
      final f = d.ficheParId(k.ficheId);
      r.add(Resultat('Révision', k.recto, 'Carte de révision', extrait(k.verso), Icons.style_outlined, kViolet,
          (ctx) => Navigator.push(ctx, MaterialPageRoute(builder: (_) => f != null ? FicheSavoirPage(f) : const ReviserPage())), 2));
    }
  }
  for (final o in kOutils) {
    if (trouve('${o.nom} ${o.description} ${o.motsCles}')) {
      r.add(Resultat('Outils', o.nom, o.description, null, o.icone, kBleu,
          (ctx) => Navigator.push(ctx, MaterialPageRoute(builder: (_) => o.page())), 3));
    }
  }
  for (final (titre, chemin, motsCles) in _savoir) {
    if (trouve('$titre $chemin $motsCles')) {
      r.add(Resultat('Savoir', titre, chemin, null, Icons.view_in_ar_rounded, kViolet,
          (ctx) => Navigator.push(ctx, MaterialPageRoute(builder: (_) => const ExplorerPage())), 2));
    }
  }
  r.sort((a, b) => b.score.compareTo(a.score));
  return r;
}

class RecherchePage extends StatefulWidget {
  const RecherchePage({super.key});

  @override
  State<RecherchePage> createState() => _RecherchePageState();
}

class _RecherchePageState extends State<RecherchePage> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final res = rechercher(_q);
    final groupes = <String, List<Resultat>>{};
    for (final g in ['Repères', 'Savoir', 'Questions', 'Carnet', 'Notes', 'Révision', 'Outils']) {
      final l = res.where((r) => r.groupe == g).toList();
      if (l.isNotEmpty) groupes[g] = l;
    }
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            autofocus: true,
            onChanged: (v) => setState(() => _q = v),
            style: Typo.corps,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'Rechercher partout…',
              prefixIcon: Icon(Icons.search_rounded, color: kGris),
              contentPadding: EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          if (_q.trim().length < 2)
            const EcranVide(
              icone: Icons.travel_explore_rounded,
              titre: 'Recherche universelle',
              texte: 'Tes notes, tes questions, ton matériel, tes fiches, les outils de calcul et les contenus de Savoir. '
                  'Les accents et majuscules ne comptent pas.',
            )
          else if (res.isEmpty)
            const EcranVide(
              icone: Icons.search_off_rounded,
              titre: 'Rien trouvé',
              texte: 'Essaie un autre mot, ou un mot plus court.',
            ),
          for (final e in groupes.entries) ...[
            TitreSection('${e.key} · ${e.value.length}'),
            for (final r in e.value.take(30))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Carte(
                  padding: const EdgeInsets.all(14),
                  onTap: () => r.ouvrir(context),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Pictogramme(r.icone, couleur: r.couleur, taille: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(r.titre, maxLines: 2, overflow: TextOverflow.ellipsis, style: Typo.carte.copyWith(fontSize: 15)),
                        const SizedBox(height: 2),
                        Text(r.chemin, maxLines: 1, overflow: TextOverflow.ellipsis, style: Typo.discret.copyWith(fontSize: 12.5)),
                        if (r.extrait != null) ...[
                          const SizedBox(height: 6),
                          Text(r.extrait!, maxLines: 3, overflow: TextOverflow.ellipsis, style: Typo.corps.copyWith(fontSize: 14)),
                        ],
                      ]),
                    ),
                  ]),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
