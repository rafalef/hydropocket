// HydroPocket — pilote « groupe Francis », étape 2.
// Écran Explorer réel : image WebP + contours vectoriels + points lumineux + flux animés,
// et un mode « Mesurer » qui rejoue toujours le même parcours et enregistre la fluidité.
// Aucune dépendance externe : uniquement le SDK Flutter.

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

final Stopwatch _depuisLancement = Stopwatch()..start();
int _premiereImageMs = -1;

const kFond = Color(0xFF081423);
const kCarte = Color(0xFF0F2138);
const kBord = Color(0xFF1E3A5C);
const kTurquoise = Color(0xFF2DE2E6);
const kTexte = Color(0xFFE6F1FF);
const kGris = Color(0xFF94A9C4);
const kEau = Color(0xCC5EEAD4);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Budget mémoire des images : 64 Mo maximum.
  PaintingBinding.instance.imageCache.maximumSizeBytes = 64 << 20;
  runApp(const PiloteApp());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _premiereImageMs = _depuisLancement.elapsedMilliseconds;
    debugPrint('HYDROPOCKET_PREMIERE_IMAGE $_premiereImageMs');
  });
}

class PiloteApp extends StatelessWidget {
  const PiloteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HydroPocket pilote',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Manrope',
        scaffoldBackgroundColor: kFond,
        colorScheme: const ColorScheme.dark(primary: kTurquoise, surface: kCarte),
      ),
      home: const ExplorerPage(),
    );
  }
}

// ------------------------------------------------------------------ données

class Organe {
  Organe(this.id, this.nom, this.zone, this.boite, this.point, this.contour);
  final String id;
  final String nom;
  final String zone;
  final Rect boite;
  final Offset point;
  final Path contour;
}

class Vue {
  Vue(this.id, this.image, this.taille, this.organes);
  final String id;
  final String image;
  final Size taille;
  final List<Organe> organes;
}

const Map<String, String> kRoles = {
  'robinet': 'Organe de garde : isole la turbine de la conduite forcée.',
  'conduite': 'Amène l\u2019eau sous pression jusqu\u2019à la turbine.',
  'bache': 'Répartit l\u2019eau tout autour des directrices.',
  'directrices': 'Règlent le débit et orientent l\u2019eau vers la roue.',
  'roue': 'Transforme l\u2019énergie de l\u2019eau sous pression en couple sur l\u2019arbre.',
  'aspirateur': 'Ralentit l\u2019eau en sortie de roue et récupère une partie de son énergie.',
  'fut': 'Ferme la turbine en partie haute et porte le palier turbine.',
  'arbre': 'Transmet le couple de la roue au rotor de l\u2019alternateur.',
  'paliers': 'Guident l\u2019arbre ; le pivot porte le poids tournant et la poussée axiale.',
  'alternateur': 'Convertit la rotation en énergie électrique.',
  'excitation': 'Alimente le rotor en courant continu pour créer le champ magnétique.',
};

/// Lit un contour du type « M10,20 L30,40 L50,60 Z M… ».
Path lireContour(String d) {
  final p = Path();
  final re = RegExp(r'([MLZ])|(-?\d+(?:\.\d+)?),(-?\d+(?:\.\d+)?)');
  var cmd = 'M';
  for (final m in re.allMatches(d)) {
    final lettre = m.group(1);
    if (lettre != null) {
      cmd = lettre;
      if (cmd == 'Z') p.close();
      continue;
    }
    final x = double.parse(m.group(2)!);
    final y = double.parse(m.group(3)!);
    if (cmd == 'M') {
      p.moveTo(x, y);
      cmd = 'L';
    } else {
      p.lineTo(x, y);
    }
  }
  return p;
}

Future<Vue> chargerVue(String id) async {
  final j = jsonDecode(await rootBundle.loadString('assets/centrale/$id.json')) as Map<String, dynamic>;
  final organes = <Organe>[];
  for (final o in j['organes'] as List) {
    final m = o as Map<String, dynamic>;
    final b = (m['boite'] as List).map((e) => (e as num).toDouble()).toList();
    final pt = (m['point'] as List).map((e) => (e as num).toDouble()).toList();
    organes.add(Organe(
      m['id'] as String,
      m['nom'] as String,
      m['zone'] as String,
      Rect.fromLTWH(b[0], b[1], b[2], b[3]),
      Offset(pt[0], pt[1]),
      lireContour(m['contour'] as String),
    ));
  }
  return Vue(
    id,
    'assets/centrale/${j['image']}',
    Size((j['largeur'] as num).toDouble(), (j['hauteur'] as num).toDouble()),
    organes,
  );
}

