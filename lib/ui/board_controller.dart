import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../audio/sfx.dart';
import '../core/board.dart';
import '../core/game.dart';
import '../core/layout.dart';
import '../core/tile.dart';
import 'board_3d.dart' show hitTest3d;

/// Tahta uzayı ölçüleri (taş genişliği 100 birim; net 3B sağ pah ve yeşil alt taban).
const double kW = 100, kH = 130, kDx = 5, kDy = 11, kD = kDy;

double boardFitPadding(Size size, {bool large = false}) =>
    math.max(16.0, size.shortestSide * (large ? .068 : .085));

double maxAutoFitScale(Size size, {bool large = false}) =>
    math.min(size.shortestSide / (large ? 3.2 : 3.7), large ? 175.0 : 155.0) / kW;

/// Ekran boyutuna göre üstteki 5 gözlü ahşap yuvanın görünüm dikdörtgeni.
Rect vitaTrayRect(Size size) {
  if (size.isEmpty) return Rect.zero;
  final slotW = math.min(48.0, math.min((size.width - 52) / Game.trayCapacity, size.height * 0.082));
  final slotH = slotW * 1.3;
  final w = slotW * Game.trayCapacity + 24;
  final h = slotH + 16;
  return Rect.fromCenter(center: Offset(size.width / 2, 6 + h / 2), width: w, height: h);
}

Rect vitaTraySlotRect(Size size, int index) {
  final tr = vitaTrayRect(size);
  final slotW = (tr.width - 24) / Game.trayCapacity;
  final slotH = tr.height - 16;
  return Rect.fromLTWH(
    tr.left + 12 + index * slotW + 2,
    tr.top + 8,
    slotW - 4,
    slotH,
  );
}

/// Tahtanın ekran içinde yerleşeceği güvenli alan (üst ahşap yuvanın altı + yeşil keçe kenar boşluğu).
Rect boardSafeArea(Size size, {required bool trayMode, required bool large}) {
  if (size.isEmpty) return Rect.zero;
  final side = boardFitPadding(size, large: large);
  final top = trayMode ? (vitaTrayRect(size).bottom + math.max(16.0, size.height * 0.03)) : side;
  final bottom = math.max(14.0, size.height * 0.04);
  if (viewHeightTooSmall(size, top, bottom)) {
    return Rect.fromLTRB(8, trayMode ? vitaTrayRect(size).bottom + 6 : 6, size.width - 8, size.height - 6);
  }
  return Rect.fromLTRB(side, top, size.width - side, size.height - bottom);
}

bool viewHeightTooSmall(Size s, double top, double bottom) =>
    s.height - top - bottom < 80 || s.width < 120;

enum BoardEvent { won, stuck, matched, changed }

class Particle {
  Offset p, v;
  double life, maxLife, size, spin, angle;
  Color color;
  final int shape; // 0 daire, 1 elmas, 2 yaprak
  Particle(this.p, this.v, this.maxLife, this.size, this.color, this.shape,
      {this.spin = 0, this.angle = 0})
      : life = maxLife;
}

class Ring {
  final Offset p;
  double t = 0;
  final Color color;
  Ring(this.p, this.color);
}

/// Havai fişek kıvılcımı: iz bırakır, sıcak beyazdan renge, renkten köze döner.
class Spark {
  Offset p, v;
  double life;
  final double maxLife, size, drag, gravity;
  final Color color;
  final bool crackle;
  final List<Offset> trail = [];
  final int trailLen;
  Spark(this.p, this.v, this.maxLife, this.size, this.color,
      {this.drag = 1.6, this.gravity = 260, this.crackle = false, this.trailLen = 7})
      : life = maxLife;
}

/// Yükselen fişek gövdesi; tepe noktasında patlar.
class Shell {
  Offset p, v;
  final int kind; // 0 küre, 1 söğüt, 2 halka, 3 çıtırtılı
  final Color color, color2;
  final List<Offset> trail = [];
  Shell(this.p, this.v, this.kind, this.color, this.color2);
}

/// Patlama anı ışığı.
class Flash {
  final Offset p;
  final Color color;
  double t = 0;
  Flash(this.p, this.color);
}

/// Yıldırım: gökten hedefe inen kırık çizgi.
class Bolt {
  final List<Offset> points;
  double t = 0;
  Bolt(this.points);
}

class FloatText {
  final Offset p;
  final String text;
  double t = 0;
  final Color color;
  FloatText(this.p, this.text, this.color);
}

/// Tahtadan üstteki 5 gözlü ahşap yuvaya uçan taş (ekran koordinatında).
class TrayFlyer {
  final int slot, face;
  final Rect fromView;
  final int targetIndex;
  double t = 0;
  static const double duration = 0.22;
  TrayFlyer(this.slot, this.face, this.fromView, this.targetIndex);
}
/// Eşleşen ve tahtadan uçarak ayrılan taş.
class Flyer {
  final int slot, face;
  final Offset from, meet;
  final int side; // -1 sol, +1 sağ
  final bool returning; // geri alma: buluşma noktasından yerine döner
  double t = 0;
  bool burst = false;
  Flyer(this.slot, this.face, this.from, this.meet, this.side, {this.returning = false});

  double get duration => returning ? 0.32 : 0.34;
}

/// Taş başına görsel durum.
class TileVis {
  double lift = 0, liftTarget = 0;
  double appear = 1; // 0..1
  double appearDelay = 0;
  double shake = 0; // kalan süre
  double flash = 0; // engelleyen vurgusu, kalan süre
  double pop = 0; // yaylanma, kalan süre
  double glint = -1; // parıltı ilerlemesi 0..1; -1 yok
  double glintDelay = 0;
  bool hidden = false; // geri dönüş uçuşu sürerken
  double reveal = 1; // gizemli taşın dönüp açılması 0..1
  bool hint = false;
}

/// Oyun mantığını görsel efektlerle birleştiren denetleyici.
class BoardController extends ChangeNotifier {
  Game game;
  final void Function(BoardEvent)? onEvent;

  late List<TileVis> vis;
  late List<int> shownFaces;
  late List<int> drawOrder;
  final List<Flyer> flyers = [];
  final List<TrayFlyer> trayFlyers = [];
  final Map<int, double> traySlotX = {};
  final List<Particle> particles = [];
  final List<Ring> rings = [];
  final List<FloatText> texts = [];
  final List<Spark> sparks = [];
  final List<Shell> shells = [];
  final List<Flash> flashes = [];

  /// Kamera: tahta uzayında görünen dikdörtgen.
  Rect camera = Rect.zero;
  Rect _camFrom = Rect.zero, _camTo = Rect.zero;
  double _camT = 1;
  Size viewSize = Size.zero;

  int? hovered;
  double time = 0;
  double _lastMatchTime = -10;
  double lastActionTime = 0;
  int combo = 0;
  int score = 0;
  final List<int> _scoreStack = [];
  int hintsUsed = 0, undosUsed = 0, shufflesUsed = 0;
  double elapsed = 0;
  bool _won = false;

  /// Büyük taş ölçekleme tercihi.
  bool largeTiles = true;

  /// Sürükleyerek eşleştirme (2B yakınlaştırmasız mod).
  int? dragSource;
  int? dragTarget;
  Offset? dragPos;

  /// Otomatik Bitir sırası.
  final List<(double, int, int)> _autoQueue = [];
  bool autoCompleting = false;

  // Karıştırma animasyonu
  double shuffleT = -1;
  List<int>? _pendingFaces;

  // Açılış dağıtımı sesleri
  final List<double> _dealSounds = [];
  double _dealStart = 0;

  VoidCallback? requestTick;
  final _rnd = math.Random();

  /// Ekran sarsıntısı genliği (tahta birimi).
  double shakeAmp = 0;

  /// Masaüstü paralaksı: imlecin merkeze göre konumu (-1..1).
  Offset parallax = Offset.zero;
  Offset _parallaxTarget = Offset.zero;

  /// Kazanınca havai fişek takvimi.
  final List<(double, Offset)> _fireworks = [];
  Timer? _idle;

  static const double popDur = 0.38;

  /// Kombo penceresi (Kombo Ustası yeteneğiyle veya Kum Saati donmasıyla uzar).
  double comboWindow = 3.2;
  double get effectiveComboWindow => timeFrozen ? math.max(comboWindow, 12.0) : comboWindow;

  /// Super Combo zaman çubuğu için kalan oran (0..1).
  double get comboRemaining {
    if (combo < 2 || _won || _lastMatchTime < 0) return 0;
    final dt = time - _lastMatchTime;
    final win = effectiveComboWindow;
    if (dt < 0 || dt >= win) return 0;
    return (1.0 - dt / win).clamp(0.0, 1.0);
  }

  /// Otomatik Bitir düğmesi gösterilebilir mi.
  bool get canAutoComplete =>
      !_won &&
      !autoCompleting &&
      shuffleT < 0 &&
      _dragonQueue.isEmpty &&
      !memory &&
      game.canAutoComplete;

  /// Oyun saati gerçek zamanla ilerler (animasyon olmasa da). Ekran her
  /// saniye çağırır.
  void advanceClock(double dt) {
    if (!_won && !paused && board.remaining < board.size && !timeFrozen) elapsed += dt;
  }

  /// Süre bitimi gibi durumlarda saat durur.
  bool paused = false;

