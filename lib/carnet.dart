// HydroPocket — carnet de terrain : aménagements › tâches › matériel, à penser, déroulé, notes.
// Les données restent dans l'appareil (stockage local du navigateur ou de l'appli).

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';

String _id() => DateTime.now().microsecondsSinceEpoch.toString();

String dateCourte(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

// ------------------------------------------------------------------ modèle

class Item {
  Item(this.texte, {this.coche = false});
  String texte;
  bool coche;
  Map<String, dynamic> toJson() => {'t': texte, 'c': coche};
  static Item fromJson(Map<String, dynamic> j) => Item(j['t'] as String, coche: (j['c'] as bool?) ?? false);
}

class Note {
  Note(this.date, this.texte);
  DateTime date;
  String texte;
  Map<String, dynamic> toJson() => {'d': date.toIso8601String(), 't': texte};
  static Note fromJson(Map<String, dynamic> j) => Note(DateTime.parse(j['d'] as String), j['t'] as String);
}

class Tache {
  Tache(this.id, this.nom);
  final String id;
  String nom;
  final List<Item> materiel = [];
  final List<Item> aPenser = [];
  final List<Item> deroule = [];
  final List<Note> notes = [];
  DateTime? derniere;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nom': nom,
        'materiel': materiel.map((e) => e.toJson()).toList(),
        'aPenser': aPenser.map((e) => e.toJson()).toList(),
        'deroule': deroule.map((e) => e.toJson()).toList(),
        'notes': notes.map((e) => e.toJson()).toList(),
        'derniere': derniere?.toIso8601String(),
      };

  static Tache fromJson(Map<String, dynamic> j) {
    final t = Tache(j['id'] as String, j['nom'] as String);
    List<Item> lire(String k) =>
        ((j[k] as List?) ?? []).map((e) => Item.fromJson(e as Map<String, dynamic>)).toList();
    t.materiel.addAll(lire('materiel'));
    t.aPenser.addAll(lire('aPenser'));
    t.deroule.addAll(lire('deroule'));
    t.notes.addAll(((j['notes'] as List?) ?? []).map((e) => Note.fromJson(e as Map<String, dynamic>)));
    final d = j['derniere'] as String?;
    t.derniere = d == null ? null : DateTime.parse(d);
    return t;
  }
}

class Amenagement {
  Amenagement(this.id, this.nom);
  final String id;
  String nom;
  final List<Tache> taches = [];

  Map<String, dynamic> toJson() => {'id': id, 'nom': nom, 'taches': taches.map((t) => t.toJson()).toList()};

  static Amenagement fromJson(Map<String, dynamic> j) {
    final a = Amenagement(j['id'] as String, j['nom'] as String);
    a.taches.addAll(((j['taches'] as List?) ?? []).map((t) => Tache.fromJson(t as Map<String, dynamic>)));
    return a;
  }
}

/// Le carnet entier, enregistré à chaque modification.
class Carnet extends ChangeNotifier {
  Carnet._();
  static final Carnet instance = Carnet._();
  static const _cle = 'hydropocket_carnet_v1';

  final List<Amenagement> amenagements = [];
  bool charge = false;

  Future<void> charger() async {
    final prefs = await SharedPreferences.getInstance();
    final brut = prefs.getString(_cle);
    amenagements.clear();
    if (brut != null) {
      final j = jsonDecode(brut) as Map<String, dynamic>;
      amenagements.addAll(((j['amenagements'] as List?) ?? []).map((a) => Amenagement.fromJson(a as Map<String, dynamic>)));
    }
    charge = true;
    notifyListeners();
  }

  String exporter() => const JsonEncoder.withIndent(' ').convert({
        'format': 'hydropocket-carnet',
        'version': 1,
        'exporte_le': DateTime.now().toIso8601String(),
        'amenagements': amenagements.map((a) => a.toJson()).toList(),
      });

