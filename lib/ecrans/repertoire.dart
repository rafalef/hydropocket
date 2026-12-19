// Répertoire : collègues et contacts utiles, rattachés aux aménagements.
// Gardé sur le téléphone seulement (et dans les sauvegardes chiffrées).

import 'package:flutter/material.dart';

import '../donnees/coffre.dart';
import '../donnees/modele.dart';
import '../plateforme/liens.dart';
import '../theme.dart';

Future<void> appeler(Contact c) => ouvrirLien('tel:${c.numero}');
Future<void> envoyerSms(Contact c) => ouvrirLien('sms:${c.numero}');

/// Ligne d'un contact : nom, rôle, numéro, boutons appeler et SMS.
class LigneContact extends StatelessWidget {
  const LigneContact(this.c, {super.key, this.onTap});
  final Contact c;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Carte(
        padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
        onTap: onTap,
        child: Row(children: [
          const Pictogramme(Icons.person_rounded, taille: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c.nom.isEmpty ? 'Sans nom' : c.nom, style: Typo.carte.copyWith(fontSize: 15)),
              Text([if (c.role.isNotEmpty) c.role, c.telephone].join(' · '), style: Typo.discret.copyWith(fontSize: 12.5)),
            ]),
          ),
          if (c.numero.isNotEmpty) ...[
            IconButton(
              key: ValueKey('sms-${c.id}'),
              tooltip: 'SMS',
              onPressed: () => envoyerSms(c),
              icon: const Icon(Icons.sms_outlined, color: kTurquoise),
            ),
            IconButton(
              key: ValueKey('appeler-${c.id}'),
              tooltip: 'Appeler',
              onPressed: () => appeler(c),
              icon: const Icon(Icons.call_rounded, color: kVert),
            ),
          ],
        ]),
      ),
    );
  }
}

class RepertoirePage extends StatefulWidget {
  const RepertoirePage({super.key});
  @override
  State<RepertoirePage> createState() => _RepertoirePageState();
}

class _RepertoirePageState extends State<RepertoirePage> {
  String _filtre = '';

  @override
  Widget build(BuildContext context) {
    final c = Coffre.instance;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final d = c.donnees;
        final f = normaliser(_filtre.trim());
        final liste = [
          for (final x in d.contacts)
            if (f.isEmpty || normaliser('${x.nom} ${x.role} ${x.telephone} ${x.note} ${_nomsAmenagements(d, x)}').contains(f)) x,
        ]..sort((a, b) => normaliser(a.nom).compareTo(normaliser(b.nom)));
        return Scaffold(
          appBar: AppBar(),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'contact',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactPage())),
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: const Text('Contact'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
            children: [
              const TitreEcran('Répertoire', surtitre: 'Collègues et contacts utiles'),
              if (d.contacts.length > 6)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Nom, rôle, aménagement…'),
                    onChanged: (v) => setState(() => _filtre = v),
                  ),
                ),
              if (d.contacts.isEmpty)
                EcranVide(
                  icone: Icons.contact_phone_outlined,
                  titre: 'Aucun contact',
                  texte: 'Ajoute tes collègues avec leur rôle et les aménagements où tu les appelles. '
                      'Ils restent sur ce téléphone et dans tes sauvegardes.',
                  action: 'Ajouter un contact',
                  onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactPage())),
                ),
              for (final x in liste)
                LigneContact(x, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ContactPage(contact: x)))),
            ],
          ),
        );
      },
    );
  }

  static String _nomsAmenagements(Donnees d, Contact c) =>
      d.amenagements.where((a) => c.amenagements.contains(a.id)).map((a) => a.nom).join(' ');
}

/// Création ou modification d'un contact.
class ContactPage extends StatefulWidget {
  const ContactPage({super.key, this.contact, this.pour});
  final Contact? contact;

