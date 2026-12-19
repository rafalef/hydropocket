// HydroPocket — compagnon personnel du technicien d'exploitation hydraulique.
// Accueil · Carnet · Savoir · Outils · Réviser. Entièrement hors ligne ; les données restent sur l'appareil.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'formation/formation.dart';

import 'carnet.dart';
import 'donnees/coffre.dart';
import 'donnees/encyclopedie.dart';
import 'donnees/stockage_appareil.dart';
import 'ecrans/accueil.dart';
import 'ecrans/reviser.dart';
import 'ecrans/savoir.dart';
import 'outils.dart';
import 'plateforme/fichiers.dart';
import 'plateforme/mesures.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Budget mémoire des images : 32 Mo maximum.
  PaintingBinding.instance.imageCache.maximumSizeBytes = 32 << 20;
  final coffre = Coffre(await StockageAppareil.ouvrir());
  Coffre.instance = coffre;
  await coffre.charger();
  try {
    Encyclopedie.charger(await rootBundle.loadString('assets/savoir/encyclopedie.json'));
    Formation.charger(
      parcours: await rootBundle.loadString('assets/formation/parcours.json'),
      listeExercices: await rootBundle.loadString('assets/formation/exercices.json'),
    );
  } catch (_) {
    // L'appli reste utilisable sans l'encyclopédie.
  }
  demanderStockagePersistant();
  runApp(const HydroPocketApp());
  // Temps de démarrage : de l'ouverture de la page à la première image affichée.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final ms = msDepuisOuverture();
    if (ms != null) coffre.noterDemarrage(ms, memoire: memoireJsOctets());
  });
}

class HydroPocketApp extends StatelessWidget {
  const HydroPocketApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HydroPocket',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messager,
      theme: themeHydro(),
      home: const Coquille(),
    );
  }
}

class _Onglet {
  const _Onglet(this.nom, this.icone, this.iconeActive);
  final String nom;
  final IconData icone;
  final IconData iconeActive;
}

const _onglets = [
  _Onglet('Accueil', Icons.home_outlined, Icons.home_rounded),
  _Onglet('Carnet', Icons.menu_book_outlined, Icons.menu_book_rounded),
  _Onglet('Savoir', Icons.lightbulb_outline_rounded, Icons.lightbulb_rounded),
  _Onglet('Outils', Icons.calculate_outlined, Icons.calculate_rounded),
  _Onglet('Réviser', Icons.style_outlined, Icons.style_rounded),
];

class Coquille extends StatefulWidget {
  const Coquille({super.key});

  @override
  State<Coquille> createState() => _CoquilleState();
}

class _CoquilleState extends State<Coquille> {
  int _onglet = 0;
  final _cles = List.generate(_onglets.length, (_) => GlobalKey<NavigatorState>());

  static const _pages = [AccueilPage(), CarnetPage(), SavoirPage(), OutilsPage(), ReviserPage()];

  void _choisir(int i) {
    if (i == _onglet) {
      // Second appui sur l'onglet actif : retour à sa racine.
      _cles[i].currentState?.popUntil((r) => r.isFirst);
    } else {
      setState(() => _onglet = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (fait, _) async {
        if (fait) return;
        final nav = _cles[_onglet].currentState;
        if (nav != null && nav.canPop()) {
          nav.pop();
        } else if (_onglet != 0) {
          setState(() => _onglet = 0);
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _onglet,
          children: [
            for (var i = 0; i < _pages.length; i++)
              Navigator(
                key: _cles[i],
                onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => _pages[i]),
              ),
          ],
        ),
        bottomNavigationBar: _BarreOnglets(actif: _onglet, onChoix: _choisir),
      ),
    );
  }
}

class _BarreOnglets extends StatelessWidget {
  const _BarreOnglets({required this.actif, required this.onChoix});
  final int actif;
  final ValueChanged<int> onChoix;

  @override
  Widget build(BuildContext context) {
    final bas = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.only(bottom: bas > 0 ? bas - 6 : 8, top: 6),
      decoration: const BoxDecoration(
        color: Color(0xF2081426),
        border: Border(top: BorderSide(color: kBordDoux)),
      ),
      child: Row(children: [
        for (var i = 0; i < _onglets.length; i++)
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChoix(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    width: i == actif ? 54 : 40,
                    height: 30,
                    decoration: BoxDecoration(
                      color: i == actif ? kTurquoise.withValues(alpha: 0.14) : Colors.transparent,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      i == actif ? _onglets[i].iconeActive : _onglets[i].icone,
                      size: 23,
                      color: i == actif ? kTurquoise : kGris,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _onglets[i].nom,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: i == actif ? FontWeight.w800 : FontWeight.w600,
                      color: i == actif ? kTexte : kGris,
                      letterSpacing: 0.1,
                    ),
                  ),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}
