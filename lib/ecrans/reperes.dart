// HydroPocket — repères d'un aménagement : cotes, débits réservés, codeurs, autres valeurs.
// Données saisies ou importées par l'utilisateur, gardées sur l'appareil (et dans ses sauvegardes) :
// jamais dans le contenu générique de l'appli.

import 'package:flutter/material.dart';

import '../donnees/coffre.dart';
import '../donnees/modele.dart';
import '../outil_gray.dart';
import '../theme.dart';

/// Champs de saisie par catégorie : (clé, libellé, aide).
const kChampsReperes = <String, List<(String, String, String)>>{
  'cote': [('valeur', 'Valeur', 'Ex. : 523,00'), ('unite', 'Unité', 'Ex. : m NGF'), ('note', 'Note', '')],
  'qr': [
    ('du', 'Du (jj/mm)', 'Vide = toute l\u2019année'),
    ('au', 'Au (jj/mm)', 'Ex. : 31/03'),
    ('fraction', 'Valeur (fraction du module)', 'Ex. : 1/10'),
    ('debit', 'Débit', 'Ex. : 300 l/s'),
    ('lecture', 'Lecture de contrôle', 'Ex. : 57 cm sur l\u2019échelle'),
    ('repere', 'Repère', 'Ex. : tricolore, oui'),
    ('note', 'Note', ''),
  ],
  'codeur': [('talon', 'Talon (code 0)', 'Ex. : 500,00'), ('resolution', 'Résolution par pas', 'Ex. : 0,01'), ('unite', 'Unité', 'Ex. : m'), ('note', 'Note', '')],
  'info': [('valeur', 'Valeur', ''), ('note', 'Note', '')],
};

const kLibellesParDefaut = {'cote': 'Ex. : Retenue normale', 'qr': 'Ex. : Hiver', 'codeur': 'Ex. : Niveau retenue', 'info': 'Ex. : Débit d\u2019équipement'};

/// Résumé d'un repère sur une ligne.
String resumeRepere(RepereSite r) {
  String v(String c) => r.champ(c).trim();
  return switch (r.categorie) {
    'cote' => [v('valeur'), v('unite')].where((x) => x.isNotEmpty).join(' '),
    'qr' => [
        if (v('du').isEmpty && v('au').isEmpty) 'toute l\u2019année' else 'du ${v('du')} au ${v('au')}',
        v('fraction'),
        v('debit'),
        if (v('lecture').isNotEmpty) 'lecture ${v('lecture')}',
      ].where((x) => x.isNotEmpty).join(' · '),
    'codeur' => [if (v('talon').isNotEmpty) 'talon ${v('talon')} ${v('unite')}'.trim(), if (v('resolution').isNotEmpty) 'pas ${v('resolution')}'].join(' · '),
    _ => v('valeur'),
  };
}

double? _nombre(String t) => double.tryParse(t.trim().replaceAll(' ', '').replaceAll(',', '.'));

Future<void> editerRepere(BuildContext context, Amenagement a, String categorie, [RepereSite? r]) async {
  final champs = [
    ChampForm('libelle', 'Nom', initial: r?.libelle ?? '', aide: kLibellesParDefaut[categorie]),
    for (final (cle, lib, aide) in kChampsReperes[categorie]!) ChampForm(cle, lib, initial: r?.champ(cle) ?? '', aide: aide.isEmpty ? null : aide, long: cle == 'note'),
    ChampForm('source', 'Source', initial: r?.source ?? '', aide: 'Document et date, pour savoir d\u2019où vient la valeur'),
  ];
  final v = await saisirChamps(context, '${r == null ? 'Ajouter' : 'Modifier'} · ${kCategoriesReperes[categorie]}', champs,
      note: 'Gardé sur ton téléphone et dans tes sauvegardes. N\u2019enregistre que ce que tu es autorisé à conserver.');
  if (v == null) return;
  final c = Coffre.instance;
  await c.modifier(() {
    final cible = r ?? (RepereSite(id: nouvelId(), categorie: categorie)..also((x) => a.reperes.add(x)));
    cible.libelle = (v['libelle'] ?? '').trim();
    cible.source = (v['source'] ?? '').trim();
    for (final (cle, _, _) in kChampsReperes[categorie]!) {
      final t = (v[cle] ?? '').trim();
      t.isEmpty ? cible.champs.remove(cle) : cible.champs[cle] = t;
    }
  });
}

extension _Also<T> on T {
  T also(void Function(T) f) {
    f(this);
    return this;
  }
}

/// Section « Repères du site », en tête de la page d'un aménagement.
class SectionReperes extends StatelessWidget {
  const SectionReperes(this.a, {super.key});
  final Amenagement a;