// ------------------------------------------------------------------ écran

class ExplorerPage extends StatefulWidget {
  const ExplorerPage({super.key});

  @override
  State<ExplorerPage> createState() => _ExplorerPageState();
}

class _ExplorerPageState extends State<ExplorerPage> with TickerProviderStateMixin {
  static const _vues = ['groupe', 'roue', 'alternateur'];
  static const _noms = {'groupe': 'Groupe', 'roue': 'Roue', 'alternateur': 'Alternateur'};

  final Map<String, Vue> _cache = {};
  Vue? _vue;
  String? _sel;
  bool _flux = true;
  bool _mesureEnCours = false;
  Size _scene = Size.zero;

  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  late final AnimationController _ecoulement =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  final TransformationController _transfo = TransformationController();
  Timer? _veille;
  bool _animationsReduites = false;

  @override
  void initState() {
    super.initState();
    _changerVue('groupe');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animationsReduites = MediaQuery.disableAnimationsOf(context);
    _reveil();
  }

  @override
  void dispose() {
    _veille?.cancel();
    _pulse.dispose();
    _ecoulement.dispose();
    _transfo.dispose();
    super.dispose();
  }

  /// Relance les animations, puis les arrête après 8 s sans interaction (batterie, écran 120 Hz).
  void _reveil() {
    if (_animationsReduites) {
      _pulse.stop();
      _ecoulement.stop();
      return;
    }
    if (!_pulse.isAnimating) _pulse.repeat();
    if (_flux && !_ecoulement.isAnimating) _ecoulement.repeat();
    _veille?.cancel();
    _veille = Timer(const Duration(seconds: 8), () {
      if (_mesureEnCours) return;
      _pulse.stop();
      _ecoulement.stop();
    });
  }

  Future<void> _changerVue(String id) async {
    final v = _cache[id] ?? await chargerVue(id);
    _cache[id] = v;
    if (!mounted) return;
    setState(() {
      _vue = v;
      _sel = null;
      _transfo.value = Matrix4.identity();
    });
    _reveil();
  }

  void _toucher(Offset p, Vue v) {
    _reveil();
    String? trouve;
    for (final o in v.organes.reversed) {
      if (o.contour.contains(p)) {
        trouve = o.id;
        break;
      }
    }
    if (trouve == null) {
      double meilleur = 70;
      for (final o in v.organes) {
        final d = (o.point - p).distance;
        if (d < meilleur) {
          meilleur = d;
          trouve = o.id;
        }
      }
    }
    setState(() => _sel = trouve);
  }

  Matrix4 _zoom(double s) {
    final cx = _scene.width / 2, cy = _scene.height / 2;
    return Matrix4.identity()
      ..setEntry(0, 0, s)
      ..setEntry(1, 1, s)
      ..setEntry(0, 3, cx * (1 - s))
      ..setEntry(1, 3, cy * (1 - s));
  }

  Future<void> _animerZoom(double de, double vers, Duration duree) async {
    final c = AnimationController(vsync: this, duration: duree);
    final a = CurvedAnimation(parent: c, curve: Curves.easeInOut);
    a.addListener(() => _transfo.value = _zoom(de + (vers - de) * a.value));
    await c.forward();
    c.dispose();
  }

  // ---------------------------------------------------------------- mesure