  /// Kum Saati: bu zamana kadar süre işlemez.
  double freezeUntil = -1;
  bool get timeFrozen => time < freezeUntil;

  /// Fener: eşleşebilen çiftlere atanan renkler ve bitiş zamanı.
  final Map<int, Color> lantern = {};
  final Map<int, Color> trayLantern = {};
  double lanternUntil = -1;

  final List<Bolt> bolts = [];

  /// Öğretici: elin göstereceği çift.
  (int, int)? tutorialPair;
  double tutorialStart = 0;

  void showTutorial((int, int)? pair) {
    tutorialPair = pair;
    tutorialStart = time;
    _kick();
  }

  /// Bir sonraki karede sırayla patlatılacak ejder çiftleri.
  final List<(double, int, int)> _dragonQueue = [];

  /// Bir buz kırılınca bildirilir (günlük görev için).
  VoidCallback? onThaw;

  /// Özel taş eşleşince (tür, konum) bildirilir.
  void Function(int type, Offset at)? onSpecial;

  /// Açığa çıkmış gizemli taşlar.
  final Set<int> revealed = {};

  /// Şu an donuk olan buzlu taşlar (çözülme anını yakalamak için).
  Set<int> frozen = {};

  Set<int> _frozenNow() => {for (final i in board.ice) if (board.present[i] && board.isFrozen(i)) i};

  bool _wasLocked = false;

  /// Anahtarlar kalkınca kilitler sırayla açılır.
  void _unlockCheck() {
    final lockedNow = board.locks.isNotEmpty && !board.unlocked;
    if (_wasLocked && !lockedNow) {
      var k = 0;
      for (final i in board.locks) {
        if (!board.present[i]) continue;
        final at = slotRect(i).center;
        final delay = k * 0.06;
        k++;
        Future<void>.delayed(Duration(milliseconds: (delay * 1000).round()), () {
          for (var j = 0; j < 14; j++) {
            final a = _rnd.nextDouble() * math.pi * 2;
            particles.add(Particle(at, Offset(math.cos(a), math.sin(a)) * (250 + _rnd.nextDouble() * 400), 0.6,
                5 + _rnd.nextDouble() * 5, j.isEven ? const Color(0xFFFFD98A) : const Color(0xFFFFFFFF), 1, spin: 10));
          }
          vis[i].pop = popDur;
          vis[i].glint = 0;
          _kick();
        });
      }
      rings.add(Ring(camera.center, const Color(0xFFFFD98A)));
      Sfx.instance.unlock();
      HapticFeedback.heavyImpact();
    }
    _wasLocked = lockedNow;
  }

  /// Az önce çözülen buzlar için kırılma efekti.
  void _thawCheck() {
    final now = _frozenNow();
    for (final i in frozen) {
      if (!now.contains(i) && board.present[i]) {
        final at = slotRect(i).center;
        for (var k = 0; k < 24; k++) {
          final a = _rnd.nextDouble() * math.pi * 2;
          particles.add(Particle(at + Offset((_rnd.nextDouble() - 0.5) * kW * 0.8, (_rnd.nextDouble() - 0.5) * kH * 0.8),
              Offset(math.cos(a), math.sin(a)) * (250 + _rnd.nextDouble() * 500), 0.6 + _rnd.nextDouble() * 0.4,
              6 + _rnd.nextDouble() * 9, k.isEven ? const Color(0xFFE3F1FF) : const Color(0xFF9EC3E6), 1,
              spin: (_rnd.nextDouble() - 0.5) * 16));
        }
        rings.add(Ring(at, const Color(0xFFCFE8FF)));
        vis[i].pop = popDur;
        vis[i].glint = 0;
        vis[i].glintDelay = 0.1;
        Sfx.instance.iceBreak();
        onThaw?.call();
      }
    }
    frozen = now;
  }

  /// Hafıza modu: taşlar yüzü kapalı; dokununca çevrilir, eş değilse geri kapanır.
  bool memory = false;

  /// Hafıza modunda eşleşmeyen çevirme sayısı.
  int memoryMisses = 0;
  bool _memoryBusy = false;
  int _memoryGen = 0;

  /// Eş olmayan iki taşın açık kalma süresi (sn).
  static const memoryPeek = 1.0;

  bool isHiddenMystery(int i) => game.specialOf(i) == Special.mystery && !revealed.contains(i);

  BoardController(this.game, {this.onEvent}) {
    _setup(deal: true);
    // Boştayken arada bir rastgele serbest taşta parıltı: tahtayı canlı tutar,
    // ticker'ı yalnızca o an çalıştırır.
    _idle = Timer.periodic(const Duration(milliseconds: 3800), (_) => _idleGlint());
  }

  void _idleGlint() {
    if (_won || isAnimating) return;
    final free = board.freeSlots();
    if (free.isEmpty) return;
    final n = math.min(2, free.length);
    for (var k = 0; k < n; k++) {
      final v = vis[free[_rnd.nextInt(free.length)]];
      v.glint = 0;
      v.glintDelay = k * 0.25;
    }
    _kick();
  }

  @override
  void dispose() {
    _idle?.cancel();
    super.dispose();
  }

  Geometry get geo => game.geo;
  Board get board => game.board;

  void newGame(Game g) {
    game = g;
    memoryMisses = 0;
    _memoryBusy = false;
    _memoryGen++;
    flyers.clear();
    trayFlyers.clear();
    traySlotX.clear();
    particles.clear();
    rings.clear();
    texts.clear();
    _fireworks.clear();
    sparks.clear();
    shells.clear();
    flashes.clear();
    bolts.clear();
    lantern.clear();
    trayLantern.clear();
    lanternUntil = -1;
    freezeUntil = -1;
    _dragonQueue.clear();
    hintsUsed = undosUsed = shufflesUsed = 0;
    elapsed = 0;
    combo = 0;
    score = 0;
    _scoreStack.clear();
    _lastMatchTime = -10;
    lastActionTime = time;
    _autoQueue.clear();
    autoCompleting = false;
    dragSource = null;
    dragTarget = null;
    dragPos = null;
    _won = false;
    _setup(deal: true);
    notifyListeners();
  }

  void _setup({required bool deal}) {
    final n = geo.size;
    vis = List.generate(n, (_) => TileVis());
    shownFaces = List.of(board.faces);
    final slots = geo.layout.slots;
    drawOrder = List.generate(n, (i) => i)
      ..sort((a, b) {
        final sa = slots[a], sb = slots[b];
        if (sa.z != sb.z) return sa.z.compareTo(sb.z);
        if (sa.y != sb.y) return sa.y.compareTo(sb.y);
        return sa.x.compareTo(sb.x);
      });
    _dealSounds.clear();
    _dealStart = time;
    revealed.clear();
    frozen = _frozenNow();
    _wasLocked = board.locks.isNotEmpty && !board.unlocked;
    for (var i = 0; i < n; i++) {
      if (!memory && game.specialOf(i) == Special.mystery && board.present[i] && board.isFree(i)) revealed.add(i);
    }
    if (deal) {
      // Katman katman, soldan-üstten dalga halinde dağıtım.
      var k = 0;
      for (final i in drawOrder) {
        final s = slots[i];
        final d = 0.12 + s.z * 0.28 + (s.x + s.y) * 0.014 + k * 0.0015;
        vis[i]
          ..appear = 0
          ..appearDelay = d;
        if (k % 4 == 0) _dealSounds.add(d + 0.3);
        k++;
      }
      _dealSounds.sort();
    }
    _camT = 1;
    camera = Rect.zero;
    _kick();
  }

  // ---- Geometri ------------------------------------------------------------

  Offset slotPos(int i) {
    final s = geo.layout.slots[i];
    if (active3d) return Offset(s.x * kW / 2, s.y * kH / 2);
    return Offset(s.x * kW / 2 - s.z * kDx, s.y * kH / 2 - s.z * kDy) -
        Offset(parallax.dx * 1.0, parallax.dy * 2.0) * s.z.toDouble();
  }

  Rect slotRect(int i) {
    final p = slotPos(i);
    return Rect.fromLTWH(p.dx, p.dy, kW, kH);
  }

  Rect _boundsOf(Iterable<int> slots) {
    Rect? r;
    for (final i in slots) {
      final rr = slotRect(i);
      final full = Rect.fromLTRB(rr.left, rr.top, rr.right + kDx, rr.bottom + kDy);
      r = r == null ? full : r.expandToInclude(full);
    }
    return r ?? const Rect.fromLTWH(0, 0, kW, kH);
  }

  void setLargeTiles(bool on) {
    if (largeTiles == on) return;
    largeTiles = on;
    if (!viewSize.isEmpty) {
      final target = _fitCamera(_boundsOf(board.presentSlots()));
      _camFrom = camera.isEmpty ? target : camera;
      _camTo = target;
      _camT = 0;
      _kick();
    }
  }

  /// Görünüm boyutu değiştiğinde ya da taşlar azaldığında kamerayı ayarla.
  void setViewSize(Size s) {
    if (s == viewSize) return;
    viewSize = s;
    if (!zoomed) {
      userZoom = 1;
      userPan = Offset.zero;
    }
    final t = _fitCamera(_boundsOf(board.presentSlots()));
    camera = t;
    _camTo = t;
    _camT = 1;
  }

