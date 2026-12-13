import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

/// Kesintisiz döngü olarak çalınan, tamamen kodla üretilmiş sakin ortam müziği.
///
/// Katmanlar: alçak bordon, yavaş açılan akor dokusu, telli çalgı (Karplus-Strong)
/// ile pentatonik ezgi ve Schroeder yankısı. Yankı kuyruğu döngünün başına
/// sarılır; böylece döngü dikişsizdir.
Future<Uint8List> renderAmbientLoop({int seed = 7}) => Isolate.run(() => _render(seed));

const int _rate = 44100;

Uint8List _render(int seed) {
  const bpm = 60.0;
  const beat = 60 / bpm;
  const bars = 16; // 4/4
  final loopLen = (bars * 4 * beat * _rate).round();
  final mix = Float64List(loopLen);
  final rnd = math.Random(seed);

  double hz(int midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

  // Sıcak, dinlendirici Sol majör pentatonik: G A B D E
  const melodyPhrases = [
    [67, 69, 71, 74, 71, -1, 69, -1],
    [71, 74, 76, 74, 71, -1, 67, -1],
    [69, 71, 74, 71, 69, 67, 64, -1],
    [67, 71, 74, 79, 76, 74, 71, -1],
  ];
  const chords = [
    [55, 62, 67, 71], // G
    [52, 59, 64, 67], // Em7
    [48, 55, 62, 67], // Cadd9
    [50, 57, 62, 66], // D
  ];

  void addSample(int i, double v) => mix[i % loopLen] += v;

  // 1) Yumuşak nefesli ped dokusu (uğultu yapan bas bordon kaldırıldı)
  final chordLen = (4 * 4 * beat * _rate).round();
  for (var c = 0; c < chords.length; c++) {
    final start = c * chordLen;
    final len = chordLen + (_rate * 2.0).round();
    for (final note in chords[c]) {
      final f = hz(note);
      const amp = 0.011;
      for (var k = 0; k < len; k++) {
        final t = k / _rate;
        final fadeIn = t < 2.4 ? 0.5 * (1 - math.cos(math.pi * t / 2.4)) : 1.0;
        final fadeOut = k > chordLen
            ? math.max(0.0, 1 - (k - chordLen) / (_rate * 2.0))
            : 1.0;
        final v = (math.sin(2 * math.pi * f * t) +
                0.22 * math.sin(2 * math.pi * f * 2.0 * t)) *
            amp *
            fadeIn *
            fadeOut;
        addSample(start + k, v);
      }
    }
  }

  // 2) Yumuşak akustik arp / kalimba tınısı (bestelenmiş, bol nefes boşluklu cümleler)
  void noteAt(double at, int midi, double vel) {
    final f = hz(midi);
    final total = (_rate * 2.4).round();
    final start = (at * _rate).round();
    for (var k = 0; k < total; k++) {
      final t = k / _rate;
      final attack = t < 0.012 ? 0.5 * (1 - math.cos(math.pi * t / 0.012)) : 1.0;
      final v = (math.sin(2 * math.pi * f * t) * math.exp(-t * 2.2) +
              0.24 * math.sin(2 * math.pi * f * 2.0 * t) * math.exp(-t * 5.5) +
              0.07 * math.sin(2 * math.pi * f * 3.0 * t) * math.exp(-t * 11.0)) *
          vel *
          attack *
          0.085;
      addSample(start + k, v);
    }
  }

  for (var barGroup = 0; barGroup < 4; barGroup++) {
    final phrase = melodyPhrases[(barGroup + rnd.nextInt(1)) % melodyPhrases.length];
    final baseBeat = barGroup * 16.0 + 1.0;
    for (var idx = 0; idx < phrase.length; idx++) {
      final midi = phrase[idx];
      if (midi < 0) continue;
      noteAt(baseBeat + idx * 1.5 * beat, midi, 0.85);
      if (idx == 0 || idx == 3) {
        noteAt(baseBeat + idx * 1.5 * beat + 0.04, midi - 12, 0.45);
      }
    }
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
