// Position GPS d'un aménagement : enregistrée sur l'appareil, ouverte dans Waze ou Plans d'un appui.

import 'package:flutter/material.dart';

import '../donnees/coffre.dart';
import '../donnees/modele.dart';
import '../plateforme/liens.dart';
import '../theme.dart';

const _aideCollage = 'Google Maps : appui long sur le lieu, puis touche les coordonnées pour les copier. '
    'Plans : touche le lieu, puis « Copier les coordonnées ». Les liens courts (maps.app.goo.gl…) ne contiennent pas les coordonnées.';

class SectionPosition extends StatelessWidget {
  const SectionPosition(this.a, {super.key});
  final Amenagement a;

  Future<void> _definir(BuildContext context) async {
    final choix = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            key: const ValueKey('position-ici'),
            leading: const Icon(Icons.my_location_rounded, color: kTurquoise),
            title: const Text('Je suis sur place : prendre ma position'),
            subtitle: const Text('Lue une fois par le téléphone, gardée dans l\u2019appli'),
            onTap: () => Navigator.pop(ctx, 'ici'),
          ),
          ListTile(
            key: const ValueKey('position-coller'),
            leading: const Icon(Icons.content_paste_rounded, color: kTurquoise),
            title: const Text('Coller des coordonnées ou un lien'),
            onTap: () => Navigator.pop(ctx, 'coller'),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(72, 0, 16, 12),
            child: Text(_aideCollage, style: Typo.discret.copyWith(fontSize: 12.5)),
          ),
        ]),
      ),
    );
    if (!context.mounted || choix == null) return;
    if (choix == 'ici') {
      try {
        final p = await positionActuelle();
        await Coffre.instance.modifier(() => a.position = Position(p.lat, p.lon));
        if (context.mounted) annoncer(context, 'Position enregistrée');
      } catch (e) {
        if (context.mounted) annoncer(context, e.toString());
      }
      return;
    }
    final texte = await saisir(context, 'Position de ${a.nom}', initial: a.position?.texte ?? '', aide: 'Ex. : 45.12345, 2.34567', long: true, valider: 'Enregistrer');
    if (texte == null || !context.mounted) return;
    final p = Position.lire(texte);
    if (p == null) {
      annoncer(context, 'Coordonnées non reconnues. Exemple : 45.12345, 2.34567');
      return;
    }
    await Coffre.instance.modifier(() => a.position = p);
    if (context.mounted) annoncer(context, 'Position enregistrée');
  }

  Future<void> _options(BuildContext context) async {
    final p = a.position!;
    final choix = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.map_outlined), title: const Text('Itinéraire dans Plans'), onTap: () => Navigator.pop(ctx, 'plans')),
          ListTile(leading: const Icon(Icons.travel_explore_rounded), title: const Text('Itinéraire dans Google Maps'), onTap: () => Navigator.pop(ctx, 'google')),
          ListTile(leading: const Icon(Icons.edit_location_alt_outlined), title: const Text('Modifier la position'), onTap: () => Navigator.pop(ctx, 'modifier')),
          ListTile(leading: const Icon(Icons.delete_outline_rounded, color: kRouge), title: const Text('Retirer la position'), onTap: () => Navigator.pop(ctx, 'retirer')),
        ]),
      ),
    );
    if (!context.mounted || choix == null) return;
    switch (choix) {
      case 'plans':
        await ouvrirLien(p.lienPlans);
      case 'google':
        await ouvrirLien(p.lienGoogle);
      case 'modifier':
        await _definir(context);
      case 'retirer':
        await Coffre.instance.modifier(() => a.position = null);
        if (context.mounted) {
          annoncer(context, 'Position retirée', action: 'Annuler', onAction: () => Coffre.instance.modifier(() => a.position = p));
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = a.position;
    if (p == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: OutlinedButton.icon(
          key: const ValueKey('ajouter-position'),
          onPressed: () => _definir(context),
          icon: const Icon(Icons.add_location_alt_outlined),
          label: const Text('Ajouter la position GPS'),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Carte(
        accent: kTurquoise,
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        child: Row(children: [
          const Icon(Icons.place_rounded, color: kTurquoise),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Position', style: Typo.carte.copyWith(fontSize: 15)),
              Text(p.texte, key: const ValueKey('position-texte'), style: Typo.discret.copyWith(fontSize: 12.5)),
            ]),
          ),
          FilledButton.icon(
            key: const ValueKey('ouvrir-waze'),
            onPressed: () => ouvrirLien(p.lienWaze),
            icon: const Icon(Icons.navigation_rounded, size: 18),
            label: const Text('Waze'),
          ),
          IconButton(
            key: const ValueKey('options-position'),
            tooltip: 'Autres options',
            onPressed: () => _options(context),
            icon: const Icon(Icons.more_vert_rounded),
          ),
        ]),
      ),
    );
  }
}
