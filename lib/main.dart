// HydroPocket — application personnelle : carnet de terrain, calculateurs, exploration.

import 'package:flutter/material.dart';

import 'carnet.dart';
import 'explorer.dart';
import 'outils.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Budget mémoire des images : 32 Mo maximum.
  PaintingBinding.instance.imageCache.maximumSizeBytes = 32 << 20;
  runApp(const HydroPocketApp());
}

class HydroPocketApp extends StatelessWidget {
  const HydroPocketApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HydroPocket',
      debugShowCheckedModeBanner: false,
      theme: themeHydro(),
      home: const Accueil(),
    );
  }
}

class Accueil extends StatefulWidget {
  const Accueil({super.key});

  @override
  State<Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<Accueil> {
  int _onglet = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const CarnetPage(),
      const OutilsPage(),
      const ExplorerPage(),
    ];
    return Scaffold(
      body: IndexedStack(index: _onglet, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _onglet,
        backgroundColor: const Color(0xFF0B1A2E),
        indicatorColor: const Color(0x332DE2E6),
        onDestinationSelected: (i) {
          // Quitter Explorer libère ses images de la mémoire.
          if (_onglet == 2 && i != 2) PaintingBinding.instance.imageCache.clear();
          setState(() => _onglet = i);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'Carnet'),
          NavigationDestination(icon: Icon(Icons.calculate_outlined), selectedIcon: Icon(Icons.calculate), label: 'Outils'),
          NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'Explorer'),
        ],
      ),
    );
  }
}
