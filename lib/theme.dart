import 'package:flutter/material.dart';

const kFond = Color(0xFF081423);
const kCarte = Color(0xFF0F2138);
const kBord = Color(0xFF1E3A5C);
const kTurquoise = Color(0xFF2DE2E6);
const kTexte = Color(0xFFE6F1FF);
const kGris = Color(0xFF94A9C4);
const kEau = Color(0xCC5EEAD4);
const kAmbre = Color(0xFFF5B455);

ThemeData themeHydro() {
  return ThemeData(
    brightness: Brightness.dark,
    fontFamily: 'Manrope',
    scaffoldBackgroundColor: kFond,
    colorScheme: const ColorScheme.dark(primary: kTurquoise, surface: kCarte, onPrimary: Color(0xFF04202A)),
    appBarTheme: const AppBarTheme(backgroundColor: kFond, foregroundColor: kTexte, elevation: 0, centerTitle: false),
    cardTheme: const CardThemeData(color: kCarte, elevation: 0, margin: EdgeInsets.zero),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF0B1A2E),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kBord)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kBord)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kTurquoise, width: 1.5)),
    ),
  );
}

/// Carte arrondie standard de l'appli.
class Bloc extends StatelessWidget {
  const Bloc({super.key, required this.child, this.padding = const EdgeInsets.all(14)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: kCarte,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBord),
      ),
      child: child,
    );
  }
}

/// Demande un texte dans une fenêtre. Renvoie null si annulé.
Future<String?> saisir(BuildContext context, String titre, {String initial = '', bool long = false, String? aide}) {
  final ctrl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: kCarte,
      title: Text(titre),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        minLines: long ? 4 : 1,
        maxLines: long ? 10 : 1,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: aide),
        onSubmitted: long ? null : (v) => Navigator.pop(ctx, v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Valider')),
      ],
    ),
  );
}

Future<bool> confirmer(BuildContext context, String message) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: kCarte,
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Supprimer')),
      ],
    ),
  );
  return r ?? false;
}