  Future<void> importer(String texte) async {
    final j = jsonDecode(texte) as Map<String, dynamic>;
    if (j['format'] != 'hydropocket-carnet') throw const FormatException('Ce texte n\u2019est pas une sauvegarde HydroPocket.');
    final liste = ((j['amenagements'] as List?) ?? []).map((a) => Amenagement.fromJson(a as Map<String, dynamic>)).toList();
    amenagements
      ..clear()
      ..addAll(liste);
    await enregistrer();
  }

  Future<void> enregistrer() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cle, jsonEncode({'amenagements': amenagements.map((a) => a.toJson()).toList()}));
    notifyListeners();
  }

  Future<void> modifier(void Function() action) async {
    action();
    await enregistrer();
  }
}

const kModelesTaches = [
  'Auscultation',
  'Ronde',
  'Relevés',
  'Essais périodiques',
  'Consignation',
  'Visite d\u2019installation',
  'Astreinte',
];

// ------------------------------------------------------------------ accueil du carnet

class CarnetPage extends StatefulWidget {
  const CarnetPage({super.key});

  @override
  State<CarnetPage> createState() => _CarnetPageState();
}

class _CarnetPageState extends State<CarnetPage> {
  final _carnet = Carnet.instance;
  String _recherche = '';

  @override
  void initState() {
    super.initState();
    if (!_carnet.charge) _carnet.charger();
  }

  Future<void> _ajouterAmenagement() async {
    final nom = await saisir(context, 'Nouvel aménagement', aide: 'Ex. : Les Combes');
    if (nom == null || nom.isEmpty) return;
    await _carnet.modifier(() => _carnet.amenagements.add(Amenagement(_id(), nom)));
  }

  Future<void> _menu(String choix) async {
    if (choix == 'exporter') {
      await Clipboard.setData(ClipboardData(text: _carnet.exporter()));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Sauvegarde copiée. Colle-la dans une note ou un e-mail pour la conserver.')));
    } else if (choix == 'importer') {
      final texte = await saisir(context, 'Restaurer une sauvegarde', long: true, aide: 'Colle ici le texte sauvegardé');
      if (texte == null || texte.isEmpty || !mounted) return;
      final ok = await confirmer(context, 'Remplacer tout le carnet actuel par cette sauvegarde ?');
      if (!ok) return;
      try {
        await _carnet.importer(texte);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Carnet restauré.')));
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Restauration impossible : $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _carnet,
      builder: (context, _) {
        final q = _recherche.trim().toLowerCase();
        return Scaffold(
          appBar: AppBar(
            title: const Text('Carnet', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
            actions: [
              PopupMenuButton<String>(
                onSelected: _menu,
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'exporter', child: Text('Sauvegarder (copier)')),
                  PopupMenuItem(value: 'importer', child: Text('Restaurer une sauvegarde')),
                ],
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _ajouterAmenagement,
            icon: const Icon(Icons.add),
            label: const Text('Aménagement'),
          ),
          body: !_carnet.charge
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                  children: [
                    TextField(
                      onChanged: (v) => setState(() => _recherche = v),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Rechercher dans tout le carnet',
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (q.isNotEmpty) ..._resultats(q) else ..._liste(),
                  ],
                ),
        );
      },
    );
  }

  List<Widget> _liste() {
    if (_carnet.amenagements.isEmpty) {
      return [
        const Bloc(
          child: Text(
            'Commence par ajouter un aménagement avec le bouton en bas, puis les tâches que tu y réalises.',
            style: TextStyle(color: kGris, fontSize: 15, height: 1.4),
          ),
        ),
      ];
    }
    return [
      for (final a in _carnet.amenagements)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AmenagementPage(a))),
            child: Bloc(
              child: Row(children: [
                const Icon(Icons.water, color: kTurquoise),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(a.nom, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kTexte)),
                ),
                Text('${a.taches.length} tâche${a.taches.length > 1 ? 's' : ''}', style: const TextStyle(color: kGris)),
                const Icon(Icons.chevron_right, color: kGris),
              ]),
            ),
          ),
        ),
    ];
  }

  List<Widget> _resultats(String q) {
    final res = <Widget>[];
    for (final a in _carnet.amenagements) {
      for (final t in a.taches) {
        final morceaux = <String>[
          t.nom,
          ...t.materiel.map((e) => e.texte),
          ...t.aPenser.map((e) => e.texte),
          ...t.deroule.map((e) => e.texte),
          ...t.notes.map((n) => n.texte),
        ];
        final trouve = a.nom.toLowerCase().contains(q)
            ? t.nom
            : morceaux.firstWhere((m) => m.toLowerCase().contains(q), orElse: () => '');
        if (trouve.isEmpty) continue;
        res.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TachePage(a, t))),
            child: Bloc(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${a.nom} › ${t.nom}',
                    style: const TextStyle(color: kTurquoise, fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 4),
                Text(trouve, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kTexte)),
              ]),
            ),
          ),
        ));
      }
    }
    if (res.isEmpty) {
      res.add(const Text('Aucun résultat.', style: TextStyle(color: kGris)));
    }
    return res;
  }
}