  Rect _fitCamera(Rect content) {
    if (viewSize.isEmpty) return content;
    final avail = boardSafeArea(viewSize, trayMode: game.trayMode, large: largeTiles);
    final horizontal = avail.width / content.width;
    final vertical = avail.height / content.height;
    final scale = math.min(
      math.min(horizontal, vertical),
      maxAutoFitScale(viewSize, large: largeTiles),
    );
    return Rect.fromLTWH(
      content.center.dx - avail.center.dx / scale,
      content.center.dy - avail.center.dy / scale,
      viewSize.width / scale,
      viewSize.height / scale,
    );
  }

  void _maybeRefit() {
    if (board.isCleared || viewSize.isEmpty) return;
    final target = _fitCamera(_boundsOf(board.presentSlots()));
    // Taşlar azaldıkça kamerayı yumuşakça yakınlaştır.
    if ((target.width - camera.width).abs() / camera.width < 0.055 &&
        (target.height - camera.height).abs() / camera.height < 0.055 &&
        (target.center - camera.center).distance < kW * 0.55) {
      return;
    }
    _camFrom = camera;
    _camTo = target;
    _camT = 0;
    _kick();
  }

  // ---- Yakınlaştırma ve 3B ------------------------------------------------

  /// Oyuncu yakınlaştırması (1 = tahtaya sığdır) ve kaydırma (tahta birimi).
  double userZoom = 1;
  Offset userPan = Offset.zero;
  bool _resetting = false;

  /// 3B görünüm: gerçek perspektif kamera. yaw = döner tabla açısı,
  /// pitch = masaya eğilme (0 = tepeden bakış).
  bool mode3d = false;
  double yaw = 0, pitch = 0;
  static const double _initialPitch = 0.55;
  double _pitchUser = _initialPitch;
  double _yawVel = 0, _pitchVel = 0;

  /// 3B çizimin son karesindeki üst yüz dörtgenleri (dokunma için).
  Map<int, List<Offset>> quads3d = {};
  List<int> order3d = [];

  /// 3B çizim etkin mi (geçiş sırasında da).
  bool get active3d => mode3d || pitch > 0.02;

  static const double maxZoom = 3.5;

  /// Ekranda görünen tahta dikdörtgeni (sığdırma kamerası + oyuncu ayarı).
  Rect get view {
    if (camera.isEmpty) return camera;
    return Rect.fromCenter(center: camera.center + userPan, width: camera.width / userZoom, height: camera.height / userZoom);
  }

  double get scale => viewSize.isEmpty || view.isEmpty ? 1 : viewSize.width / view.width;

  Offset toBoard(Offset v) => view.topLeft + v / scale;
  Offset toView(Offset b) => (b - view.topLeft) * scale;

  bool get zoomed => userZoom > 1.01;

  void _clampPan() {
    final mx = (camera.width - camera.width / userZoom) / 2;
    final my = (camera.height - camera.height / userZoom) / 2;
    userPan = Offset(userPan.dx.clamp(-mx, mx), userPan.dy.clamp(-my, my));
  }

  /// [viewPoint] altındaki nokta yerinde kalacak biçimde yakınlaştır.
  void zoomAt(Offset viewPoint, double zoom) {
    _resetting = false;
    final before = toBoard(viewPoint);
    userZoom = zoom.clamp(1.0, maxZoom);
    final after = toBoard(viewPoint);
    userPan += before - after;
    _clampPan();
    _kick();
  }

  void panBy(Offset viewDelta) {
    if (!zoomed) return;
    _resetting = false;
    userPan -= viewDelta / scale;
    _clampPan();
    _kick();
  }

  void zoomStep(double factor) => zoomAt(Offset(viewSize.width / 2, viewSize.height / 2), userZoom * factor);

  /// Yumuşakça tahtaya sığdır.
  void resetZoom() {
    _resetting = true;
    _kick();
  }

  void setMode3d(bool on) {
    mode3d = on;
    _yawVel = 0;
    _pitchVel = 0;
    _kick();
  }

  /// 3B: tek parmakla sürükleme tahtayı döndürür (yatay) ve eğer (dikey).
  void orbit(Offset viewDelta) {
    if (!mode3d) return;
    yaw += viewDelta.dx * 0.0085;
    _pitchUser = (_pitchUser - viewDelta.dy * 0.005).clamp(0.25, 1.15);
    pitch = _pitchUser;
    _yawVel = 0;
    _pitchVel = 0;
    _kick();
  }

  /// Parmak kalkınca hızla süzülmeye devam et (atalet).
  void orbitFling(Offset velocity) {
    if (!mode3d) return;
    _yawVel = velocity.dx * 0.0085;
    _pitchVel = -velocity.dy * 0.005;
    _kick();
  }

  /// 3B'de açıyı ön cepheye sıfırla.
  void resetOrbit() {
    _yawVel = 0;
    _pitchVel = 0;
    _yawHome = true;
    _pitchUser = _initialPitch;
    _kick();
  }

  bool _yawHome = false;

  // ---- Girdi ---------------------------------------------------------------

