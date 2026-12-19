// HydroPocket — données et sauvegardes : copies automatiques, intégrité, export chiffré, restauration, corbeille.

import 'dart:convert';

import 'package:flutter/material.dart';

import '../donnees/chiffrement.dart';
import '../donnees/coffre.dart';
import '../donnees/migration.dart' show kSchemaActuel;
import '../donnees/modele.dart';
import '../plateforme/fichiers.dart';
import '../plateforme/mesures.dart';
import '../theme.dart';

String _dateHeure(DateTime d) => '${dateCourte(d)} à ${d.hour.toString().padLeft(2, '0')}h${d.minute.toString().padLeft(2, '0')}';

String _taille(int octets) =>
    octets < 1024 ? '$octets o' : (octets < 1048576 ? '${(octets / 1024).toStringAsFixed(1)} Ko' : '${(octets / 1048576).toStringAsFixed(2)} Mo');

class DonneesPage extends StatefulWidget {
  const DonneesPage({super.key});

  @override
  State<DonneesPage> createState() => _DonneesPageState();
}

class _DonneesPageState extends State<DonneesPage> {
  bool _occupe = false;

  Coffre get c => Coffre.instance;

  // ---------------------------------------------------------------- export

  Future<void> _exporter() async {
    final mdp = await saisir(context, 'Mot de passe de la sauvegarde',
        aide: '8 caractères minimum', secret: true, valider: 'Continuer');
    if (mdp == null || !mounted) return;
    if (mdp.length < 8) {
      annoncer(context, 'Choisis au moins 8 caractères.');
      return;
    }
    final mdp2 = await saisir(context, 'Confirme le mot de passe', secret: true, valider: 'Chiffrer');
    if (mdp2 == null || !mounted) return;
    if (mdp2 != mdp) {
      annoncer(context, 'Les deux mots de passe sont différents.');
      return;
    }
    setState(() => _occupe = true);
    String enveloppe;
    try {
      enveloppe = await chiffrer(c.exportClair(), mdp);
    } catch (e) {
      if (mounted) annoncer(context, 'Chiffrement impossible : $e');
      return;
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
    if (!mounted) return;
    final now = DateTime.now();
    final nom = 'HydroPocket-sauvegarde-${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}.json';
    // Deuxième étape : l'enregistrement doit partir directement d'un appui (exigence de Safari).
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Pictogramme(Icons.lock_rounded, couleur: kVert),
              SizedBox(width: 14),
              Expanded(child: Text('Sauvegarde chiffrée prête', style: Typo.titre)),
            ]),
            const SizedBox(height: 14),
            const Text(
              'Enregistre-la hors du téléphone : « Enregistrer dans Fichiers » (iCloud Drive), ou envoie-la-toi par e-mail.\n\n'
              'Sans le mot de passe, le fichier est illisible, et personne ne peut le retrouver à ta place : note-le dans un endroit sûr.',
              style: Typo.corps,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.ios_share_rounded),
                label: const Text('Enregistrer le fichier'),
                onPressed: () async {
                  final r = await enregistrerFichier(nom, enveloppe);
                  if (!ctx.mounted) return;
                  if (r == ResultatPartage.enregistre) {
                    await c.noterExport();
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) annoncer(context, 'Sauvegarde exportée');
                  } else if (r == ResultatPartage.impossible) {
                    annoncer(ctx, 'Enregistrement impossible sur cet appareil.');
                  }
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- restauration

  Future<void> _restaurerFichier({String? texte}) async {
    texte ??= await choisirFichier();
    if (texte == null || !mounted) return;
    try {
      var clair = texte;
      if (estChiffre(texte)) {
        final mdp = await saisir(context, 'Mot de passe de la sauvegarde', secret: true, valider: 'Déchiffrer');
        if (mdp == null || !mounted) return;
        setState(() => _occupe = true);
        try {
          clair = await dechiffrer(texte, mdp);
        } finally {
          if (mounted) setState(() => _occupe = false);
        }
      }
      final nouvelles = c.lireExport(clair);
      if (!mounted) return;
      final ok = await confirmer(
        context,
        'Contenu de la sauvegarde : ${nouvelles.amenagements.length} aménagement(s), ${nouvelles.nbTaches} tâche(s), '
        '${nouvelles.nbNotes} note(s).\n\nIl remplacera le contenu actuel. Une copie de l\u2019état actuel est faite avant.',
        titre: 'Restaurer ?',
        action: 'Restaurer',
      );
      if (!ok) return;
      await c.remplacerPar(nouvelles, 'fichier');
      if (mounted) annoncer(context, 'Sauvegarde restaurée');
    } on MotDePasseIncorrect catch (e) {
      if (mounted) annoncer(context, '$e');
    } catch (e) {
      if (mounted) annoncer(context, 'Restauration impossible : $e');
    }
  }

