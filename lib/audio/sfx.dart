import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'music.dart';

/// Ses efektleri: hiçbir hazır dosya yok, hepsi açılışta sentezlenir.
/// Ses başlatılamazsa oyun sessiz devam eder.
class Sfx {
  Sfx._();
  static final Sfx instance = Sfx._();

  bool _ready = false;
  bool enabled = true;
  double volume = 0.8;
  final _rnd = math.Random();
  final Map<String, AudioSource> _src = {};

  /// Sıcak ahşap marimba dizisi (Re / Sol majör pentatonik, kulak yormayan orta oktav).
  static const _penta = [
    293.66, 329.63, 392.00, 440.00, 523.25, 587.33, 659.25, 783.99,
  ];

  Future<void> init() async {
    try {
      await SoLoud.instance.init();
      await _load('clack', _synthClack(1.0));
      await _load('clackSoft', _synthClack(0.58));
      await _load('thud', _synthThud());
      await _load('rattle', _synthRattle());
      for (var i = 0; i < _penta.length; i++) {
        await _load('chime$i', _synthChime(_penta[i], 0.65));
      }
      await _load('bell', _synthChime(587.33, 0.55));
      await _load('boom', _synthBoom());
      await _load('launch', _synthLaunch());
      _ready = true;
    } catch (e) {
      debugPrint('Ses başlatılamadı: $e');
    }
  }

  Future<void> _load(String name, Float64List samples) async {
    _src[name] =
        await SoLoud.instance.loadMem('$name.wav', _wav(samples));
  }

  // ---- Müzik -----------------------------------------------------------------
  AudioSource? _music;
  SoundHandle? _musicHandle;
  bool _musicWanted = false;
  double musicVolume = 0.22;

  /// Müziği arka planda üretip yumuşakça başlatır.
  Future<void> setMusic(bool on) async {
    _musicWanted = on;
    if (!_ready) return;
    if (on) {
      if (_musicHandle != null) return;
      try {
        _music ??= await SoLoud.instance.loadMem('muzik.wav', await renderAmbientLoop());
        if (!_musicWanted || _musicHandle != null) return;
        final h = SoLoud.instance.play(_music!, volume: 0, looping: true);
        SoLoud.instance.fadeVolume(h, musicVolume, const Duration(seconds: 3));
        _musicHandle = h;
      } catch (e) {
        debugPrint('Müzik başlatılamadı: $e');
      }
    } else {
      final h = _musicHandle;
      _musicHandle = null;
      if (h != null) {
        SoLoud.instance.fadeVolume(h, 0, const Duration(milliseconds: 800));
        Future<void>.delayed(const Duration(milliseconds: 900), () => SoLoud.instance.stop(h));
      }
    }
  }

  void _play(String name, {double vol = 1, double pan = 0, double pitch = 1}) {
    if (!_ready || !enabled) return;
    final s = _src[name];
    if (s == null) return;
    final h = SoLoud.instance
        .play(s, volume: vol * volume, pan: pan.clamp(-1.0, 1.0));
    if (pitch != 1) SoLoud.instance.setRelativePlaySpeed(h, pitch);
  }

  double _jitter() => 1 + (_rnd.nextDouble() - 0.5) * 0.06; // ±%3

  void select({double pan = 0}) =>
      _play('clack', vol: 0.62, pan: pan, pitch: _jitter());
  void deal({double pan = 0}) =>
      _play('clackSoft', vol: 0.28, pan: pan, pitch: _jitter() * 1.05);
  void blocked({double pan = 0}) => _play('thud', vol: 0.55, pan: pan);
  void match(int combo, {double pan = 0}) {
    _play('clack', vol: 0.68, pan: pan, pitch: _jitter() * 0.96);
    Future<void>.delayed(
      const Duration(milliseconds: 24),
      () => _play('clackSoft', vol: 0.52, pan: pan, pitch: 1.08),
    );
    final i = (combo - 1).clamp(0, _penta.length - 1);
    _play('chime$i', vol: 0.46, pan: pan * 0.5);
  }

