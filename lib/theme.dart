// HydroPocket — identité visuelle « Synoptique » : couleurs, typographie, composants partagés.

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

// ------------------------------------------------------------------ couleurs

const kFond = Color(0xFF07111F); // nuit
const kFondHaut = Color(0xFF0A1729);
const kCarte = Color(0xFF0E1F35);
const kCarteHaute = Color(0xFF13294A);
const kBord = Color(0xFF1C3657);
const kBordDoux = Color(0xFF15294A);
const kTurquoise = Color(0xFF2DE2E6);
const kBleu = Color(0xFF3D8BFF); // bleu électrique
const kTexte = Color(0xFFE8F1FC);
const kGris = Color(0xFF8DA2BD);
const kGrisFonce = Color(0xFF5B7290);
const kEau = Color(0xCC5EEAD4);
const kAmbre = Color(0xFFF5B455); // notes personnelles
const kVert = Color(0xFF4ADE80);
const kRouge = Color(0xFFFF7A7A);
const kViolet = Color(0xFFA78BFA); // révision

// ------------------------------------------------------------------ typographie

class Typo {
  static const ecran = TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: kTexte, letterSpacing: -0.8, height: 1.1);
  static const titre = TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kTexte, letterSpacing: -0.3);
  static const carte = TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kTexte, letterSpacing: -0.1);
  static const corps = TextStyle(fontSize: 15, color: kTexte, height: 1.45);
  static const discret = TextStyle(fontSize: 13, color: kGris, height: 1.35);
  static const section =
      TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: kGris, letterSpacing: 1.4, height: 1.2);
  static const chiffre = TextStyle(fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()]);
}

ThemeData themeHydro() {
  final base = ThemeData(brightness: Brightness.dark, fontFamily: 'Manrope', useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: kFond,
    colorScheme: const ColorScheme.dark(
      primary: kTurquoise,
      onPrimary: Color(0xFF03222B),
      secondary: kBleu,
      surface: kCarte,
      onSurface: kTexte,
      error: kRouge,
    ),
    textTheme: base.textTheme.apply(bodyColor: kTexte, displayColor: kTexte),
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: kFond,
      surfaceTintColor: Colors.transparent,
      foregroundColor: kTexte,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: 'Manrope', fontSize: 18, fontWeight: FontWeight.w800, color: kTexte),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
    }),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kFondHaut,
      hintStyle: const TextStyle(color: kGrisFonce),
      labelStyle: const TextStyle(color: kGris),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kBord)),
      enabledBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kBord)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kTurquoise, width: 1.5)),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: const BorderSide(color: kGrisFonce, width: 1.6),
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? kTurquoise : Colors.transparent),
      checkColor: const WidgetStatePropertyAll(Color(0xFF03222B)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kTurquoise,
        foregroundColor: const Color(0xFF03222B),
        textStyle: const TextStyle(fontFamily: 'Manrope', fontWeight: FontWeight.w800, fontSize: 15),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: kTurquoise,
        textStyle: const TextStyle(fontFamily: 'Manrope', fontWeight: FontWeight.w700, fontSize: 14.5),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: kCarteHaute,
      contentTextStyle: const TextStyle(fontFamily: 'Manrope', color: kTexte, fontSize: 14.5, fontWeight: FontWeight.w600),
      actionTextColor: kTurquoise,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: kBord)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: kCarte,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: kBord)),
      titleTextStyle: Typo.titre,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: kCarte,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: kGrisFonce,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: kCarteHaute,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: kBord)),
      textStyle: const TextStyle(fontFamily: 'Manrope', color: kTexte, fontSize: 15, fontWeight: FontWeight.w600),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: kCarteHaute,
      selectedColor: kTurquoise.withValues(alpha: 0.18),
      checkmarkColor: kTurquoise,
      side: const BorderSide(color: kBord),
      labelStyle: const TextStyle(fontFamily: 'Manrope', color: kTexte, fontWeight: FontWeight.w600, fontSize: 13.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: kTurquoise,
      foregroundColor: const Color(0xFF03222B),
      elevation: 2,
      focusElevation: 2,
      hoverElevation: 3,
      highlightElevation: 4,
      extendedTextStyle: const TextStyle(fontFamily: 'Manrope', fontWeight: FontWeight.w800, fontSize: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    dividerTheme: const DividerThemeData(color: kBordDoux, space: 1, thickness: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: kTurquoise),
  );
}

