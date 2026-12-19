// Bip par Web Audio. iOS n'autorise le son qu'après un geste : preparerSon() est appelé
// au moment où l'on touche « Démarrer », le bip de fin peut ensuite sonner seul.

import 'package:web/web.dart' as web;

int bipsJoues = 0;
web.AudioContext? _ctx;

void preparerSon() {
  try {
    _ctx ??= web.AudioContext();
    _ctx!.resume();
  } catch (_) {}
}

void bip({int repetitions = 1}) {
  bipsJoues += repetitions;
  final ctx = _ctx;
  if (ctx == null) return;
  try {
    for (var i = 0; i < repetitions; i++) {
      final t0 = ctx.currentTime + i * 0.25;
      final osc = ctx.createOscillator()
        ..type = 'sine'
        ..frequency.value = 1760;
      final gain = ctx.createGain();
      gain.gain.setValueAtTime(0.0001, t0);
      gain.gain.exponentialRampToValueAtTime(0.6, t0 + 0.01);
      gain.gain.exponentialRampToValueAtTime(0.0001, t0 + 0.18);
      osc.connect(gain);
      gain.connect(ctx.destination);
      osc.start(t0);
      osc.stop(t0 + 0.2);
    }
  } catch (_) {}
}