  void hint() => _play('bell', vol: 0.42);
  void iceBreak() {
    _play('clack', vol: 0.8, pitch: 1.7 * _jitter());
    _play('chime7', vol: 0.3);
  }

  /// Uzak patlama: gümbürtü + gecikmeli çıtırtı.
  void boom({double pan = 0}) {
    _play('boom', vol: 0.75, pan: pan, pitch: 0.9 + _rnd.nextDouble() * 0.2);
    Future<void>.delayed(Duration(milliseconds: 250 + _rnd.nextInt(200)), () => _play('rattle', vol: 0.35, pan: pan, pitch: 1.4));
  }

  void launch() => _play('launch', vol: 0.35, pan: _rnd.nextDouble() * 1.2 - 0.6);

  /// Kilitlerin açılması: iki metalik tık + yükselen çan.
  Future<void> unlock() async {
    _play('clack', vol: 0.8, pitch: 1.35);
    await Future<void>.delayed(const Duration(milliseconds: 90));
    _play('clack', vol: 0.8, pitch: 1.6);
    for (var i = 3; i < _penta.length; i++) {
      _play('chime$i', vol: 0.35);
      await Future<void>.delayed(const Duration(milliseconds: 70));
    }
  }

  void iceTap() => _play('clackSoft', vol: 0.6, pitch: 1.9);
  void shuffle() => _play('rattle', vol: 0.7);
  void undo() => _play('clackSoft', vol: 0.6, pitch: 0.8);

  Future<void> win() async {
    for (var i = 0; i < _penta.length; i++) {
      _play('chime$i', vol: 0.5, pan: (i / 7) * 1.2 - 0.6);
      await Future<void>.delayed(const Duration(milliseconds: 90));
    }
  }

  // ---- Sentez --------------------------------------------------------------
  static const _rate = 44100;

  /// Doğal melamin/bambu Mahjong taşı tıklaması: keçe masa ve ahşap yuva üstünde tok, sıcak tını.
  Float64List _synthClack(double hardness) {
    final n = (_rate * 0.068).round();
    final out = Float64List(n);
    final r = math.Random(19);
    const modes = [
      (340.0, 0.75, 95.0),
      (685.0, 0.95, 135.0),
      (1090.0, 0.52, 185.0),
      (1540.0, 0.22, 240.0),
    ];
    var lp = 0.0, bp = 0.0;
    for (var i = 0; i < n; i++) {
      final t = i / _rate;
      final raw = r.nextDouble() * 2 - 1;
      lp += (raw - lp) * 0.16;
      bp += (lp - bp) * 0.28;
      var v = 0.0;
      if (t < 0.005) {
        final env = math.sin((t / 0.005) * math.pi);
        v += bp * env * 1.1 * hardness;
      }
      for (final (f, a, d) in modes) {
        final fInst = f * (1 + 0.06 * math.exp(-t * 220));
        v += math.sin(2 * math.pi * fInst * t) * a * math.exp(-t * d) * 0.45;
      }
      if (t > 0.010) {
        final t2 = t - 0.010;
        v += math.sin(2 * math.pi * 520 * t2) * math.exp(-t2 * 190) * 0.14 * hardness;
      }
      out[i] = v;
    }
    return _normalize(out, 0.78);
  }

  /// Patlama: süzülmüş gürültü + alçak gövde, uzun sönüm.
  Float64List _synthBoom() {
    final n = (_rate * 1.4).round();
    final out = Float64List(n);
    final r = math.Random(11);
    var lp = 0.0, lp2 = 0.0;
    for (var i = 0; i < n; i++) {
      final t = i / _rate;
      final noise = r.nextDouble() * 2 - 1;
      lp += (noise - lp) * 0.08; // alçak geçiren
      lp2 += (lp - lp2) * 0.15;
      final env = math.min(1.0, t / 0.004) * math.exp(-t * 3.2);
      final body = math.sin(2 * math.pi * (55 - 20 * t) * t) * math.exp(-t * 5);
      out[i] = (lp2 * 3.5 + body * 0.6) * env;
    }
    return _normalize(out, 0.9);
  }