  Future<void> _mesurer() async {
    if (_mesureEnCours) return;
    final timings = <FrameTiming>[];
    void collecter(List<FrameTiming> t) => timings.addAll(t);
    setState(() => _mesureEnCours = true);
    final debut = DateTime.now();
    SchedulerBinding.instance.addTimingsCallback(collecter);
    _reveil();
    for (final id in _vues) {
      await _changerVue(id);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await _animerZoom(1, 2.5, const Duration(milliseconds: 1400));
      await _animerZoom(2.5, 1, const Duration(milliseconds: 1400));
      for (final o in _vue!.organes.take(5)) {
        setState(() => _sel = o.id);
        await Future<void>.delayed(const Duration(milliseconds: 450));
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
    SchedulerBinding.instance.removeTimingsCallback(collecter);
    final duree = DateTime.now().difference(debut).inMilliseconds;

    double ms(Duration d) => d.inMicroseconds / 1000.0;
    List<double> trie(Iterable<double> x) => x.toList()..sort();
    double centile(List<double> x, double c) => x.isEmpty ? 0 : x[math.min(x.length - 1, (x.length * c).floor())];
    final total = trie(timings.map((t) => ms(t.totalSpan)));
    final build = trie(timings.map((t) => ms(t.buildDuration)));
    final raster = trie(timings.map((t) => ms(t.rasterDuration)));
    final n = math.max(1, total.length);
    final rapport = <String, Object>{
      'images': total.length,
      'duree_ms': duree,
      'images_par_s': (total.length * 1000 / math.max(1, duree)).toStringAsFixed(1),
      'build_p90_ms': centile(build, .9).toStringAsFixed(2),
      'raster_p90_ms': centile(raster, .9).toStringAsFixed(2),
      'raster_p99_ms': centile(raster, .99).toStringAsFixed(2),
      'retard_60hz_pct': (100 * total.where((t) => t > 16.67).length / n).toStringAsFixed(2),
      'retard_120hz_pct': (100 * total.where((t) => t > 8.33).length / n).toStringAsFixed(2),
      'cache_images_mo': (PaintingBinding.instance.imageCache.currentSizeBytes / 1048576).toStringAsFixed(1),
      'premiere_image_ms': _premiereImageMs,
    };
    debugPrint('HYDROPOCKET_MESURE ${jsonEncode(rapport)}');
    if (!mounted) return;
    setState(() => _mesureEnCours = false);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kCarte,
        title: const Text('Mesures du parcours'),
        content: Text(
          'Images : ${rapport['images']} en ${duree ~/ 1000} s (${rapport['images_par_s']} /s)\n'
          'Construction p90 : ${rapport['build_p90_ms']} ms\n'
          'Rendu p90 : ${rapport['raster_p90_ms']} ms (p99 ${rapport['raster_p99_ms']} ms)\n'
          'En retard à 60 Hz : ${rapport['retard_60hz_pct']} %\n'
          'En retard à 120 Hz : ${rapport['retard_120hz_pct']} %\n'
          'Cache d\u2019images : ${rapport['cache_images_mo']} Mo',
          style: const TextStyle(fontSize: 14, height: 1.5, fontFeatures: [ui.FontFeature.tabularFigures()]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
      ),
    );
  }

  // ---------------------------------------------------------------- interface

  @override
  Widget build(BuildContext context) {
    final v = _vue;
    Organe? sel;
    if (v != null && _sel != null) {
      for (final o in v.organes) {
        if (o.id == _sel) sel = o;
      }
    }
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Explorer',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: kTexte)),
                  ),
                  FilledButton.tonal(
                    onPressed: _mesureEnCours ? null : _mesurer,
                    child: Text(_mesureEnCours ? 'Mesure…' : 'Mesurer'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final id in _vues)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(_noms[id]!),
                          selected: v?.id == id,
                          onSelected: _mesureEnCours ? null : (_) => _changerVue(id),
                        ),
                      ),
                    FilterChip(
                      label: const Text('Flux d\u2019eau'),
                      selected: _flux,
                      onSelected: (b) {
                        setState(() => _flux = b);
                        if (!b) _ecoulement.stop();
                        _reveil();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(child: v == null ? const Center(child: CircularProgressIndicator()) : _scene3(v)),
              const SizedBox(height: 10),
              _carte(sel),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scene3(Vue v) {
    return LayoutBuilder(builder: (context, c) {
      final ratio = v.taille.width / v.taille.height;
      var w = c.maxWidth, h = w / ratio;
      if (h > c.maxHeight) {
        h = c.maxHeight;
        w = h * ratio;
      }
      _scene = Size(w, h);
      final echelle = w / v.taille.width;
      final dpr = MediaQuery.devicePixelRatioOf(context);
      // Décodage à la taille affichée, jamais plus grand que l'image source.
      final largeurDecodee = math.min((w * dpr).round(), v.taille.width.round());
      return Center(
        child: SizedBox(
          width: w,
          height: h,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: InteractiveViewer(
              transformationController: _transfo,
              minScale: 1,
              maxScale: 3,
              onInteractionStart: (_) => _reveil(),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => _toucher(d.localPosition / echelle, v),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Image.asset(
                        v.image,
                        fit: BoxFit.fill,
                        cacheWidth: largeurDecodee,
                        filterQuality: FilterQuality.medium,
                        gaplessPlayback: true,
                      ),
                    ),
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(painter: SurbrillancePainter(v, _sel, echelle)),
                      ),
                    ),
                    if (_flux && v.id == 'groupe')
                      Positioned.fill(
                        child: RepaintBoundary(
                          child: CustomPaint(painter: FluxPainter(_ecoulement, echelle)),
                        ),
                      ),
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(painter: PointsPainter(v, _sel, echelle, _pulse)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _carte(Organe? o) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kCarte,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBord),
      ),
      child: o == null
          ? const Text('Touche un organe ou un point lumineux.', style: TextStyle(color: kGris, fontSize: 14))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(o.nom,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kTexte)),
                  ),
                  Text(o.zone, style: const TextStyle(color: kTurquoise, fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 6),
                Text(kRoles[o.id] ?? 'Fiche à rédiger.',
                    style: const TextStyle(color: Color(0xFFC9D8EA), fontSize: 14, height: 1.4)),
              ],
            ),
    );
  }
}