// ------------------------------------------------------------------ un aménagement

class AmenagementPage extends StatelessWidget {
  const AmenagementPage(this.amenagement, {super.key});
  final Amenagement amenagement;

  Future<void> _ajouterTache(BuildContext context) async {
    final nom = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: kCarte,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text('Nouvelle tâche', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          for (final m in kModelesTaches)
            ListTile(title: Text(m), onTap: () => Navigator.pop(ctx, m)),
          ListTile(
            leading: const Icon(Icons.edit, color: kTurquoise),
            title: const Text('Autre…'),
            onTap: () async {
              final n = await saisir(ctx, 'Nom de la tâche');
              if (ctx.mounted) Navigator.pop(ctx, n);
            },
          ),
        ]),
      ),
    );
    if (nom == null || nom.isEmpty) return;
    await Carnet.instance.modifier(() => amenagement.taches.add(Tache(_id(), nom)));
  }

  Future<void> _menu(BuildContext context, String choix) async {
    final carnet = Carnet.instance;
    if (choix == 'renommer') {
      final n = await saisir(context, 'Renommer l\u2019aménagement', initial: amenagement.nom);
      if (n != null && n.isNotEmpty) await carnet.modifier(() => amenagement.nom = n);
    } else if (choix == 'supprimer') {
      if (await confirmer(context, 'Supprimer « ${amenagement.nom} » et toutes ses tâches ?')) {
        await carnet.modifier(() => carnet.amenagements.remove(amenagement));
        if (context.mounted) Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Carnet.instance,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(amenagement.nom, style: const TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            PopupMenuButton<String>(
              onSelected: (c) => _menu(context, c),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'renommer', child: Text('Renommer')),
                PopupMenuItem(value: 'supprimer', child: Text('Supprimer')),
              ],
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _ajouterTache(context),
          icon: const Icon(Icons.add),
          label: const Text('Tâche'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            if (amenagement.taches.isEmpty)
              const Bloc(
                child: Text('Ajoute les tâches que tu réalises ici : auscultation, rondes, essais…',
                    style: TextStyle(color: kGris, fontSize: 15, height: 1.4)),
              ),
            for (final t in amenagement.taches)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TachePage(amenagement, t))),
                  child: Bloc(
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(t.nom,
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kTexte)),
                          const SizedBox(height: 4),
                          Text(
                            '${t.materiel.length} matériel · ${t.aPenser.length} à penser · ${t.notes.length} note${t.notes.length > 1 ? 's' : ''}'
                            '${t.derniere != null ? ' · faite le ${dateCourte(t.derniere!)}' : ''}',
                            style: const TextStyle(color: kGris, fontSize: 13),
                          ),
                        ]),
                      ),
                      const Icon(Icons.chevron_right, color: kGris),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ une tâche