  /// Fırlatma: yükselen ıslık + hışırtı.
  Float64List _synthLaunch() {
    final n = (_rate * 0.7).round();
    final out = Float64List(n);
    final r = math.Random(4);
    var phase = 0.0, lp = 0.0;
    for (var i = 0; i < n; i++) {
      final t = i / _rate;
      final f = 900 + 1400 * t;
      phase += 2 * math.pi * f / _rate;
      lp += ((r.nextDouble() * 2 - 1) - lp) * 0.3;
      final env = math.min(1.0, t / 0.05) * (1 - t / 0.7);
      out[i] = (math.sin(phase) * 0.25 + lp * 0.6) * env;
    }
    return _normalize(out, 0.6);
  }

  Float64List _synthThud() {
    final n = (_rate * 0.09).round();
    final out = Float64List(n);
    for (var i = 0; i < n; i++) {
      final t = i / _rate;
      final attack = t < 0.003 ? t / 0.003 : 1.0;
      final f = 185 - 55 * (t / 0.09);
      out[i] = attack *
          (math.sin(2 * math.pi * f * t) * math.exp(-t * 42) +
              math.sin(2 * math.pi * 310 * t) * math.exp(-t * 85) * 0.25);
    }
    return _normalize(out, 0.62);
  }

  /// Bir avuç taşın karıştırılması: rastgele zamanlı çok sayıda tık.
  Float64List _synthRattle() {
    final n = (_rate * 0.7).round();
    final out = Float64List(n);
    final click = _synthClack(0.6);
    final r = math.Random(3);
    for (var k = 0; k < 26; k++) {
      final start = (r.nextDouble() * (n - click.length)).round();
      final g = 0.25 + r.nextDouble() * 0.5;
      final step = 0.8 + r.nextDouble() * 0.5;
      for (var i = 0; i < click.length; i++) {
        final j = (i * step).round();
        if (j >= click.length || start + i >= n) break;
        out[start + i] += click[j] * g;
      }
    }
    return _normalize(out, 0.8);
  }

  /// Sıcak ahşap marimba / celesta tınısı: tam uyumlu harmonikler, yumuşak tokmak saldırısı.
  Float64List _synthChime(double f, double len) {
    final n = (_rate * len).round();
    final out = Float64List(n);
    for (var i = 0; i < n; i++) {
      final t = i / _rate;
      final attack = t < 0.006 ? 0.5 * (1 - math.cos(math.pi * t / 0.006)) : 1.0;
      final fadeOut = t > len - 0.04 ? ((len - t) / 0.04).clamp(0.0, 1.0) : 1.0;
      final h1 = math.sin(2 * math.pi * f * t) * math.exp(-t * 4.8);
      final h2 = math.sin(2 * math.pi * f * 2.0 * t) * 0.26 * math.exp(-t * 10.5);
      final h3 = math.sin(2 * math.pi * f * 3.0 * t) * 0.09 * math.exp(-t * 18.0);
      final h4 = math.sin(2 * math.pi * f * 4.0 * t) * 0.14 * math.exp(-t * 32.0);
      out[i] = attack * fadeOut * (h1 + h2 + h3 + h4);
    }
    return _normalize(out, 0.58);
  }

  Float64List _normalize(Float64List s, double peak) {
    var m = 0.0;
    for (final v in s) {
      if (v.abs() > m) m = v.abs();
    }
    if (m > 0) {
      for (var i = 0; i < s.length; i++) {
        s[i] = s[i] / m * peak;
      }
    }
    return s;
  }

  Uint8List _wav(Float64List s) {
    final data = ByteData(44 + s.length * 2);
    void str(int o, String v) {
      for (var i = 0; i < v.length; i++) {
        data.setUint8(o + i, v.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    data.setUint32(4, 36 + s.length * 2, Endian.little);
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
    data.setUint32(40, s.length * 2, Endian.little);
    for (var i = 0; i < s.length; i++) {
      data.setInt16(44 + i * 2, (s[i].clamp(-1.0, 1.0) * 32767).round(),
          Endian.little);
    }
    return data.buffer.asUint8List();
  }
}
