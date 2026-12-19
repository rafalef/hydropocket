// HydroPocket — calculateur code de Gray : décodage, méthode des poids alternés, conversion en grandeur.
// Le talon (valeur de référence) est saisi à la main et n'est pas enregistré.

import 'package:flutter/material.dart';

import 'calculs.dart';
import 'theme.dart';
import 'outils.dart';

class CodeGrayPage extends StatefulWidget {
  const CodeGrayPage({super.key, this.titre, this.talon, this.resolution});
  /// Réglages d'un codeur enregistré dans les repères d'un aménagement (facultatif).
  final String? titre;
  final String? talon;
  final String? resolution;

  @override
  State<CodeGrayPage> createState() => _CodeGrayPageState();
}

class _CodeGrayPageState extends State<CodeGrayPage> {
  final _bits = TextEditingController(text: '000110101101');
  late final _resolution = TextEditingController(text: (widget.resolution?.isNotEmpty ?? false) ? widget.resolution : '0,01');
  late final _talon = TextEditingController(text: (widget.talon?.isNotEmpty ?? false) ? widget.talon : '100');

  @override
  void dispose() {
    _bits.dispose();
    _resolution.dispose();
    _talon.dispose();
    super.dispose();
  }

  double? _nombre(String t) => double.tryParse(t.trim().replaceAll(' ', '').replaceAll(',', '.'));

  @override
  Widget build(BuildContext context) {
    final bits = _bits.text.replaceAll(' ', '');
    final valide = bitsValides(bits);
    final valeur = valide ? grayVersBinaire(int.parse(bits, radix: 2)) : null;
    final termes = valide ? termesGrayAlternes(bits) : const <int>[];
    final res = _nombre(_resolution.text);
    final talon = _nombre(_talon.text) ?? 0;
    final grandeur = (valeur != null && res != null) ? valeur * res + talon : null;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 60),
        children: [
          TitreEcran(widget.titre ?? 'Code de Gray', surtitre: widget.titre == null ? 'Calculateur' : 'Décoder une lecture'),
          Bloc(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextField(
                key: const ValueKey('gray-bits'),
                controller: _bits,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Bits lus (poids fort à gauche)',
                  errorText: valide || bits.isEmpty ? null : 'Uniquement des 0 et des 1 (24 au plus)',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _resolution,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Résolution', helperText: 'unité par pas'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _talon,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                    decoration: const InputDecoration(labelText: 'Talon', helperText: 'valeur pour le code 0'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          if (valeur != null)
            Bloc(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Resultat(label: 'Valeur décodée', valeur: '$valeur', grand: true),
                Resultat(label: 'En binaire naturel', valeur: valeur.toRadixString(2).padLeft(bits.length, '0')),
                if (grandeur != null) Resultat(label: 'Grandeur', valeur: fr(grandeur, 2)),
                const SizedBox(height: 8),
                const Text('MÉTHODE DES POIDS ALTERNÉS', style: Typo.section),
                const SizedBox(height: 6),
                Text(
                  termes.isEmpty ? 'Aucun bit à 1 : valeur 0.' : '${termes.map((t) => t >= 0 ? '+ $t' : '− ${-t}').join('  ')}  =  $valeur',
                  key: const ValueKey('gray-termes'),
                  style: Typo.corps.copyWith(fontSize: 14.5),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Du poids fort vers le poids faible, chaque bit à 1 vaut 2^k − 1 (k = rang depuis la droite) ; '
                  'le premier compte +, le suivant −, et ainsi de suite. Même résultat que le décodage par OU exclusif.',
                  style: Typo.discret,
                ),
              ]),
            ),
          const SizedBox(height: 12),
          Text(
            widget.titre == null
                ? 'Exemple fictif. La résolution et le talon d\u2019un codeur réel sont ceux de sa documentation : le talon saisi ici n\u2019est pas enregistré.'
                : 'Talon et résolution repris des repères de l\u2019aménagement.',
            style: const TextStyle(color: kGrisFonce, fontSize: 12.5, height: 1.4),
          ),
        ],
      ),
    );
  }
}