  /// Aménagement pré-coché quand on ajoute depuis sa page.
  final Amenagement? pour;
  @override
  State<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> {
  late final _nom = TextEditingController(text: widget.contact?.nom ?? '');
  late final _role = TextEditingController(text: widget.contact?.role ?? '');
  late final _tel = TextEditingController(text: widget.contact?.telephone ?? '');
  late final _note = TextEditingController(text: widget.contact?.note ?? '');
  late final Set<String> _am = {...?widget.contact?.amenagements, if (widget.pour != null) widget.pour!.id};

  Future<void> _enregistrer() async {
    if (_nom.text.trim().isEmpty && _tel.text.trim().isEmpty) {
      annoncer(context, 'Indique au moins un nom ou un numéro');
      return;
    }
    final co = Coffre.instance;
    await co.modifier(() {
      final c = widget.contact ?? (Contact(id: nouvelId())..also(co.donnees.contacts.add));
      c
        ..nom = _nom.text.trim()
        ..role = _role.text.trim()
        ..telephone = _tel.text.trim()
        ..note = _note.text.trim();
      c.amenagements
        ..clear()
        ..addAll(co.donnees.amenagements.where((a) => _am.contains(a.id)).map((a) => a.id));
    });
    if (mounted) Navigator.pop(context);
  }

  Future<void> _supprimer() async {
    final c = widget.contact!;
    final co = Coffre.instance;
    final i = co.donnees.contacts.indexOf(c);
    await co.modifier(() => co.donnees.contacts.remove(c));
    if (!mounted) return;
    Navigator.pop(context);
    annoncer(context, 'Contact supprimé', action: 'Annuler',
        onAction: () => co.modifier(() => co.donnees.contacts.insert(i.clamp(0, co.donnees.contacts.length), c)));
  }

  @override
  Widget build(BuildContext context) {
    final d = Coffre.instance.donnees;
    Widget champ(TextEditingController c, String libelle, {TextInputType? clavier, bool long = false, Key? key}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(
            key: key,
            controller: c,
            keyboardType: clavier,
            minLines: long ? 2 : 1,
            maxLines: long ? 5 : 1,
            textCapitalization: clavier == TextInputType.phone ? TextCapitalization.none : TextCapitalization.sentences,
            decoration: InputDecoration(labelText: libelle),
          ),
        );
    return Scaffold(
      appBar: AppBar(actions: [
        if (widget.contact != null)
          IconButton(tooltip: 'Supprimer', onPressed: _supprimer, icon: const Icon(Icons.delete_outline_rounded, color: kRouge)),
      ]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          TitreEcran(widget.contact == null ? 'Nouveau contact' : 'Contact'),
          champ(_nom, 'Nom', key: const ValueKey('contact-nom')),
          champ(_role, 'Rôle (ex. : astreinte, chef d\u2019équipe)', key: const ValueKey('contact-role')),
          champ(_tel, 'Téléphone', clavier: TextInputType.phone, key: const ValueKey('contact-tel')),
          champ(_note, 'Note', long: true, key: const ValueKey('contact-note')),
          if (d.amenagements.isNotEmpty) ...[
            const TitreSection('Aménagements'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final a in d.amenagements)
                FilterChip(
                  label: Text(a.nom),
                  selected: _am.contains(a.id),
                  onSelected: (v) => setState(() => v ? _am.add(a.id) : _am.remove(a.id)),
                ),
            ]),
          ],
          const SizedBox(height: 24),
          FilledButton(key: const ValueKey('contact-enregistrer'), onPressed: _enregistrer, child: const Text('Enregistrer')),
        ],
      ),
    );
  }
}

extension _Also<T> on T {
  T also(void Function(T) f) {
    f(this);
    return this;
  }
}

/// Contacts d'un aménagement, sur sa page.
class SectionContacts extends StatelessWidget {
  const SectionContacts(this.a, {super.key});
  final Amenagement a;

  Future<void> _ajouter(BuildContext context) async {
    final d = Coffre.instance.donnees;
    final autres = d.contacts.where((c) => !c.amenagements.contains(a.id)).toList()
      ..sort((x, y) => normaliser(x.nom).compareTo(normaliser(y.nom)));
    final choix = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: ListView(shrinkWrap: true, children: [
            ListTile(
              leading: const Icon(Icons.person_add_alt_1_rounded, color: kTurquoise),
              title: const Text('Nouveau contact'),
              onTap: () => Navigator.pop(ctx, 'nouveau'),
            ),
            for (final c in autres)
              ListTile(
                leading: const Icon(Icons.person_outline_rounded),
                title: Text(c.nom),
                subtitle: c.role.isEmpty ? null : Text(c.role),
                onTap: () => Navigator.pop(ctx, c),
              ),
          ]),
        ),
      ),
    );
    if (!context.mounted || choix == null) return;
    if (choix is Contact) {
      await Coffre.instance.modifier(() => choix.amenagements.add(a.id));
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => ContactPage(pour: a)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final liste = Coffre.instance.donnees.contactsDe(a);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TitreSection('Contacts · ${liste.length}', action: 'Ajouter', onAction: () => _ajouter(context)),
      if (liste.isEmpty) const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('Aucun contact rattaché.', style: Typo.discret)),
      for (final c in liste)
        LigneContact(c, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ContactPage(contact: c)))),
    ]);
  }
}