// ------------------------------------------------------------------ composants

/// Carte arrondie standard de l'appli.
class Bloc extends StatelessWidget {
  const Bloc({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.accent});
  final Widget child;
  final EdgeInsets padding;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF102440), kCarte],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent?.withValues(alpha: 0.45) ?? kBordDoux),
      ),
      child: child,
    );
  }
}

/// Carte touchable avec léger enfoncement au doigt.
class Carte extends StatefulWidget {
  const Carte({super.key, required this.child, this.onTap, this.onLongPress, this.padding = const EdgeInsets.all(16), this.accent});
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsets padding;
  final Color? accent;

  @override
  State<Carte> createState() => _CarteState();
}

class _CarteState extends State<Carte> {
  bool _appui = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _appui = true),
      onTapUp: (_) => setState(() => _appui = false),
      onTapCancel: () => setState(() => _appui = false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _appui ? 0.975 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AnimatedOpacity(
          opacity: _appui ? 0.85 : 1,
          duration: const Duration(milliseconds: 110),
          child: Bloc(padding: widget.padding, accent: widget.accent, child: widget.child),
        ),
      ),
    );
  }
}

/// Grand titre d'un onglet principal.
class TitreEcran extends StatelessWidget {
  const TitreEcran(this.titre, {super.key, this.surtitre, this.actions = const []});
  final String titre;
  final String? surtitre;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 0, 18),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (surtitre != null) ...[
              Text(surtitre!.toUpperCase(), style: Typo.section.copyWith(color: kTurquoise)),
              const SizedBox(height: 6),
            ],
            Text(titre, style: Typo.ecran),
          ]),
        ),
        ...actions,
      ]),
    );
  }
}

/// Intitulé de section : petites capitales espacées.
class TitreSection extends StatelessWidget {
  const TitreSection(this.titre, {super.key, this.action, this.onAction});
  final String titre;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 0, 10),
      child: Row(children: [
        Expanded(child: Text(titre.toUpperCase(), style: Typo.section)),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(action!, style: const TextStyle(color: kTurquoise, fontWeight: FontWeight.w700, fontSize: 13.5)),
          ),
      ]),
    );
  }
}

/// Pictogramme dans un carré teinté.
class Pictogramme extends StatelessWidget {
  const Pictogramme(this.icone, {super.key, this.couleur = kTurquoise, this.taille = 42});
  final IconData icone;
  final Color couleur;
  final double taille;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: taille,
      height: taille,
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(taille * 0.32),
        border: Border.all(color: couleur.withValues(alpha: 0.25)),
      ),
      child: Icon(icone, color: couleur, size: taille * 0.5),
    );
  }
}

/// Petite étiquette.
class Pastille extends StatelessWidget {
  const Pastille(this.texte, {super.key, this.couleur = kGris, this.icone});
  final String texte;
  final Color couleur;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icone != null) ...[Icon(icone, size: 12, color: couleur), const SizedBox(width: 4)],
        Flexible(
          child: Text(texte,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: couleur, fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 0.2)),
        ),
      ]),
    );
  }
}