  /// Ajoute des repères (cotes, débits réservés, codeurs…) sans rien remplacer.
  Future<void> _importerReperes() async {
    var texte = await choisirFichier();
    if (texte == null || !mounted) return;
    try {
      if (estChiffre(texte)) {
        final mdp = await saisir(context, 'Mot de passe du fichier', secret: true, valider: 'Déchiffrer');
        if (mdp == null || !mounted) return;
        texte = await dechiffrer(texte, mdp);
      }
      final j = jsonDecode(texte) as Map<String, dynamic>;
      final essai = Donnees.fromJson(c.donnees.toJson());
      final apercu = importerReperes(essai, j);
      if (!mounted) return;
      final ok = await confirmer(
        context,
        '${apercu.reperesAjoutes} repère(s) à ajouter, ${apercu.amenagementsCrees} aménagement(s) à créer'
        '${apercu.doublons > 0 ? ', ${apercu.doublons} déjà présent(s) ignoré(s)' : ''}.\n\nRien n\u2019est remplacé ni supprimé. '
        'Une copie de l\u2019état actuel est faite avant.',
        titre: 'Importer ?',
        action: 'Importer',
      );
      if (!ok) return;
      await c.creerSauvegarde('Avant import de repères');
      late ({int amenagementsCrees, int reperesAjoutes, int doublons}) r;
      await c.modifier(() => r = importerReperes(c.donnees, j));
      if (mounted) annoncer(context, '${r.reperesAjoutes} repère(s) importé(s)');
    } on MotDePasseIncorrect catch (e) {
      if (mounted) annoncer(context, '$e');
    } catch (e) {
      if (mounted) annoncer(context, 'Import impossible : $e');
    }
  }

  Future<void> _collerTexte() async {
    final t = await saisir(context, 'Coller une sauvegarde', long: true, aide: 'Texte d\u2019une ancienne sauvegarde copiée');
    if (t == null || t.isEmpty) return;
    await _restaurerFichier(texte: t);
  }

  Future<void> _optionsCopie(InfoSauvegarde s, Integrite etat) async {
    final ok = await confirmer(
      context,
      '${s.raison}\n${_dateHeure(s.date)} · ${s.resume}\n\nLe contenu actuel sera remplacé. Une copie de l\u2019état actuel est faite avant.',
      titre: 'Revenir à cette copie ?',
      action: 'Restaurer',
    );
    if (!ok || !mounted) return;
    try {
      await c.restaurer(s);
      if (mounted) annoncer(context, 'Copie restaurée');
    } catch (e) {
      if (mounted) annoncer(context, '$e');
    }
  }