  /// Dokunma: üstteki taş serbestse o; değilse 14 px toleransla en yakın
  /// serbest taş; o da yoksa kilitli taşın kendisi.
  int? hitTest(Offset view, {bool touch = true}) {
    if (active3d) return hitTest3d(this, view);
    final p = toBoard(view);
    int? direct;
    for (final i in drawOrder.reversed) {
      if (!board.present[i]) continue;
      if (slotRect(i).contains(p)) {
        direct = i;
        break;
      }
    }
    if (direct != null && board.isFree(direct)) return direct;
    final tol = (touch ? 14 : 4) / scale;
    int? best;
    var bestD = double.infinity;
    for (final i in drawOrder) {
      if (!board.present[i] || !board.isFree(i)) continue;
      final r = slotRect(i);
      if (!r.inflate(tol).contains(p)) continue;
      final d = (r.center - p).distance;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    return best ?? direct;
  }

  void hover(Offset? view) {
    if (view != null && !viewSize.isEmpty) {
      _parallaxTarget = Offset(view.dx / viewSize.width * 2 - 1, view.dy / viewSize.height * 2 - 1);
    } else {
      _parallaxTarget = Offset.zero;
    }
    if ((_parallaxTarget - parallax).distance > 0.01) _kick();
    int? h;
    if (view != null) {
      final i = hitTest(view, touch: false);
      if (i != null && board.isFree(i)) h = i;
    }
    if (h == hovered) return;
    hovered = h;
    _updateLiftTargets();
    _kick();
  }

  // ---- Klavye ile oynama --------------------------------------------------

  /// Klavye odağındaki serbest taş (yoksa null).
  int? focused;

  List<int> get _focusable => [for (final i in board.freeSlots()) if (board.present[i]) i];

  /// Odak yoksa ya da taş artık serbest değilse ekrana en yakın serbest taşa geç.
  void _ensureFocus() {
    final free = _focusable;
    if (free.isEmpty) {
      focused = null;
      return;
    }
    if (focused != null && free.contains(focused)) return;
    final ref = focused != null ? slotRect(focused!).center : camera.center;
    free.sort((a, b) => (slotRect(a).center - ref).distance.compareTo((slotRect(b).center - ref).distance));
    focused = free.first;
  }

  /// Ok tuşu: [dir] yönündeki en yakın serbest taşa geç.
  void focusMove(Offset dir) {
    if (focused == null || !_focusable.contains(focused)) {
      _ensureFocus();
      _kick();
      return;
    }
    final from = slotRect(focused!).center;
    int? best;
    var bestScore = double.infinity;
    for (final j in _focusable) {
      if (j == focused) continue;
      final v = slotRect(j).center - from;
      final along = v.dx * dir.dx + v.dy * dir.dy;
      if (along < kW * 0.25) continue;
      final perp = (v.dx * dir.dy - v.dy * dir.dx).abs();
      final score = along + perp * 2.2;
      if (score < bestScore) {
        bestScore = score;
        best = j;
      }
    }
    if (best != null) focused = best;
    _kick();
  }

  /// Tab: serbest taşlar arasında okuma sırasıyla (yukarıdan aşağı, soldan sağa) gez.
  void focusNext({bool back = false}) {
    final free = _focusable
      ..sort((a, b) {
        final ra = slotRect(a).center, rb = slotRect(b).center;
        final dy = ra.dy - rb.dy;
        if (dy.abs() > kH * 0.4) return dy.sign.toInt();
        return ra.dx.compareTo(rb.dx);
      });
    if (free.isEmpty) return;
    final k = focused == null ? -1 : free.indexOf(focused!);
    focused = free[(k + (back ? -1 : 1) + free.length) % free.length];
    _kick();
  }

  /// Enter/Boşluk: odaktaki taşı seç (dokunmakla aynı).
  void activateFocused() {
    _ensureFocus();
    final f = focused;
    if (f == null || viewSize.isEmpty) return;
    tapAt(toView(slotRect(f).center), keepFocus: true);
    // Eşleşince taş kalkar: odak en yakın serbest taşa geçer.
    _ensureFocus();
    _kick();
  }

  /// Hafıza modu dokunuşu: serbest kapalı taşı çevirir. false dönerse dokunuş
  /// yok sayılır (iki taş açıkken beklenir ya da zaten açık taşa dokunuldu).
  bool _memoryTap(int i) {
    if (_memoryBusy) return false;
    if (!board.isFree(i) || !board.present[i]) return true; // kilitli taş geri bildirimi
    final first = game.selected;
    if (!revealed.contains(i)) {
      revealed.add(i);
      vis[i].reveal = 0;
      _kick();
    } else if (first == i) {
      return false; // açık taşa ikinci dokunuş seçimi bırakmasın
    }
    if (first != null && first != i && !TileFace.matches(board.faces[first], board.faces[i])) {
      // Eş değil: ikisi de kısa süre açık kalır, sonra kapanır.
      _memoryBusy = true;
      memoryMisses++;
      final gen = ++_memoryGen;
      Future<void>.delayed(Duration(milliseconds: (memoryPeek * 1000).round()), () {
        if (gen != _memoryGen) return;
        revealed
          ..remove(first)
          ..remove(i);
        game.selected = null;
        _memoryBusy = false;
        _kick();
      });
    }
    return true;
  }

  double _pan(int i) {
    if (camera.isEmpty) return 0;
    return ((slotRect(i).center.dx - camera.left) / camera.width) * 1.6 - 0.8;
  }

  void tapAt(Offset view, {bool keepFocus = false}) {
    if (!keepFocus) focused = null;
    if (_won || shuffleT >= 0 || autoCompleting) return;
    lastActionTime = time;
    dragCancel();
    final i = hitTest(view);
    if (i == null) return;
    if (memory && !_memoryTap(i)) return;
    _clearHint();
    _freeBefore = board.freeSlots().toSet();
    final prevTray = game.trayMode ? List<int>.of(game.tray) : const <int>[];
    final r = game.tap(i);
    _lastMatchedTrayIdx = null;
    if (r is Matched && game.trayMode) {
      final idx = prevTray.indexOf(r.a);
      _lastMatchedTrayIdx = idx >= 0 ? idx : 0;
    }
    switch (r) {
      case Selected(:final slot):
        vis[slot].pop = popDur;
        vis[slot].glint = 0;
        vis[slot].glintDelay = 0.05;
        Sfx.instance.select(pan: _pan(slot));
        HapticFeedback.selectionClick();
      case Deselected():
        Sfx.instance.undo();
      case PlacedInTray(:final slot, :final full):
        _onPlacedInTray(slot, full: full);
      case Matched(:final a, :final b):
        _onMatch(a, b, fromTraySlot: game.trayMode ? _lastMatchedTrayIdx : null);
      case Blocked(:final slot, :final blockers):
        vis[slot].shake = 0.26;
        if (board.isFrozen(slot)) Sfx.instance.iceTap();
        for (final j in blockers) {
          vis[j].flash = 0.9;
        }
        Sfx.instance.blocked(pan: _pan(slot));
        HapticFeedback.lightImpact();
      case Ignored():
        break;
    }
    _updateLiftTargets();
    _kick();
  }

  void dragStart(Offset view) {
    if (_won || shuffleT >= 0 || autoCompleting || active3d || zoomed) return;
    final s = hitTest(view);
    if (s == null || !board.present[s] || !board.isFree(s)) return;
    lastActionTime = time;
    dragSource = s;
    dragTarget = null;
    dragPos = toBoard(view);
    _updateLiftTargets();
    _kick();
  }

  void dragUpdate(Offset view) {
    final src = dragSource;
    if (src == null) return;
    if (_won || shuffleT >= 0 || autoCompleting || active3d || zoomed || !board.present[src]) {
      dragCancel();
      return;
    }
    dragPos = toBoard(view);
    final t = hitTest(view);
    dragTarget = (t != null && t != src && board.present[t]) ? t : null;
    _updateLiftTargets();
    _kick();
  }

  void dragEnd() {
    final src = dragSource;
    final dst = dragTarget;
    if (src == null) return;
    dragSource = null;
    dragTarget = null;
    dragPos = null;
    if (_won || shuffleT >= 0 || autoCompleting || !board.present[src]) {
      _updateLiftTargets();
      _kick();
      return;
    }
    lastActionTime = time;
    if (dst != null && dst != src && board.present[dst]) {
      if (board.canMatch(src, dst)) {
        _clearHint();
        _freeBefore = board.freeSlots().toSet();
        if (game.matchDirect(src, dst)) {
          _onMatch(src, dst);
        }
      } else if (!board.isFree(dst)) {
        vis[dst].shake = 0.26;
        if (board.isFrozen(dst)) Sfx.instance.iceTap();
        for (final j in board.blockersOf(dst)) {
          vis[j].flash = 0.9;
        }
        game.selected = src;
        Sfx.instance.blocked(pan: _pan(dst));
        HapticFeedback.lightImpact();
      } else {
        vis[dst].shake = 0.22;
        game.selected = src;
        Sfx.instance.blocked(pan: _pan(dst));
        HapticFeedback.lightImpact();
      }
    } else if (board.isFree(src)) {
      game.selected = src;
      vis[src].pop = popDur;
      Sfx.instance.select(pan: _pan(src));
      HapticFeedback.selectionClick();
    }
    _updateLiftTargets();
    _kick();
  }

  void dragCancel() {
    if (dragSource == null && dragTarget == null && dragPos == null) return;
    dragSource = null;
    dragTarget = null;
    dragPos = null;
    _updateLiftTargets();
    _kick();
  }

  int? _lastMatchedTrayIdx;

  Rect _boardRectOfTrayIdx(int idx) {
    if (viewSize.isEmpty) return slotRect(0);
    final vr = vitaTraySlotRect(viewSize, idx.clamp(0, Game.trayCapacity - 1));
    final tl = toBoard(vr.topLeft);
    return Rect.fromLTWH(tl.dx, tl.dy, kW, kH);
  }

  void _onPlacedInTray(int slot, {required bool full}) {
    lantern.remove(slot);
    final idx = game.tray.indexOf(slot);
    if (!viewSize.isEmpty && idx >= 0) {
      final r = slotRect(slot);
      final tl = toView(r.topLeft);
      final fromV = Rect.fromLTWH(tl.dx, tl.dy, kW * scale, kH * scale);
      trayFlyers.add(TrayFlyer(slot, shownFaces[slot], fromV, idx));
      traySlotX[slot] = vitaTraySlotRect(viewSize, idx).left;
    }
    Sfx.instance.select(pan: _pan(slot));
    HapticFeedback.selectionClick();
    _revealNewlyFree();
    onEvent?.call(BoardEvent.changed);
    Future<void>.delayed(const Duration(milliseconds: 230), () {
      _thawCheck();
      _unlockCheck();
      _maybeRefit();
      if (full && game.isTrayFull) {
        Sfx.instance.blocked();
        onEvent?.call(BoardEvent.stuck);
      }
      _kick();
    });
  }

  void _revealNewlyFree() {
    final nowFree = board.freeSlots();
    var k = 0;
    for (final i in nowFree) {
      if (_freeBefore.contains(i)) continue;
      vis[i]
        ..glint = 0
        ..glintDelay = 0.22 + k * 0.06
        ..pop = popDur + 0.22 + k * 0.06;
      if (!memory && game.specialOf(i) == Special.mystery && !revealed.contains(i)) {
        revealed.add(i);
        vis[i].reveal = -0.3 - k * 0.06;
      }
      k++;
    }
  }

  static const _praise = {
    3: 'Güzel!',
    5: 'Süper Kombo!',
    7: 'Muhteşem!',
    10: 'Efsane!',
  };

  Set<int> _freeBefore = {};

  void _onMatch(int a, int b, {int? fromTraySlot}) {
    combo = (time - _lastMatchTime < effectiveComboWindow) ? combo + 1 : 1;
    _lastMatchTime = time;
    lastActionTime = time;
    final gained = 100 * math.min<int>(combo, 10);
    score += gained;
    _scoreStack.add(gained);
    lantern.remove(a);
    lantern.remove(b);
    trayLantern.remove(a);
    trayLantern.remove(b);
    trayFlyers.removeWhere((f) => f.slot == a || f.slot == b);
    traySlotX.remove(a);
    traySlotX.remove(b);
    final ra = fromTraySlot != null ? _boardRectOfTrayIdx(fromTraySlot) : slotRect(a);
    final rb = slotRect(b);
    final meet = fromTraySlot != null
        ? Offset.lerp(ra.center, rb.center, 0.28)!
        : Offset.lerp(ra.center, rb.center, 0.5)! + const Offset(0, -kH * 0.25);
    final aLeft = ra.center.dx <= rb.center.dx;
    flyers
      ..add(Flyer(a, shownFaces[a], ra.topLeft, meet, aLeft ? -1 : 1))
      ..add(Flyer(b, shownFaces[b], rb.topLeft, meet, aLeft ? 1 : -1));
    Sfx.instance.match(combo, pan: _pan(b));
    HapticFeedback.mediumImpact();
    if (combo >= 2) {
      final word = _praise[combo] ?? (combo >= 5 ? 'Süper Kombo!' : null);
      final label = word == null ? 'x$combo  +$gained' : '$word  x$combo';
      texts.add(FloatText(
        meet + const Offset(0, -kH * 0.5),
        label,
        combo >= 5 ? const Color(0xFFFFD54F) : const Color(0xFFFFFFFF),
      ));
    }
    if (combo >= 3) shakeAmp = math.min(4.0 + combo * 1.5, 14);
    _revealNewlyFree();
    // Özel taş ödülleri
    for (final i in [a, b]) {
      final sp = game.specialOf(i);
      final at = slotRect(i).center;
      if (sp == Special.gold) {
        _coinShower(at);
        texts.add(FloatText(at + const Offset(0, -kH * 0.4), '+2', const Color(0xFFFFD54F)));
        onSpecial?.call(sp, at);
      } else if (sp == Special.gift) {
        _giftBurst(at);
        onSpecial?.call(sp, at);
      }
    }
    onEvent?.call(BoardEvent.matched);
    Future<void>.delayed(const Duration(milliseconds: 220), () {
      _thawCheck();
      _unlockCheck();
      _kick();
    });
    Future<void>.delayed(const Duration(milliseconds: 380), () {
      _maybeRefit();
      _checkEnd();
    });
  }

  void _checkEnd() {
    if (game.isWon && !_won) {
      _won = true;
      _winBurst();
      Sfx.instance.win();
      onEvent?.call(BoardEvent.won);
    } else if (game.isStuck) {
      onEvent?.call(BoardEvent.stuck);
    }
  }

  void _updateLiftTargets() {
    final src = dragSource;
    final dst = dragTarget;
    final dstMatches = src != null && dst != null && board.canMatch(src, dst);
    for (var i = 0; i < vis.length; i++) {
      vis[i].liftTarget = (game.selected == i || src == i)
          ? 1
          : (dstMatches && dst == i)
              ? 0.65
              : (hovered == i ? 0.35 : 0);
    }
  }

  /// Etkin ipucu çifti ve başlangıç zamanı.
  (int, int)? hintPair;
  double hintStart = 0;

  void _clearHint() {
    hintPair = null;
    for (final v in vis) {
      v.hint = false;
    }
  }

  // ---- Komutlar ------------------------------------------------------------

  bool get isWon => _won;

  /// Kalan açık taşları hızlı ve tatmin edici bir seriyle otomatik temizler.
  bool startAutoComplete() {
    if (!canAutoComplete) return false;
    final plan = game.autoCompletePlan();
    if (plan == null || plan.isEmpty) return false;
    autoCompleting = true;
    dragCancel();
    _clearHint();
    game.selected = null;
    _autoQueue.clear();
    for (var k = 0; k < plan.length; k++) {
      _autoQueue.add((time + 0.04 + k * 0.095, plan[k].$1, plan[k].$2));
    }
    _updateLiftTargets();
    _kick();
    return true;
  }

  void undo() {
    if (shuffleT >= 0 || autoCompleting) return;
    final e = game.undo();
    if (e == null) return;
    undosUsed++;
    lastActionTime = time;
    _clearHint();
    switch (e) {
      case MatchEntry(:final a, :final b):
        if (_scoreStack.isNotEmpty) {
          score = math.max<int>(0, score - _scoreStack.removeLast());
        }
        flyers.removeWhere((f) => f.slot == a || f.slot == b);
        shownFaces[a] = board.faces[a];
        shownFaces[b] = board.faces[b];
        final ra = slotRect(a), rb = slotRect(b);
        final meet = Offset.lerp(ra.center, rb.center, 0.5)! + const Offset(0, -kH * 0.25);
        final aLeft = ra.center.dx <= rb.center.dx;
        for (final (i, r, side) in [(a, ra, aLeft ? -1 : 1), (b, rb, aLeft ? 1 : -1)]) {
          vis[i]
            ..appear = 1
            ..hidden = true;
          flyers.add(Flyer(i, shownFaces[i], r.topLeft, meet, side, returning: true));
        }
      case TrayEntry(:final slot, :final matchedWith, :final matchedAtIndex):
        trayFlyers.removeWhere((f) => f.slot == slot);
        traySlotX.remove(slot);
        shownFaces[slot] = board.faces[slot];
        if (matchedWith != null) {
          if (_scoreStack.isNotEmpty) {
            score = math.max<int>(0, score - _scoreStack.removeLast());
          }
          flyers.removeWhere((f) => f.slot == slot || f.slot == matchedWith);
          shownFaces[matchedWith] = board.faces[matchedWith];
        }
        final targetRect = slotRect(slot);
        final fromTray = _boardRectOfTrayIdx(matchedAtIndex);
        vis[slot]
          ..appear = 1
          ..hidden = true;
        flyers.add(Flyer(slot, shownFaces[slot], targetRect.topLeft, fromTray.center, 1, returning: true));
      case ForceMatchEntry(:final a, :final b, :final aFromTray, :final aTrayIndex):
        if (_scoreStack.isNotEmpty) {
          score = math.max<int>(0, score - _scoreStack.removeLast());
        }
        flyers.removeWhere((f) => f.slot == a || f.slot == b);
        shownFaces[a] = board.faces[a];
        shownFaces[b] = board.faces[b];
        if (aFromTray) {
          final rb = slotRect(b);
          final fromTray = _boardRectOfTrayIdx(aTrayIndex);
          vis[b]
            ..appear = 1
            ..hidden = true;
          flyers.add(Flyer(b, shownFaces[b], rb.topLeft, fromTray.center, 1, returning: true));
        } else {
          final ra = slotRect(a), rb = slotRect(b);
          final meet = Offset.lerp(ra.center, rb.center, 0.5)! + const Offset(0, -kH * 0.25);
          final aLeft = ra.center.dx <= rb.center.dx;
          for (final (i, r, side) in [(a, ra, aLeft ? -1 : 1), (b, rb, aLeft ? 1 : -1)]) {
            vis[i]
              ..appear = 1
              ..hidden = true;
            flyers.add(Flyer(i, shownFaces[i], r.topLeft, meet, side, returning: true));
          }
        }
      case ShuffleEntry():
        _startShuffleAnim();
    }
    _won = false;
    combo = 0;
    frozen = _frozenNow();
    _wasLocked = board.locks.isNotEmpty && !board.unlocked;
    onEvent?.call(BoardEvent.changed);
    Sfx.instance.undo();
    _updateLiftTargets();
    _maybeRefit();
    _kick();
  }

  void redo() {
    if (autoCompleting) return;
    final e = game.redo();
    if (e == null) return;
    switch (e) {
      case MatchEntry(:final a, :final b):
        _onMatch(a, b);
      case TrayEntry(:final slot, :final matchedWith, :final matchedAtIndex):
        if (matchedWith != null) {
          _onMatch(matchedWith, slot, fromTraySlot: matchedAtIndex);
        } else {
          _onPlacedInTray(slot, full: game.isTrayFull);
        }
      case ForceMatchEntry(:final a, :final b, :final aFromTray, :final aTrayIndex):
        _onMatch(a, b, fromTraySlot: aFromTray ? aTrayIndex : null);
      case ShuffleEntry():
        _startShuffleAnim();
    }
    _updateLiftTargets();
    _kick();
  }

  void hint() {
    if (shuffleT >= 0 || _won || autoCompleting) return;
    lastActionTime = time;
    final m = game.hint();
    if (m == null) {
      onEvent?.call(BoardEvent.stuck);
      return;
    }
    hintsUsed++;
    _clearHint();
    if (board.present[m.$1]) vis[m.$1].hint = true;
    if (board.present[m.$2]) vis[m.$2].hint = true;
    hintPair = m;
    hintStart = time;
    for (final i in {m.$1, m.$2}) {
      if (board.present[i]) {
        rings.add(Ring(slotRect(i).center, const Color(0xFF9BF0D4)));
        vis[i].pop = popDur;
      }
    }
    Sfx.instance.hint();
    _kick();
  }

  void shuffle() {
    if (shuffleT >= 0 || _won || autoCompleting) return;
    lastActionTime = time;
    if (!game.shuffle()) return;
    shufflesUsed++;
    _clearHint();
    _thawCheck();
    _startShuffleAnim();
    onEvent?.call(BoardEvent.changed);
    Sfx.instance.shuffle();
    HapticFeedback.mediumImpact();
  }

  void _startShuffleAnim() {
    _pendingFaces = List.of(board.faces);
    shuffleT = 0;
    _kick();
  }

  /// Son çözülebilir duruma geri sarar; geri dönen taşlar canlanarak belirir.
  int rewindToSolvable() {
    final before = List.of(board.present);
    final n = game.rewindToSolvable();
    if (n > 0) {
      undosUsed += n;
      flyers.clear();
      for (final v in vis) {
        v.hidden = false;
      }
      for (var i = 0; i < board.size; i++) {
        if (board.present[i] && !before[i]) {
          vis[i]
            ..appear = 0
            ..appearDelay = 0.04 * (i % 6);
        }
      }
      shownFaces = List.of(board.faces);
      _won = false;
      combo = 0;
      _updateLiftTargets();
      _maybeRefit();
      _kick();
    }
    return n;
  }

  // ---- Güçler --------------------------------------------------------------

  /// Bir çifti doğrudan yok eder (kapalı veya yuvadaki taşlar dahil, efektlerle).
  bool _forceMatch(int a, int b) {
    _freeBefore = board.freeSlots().toSet();
    game.selected = null;
    final aTray = game.tray.indexOf(a);
    final bTray = game.tray.indexOf(b);
    final first = (bTray >= 0 && aTray < 0) ? b : a;
    final second = (bTray >= 0 && aTray < 0) ? a : b;
    final trayIdx = game.tray.indexOf(first);
    if (!game.forceEliminate(first, second)) {
      _updateLiftTargets();
      return false;
    }
    _onMatch(first, second, fromTraySlot: trayIdx >= 0 ? trayIdx : null);
    _updateLiftTargets();
    return true;
  }

  /// Yıldırım: yuvadaki veya tahtadaki eşleşen bir çifti şimşekle doğrudan yok eder.
  bool powerLightning() {
    if (_won || shuffleT >= 0 || autoCompleting) return false;
    final pair = game.pickPowerPair();
    if (pair == null) return false;
    _clearHint();
    for (final i in [pair.$1, pair.$2]) {
      final trayIdx = game.tray.indexOf(i);
      final target = trayIdx >= 0 ? _boardRectOfTrayIdx(trayIdx).center : slotRect(i).center;
      final pts = <Offset>[Offset(target.dx + (_rnd.nextDouble() - 0.5) * kW * 2, camera.top - kH)];
      const segs = 9;
      for (var k = 1; k < segs; k++) {
        final t = k / segs;
        final base = Offset.lerp(pts.first, target, t)!;
        pts.add(base + Offset((_rnd.nextDouble() - 0.5) * kW * 0.9, 0));
      }
      pts.add(target);
      bolts.add(Bolt(pts));
      rings.add(Ring(target, const Color(0xFFFFF59D)));
    }
    shakeAmp = 10;
    HapticFeedback.heavyImpact();
    Sfx.instance.blocked();
    Future<void>.delayed(const Duration(milliseconds: 170), () {
      if (_won) return;
      final ok1 = board.present[pair.$1] || game.tray.contains(pair.$1);
      final ok2 = board.present[pair.$2] || game.tray.contains(pair.$2);
      if (ok1 && ok2 && _forceMatch(pair.$1, pair.$2)) return;
      final alt = game.pickPowerPair();
      if (alt != null) _forceMatch(alt.$1, alt.$2);
    });
    _kick();
    return true;
  }

  /// Fener: yuvadaki ve tahtadaki eşleşebilen her çift kendi renginde parlar.
  bool powerLantern() {
    if (_won || shuffleT >= 0 || autoCompleting) return false;
    const colors = [
      Color(0xFFFF6B6B), Color(0xFFFFD93D), Color(0xFF6BCB77), Color(0xFF4D96FF),
      Color(0xFFC77DFF), Color(0xFFFF9F45), Color(0xFF2EC4B6), Color(0xFFF15BB5),
    ];
    lantern.clear();
    trayLantern.clear();
    var k = 0;
    final free = board.freeSlots();
    if (game.trayMode && game.tray.isNotEmpty) {
      final present = board.presentSlots();
      for (final t in game.tray) {
        int? mate;
        for (final b in free) {
          if (!lantern.containsKey(b) && TileFace.matches(board.faces[t], board.faces[b])) {
            mate = b;
            break;
          }
        }
        if (mate == null) {
          var bestZ = -1;
          for (final b in present) {
            if (!lantern.containsKey(b) && TileFace.matches(board.faces[t], board.faces[b])) {
              final z = geo.layout.slots[b].z;
              if (z > bestZ) {
                bestZ = z;
                mate = b;
              }
            }
          }
        }
        if (mate != null) {
          final col = colors[k++ % colors.length];
          trayLantern[t] = col;
          lantern[mate] = col;
          vis[mate].pop = popDur + k * 0.04;
        }
      }
    }
    for (final (a, b) in board.availableMoves()) {
      if (lantern.containsKey(a) || lantern.containsKey(b)) continue;
      final col = colors[k++ % colors.length];
      lantern[a] = col;
      lantern[b] = col;
      vis[a].pop = popDur + k * 0.04;
      vis[b].pop = popDur + k * 0.04;
    }
    if (k == 0) {
      final byGroup = <int, List<int>>{};
      for (final s in board.presentSlots()) {
        byGroup.putIfAbsent(TileFace.matchGroup(board.faces[s]), () => []).add(s);
      }
      for (final g in byGroup.values) {
        if (g.length < 2) continue;
        g.sort((x, y) => geo.layout.slots[y].z.compareTo(geo.layout.slots[x].z));
        final a = g[0], b = g[1];
        if (lantern.containsKey(a) || lantern.containsKey(b)) continue;
        final col = colors[k++ % colors.length];
        lantern[a] = col;
        lantern[b] = col;
        vis[a].pop = popDur + k * 0.04;
        vis[b].pop = popDur + k * 0.04;
        if (k >= 6) break;
      }
    }
    if (k == 0) return false;
    lanternUntil = time + 8;
    Sfx.instance.hint();
    _kick();
    return true;
  }

  /// Kum Saati: süre 30 sn durur ve kombo süresi genişler.
  bool powerHourglass() {
    if (_won) return false;
    freezeUntil = math.max(time, freezeUntil) + 30;
    final c = camera.center;
    for (var k = 0; k < 40; k++) {
      final a = _rnd.nextDouble() * math.pi * 2;
      particles.add(Particle(c, Offset(math.cos(a), math.sin(a)) * (300 + _rnd.nextDouble() * 500), 1.2,
          5 + _rnd.nextDouble() * 5, const Color(0xFF8FE3FF), 1, spin: 4));
    }
    rings.add(Ring(c, const Color(0xFF8FE3FF)));
    texts.add(FloatText(c, '30 sn Süre Dondu!', const Color(0xFF91DAF7)));
    Sfx.instance.hint();
    _kick();
    return true;
  }

  /// Ejder Nefesi: yuvadaki ve tahtadaki 3 eşleşen çifti ateş dalgasıyla sırayla yakar.
  bool powerDragon() {
    if (_won || shuffleT >= 0 || autoCompleting) return false;
    final sim = Game.fromBoard(game, board.copy());
    final moves = <(int, int)>[];
    for (var k = 0; k < 3; k++) {
      final m = sim.pickPowerPair();
      if (m == null || !sim.forceEliminate(m.$1, m.$2)) break;
      moves.add(m);
    }
    if (moves.isEmpty) return false;
    _clearHint();
    // Soldan sağa süpüren ateş dalgası
    final c = camera;
    for (var k = 0; k < 120; k++) {
      final y = c.top + _rnd.nextDouble() * c.height;
      particles.add(Particle(Offset(c.left - 40, y), Offset(1400 + _rnd.nextDouble() * 900, (_rnd.nextDouble() - 0.5) * 200),
          0.5 + _rnd.nextDouble() * 0.5, 10 + _rnd.nextDouble() * 16,
          [const Color(0xFFFF7043), const Color(0xFFFFB74D), const Color(0xFFFFE082), const Color(0xFFE53935)][k % 4], 0));
    }
    shakeAmp = 14;
    HapticFeedback.heavyImpact();
    for (var k = 0; k < moves.length; k++) {
      _dragonQueue.add((time + 0.30 + k * 0.28, moves[k].$1, moves[k].$2));
    }
    Sfx.instance.shuffle();
    _kick();
    return true;
  }

  void _coinShower(Offset at) {
    for (var k = 0; k < 22; k++) {
      final a = -math.pi / 2 + (_rnd.nextDouble() - 0.5) * 2.2;
      particles.add(Particle(at, Offset(math.cos(a), math.sin(a)) * (500 + _rnd.nextDouble() * 600), 0.9 + _rnd.nextDouble() * 0.4,
          10 + _rnd.nextDouble() * 6, k.isEven ? const Color(0xFFFFD54F) : const Color(0xFFFFB300), 2,
          spin: (_rnd.nextDouble() - 0.5) * 14));
    }
    rings.add(Ring(at, const Color(0xFFFFE082)));
  }

  void _giftBurst(Offset at) {
    const cols = [Color(0xFFE53935), Color(0xFFFFD54F), Color(0xFF66BB6A), Color(0xFF42A5F5), Color(0xFFAB47BC)];
    for (var k = 0; k < 40; k++) {
      final a = _rnd.nextDouble() * math.pi * 2;
      particles.add(Particle(at, Offset(math.cos(a), math.sin(a) - 0.4) * (400 + _rnd.nextDouble() * 700), 1.0 + _rnd.nextDouble() * 0.6,
          8 + _rnd.nextDouble() * 8, cols[k % cols.length], 2, spin: (_rnd.nextDouble() - 0.5) * 12));
    }
    rings.add(Ring(at, const Color(0xFFFF8A80)));
    rings.add(Ring(at, const Color(0xFFFFFFFF)));
  }

  void _fireBurst(Offset at) {
    for (var k = 0; k < 26; k++) {
      final a = _rnd.nextDouble() * math.pi * 2;
      particles.add(Particle(at, Offset(math.cos(a), math.sin(a) - 0.6) * (300 + _rnd.nextDouble() * 600),
          0.5 + _rnd.nextDouble() * 0.4, 8 + _rnd.nextDouble() * 8,
          [const Color(0xFFFF7043), const Color(0xFFFFB74D), const Color(0xFFFFE082)][k % 3], 0));
    }
  }

  // ---- Zaman ---------------------------------------------------------------

  void _kick() {
    requestTick?.call();
    notifyListeners();
  }

  bool get isAnimating {
    if (_camT < 1 || shuffleT >= 0 || shakeAmp > 0.05 || _fireworks.isNotEmpty) return true;
    if (sparks.isNotEmpty || shells.isNotEmpty || flashes.isNotEmpty) return true;
    if (_resetting) return true;
    if (_yawVel != 0 || _pitchVel != 0 || _yawHome) return true;
    if ((pitch - (mode3d ? _pitchUser : 0)).abs() > 0.001) return true;
    if (!mode3d && yaw.abs() > 0.002) return true;
    if (bolts.isNotEmpty || _dragonQueue.isNotEmpty || _autoQueue.isNotEmpty || autoCompleting || time < lanternUntil || timeFrozen) return true;
    if (dragSource != null || comboRemaining > 0) return true;
    if (tutorialPair != null) return true;
    if ((parallax - _parallaxTarget).distance > 0.002) return true;
    if (flyers.isNotEmpty || trayFlyers.isNotEmpty || particles.isNotEmpty || rings.isNotEmpty || texts.isNotEmpty) {
      return true;
    }
    if (game.trayMode && !viewSize.isEmpty) {
      for (var idx = 0; idx < game.tray.length; idx++) {
        final t = game.tray[idx];
        final cur = traySlotX[t];
        if (cur != null && (cur - vitaTraySlotRect(viewSize, idx).left).abs() > 0.4) {
          return true;
        }
      }
    }
    for (final v in vis) {
      if (v.appear < 1 || v.shake > 0 || v.flash > 0 || v.hint || v.pop > 0 || v.glint >= 0 || v.reveal < 1 ||
          (v.lift - v.liftTarget).abs() > 0.001) {
        return true;
      }
    }
    return game.selected != null; // seçim parıltısı nabız atar
  }

  /// Her karede çağrılır. dt saniye.
  void tick(double dt) {
    dt = dt.clamp(0.0, 0.05);
    time += dt;

    // Dağıtım
    for (final v in vis) {
      if (v.appear < 1) {
        if (v.appearDelay > 0) {
          v.appearDelay -= dt;
        } else {
          v.appear = math.min(1, v.appear + dt / 0.62);
        }
      }
      final k = 1 - math.exp(-dt * 22);
      v.lift += (v.liftTarget - v.lift) * k;
      if (v.shake > 0) v.shake = math.max(0, v.shake - dt);
      if (v.flash > 0) v.flash = math.max(0, v.flash - dt);
      if (v.pop > 0) v.pop = math.max(0, v.pop - dt);
      if (v.reveal < 1) v.reveal = math.min(1, v.reveal + dt / 0.5);
      if (v.glint >= 0) {
        if (v.glintDelay > 0) {
          v.glintDelay -= dt;
        } else {
          v.glint += dt / 0.55;
          if (v.glint >= 1) v.glint = -1;
        }
      }
    }
    for (final b in bolts) {
      b.t += dt / 0.45;
    }
    bolts.removeWhere((b) => b.t >= 1);
    while (_dragonQueue.isNotEmpty && time >= _dragonQueue.first.$1) {
      final (_, a, b) = _dragonQueue.removeAt(0);
      if (_won) {
        _dragonQueue.clear();
        break;
      }
      var pa = a, pb = b;
      final okA = board.present[pa] || game.tray.contains(pa);
      final okB = board.present[pb] || game.tray.contains(pb);
      if (!okA || !okB) {
        final alt = game.pickPowerPair();
        if (alt == null) continue;
        pa = alt.$1;
        pb = alt.$2;
      }
      final ta = game.tray.indexOf(pa);
      final tb = game.tray.indexOf(pb);
      _fireBurst(ta >= 0 ? _boardRectOfTrayIdx(ta).center : slotRect(pa).center);
      _fireBurst(tb >= 0 ? _boardRectOfTrayIdx(tb).center : slotRect(pb).center);
      _forceMatch(pa, pb);
    }
    while (_autoQueue.isNotEmpty && time >= _autoQueue.first.$1) {
      final (_, a, b) = _autoQueue.removeAt(0);
      if ((board.present[a] || game.tray.contains(a)) && board.present[b]) {
        _forceMatch(a, b);
      }
      if (_autoQueue.isEmpty) {
        autoCompleting = false;
      }
    }
    for (final tf in trayFlyers) {
      tf.t += dt / TrayFlyer.duration;
    }
    trayFlyers.removeWhere((tf) => tf.t >= 1);
    if (game.trayMode && !viewSize.isEmpty) {
      final kSlide = 1 - math.exp(-dt * 18);
      for (var idx = 0; idx < game.tray.length; idx++) {
        final t = game.tray[idx];
        final target = vitaTraySlotRect(viewSize, idx).left;
        final cur = traySlotX[t] ?? target;
        traySlotX[t] = cur + (target - cur) * kSlide;
      }
    }
    if ((lantern.isNotEmpty || trayLantern.isNotEmpty) && time >= lanternUntil) {
      lantern.clear();
      trayLantern.clear();
    }
    // Yakınlaştırmayı sıfırlama ve 3B açı geçişi
    if (_resetting) {
      final k = 1 - math.exp(-dt * 10);
      userZoom += (1 - userZoom) * k;
      userPan = userPan * (1 - k);
      if (userZoom < 1.002 && userPan.distance < 0.5) {
        userZoom = 1;
        userPan = Offset.zero;
        _resetting = false;
      }
    }
    // 3B kamera: atalet, eğim geçişi, açı sıfırlama
    if (_yawVel.abs() > 0.001 || _pitchVel.abs() > 0.001) {
      yaw += _yawVel * dt;
      _pitchUser = (_pitchUser + _pitchVel * dt).clamp(0.25, 1.15);
      final damp = math.exp(-dt * 3.5);
      _yawVel *= damp;
      _pitchVel *= damp;
    } else {
      _yawVel = 0;
      _pitchVel = 0;
    }
    final kt = 1 - math.exp(-dt * 6);
    final pt = mode3d ? _pitchUser : 0.0;
    pitch += (pt - pitch) * kt;
    if (!mode3d || _yawHome) {
      // En kısa yoldan ön cepheye dön
      final target = (yaw / (2 * math.pi)).roundToDouble() * 2 * math.pi;
      yaw += (target - yaw) * kt;
      if ((target - yaw).abs() < 0.002) {
        yaw = target;
        _yawHome = false;
      }
    }
    // Paralaks ve sarsıntı
    parallax += (_parallaxTarget - parallax) * (1 - math.exp(-dt * 6));
    shakeAmp *= math.exp(-dt * 9);
    if (shakeAmp < 0.05) shakeAmp = 0;
    // Havai fişekler
    while (_fireworks.isNotEmpty && time >= _fireworks.first.$1) {
      final (_, at) = _fireworks.removeAt(0);
      _launch(at);
    }
    _tickFireworks(dt);
    while (_dealSounds.isNotEmpty && time - _dealStart >= _dealSounds.first) {
      _dealSounds.removeAt(0);
      Sfx.instance.deal(pan: _rnd.nextDouble() * 1.2 - 0.6);
    }

    // Kamera
    if (_camT < 1) {
      _camT = math.min(1, _camT + dt / 0.45);
      final e = Curves.easeInOutCubic.transform(_camT);
      camera = Rect.lerp(_camFrom, _camTo, e)!;
    }

    // Karıştırma: 0..0.4 topla, 0.4'te yüzleri değiştir, 0.4..1 dağıt
    if (shuffleT >= 0) {
      final before = shuffleT;
      shuffleT += dt / 0.9;
      if (before < 0.42 && shuffleT >= 0.42 && _pendingFaces != null) {
        shownFaces = _pendingFaces!;
        _pendingFaces = null;
      }
      if (shuffleT >= 1) shuffleT = -1;
    }

    // Uçan taşlar
    for (final f in flyers) {
      f.t += dt;
      if (f.returning) {
        if (f.t >= f.duration) {
          vis[f.slot]
            ..hidden = false
            ..pop = popDur;
        }
        continue;
      }
      if (!f.burst && f.t >= 0.21) {
        f.burst = true;
        if (f.side < 0) _impact(f.meet);
      }
      // Uçuş izi: altın kıvılcımlar
      if (f.t > 0.06 && f.t < 0.21) {
        final st = flyerState(f);
        final c = st.$1 + const Offset(kW / 2, kH / 2);
        for (var k = 0; k < 2; k++) {
          particles.add(Particle(
            c + Offset((_rnd.nextDouble() - 0.5) * kW * 0.6, (_rnd.nextDouble() - 0.5) * kH * 0.6),
            Offset((_rnd.nextDouble() - 0.5) * 120, (_rnd.nextDouble() - 0.5) * 120 - 60),
            0.3 + _rnd.nextDouble() * 0.25,
            3 + _rnd.nextDouble() * 4,
            _sparkColors[_rnd.nextInt(_sparkColors.length)],
            0,
          ));
        }
      }
    }
    flyers.removeWhere((f) => f.t >= f.duration);

    // Parçacıklar
    for (final p in particles) {
      p.life -= dt;
      p.v = p.v * math.pow(0.12, dt).toDouble() + Offset(0, 900 * dt) * (p.shape == 2 ? 0.25 : 1);
      p.p += p.v * dt;
      p.angle += p.spin * dt;
    }
    particles.removeWhere((p) => p.life <= 0);
    for (final r in rings) {
      r.t += dt / 0.45;
    }
    rings.removeWhere((r) => r.t >= 1);
    for (final t in texts) {
      t.t += dt / 0.9;
    }
    texts.removeWhere((t) => t.t >= 1);

    notifyListeners();
  }

  /// Uçan taşın o anki konumu, ölçeği ve saydamlığı.
  (Offset, double, double) flyerState(Flyer f) {
    final target = f.meet + Offset(f.side * (kW / 2 + 1), 0) - const Offset(kW / 2, kH / 2);
    if (f.returning) {
      final e = Curves.easeOutBack.transform((f.t / f.duration).clamp(0.0, 1.0));
      final ctrl = Offset.lerp(target, f.from, 0.5)! + const Offset(0, -kH * 0.7);
      return (_bezier(target, ctrl, f.from, e), 1.1 - 0.1 * e, math.min(1.0, f.t / 0.08));
    }
    final lifted = f.from + const Offset(-4, -12);
    if (f.t < 0.06) {
      final e = Curves.easeOutBack.transform(f.t / 0.06);
      return (Offset.lerp(f.from, lifted, e)!, 1 + 0.06 * e, 1.0);
    } else if (f.t < 0.21) {
      final e = Curves.easeInCubic.transform((f.t - 0.06) / 0.15);
      final ctrl = Offset.lerp(lifted, target, 0.5)! + const Offset(0, -kH * 0.6);
      return (_bezier(lifted, ctrl, target, e), 1.06, 1.0);
    }
    final e = ((f.t - 0.21) / 0.13).clamp(0.0, 1.0);
    return (target, 1.06 + 0.25 * Curves.easeOut.transform(e), 1 - Curves.easeIn.transform(e));
  }

  static Offset _bezier(Offset a, Offset b, Offset c, double t) {
    final u = 1 - t;
    return a * (u * u) + b * (2 * u * t) + c * (t * t);
  }

  static const _shellColors = [
    (Color(0xFFFFD54F), Color(0xFFFFF3C4)), // altın
    (Color(0xFFFF6B6B), Color(0xFFFFC2B8)), // kırmızı
    (Color(0xFF7FD3FF), Color(0xFFE3F6FF)), // gök mavisi
    (Color(0xFF9BF0D4), Color(0xFFE6FFF6)), // yeşim
    (Color(0xFFD9A8FF), Color(0xFFF3E6FF)), // menekşe
  ];

  /// Hedef noktaya doğru aşağıdan bir fişek fırlat.
  void _launch(Offset target) {
    final c = camera;
    final start = Offset(target.dx + (_rnd.nextDouble() - 0.5) * c.width * 0.15, c.bottom + kH * 0.3);
    const g = 600.0;
    final h = (start.dy - target.dy).abs();
    final vy = -math.sqrt(2 * g * h); // tam hedefte durur
    final (c1, c2) = _shellColors[_rnd.nextInt(_shellColors.length)];
    shells.add(Shell(start, Offset((target.dx - start.dx) * 0.6, vy), _rnd.nextInt(4), c1, c2));
    Sfx.instance.launch();
  }

  void _tickFireworks(double dt) {
    for (final s in shells) {
      s.trail.insert(0, s.p);
      if (s.trail.length > 10) s.trail.removeLast();
      s.v += Offset(0, 600 * dt);
      s.p += s.v * dt;
      // Fırlatma izinden dökülen kıvılcımlar
      if (_rnd.nextDouble() < 0.7) {
        sparks.add(Spark(s.p, Offset((_rnd.nextDouble() - 0.5) * 60, 40 + _rnd.nextDouble() * 60), 0.35, 3,
            const Color(0xFFFFE0A0), drag: 2.5, gravity: 200, trailLen: 2));
      }
    }
    final ready = shells.where((s) => s.v.dy >= -40).toList();
    for (final s in ready) {
      shells.remove(s);
      _explode(s);
    }
    for (final k in sparks) {
      k.trail.insert(0, k.p);
      if (k.trail.length > k.trailLen) k.trail.removeLast();
      k.v = k.v * math.exp(-k.drag * dt) + Offset(0, k.gravity * dt);
      k.p += k.v * dt;
      k.life -= dt;
    }
    sparks.removeWhere((k) => k.life <= 0);
    for (final f in flashes) {
      f.t += dt / 0.55;
    }
    flashes.removeWhere((f) => f.t >= 1);
  }

  void _explode(Shell s) {
    final at = s.p;
    flashes.add(Flash(at, s.color2));
    shakeAmp = math.max(shakeAmp, 5);
    final pan = ((at.dx - camera.left) / camera.width) * 1.6 - 0.8;
    Sfx.instance.boom(pan: pan);
    switch (s.kind) {
      case 1: // söğüt: uzun, sarkan altın kuyruklar
        for (var k = 0; k < 70; k++) {
          final a = _rnd.nextDouble() * math.pi * 2;
          final sp = 380 + _rnd.nextDouble() * 220;
          sparks.add(Spark(at, Offset(math.cos(a), math.sin(a)) * sp, 2.2 + _rnd.nextDouble() * 0.6, 4.5,
              const Color(0xFFFFC94A), drag: 1.1, gravity: 330, trailLen: 14));
        }
      case 2: // halka
        const n = 56;
        final tilt = _rnd.nextDouble() * math.pi;
        for (var k = 0; k < n; k++) {
          final a = k / n * math.pi * 2;
          final d = Offset(math.cos(a), math.sin(a) * 0.55);
          final rot = Offset(d.dx * math.cos(tilt) - d.dy * math.sin(tilt), d.dx * math.sin(tilt) + d.dy * math.cos(tilt));
          sparks.add(Spark(at, rot * 900, 1.3, 5, k.isEven ? s.color : s.color2, drag: 1.9, gravity: 200, trailLen: 8));
        }
      default: // küre ve çıtırtılı
        final n = s.kind == 3 ? 70 : 90;
        for (var k = 0; k < n; k++) {
          final a = _rnd.nextDouble() * math.pi * 2;
          // Küre izdüşümü: hızlar merkeze doğru yoğunlaşır
          final sp = 950 * math.sqrt(1 - math.pow(_rnd.nextDouble(), 2).toDouble());
          sparks.add(Spark(at, Offset(math.cos(a), math.sin(a)) * sp, 1.3 + _rnd.nextDouble() * 0.5, 5,
              k % 5 == 0 ? s.color2 : s.color,
              drag: 1.8, gravity: 240, crackle: s.kind == 3, trailLen: 8));
        }
        // Ortada küçük ikinci çekirdek
        for (var k = 0; k < 24; k++) {
          final a = _rnd.nextDouble() * math.pi * 2;
          sparks.add(Spark(at, Offset(math.cos(a), math.sin(a)) * 320, 0.9, 4, s.color2, drag: 2.2, gravity: 200, trailLen: 5));
        }
    }
  }

  static const _sparkColors = [
    Color(0xFFFFE082), Color(0xFFFFFFFF), Color(0xFF80CBC4), Color(0xFFFFB74D),
  ];

  void _impact(Offset at) {
    rings.add(Ring(at, const Color(0xFFFFF3C4)));
    final n = 18 + math.min(combo, 6) * 4;
    for (var k = 0; k < n; k++) {
      final a = _rnd.nextDouble() * math.pi * 2;
      final sp = 300 + _rnd.nextDouble() * 900;
      particles.add(Particle(
        at,
        Offset(math.cos(a), math.sin(a)) * sp,
        0.45 + _rnd.nextDouble() * 0.4,
        4 + _rnd.nextDouble() * 7,
        _sparkColors[_rnd.nextInt(_sparkColors.length)],
        _rnd.nextInt(2),
        spin: (_rnd.nextDouble() - 0.5) * 12,
      ));
    }
  }

  /// Geliştirme: kutlamayı doğrudan oynat.
  void debugCelebrate() => _winBurst();

  void _winBurst() {
    final c = camera;
    const colors = [
      Color(0xFFFFD54F), Color(0xFFF48FB1), Color(0xFF80DEEA),
      Color(0xFFA5D6A7), Color(0xFFFFFFFF), Color(0xFFFFAB91),
    ];
    for (var k = 0; k < 70; k++) {
      particles.add(Particle(
        Offset(c.left + _rnd.nextDouble() * c.width, c.top - _rnd.nextDouble() * c.height * 0.3),
        Offset((_rnd.nextDouble() - 0.5) * 300, 100 + _rnd.nextDouble() * 300),
        2.5 + _rnd.nextDouble() * 1.8,
        8 + _rnd.nextDouble() * 10,
        colors[_rnd.nextInt(colors.length)],
        2,
        spin: (_rnd.nextDouble() - 0.5) * 8,
        angle: _rnd.nextDouble() * 6,
      ));
    }
    for (var k = 0; k < 4; k++) {
      rings.add(Ring(
          Offset(c.left + c.width * (0.2 + 0.2 * k), c.center.dy), const Color(0xFFFFE082)));
    }
    for (var k = 0; k < 11; k++) {
      _fireworks.add((time + 0.15 + k * 0.38 + _rnd.nextDouble() * 0.2,
          Offset(c.left + c.width * (0.15 + 0.7 * _rnd.nextDouble()), c.top + c.height * (0.12 + 0.35 * _rnd.nextDouble()))));
    }
    _kick();
  }
}
