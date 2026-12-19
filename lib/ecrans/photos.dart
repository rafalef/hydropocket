// Photos d'un aménagement : ajout depuis la photothèque ou l'appareil photo,
// vignettes, affichage plein écran, légende. Gardées sur le téléphone seulement.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../donnees/coffre.dart';
import '../donnees/modele.dart';
import '../plateforme/photos.dart';
import '../theme.dart';

final Map<String, Uint8List> _cache = {};

Future<Uint8List?> _octets(String id) async {
  final c = _cache[id];
  if (c != null) return c;
  final url = await lirePhoto(id);
  if (url == null) return null;
  final i = url.indexOf(',');
  final o = base64Decode(i >= 0 ? url.substring(i + 1) : url);
  if (_cache.length > 60) _cache.remove(_cache.keys.first);
  return _cache[id] = o;
}

/// Ajoute des photos à un aménagement, éventuellement liées à une fiche.
Future<int> ajouterPhotos(BuildContext context, Amenagement a, {Tache? tache}) async {
  final co = Coffre.instance;
  if (!co.donnees.reglages.photosAverties) {
    final ok = await confirmer(
      context,
      'Les photos restent sur ce téléphone, dans l\u2019appli. Ne garde que celles que tu es autorisé à conserver '
      'sur un appareil personnel. Elles ne sont pas incluses dans l\u2019export des données.',
      titre: 'Photos du site',
      action: 'J\u2019ai compris',
    );
    if (!ok) return 0;
    await co.modifier(() => co.donnees.reglages.photosAverties = true);
  }
  final images = await choisirPhotos();
  if (images.isEmpty) return 0;
  final nouvelles = <PhotoSite>[];
  for (final img in images) {
    final p = PhotoSite(id: nouvelId(), amenagement: a.id, date: DateTime.now(), tache: tache?.id);
    try {
      await enregistrerPhoto(p.id, img);
      nouvelles.add(p);
    } catch (_) {}
  }
  await co.modifier(() => co.donnees.photos.addAll(nouvelles));
  if (context.mounted) {
    annoncer(context, nouvelles.length == images.length ? '${nouvelles.length} photo(s) ajoutée(s)' : 'Certaines photos n\u2019ont pas pu être enregistrées (stockage plein ?)');
  }
  return nouvelles.length;
}

class Vignette extends StatelessWidget {
  const Vignette(this.p, {super.key, this.taille = 96});
  final PhotoSite p;
  final double taille;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PhotoPage(p))),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: taille,
          height: taille,
          child: FutureBuilder<Uint8List?>(
            future: _octets(p.id),
            initialData: _cache[p.id],
            builder: (_, s) => s.data == null
                ? Container(color: kCarte, child: const Icon(Icons.image_outlined, color: kGris))
                : Image.memory(s.data!, fit: BoxFit.cover, gaplessPlayback: true),
          ),
        ),
      ),
    );
  }
}

/// Bande de photos d'un aménagement, avec le bouton d'ajout.
class SectionPhotos extends StatelessWidget {
  const SectionPhotos(this.a, {super.key, this.tache, this.titre = 'Photos'});
  final Amenagement a;
  final Tache? tache;
  final String titre;

  @override
  Widget build(BuildContext context) {
    final toutes = Coffre.instance.donnees.photosDe(a);
    // Les photos de la fiche en cours d'abord.
    final liste = tache == null ? toutes : [...toutes.where((p) => p.tache == tache!.id), ...toutes.where((p) => p.tache != tache!.id)];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TitreSection('$titre · ${liste.length}', action: 'Ajouter', onAction: () => ajouterPhotos(context, a, tache: tache)),
      if (liste.isEmpty)
        const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('Aucune photo. Ajoute celles qui t\u2019aident à t\u2019y retrouver.', style: Typo.discret))
      else
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: liste.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => Vignette(liste[i], key: ValueKey('photo-${liste[i].id}')),
          ),
        ),
    ]);
  }
}

class PhotoPage extends StatelessWidget {
  const PhotoPage(this.p, {super.key});
  final PhotoSite p;

  Future<void> _legende(BuildContext context) async {
    final t = await saisir(context, 'Légende', initial: p.legende, long: true, valider: 'Enregistrer');
    if (t != null) await Coffre.instance.modifier(() => p.legende = t);
  }

  Future<void> _supprimer(BuildContext context) async {
    final ok = await confirmer(context, 'La photo sera effacée du téléphone. Cette action est définitive.', action: 'Supprimer');
    if (!ok) return;
    final co = Coffre.instance;
    await co.modifier(() => co.donnees.photos.remove(p));
    await supprimerPhoto(p.id);
    _cache.remove(p.id);
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Coffre.instance,
      builder: (context, _) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, actions: [
          IconButton(tooltip: 'Légende', onPressed: () => _legende(context), icon: const Icon(Icons.edit_outlined)),
          IconButton(tooltip: 'Supprimer', onPressed: () => _supprimer(context), icon: const Icon(Icons.delete_outline_rounded, color: kRouge)),
        ]),
        body: Column(children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 6,
              child: Center(
                child: FutureBuilder<Uint8List?>(
                  future: _octets(p.id),
                  initialData: _cache[p.id],
                  builder: (_, s) => s.data == null ? const CircularProgressIndicator() : Image.memory(s.data!, fit: BoxFit.contain),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Row(children: [
                Expanded(
                  child: Text(p.legende.isEmpty ? 'Sans légende' : p.legende, style: Typo.corps.copyWith(color: p.legende.isEmpty ? kGris : kTexte)),
                ),
                Text(dateCourte(p.date), style: Typo.discret),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