  void _verifierTout() {
    final l = c.sauvegardes();
    final ko = l.where((s) => c.verifier(s) != Integrite.intacte).length;
    annoncer(context, ko == 0 ? '${l.length} copie(s) vérifiée(s) : toutes intactes.' : '$ko copie(s) sur ${l.length} altérée(s).');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final d = c.donnees;
        final copies = c.sauvegardes();
        final derniere = d.reglages.derniereExport;
        return Scaffold(
          appBar: AppBar(),
          body: Stack(children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 60),
              children: [
                const TitreEcran('Données', surtitre: 'Sauvegardes et sécurité'),
                Bloc(
                  child: Row(children: [
                    const Pictogramme(Icons.phone_iphone_rounded),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Sur ce téléphone uniquement', style: Typo.carte),
                        const SizedBox(height: 2),
                        Text(
                          '${d.amenagements.length} aménagement(s) · ${d.nbTaches} tâche(s) · ${d.nbNotes} note(s) · ${_taille(c.tailleOctets)}',
                          style: Typo.discret,
                        ),
                      ]),
                    ),
                  ]),
                ),
                const TitreSection('Sauvegarde externe'),
                Bloc(
                  accent: c.exportConseille ? kAmbre : kVert,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Pictogramme(Icons.lock_rounded, couleur: c.exportConseille ? kAmbre : kVert),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Export chiffré', style: Typo.carte),
                          Text(derniere == null ? 'Jamais fait' : 'Dernier export : ${_dateHeure(derniere)}',
                              style: Typo.discret.copyWith(color: c.exportConseille ? kAmbre : kGris)),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 12),
                    const Text(
                      'Les copies ci-dessous restent dans le téléphone : elles ne protègent pas d\u2019une perte ou d\u2019une panne. '
                      'Un export chiffré par mois, rangé dans iCloud Drive ou envoyé par e-mail, te met à l\u2019abri.',
                      style: Typo.discret,
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _occupe ? null : _exporter,
                        icon: const Icon(Icons.lock_outline_rounded),
                        label: const Text('Exporter une sauvegarde chiffrée'),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(children: [
                      TextButton.icon(
                        onPressed: _occupe ? null : () => _restaurerFichier(),
                        icon: const Icon(Icons.file_open_outlined, size: 19),
                        label: const Text('Restaurer un fichier'),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _occupe ? null : _collerTexte,
                        child: const Text('Coller un texte', style: TextStyle(color: kGris)),
                      ),
                    ]),
                    TextButton.icon(
                      onPressed: _occupe ? null : _importerReperes,
                      icon: const Icon(Icons.playlist_add_rounded, size: 19),
                      label: const Text('Importer des repères d\u2019aménagements'),
                    ),
                  ]),
                ),
                TitreSection('Copies dans le téléphone · ${copies.length}', action: 'Vérifier', onAction: _verifierTout),
                if (copies.isEmpty)
                  const Text('Une copie est faite automatiquement chaque jour d\u2019utilisation, et avant chaque mise à jour.',
                      style: Typo.discret),
                for (final s in copies)
                  Builder(builder: (context) {
                    final etat = c.verifier(s);
                    final ok = etat == Integrite.intacte;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Carte(
                        padding: const EdgeInsets.all(14),
                        onTap: ok ? () => _optionsCopie(s, etat) : null,
                        child: Row(children: [
                          Icon(s.type == 'auto' ? Icons.schedule_rounded : Icons.flag_rounded,
                              color: s.type == 'auto' ? kGris : kBleu, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(s.raison, style: Typo.carte.copyWith(fontSize: 14.5)),
                              Text('${_dateHeure(s.date)} · ${s.resume}', style: Typo.discret.copyWith(fontSize: 12.5)),
                            ]),
                          ),
                          const SizedBox(width: 8),
                          Pastille(ok ? 'Intacte' : (etat == Integrite.absente ? 'Absente' : 'Altérée'),
                              couleur: ok ? kVert : kRouge, icone: ok ? Icons.verified_rounded : Icons.error_outline_rounded),
                        ]),
                      ),
                    );
                  }),
                const TitreSection('Encyclopédie'),
                Bloc(
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: d.reglages.afficherDev,
                    onChanged: (v) => Coffre.instance.modifier(() => d.reglages.afficherDev = v),
                    title: const Text('Afficher les fiches en développement', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    subtitle: const Text('Elles restent signalées par un bandeau tant que leurs affirmations ne sont pas toutes vérifiées.', style: Typo.discret),
                  ),
                ),
                const TitreSection('Performances'),
                const _Performances(),
                const TitreSection('Protection'),
                Carte(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CorbeillePage())),
                  child: Row(children: [
                    const Pictogramme(Icons.delete_outline_rounded, couleur: kGris),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Corbeille', style: Typo.carte),
                        Text('${d.corbeille.length} élément(s) · récupérables pendant $kJoursCorbeille jours', style: Typo.discret),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: kGrisFonce),
                  ]),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Ne stocke ici que des informations dont la conservation sur un appareil personnel est autorisée.',
                  style: TextStyle(color: kGrisFonce, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 6),
                const Text('Version $kVersionAppli · format de données $kSchemaActuel', style: TextStyle(color: kGrisFonce, fontSize: 12.5)),
              ],
            ),
            if (_occupe)
              const ColoredBox(
                color: Color(0x99050C16),
                child: Center(child: CircularProgressIndicator()),
              ),
          ]),
        );
      },
    );
  }
}

class CorbeillePage extends StatelessWidget {
  const CorbeillePage({super.key});