  Future<void> _ajouter(BuildContext context) async {
    final cat = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final e in kCategoriesReperes.entries)
            ListTile(
              leading: Icon(_icone(e.key), color: kTurquoise),
              title: Text(e.value),
              onTap: () => Navigator.pop(ctx, e.key),
            ),
        ]),
      ),
    );
    if (cat != null && context.mounted) await editerRepere(context, a, cat);
  }

  Future<void> _options(BuildContext context, RepereSite r) async {
    final choix = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Modifier'), onTap: () => Navigator.pop(ctx, 'modifier')),
          if (r.categorie == 'codeur')
            ListTile(leading: const Icon(Icons.linear_scale_rounded), title: const Text('Décoder une lecture'), onTap: () => Navigator.pop(ctx, 'decoder')),
          ListTile(leading: const Icon(Icons.delete_outline_rounded, color: kRouge), title: const Text('Supprimer'), onTap: () => Navigator.pop(ctx, 'supprimer')),
        ]),
      ),
    );
    if (!context.mounted || choix == null) return;
    final c = Coffre.instance;
    switch (choix) {
      case 'modifier':
        await editerRepere(context, a, r.categorie, r);
      case 'decoder':
        Navigator.push(context, MaterialPageRoute(builder: (_) => CodeGrayPage(
              titre: '${a.nom} · ${r.libelle}',
              talon: r.champ('talon'),
              resolution: r.champ('resolution'),
            )));
      case 'supprimer':
        final i = a.reperes.indexOf(r);
        await c.modifier(() => a.reperes.remove(r));
        if (context.mounted) {
          annoncer(context, 'Repère supprimé', action: 'Annuler', onAction: () => c.modifier(() => a.reperes.insert(i.clamp(0, a.reperes.length), r)));
        }
    }
  }

  static IconData _icone(String c) => switch (c) {
        'cote' => Icons.height_rounded,
        'qr' => Icons.water_rounded,
        'codeur' => Icons.linear_scale_rounded,
        _ => Icons.push_pin_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final aujourdhui = DateTime.now();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TitreSection('Repères du site · ${a.reperes.length}', action: 'Ajouter', onAction: () => _ajouter(context)),
      if (a.reperes.isEmpty)
        Carte(
          onTap: () => _ajouter(context),
          child: const Text('Cotes des ouvrages, débits réservés, talons des codeurs… : tes valeurs de référence pour ce site, consultables hors connexion.',
              style: Typo.discret),
        )
      else
        for (final cat in kCategoriesReperes.keys)
          if (a.reperesDe(cat).isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Bloc(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Icon(_icone(cat), size: 18, color: kTurquoise),
                    const SizedBox(width: 8),
                    Text(kCategoriesReperes[cat]!.toUpperCase(), style: Typo.section),
                  ]),
                  const SizedBox(height: 6),
                  for (final r in a.reperesDe(cat))
                    InkWell(
                      key: ValueKey('repere-${r.id}'),
                      onTap: () => _options(context, r),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(child: Text(r.libelle.isEmpty ? kCategoriesReperes[cat]! : r.libelle, style: Typo.carte.copyWith(fontSize: 15))),
                            if (r.enVigueur(aujourdhui)) const Pastille('En vigueur', icone: Icons.today_rounded, couleur: kVert),
                          ]),
                          const SizedBox(height: 2),
                          Text(resumeRepere(r), style: Typo.corps.copyWith(fontSize: 14, color: const Color(0xFFC9D8EA))),
                          if (r.champ('note').isNotEmpty) Text(r.champ('note'), style: Typo.discret.copyWith(fontSize: 12.5)),
                          if (r.source.isNotEmpty) Text('Source : ${r.source}', style: const TextStyle(color: kGrisFonce, fontSize: 11.5)),
                        ]),
                      ),
                    ),
                ]),
              ),
            ),
    ]);
  }
}

/// Débits réservés en vigueur aujourd'hui, tous aménagements confondus (Accueil).
class DebitsReservesDuJour extends StatelessWidget {
  const DebitsReservesDuJour({super.key});

  @override
  Widget build(BuildContext context) {
    final jour = DateTime.now();
    final lignes = [
      for (final a in Coffre.instance.donnees.amenagements)
        for (final r in a.reperesDe('qr'))
          if (r.enVigueur(jour)) (a, r),
    ];
    if (lignes.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TitreSection('Débits réservés en vigueur · ${lignes.length}'),
      Bloc(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(children: [
          for (final (a, r) in lignes)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 4, child: Text(a.nom, style: Typo.carte.copyWith(fontSize: 14.5))),
                const SizedBox(width: 8),
                Expanded(
                  flex: 6,
                  child: Text(
                    [r.champ('debit'), if (r.champ('lecture').isNotEmpty) r.champ('lecture')].where((x) => x.isNotEmpty).join(' · '),
                    textAlign: TextAlign.right,
                    style: Typo.corps.copyWith(fontSize: 14, color: const Color(0xFFC9D8EA)),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

/// Valeur d'un codeur : bits lus → grandeur, avec le talon et la résolution d'un repère.
double? grandeurCodeur(RepereSite r, int valeur) {
  final res = _nombre(r.champ('resolution')) ?? 0.01;
  final talon = _nombre(r.champ('talon'));
  return talon == null ? null : valeur * res + talon;
}