class TachePage extends StatelessWidget {
  const TachePage(this.amenagement, this.tache, {super.key});
  final Amenagement amenagement;
  final Tache tache;

  Future<void> _menu(BuildContext context, String choix) async {
    final carnet = Carnet.instance;
    if (choix == 'renommer') {
      final n = await saisir(context, 'Renommer la tâche', initial: tache.nom);
      if (n != null && n.isNotEmpty) await carnet.modifier(() => tache.nom = n);
    } else if (choix == 'faite') {
      await carnet.modifier(() => tache.derniere = DateTime.now());
    } else if (choix == 'supprimer') {
      if (await confirmer(context, 'Supprimer la tâche « ${tache.nom} » ?')) {
        await carnet.modifier(() => amenagement.taches.remove(tache));
        if (context.mounted) Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final carnet = Carnet.instance;
    return AnimatedBuilder(
      animation: carnet,
      builder: (context, _) {
        final coches = tache.materiel.where((e) => e.coche).length;
        return Scaffold(
          appBar: AppBar(
            title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tache.nom, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(amenagement.nom, style: const TextStyle(fontSize: 13, color: kGris)),
            ]),
            actions: [
              PopupMenuButton<String>(
                onSelected: (c) => _menu(context, c),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'faite', child: Text('Marquer faite aujourd\u2019hui')),
                  PopupMenuItem(value: 'renommer', child: Text('Renommer')),
                  PopupMenuItem(value: 'supprimer', child: Text('Supprimer')),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              if (tache.derniere != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text('Dernière fois : ${dateCourte(tache.derniere!)}', style: const TextStyle(color: kGris)),
                ),
              _Section(
                titre: 'Matériel à prendre',
                icone: Icons.backpack_outlined,
                sousTitre: tache.materiel.isEmpty ? null : '$coches / ${tache.materiel.length} prêt',
                elements: tache.materiel,
                cases: true,
                actionTitre: tache.materiel.any((e) => e.coche)
                    ? TextButton(
                        onPressed: () => carnet.modifier(() {
                          for (final e in tache.materiel) {
                            e.coche = false;
                          }
                        }),
                        child: const Text('Tout décocher'),
                      )
                    : null,
                aide: 'Ex. : sonde piézométrique, lampe frontale',
              ),
              const SizedBox(height: 12),
              _Section(
                titre: 'À penser',
                icone: Icons.lightbulb_outline,
                elements: tache.aPenser,
                aide: 'Ex. : prévenir le chef de quart avant de descendre',
              ),
              const SizedBox(height: 12),
              _Section(
                titre: 'Déroulé',
                icone: Icons.format_list_numbered,
                elements: tache.deroule,
                numerote: true,
                aide: 'Une étape, dans l\u2019ordre',
              ),
              const SizedBox(height: 12),
              _Notes(tache),
            ],
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.titre,
    required this.icone,
    required this.elements,
    this.cases = false,
    this.numerote = false,
    this.sousTitre,
    this.actionTitre,
    this.aide,
  });

  final String titre;
  final IconData icone;
  final List<Item> elements;
  final bool cases;
  final bool numerote;
  final String? sousTitre;
  final Widget? actionTitre;
  final String? aide;

  @override
  Widget build(BuildContext context) {
    final carnet = Carnet.instance;
    return Bloc(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icone, color: kTurquoise, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titre, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kTexte)),
              if (sousTitre != null) Text(sousTitre!, style: const TextStyle(fontSize: 12, color: kGris)),
            ]),
          ),
          if (actionTitre != null) actionTitre!,
        ]),
        const SizedBox(height: 4),
        for (var i = 0; i < elements.length; i++)
          _Ligne(
            element: elements[i],
            index: i,
            cases: cases,
            numerote: numerote,
            onModifier: () async {
              final t = await saisir(context, 'Modifier', initial: elements[i].texte);
              if (t != null && t.isNotEmpty) await carnet.modifier(() => elements[i].texte = t);
            },
            onSupprimer: () async {
              if (await confirmer(context, 'Supprimer « ${elements[i].texte} » ?')) {
                await carnet.modifier(() => elements.removeAt(i));
              }
            },
            onCocher: (v) => carnet.modifier(() => elements[i].coche = v),
          ),
        TextButton.icon(
          onPressed: () async {
            final t = await saisir(context, 'Ajouter — $titre', aide: aide);
            if (t != null && t.isNotEmpty) await carnet.modifier(() => elements.add(Item(t)));
          },
          icon: const Icon(Icons.add, size: 20),
          label: const Text('Ajouter'),
        ),
      ]),
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne({
    required this.element,
    required this.index,
    required this.cases,
    required this.numerote,
    required this.onModifier,
    required this.onSupprimer,
    required this.onCocher,
  });

  final Item element;
  final int index;
  final bool cases;
  final bool numerote;
  final VoidCallback onModifier;
  final VoidCallback onSupprimer;
  final ValueChanged<bool> onCocher;

  @override
  Widget build(BuildContext context) {
    final Widget debut = cases
        ? Checkbox(value: element.coche, onChanged: (v) => onCocher(v ?? false))
        : SizedBox(
            width: 40,
            child: Center(
              child: Text(numerote ? '${index + 1}.' : '•',
                  style: const TextStyle(color: kTurquoise, fontWeight: FontWeight.w800, fontSize: 15)),
            ),
          );
    return InkWell(
      onTap: cases ? () => onCocher(!element.coche) : onModifier,
      onLongPress: onModifier,
      child: Row(children: [
        debut,
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              element.texte,
              style: TextStyle(
                fontSize: 15,
                height: 1.35,
                color: element.coche ? kGris : kTexte,
                decoration: element.coche ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Supprimer',
          onPressed: onSupprimer,
          icon: const Icon(Icons.close, size: 18, color: kGris),
        ),
      ]),
    );
  }
}