  static const _libelles = {
    'amenagement': ('Aménagement', Icons.water_rounded),
    'tache': ('Fiche', Icons.task_alt_rounded),
    'rubrique': ('Rubrique', Icons.view_agenda_outlined),
    'element': ('Élément', Icons.short_text_rounded),
    'modele': ('Modèle', Icons.description_outlined),
    'note': ('Note', Icons.edit_note_rounded),
    'noteRapide': ('Note rapide', Icons.inbox_rounded),
  };

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Scaffold(
        appBar: AppBar(),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
          children: [
            const TitreEcran('Corbeille', surtitre: 'Récupérable $kJoursCorbeille jours'),
            if (c.donnees.corbeille.isEmpty)
              const EcranVide(
                icone: Icons.delete_outline_rounded,
                couleur: kGris,
                titre: 'Corbeille vide',
                texte: 'Ce que tu supprimes arrive ici et peut être récupéré pendant 30 jours.',
              ),
            for (final ElementCorbeille e in c.donnees.corbeille)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Bloc(
                  padding: const EdgeInsets.fromLTRB(14, 12, 6, 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(_libelles[e.type]?.$2 ?? Icons.description_outlined, color: kGris, size: 18),
                      const SizedBox(width: 8),
                      Text('${_libelles[e.type]?.$1 ?? e.type} · supprimé le ${dateCourte(e.supprimeLe)}',
                          style: Typo.discret.copyWith(fontSize: 12.5)),
                    ]),
                    const SizedBox(height: 6),
                    Text(e.libelle, maxLines: 3, overflow: TextOverflow.ellipsis, style: Typo.corps),
                    Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      TextButton(
                        onPressed: () async {
                          if (await confirmer(context, 'Supprimer définitivement ? Ce ne sera plus récupérable.',
                              action: 'Supprimer définitivement')) {
                            await c.supprimerDefinitivement(e);
                          }
                        },
                        child: const Text('Supprimer', style: TextStyle(color: kRouge)),
                      ),
                      FilledButton.tonal(
                        onPressed: () async {
                          await c.recuperer(e);
                          if (context.mounted) annoncer(context, 'Élément récupéré');
                        },
                        child: const Text('Récupérer'),
                      ),
                    ]),
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Performances extends StatefulWidget {
  const _Performances();

  @override
  State<_Performances> createState() => _PerformancesState();
}

class _PerformancesState extends State<_Performances> {
  late final Future<Map<String, dynamic>?> _poids = lirePoids();

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    final m = c.mesures().where((x) => x['v'] == kVersionAppli).toList();
    final durees = m.map((x) => (x['ms'] as num).toInt()).toList()..sort();
    final mediane = durees.isEmpty ? null : durees[durees.length ~/ 2];
    final memoire = memoireJsOctets();
    final cache = PaintingBinding.instance.imageCache.currentSizeBytes;

    Widget ligne(String libelle, String valeur, {String? detail}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(libelle, style: Typo.corps.copyWith(fontSize: 14.5)),
                if (detail != null) Text(detail, style: Typo.discret.copyWith(fontSize: 12)),
              ]),
            ),
            Text(valeur, style: Typo.chiffre.copyWith(fontSize: 14.5, color: kTurquoise)),
          ]),
        );

    return Bloc(
      child: FutureBuilder<Map<String, dynamic>?>(
        future: _poids,
        builder: (context, snap) {
          final p = snap.data;
          return Column(children: [
            ligne('Démarrage', mediane == null ? '—' : '${(mediane / 1000).toStringAsFixed(2).replaceAll('.', ',')} s',
                detail: durees.isEmpty
                    ? 'Mesuré à chaque ouverture'
                    : 'Médiane de ${durees.length} ouverture(s) en $kVersionAppli · dernière ${(m.last['ms'] as num) ~/ 1} ms'),
            ligne('Mémoire JavaScript', memoire == null ? 'non fournie' : _taille(memoire),
                detail: memoire == null ? 'Safari ne donne pas cette mesure' : null),
            ligne('Images en mémoire', _taille(cache), detail: 'Plafond : 32 Mo'),
            ligne('Données personnelles', _taille(c.tailleOctets)),
            if (p != null) ...[
              ligne('Code de l\u2019appli', _taille((p['main_js'] as num).toInt()),
                  detail: 'Compressé pour le transfert : ${_taille((p['main_js_gzip'] as num).toInt())}'),
              ligne('Appli hors ligne (sans moteur graphique)', _taille((p['appli'] as num).toInt())),
              ligne('Moteur graphique chargé', _taille((p['moteur'] as num).toInt()), detail: 'Mis en cache au premier usage'),
              if (p['version'] != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Compilation ${p['version']} du ${'${p['date']}'.split('T').first}',
                      style: const TextStyle(color: kGrisFonce, fontSize: 12)),
                ),
            ] else
              ligne('Poids de la version', '—', detail: 'Disponible sur la version publiée'),
          ]);
        },
      ),
    );
  }
}
