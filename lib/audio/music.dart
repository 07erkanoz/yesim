import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

/// Kesintisiz döngü olarak çalınan, tamamen kodla üretilmiş sakin ortam müziği.
///
/// Katmanlar: alçak bordon, yavaş açılan akor dokusu, telli çalgı (Karplus-Strong)
/// ile pentatonik ezgi ve Schroeder yankısı. Yankı kuyruğu döngünün başına
/// sarılır; böylece döngü dikişsizdir.
Future<Uint8List> renderAmbientLoop({int seed = 7}) => Isolate.run(() => _render(seed));

const int _rate = 22050;

Uint8List _render(int seed) {
  const bpm = 66.0;
  const beat = 60 / bpm;
  const bars = 16; // 4/4
  final loopLen = (bars * 4 * beat * _rate).round();
  final mix = Float64List(loopLen);
  final rnd = math.Random(seed);

  double hz(int midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

  // Re majör pentatonik: D E F# A B
  const scale = [62, 64, 66, 69, 71, 74, 76, 78, 81, 83];
  // Akorlar (her biri 4 ölçü): Dadd9, Bm7, Gmaj7, A(sus)
  const chords = [
    [50, 57, 62, 64, 66],
    [47, 54, 62, 66, 69],
    [43, 50, 59, 62, 66],
    [45, 52, 57, 62, 64],
  ];

  void addSample(int i, double v) => mix[i % loopLen] += v;

  // 1) Bordon: D2 + A2, çok yavaş titreşim
  for (var i = 0; i < loopLen; i++) {
    final t = i / _rate;
    final trem = 0.85 + 0.15 * math.sin(2 * math.pi * t / 9);
    mix[i] += (math.sin(2 * math.pi * hz(38) * t) * 0.05 + math.sin(2 * math.pi * hz(45) * t) * 0.03) * trem;
  }

  // 2) Akor dokusu: yumuşak saldırı/bırakma, hafif akortsuz çiftler
  final chordLen = (4 * 4 * beat * _rate).round();
  for (var c = 0; c < chords.length; c++) {
    final start = c * chordLen;
    final len = chordLen + (_rate * 2.5).round(); // bir sonrakine taşar
    for (final note in chords[c]) {
      final f = hz(note);
      final amp = note < 52 ? 0.022 : 0.016;
      for (var k = 0; k < len; k++) {
        final t = k / _rate;
        final env = math.min(1.0, t / 2.2) * (k > chordLen ? math.max(0.0, 1 - (k - chordLen) / (_rate * 2.5)) : 1.0);
        final v = (math.sin(2 * math.pi * f * t) + 0.6 * math.sin(2 * math.pi * f * 1.003 * t) +
                0.25 * math.sin(2 * math.pi * f * 2.0 * t)) *
            amp *
            env;
        addSample(start + k, v);
      }
    }
  }

  // 3) Telli ezgi: Karplus-Strong, seyrek ve nefesli ritim
  void pluck(double at, int midi, double vel) {
    final f = hz(midi);
    final n = (_rate / f).round();
    final buf = Float64List(n);
    for (var k = 0; k < n; k++) {
      buf[k] = (rnd.nextDouble() * 2 - 1);
    }
    final total = (_rate * 3.2).round();
    final start = (at * _rate).round();
    var idx = 0;
    var prev = 0.0;
    for (var k = 0; k < total; k++) {
      final cur = buf[idx];
      final next = buf[(idx + 1) % n];
      // Sönümlü ortalama: parlak saldırı, sıcak kuyruk
      buf[idx] = 0.996 * 0.5 * (cur + next);
      // Hafif alçak geçiren süzgeç
      prev = prev + 0.55 * (cur - prev);
      final attack = math.min(1.0, k / 40);
      addSample(start + k, prev * vel * attack * 0.22);
      idx = (idx + 1) % n;
    }
  }

  var pos = scale.length ~/ 2;
  var t = beat * 2;
  final end = bars * 4 * beat;
  while (t < end - beat) {
    // Küçük adımlarla rastgele yürüyüş, ara sıra sıçrama
    final step = rnd.nextDouble() < 0.15 ? (rnd.nextBool() ? 3 : -3) : rnd.nextInt(5) - 2;
    pos = (pos + step).clamp(0, scale.length - 1);
    final vel = 0.6 + rnd.nextDouble() * 0.4;
    pluck(t, scale[pos], vel);
    // Ara sıra beşli ya da oktav eşliği
    if (rnd.nextDouble() < 0.25) pluck(t + 0.02, scale[pos] - 12, vel * 0.5);
    final r = rnd.nextDouble();
    t += r < 0.45 ? beat : (r < 0.75 ? beat * 2 : (r < 0.9 ? beat * 0.5 : beat * 3));
  }

  // 4) Schroeder yankısı (döngüsel tamponla dikişsiz)
  final wet = Float64List(loopLen);
  const combs = [1116, 1188, 1277, 1356];
  for (final d0 in combs) {
    final d = (d0 * _rate / 44100).round();
    final buf = Float64List(d);
    var bi = 0;
    // İki tur dönerek kuyruğun başa sarılmasını sağla
    for (var pass = 0; pass < 2; pass++) {
      for (var i = 0; i < loopLen; i++) {
        final out = buf[bi];
        buf[bi] = mix[i] + out * 0.82;
        bi = (bi + 1) % d;
        if (pass == 1) wet[i] += out * 0.25;
      }
    }
  }
  for (final d0 in const [556, 441]) {
    final d = (d0 * _rate / 44100).round();
    final buf = Float64List(d);
    var bi = 0;
    for (var pass = 0; pass < 2; pass++) {
      for (var i = 0; i < loopLen; i++) {
        final x = wet[i];
        final bo = buf[bi];
        final y = -x + bo;
        buf[bi] = x + bo * 0.5;
        bi = (bi + 1) % d;
        if (pass == 1) wet[i] = y;
      }
    }
  }

  // Karıştır, yumuşak sınırla, 16 bit WAV
  final out = Float64List(loopLen);
  var peak = 0.0;
  for (var i = 0; i < loopLen; i++) {
    final v = mix[i] * 0.8 + wet[i] * 0.45;
    out[i] = v;
    if (v.abs() > peak) peak = v.abs();
  }
  final g = peak > 0 ? 0.6 / peak : 1.0;
  final data = ByteData(44 + loopLen * 2);
  void str(int o, String v) {
    for (var i = 0; i < v.length; i++) {
      data.setUint8(o + i, v.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + loopLen * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, _rate, Endian.little);
  data.setUint32(28, _rate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, loopLen * 2, Endian.little);
  for (var i = 0; i < loopLen; i++) {
    final v = _softClip(out[i] * g);
    data.setInt16(44 + i * 2, (v * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}

double _softClip(double x) => x / (1 + x.abs() * 0.3);