/// Écran ou zone vide : explique quoi faire, avec une action.
class EcranVide extends StatelessWidget {
  const EcranVide({super.key, required this.icone, required this.titre, required this.texte, this.action, this.onAction, this.couleur = kTurquoise});
  final IconData icone;
  final String titre;
  final String texte;
  final String? action;
  final VoidCallback? onAction;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
      child: Column(children: [
        Container(
          width: 86,
          height: 86,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [couleur.withValues(alpha: 0.22), couleur.withValues(alpha: 0.0)]),
          ),
          child: Center(child: Pictogramme(icone, couleur: couleur, taille: 54)),
        ),
        const SizedBox(height: 14),
        Text(titre, style: Typo.titre, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(texte, style: Typo.discret.copyWith(fontSize: 14.5, height: 1.45), textAlign: TextAlign.center),
        if (action != null) ...[
          const SizedBox(height: 18),
          FilledButton(onPressed: onAction, child: Text(action!)),
        ],
      ]),
    );
  }
}

// ------------------------------------------------------------------ dialogues

/// Messager global : un message peut partir même si l'écran qui l'a demandé vient de se fermer.
final messager = GlobalKey<ScaffoldMessengerState>();

/// Colonne d'une feuille du bas : défile si elle dépasse la hauteur de l'écran.
class ColonneFeuille extends StatelessWidget {
  const ColonneFeuille(
      {super.key, required this.children, this.mainAxisSize = MainAxisSize.min, this.crossAxisAlignment = CrossAxisAlignment.center});
  final List<Widget> children;
  final MainAxisSize mainAxisSize;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        child: Column(mainAxisSize: mainAxisSize, crossAxisAlignment: crossAxisAlignment, children: children),
      );
}

void annoncer(BuildContext context, String message, {String? action, VoidCallback? onAction}) {
  final m = messager.currentState;
  if (m == null) return;
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Text(message),
    duration: Duration(seconds: action != null ? 5 : 3),
    action: action != null ? SnackBarAction(label: action, onPressed: onAction ?? () {}) : null,
  ));
}

/// Demande un texte dans une fenêtre. Renvoie null si annulé.
Future<String?> saisir(BuildContext context, String titre,
    {String initial = '', bool long = false, String? aide, bool secret = false, String valider = 'Valider'}) {
  final ctrl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titre),
      content: SizedBox(
        width: 420,
        child: TextField(
          controller: ctrl,
          autofocus: true,
          obscureText: secret,
          enableSuggestions: !secret,
          autocorrect: !secret,
          minLines: long ? 4 : 1,
          maxLines: long ? 10 : 1,
          textCapitalization: secret ? TextCapitalization.none : TextCapitalization.sentences,
          style: Typo.corps,
          decoration: InputDecoration(hintText: aide),
          onSubmitted: long ? null : (v) => Navigator.pop(ctx, secret ? v : v.trim()),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler', style: TextStyle(color: kGris))),
        FilledButton(onPressed: () => Navigator.pop(ctx, secret ? ctrl.text : ctrl.text.trim()), child: Text(valider)),
      ],
    ),
  );
}

class ChampForm {
  const ChampForm(this.cle, this.libelle, {this.long = false, this.initial = '', this.aide});
  final String cle;
  final String libelle;
  final bool long;
  final String initial;
  final String? aide;
}

/// Fenêtre à plusieurs champs. Renvoie les valeurs (clé → texte) ou null si annulé.
Future<Map<String, String>?> saisirChamps(BuildContext context, String titre, List<ChampForm> champs,
    {String valider = 'Enregistrer', String? note}) {
  final ctrls = {for (final c in champs) c.cle: TextEditingController(text: c.initial)};
  return showDialog<Map<String, String>>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titre),
      scrollable: true,
      content: SizedBox(
        width: 440,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (note != null) ...[
            Text(note, style: Typo.discret.copyWith(fontSize: 12.5)),
            const SizedBox(height: 12),
          ],
          for (var i = 0; i < champs.length; i++) ...[
            TextField(
              controller: ctrls[champs[i].cle],
              autofocus: i == 0,
              minLines: champs[i].long ? 2 : 1,
              maxLines: champs[i].long ? 6 : 1,
              textCapitalization: TextCapitalization.sentences,
              style: Typo.corps,
              decoration: InputDecoration(labelText: champs[i].libelle, hintText: champs[i].aide, alignLabelWithHint: true),
            ),
            const SizedBox(height: 12),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler', style: TextStyle(color: kGris))),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, {for (final e in ctrls.entries) e.key: e.value.text.trim()}),
          child: Text(valider),
        ),
      ],
    ),
  );
}