class _Notes extends StatelessWidget {
  const _Notes(this.tache);
  final Tache tache;

  @override
  Widget build(BuildContext context) {
    final carnet = Carnet.instance;
    final notes = [...tache.notes]..sort((a, b) => b.date.compareTo(a.date));
    return Bloc(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.school_outlined, color: kTurquoise, size: 22),
          SizedBox(width: 10),
          Text('Notes de formation', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kTexte)),
        ]),
        const SizedBox(height: 8),
        for (final n in notes)
          Padding(
            padding: const EdgeInsets.only(bottom: 10, right: 8),
            child: InkWell(
              onTap: () async {
                final t = await saisir(context, 'Modifier la note', initial: n.texte, long: true);
                if (t != null && t.isNotEmpty) await carnet.modifier(() => n.texte = t);
              },
              onLongPress: () async {
                if (await confirmer(context, 'Supprimer cette note ?')) {
                  await carnet.modifier(() => tache.notes.remove(n));
                }
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B1A2E),
                  borderRadius: BorderRadius.circular(12),
                  border: const Border(left: BorderSide(color: kAmbre, width: 3)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(dateCourte(n.date), style: const TextStyle(color: kAmbre, fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(n.texte, style: const TextStyle(color: kTexte, fontSize: 15, height: 1.4)),
                ]),
              ),
            ),
          ),
        TextButton.icon(
          onPressed: () async {
            final t = await saisir(context, 'Nouvelle note', long: true, aide: 'Ce que tu as appris, une astuce, une explication…');
            if (t != null && t.isNotEmpty) await carnet.modifier(() => tache.notes.add(Note(DateTime.now(), t)));
          },
          icon: const Icon(Icons.add, size: 20),
          label: const Text('Ajouter une note'),
        ),
      ]),
    );
  }
}