// ------------------------------------------------------------------ dessin

/// Surbrillance vectorielle de l'organe sélectionné (variante A) : aucun calque d'image.
class SurbrillancePainter extends CustomPainter {
  SurbrillancePainter(this.vue, this.sel, this.echelle);
  final Vue vue;
  final String? sel;
  final double echelle;

  @override
  void paint(Canvas canvas, Size size) {
    if (sel == null) return;
    Organe? o;
    for (final x in vue.organes) {
      if (x.id == sel) o = x;
    }
    if (o == null) return;
    canvas.save();
    canvas.scale(echelle);
    canvas.drawPath(o.contour, Paint()..color = const Color(0x332DE2E6));
    canvas.drawPath(
      o.contour,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6 / echelle
        ..color = const Color(0x662DE2E6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      o.contour,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 / echelle
        ..color = kTurquoise,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(SurbrillancePainter old) => old.sel != sel || old.vue != vue || old.echelle != echelle;
}

/// Points lumineux : une seule animation partagée, arrêtée en veille.
class PointsPainter extends CustomPainter {
  PointsPainter(this.vue, this.sel, this.echelle, this.pulse) : super(repaint: pulse);
  final Vue vue;
  final String? sel;
  final double echelle;
  final Animation<double> pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final t = pulse.value;
    for (final o in vue.organes) {
      final c = o.point * echelle;
      final actif = o.id == sel;
      canvas.drawCircle(
        c,
        11 + 12 * t,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = kTurquoise.withAlpha((150 * (1 - t)).round()),
      );
      canvas.drawCircle(c, 12, Paint()..color = actif ? const Color(0x992DE2E6) : const Color(0xB3081423));
      canvas.drawCircle(
        c,
        12,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = kTurquoise,
      );
      canvas.drawCircle(c, 4, Paint()..color = actif ? Colors.white : kTurquoise);
    }
  }

  @override
  bool shouldRepaint(PointsPainter old) => old.sel != sel || old.vue != vue || old.echelle != echelle;
}

/// Flux d'eau animé le long d'un tracé indicatif (coordonnées de l'image 1080 × 1560).
class FluxPainter extends CustomPainter {
  FluxPainter(this.anim, this.echelle) : super(repaint: anim);
  final Animation<double> anim;
  final double echelle;

  static final List<ui.PathMetric> _traces = () {
    final p = Path()
      ..moveTo(0, 965)
      ..lineTo(250, 965)
      ..quadraticBezierTo(330, 965, 420, 990)
      ..lineTo(540, 1010)
      ..lineTo(540, 1240)
      ..quadraticBezierTo(560, 1310, 680, 1310)
      ..lineTo(1080, 1320);
    final q = Path()
      ..moveTo(750, 980)
      ..quadraticBezierTo(650, 995, 560, 1010);
    return [...p.computeMetrics(), ...q.computeMetrics()];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    const tiret = 26.0, espace = 22.0, periode = tiret + espace;
    final decalage = anim.value * periode;
    final pinceau = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 9
      ..color = kEau;
    canvas.save();
    canvas.scale(echelle);
    for (final m in _traces) {
      for (var d = decalage - periode; d < m.length; d += periode) {
        final a = math.max(0.0, d), b = math.min(m.length, d + tiret);
        if (b > a) canvas.drawPath(m.extractPath(a, b), pinceau);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(FluxPainter old) => old.echelle != echelle;
}