/// Bandeau d'information compact : une ligne, une action, une croix.
class Bandeau extends StatelessWidget {
  const Bandeau({super.key, required this.icone, required this.texte, this.couleur = kBleu, this.action, this.onAction, this.onFermer, this.onTap});
  final IconData icone;
  final String texte;
  final Color couleur;
  final String? action;
  final VoidCallback? onAction;
  final VoidCallback? onFermer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        decoration: BoxDecoration(
          color: couleur.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: couleur.withValues(alpha: 0.3)),
        ),
        child: Row(children: [
          Icon(icone, color: couleur, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(texte,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: kTexte, fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.3)),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                  foregroundColor: couleur, padding: const EdgeInsets.symmetric(horizontal: 10), minimumSize: const Size(0, 34)),
              child: Text(action!, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          if (onFermer != null)
            IconButton(
              onPressed: onFermer,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close_rounded, color: kGris, size: 18),
            ),
        ]),
      ),
    );
  }
}

Future<bool> confirmer(BuildContext context, String message, {String action = 'Supprimer', String? titre}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: titre != null ? Text(titre) : null,
      content: Text(message, style: Typo.corps),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler', style: TextStyle(color: kGris))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(action)),
      ],
    ),
  );
  return r ?? false;
}

/// Une ligne d'action dans une feuille du bas.
class LigneAction extends StatelessWidget {
  const LigneAction({super.key, required this.icone, required this.texte, required this.onTap, this.couleur = kTexte, this.detail});
  final IconData icone;
  final String texte;
  final String? detail;
  final VoidCallback onTap;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        child: Row(children: [
          Icon(icone, color: couleur == kTexte ? kTurquoise : couleur, size: 22),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(texte, style: TextStyle(color: couleur, fontSize: 15.5, fontWeight: FontWeight.w700)),
              if (detail != null) Text(detail!, style: Typo.discret),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Lit une date « JJ/MM/AAAA ». Renvoie null si invalide.
DateTime? lireDate(String s) {
  final m = RegExp(r'^\s*(\d{1,2})[/.-](\d{1,2})[/.-](\d{2,4})\s*$').firstMatch(s);
  if (m == null) return null;
  var an = int.parse(m.group(3)!);
  if (an < 100) an += 2000;
  final d = DateTime(an, int.parse(m.group(2)!), int.parse(m.group(1)!));
  return d.day == int.parse(m.group(1)!) ? d : null;
}

String dateCourte(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

String dateRelative(DateTime d, [DateTime? maintenant]) {
  final now = maintenant ?? DateTime.now();
  final jour = DateTime(d.year, d.month, d.day);
  final auj = DateTime(now.year, now.month, now.day);
  final ecart = auj.difference(jour).inDays;
  final heure = '${d.hour.toString().padLeft(2, '0')}h${d.minute.toString().padLeft(2, '0')}';
  if (ecart == 0) return 'Aujourd\u2019hui, $heure';
  if (ecart == 1) return 'Hier, $heure';
  if (ecart < 7 && ecart > 1) return 'Il y a $ecart jours';
  return dateCourte(d);
}

/// Comparaison sans accents ni majuscules, pour la recherche.
String normaliser(String s) {
  const avec = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæ';
  const sans = 'aaaaaaceeeeiiiinooooouuuuyyoa';
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final c = String.fromCharCode(r);
    final i = avec.indexOf(c);
    b.write(i >= 0 ? sans[i] : c);
  }
  return b.toString();
}
