import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/sfx.dart';
import '../core/board_code.dart';
import '../core/daily.dart';
import '../core/game.dart';
import '../core/layout.dart';
import '../core/layout_gen.dart';
import '../core/levels.dart';
import '../state/achievements.dart';
import '../state/powers.dart';
import '../state/quests.dart';
import '../state/progress.dart';
import 'board_controller.dart';
import 'board_view.dart';
import 'jade_style.dart';
import 'mascot.dart';
import 'reward_overlay.dart';
import 'tile_art.dart';
import 'widgets.dart';

enum GameMode { adventure, free, daily, zen, memory }

enum _ViewAction { toggle3d, toggleLargeTiles, zoomIn, zoomOut, fit }

/// Bir oyunun başlatılma ayarları.
class GameConfig {
  final GameMode mode;
  final Layout layout;
  final int seed;
  final int? distinctGroups;
  final double? difficulty;
  final String title, subtitle;
  final int? level;
  final int tableTop, tableBottom, accent;
  final String? tableThemeId;

  /// Masa deseni (0..5).
  final int pattern;

  /// Bölüm türü ve (Zamana Karşı için) süre sınırı.
  final LevelType levelType;
  final int? timeLimit;

  /// Resimli tahtanın adı (ör. "Kalp"), yoksa boş.
  final String boardName;
  final TilePalette palette;
  final int parSeconds;
  final SpecialRates rates;

  /// Günlük bulmacanın tarihi (yyyy-aa-gg).
  final String? dailyKey;

  /// Kayıttan devam ediliyorsa kayıt verisi.
  final Map<String, dynamic>? resume;

  /// Serbest Oyun: dizilim sırası ve zorluk (paylaşılabilir tahta kodu için).
  final int? freeChoice, freeDiff;

  String get slot => mode.name;

  const GameConfig({
    required this.mode,
    required this.layout,
    required this.seed,
    this.distinctGroups,
    this.difficulty,
    required this.title,
    this.subtitle = '',
    this.level,
    this.tableTop = 0xFF14483F,
    this.tableThemeId,
    this.tableBottom = 0xFF061B19,
    this.accent = 0xFF2E9A7E,
    this.palette = TilePalette.klasik,
    this.parSeconds = 300,
    this.dailyKey,
    this.resume,
    this.rates = SpecialRates.none,
    this.pattern = 0,
    this.levelType = LevelType.normal,
    this.timeLimit,
    this.boardName = '',
    this.freeChoice,
    this.freeDiff,
  });

  Map<String, dynamic> toJson() => {
    'mode': mode.name,
    'title': title,
    'subtitle': subtitle,
    'level': level,
    'top': tableTop,
    if (tableThemeId != null) 'table': tableThemeId,
    'bottom': tableBottom,
    'accent': accent,
    'pattern': pattern,
    'type': levelType.name,
    'limit': timeLimit,
    'board': boardName,
    'palette': palette.id,
    'groups': distinctGroups,
    if (difficulty != null) 'diff': difficulty,
    'par': parSeconds,
    'daily': dailyKey,
    'seed': seed,
    if (freeChoice != null) 'fc': freeChoice,
    if (freeDiff != null) 'fd': freeDiff,
  };

  static int _zenSceneLevel(int round) => 1 + (round * 7) % levelsPerTour;

  ChapterScenery get scenery {
    switch (mode) {
      case GameMode.adventure:
        return ChapterScenery.level(
          level ?? 1,
          placement: SceneryPlacement.table,
        );
      case GameMode.zen:
      case GameMode.memory:
        return ChapterScenery.level(
          _zenSceneLevel(level ?? 0),
          placement: SceneryPlacement.table,
        );
      case GameMode.daily:
        return ChapterScenery(
          chapter: seed % chapters.length,
          stage: pattern % 4,
          scene: SceneSpec(tableTop, tableBottom, accent, pattern),
          placement: SceneryPlacement.table,
        );
      case GameMode.free:
        final chapter = tableThemes.indexWhere(
          (theme) => tableThemeId == null
              ? theme.top == tableTop && theme.bottom == tableBottom
              : theme.id == tableThemeId,
        );
        return ChapterScenery(
          chapter: chapter < 0 ? 0 : chapter,
          stage: 0,
          scene: SceneSpec(
            tableTop,
            tableBottom,
            accent,
            chapter < 0 ? pattern : chapter % scenePatterns,
          ),
          placement: SceneryPlacement.table,
        );
    }
  }

  /// Kayıttan devam yapılandırması.
  factory GameConfig.fromSave(Map<String, dynamic> save) {
    final c = save['config'] as Map<String, dynamic>;
    return GameConfig(
      mode: GameMode.values.byName(c['mode'] as String),
      layout: Layout(id: 'kayit', name: c['title'] as String, slots: const []),
      seed: c['seed'] as int? ?? 0,
      distinctGroups: c['groups'] as int?,
      difficulty: (c['diff'] as num?)?.toDouble(),
      title: c['title'] as String,
      subtitle: c['subtitle'] as String? ?? '',
      level: c['level'] as int?,
      tableTop: c['top'] as int,
      tableThemeId: c['table'] as String?,
      tableBottom: c['bottom'] as int,
      accent: c['accent'] as int,
      // Devam ederken güncel taş tercihi kullanılır (macerada otomatik mod dahil).
      palette: TilePalette.byId(
        c['mode'] == 'adventure' &&
                Progress.instance.chapterTiles &&
                c['level'] != null
            ? chapterTileSet(c['level'] as int)
            : Progress.instance.tileSet,
      ),
      parSeconds: c['par'] as int? ?? 300,
      pattern: c['pattern'] as int? ?? 0,
      levelType: LevelType.values.byName(c['type'] as String? ?? 'normal'),
      timeLimit: c['limit'] as int?,
      boardName: c['board'] as String? ?? '',
      dailyKey: c['daily'] as String?,
      resume: save,
      freeChoice: c['fc'] as int?,
      freeDiff: c['fd'] as int?,
    );
  }

  /// Zen: süresiz, puansız, bitmeyen tahtalar. [round] kaçıncı tahta.
  factory GameConfig.zen(int round) {
    const shapesZen = [
      'oval',
      'kelebek',
      'elmas',
      'yurek',
      'lale',
      'halka',
      'kubbe',
      'kus',
      'hilal',
      'kare',
    ];
    final shape = shapesZen[round % shapesZen.length];
    final layout = generateLayout(
      'zen_$round',
      'Zen',
      GenParams(
        cols: 6 + round % 2,
        rows: 8 + round % 2,
        layers: 2 + round % 2,
        shape: shape,
        shrink: 0.2,
        offsetChance: 0.35,
        seed: 900 + round,
      ),
    );
    final scene = sceneFor(_zenSceneLevel(round));
    return GameConfig(
      mode: GameMode.zen,
      layout: layout.size >= 30
          ? layout
          : generateLayout(
              'zen_$round',
              'Zen',
              GenParams(
                cols: 6,
                rows: 8,
                layers: 2,
                shape: 'oval',
                seed: round,
              ),
            ),
      seed: DateTime.now().microsecondsSinceEpoch & 0x7FFFFFFF,
      distinctGroups: 16,
      difficulty: 0.28,
      title: 'Zen',
      subtitle: 'Tahta ${round + 1} · süre yok, acele yok',
      level: round,
      tableTop: scene.top,
      tableBottom: scene.bottom,
      accent: scene.accent,
      pattern: scene.pattern,
      palette: TilePalette.byId(Progress.instance.tileSet),
    );
  }

  /// Hafıza: taşlar yüzü kapalı; serbest bir taşı çevir, eşini hatırla.
  factory GameConfig.memory(int round) {
    const shapesMem = ['kare', 'oval', 'elmas', 'kelebek', 'yurek', 'kubbe'];
    final shape = shapesMem[round % shapesMem.length];
    final layout = generateLayout(
      'hafiza_$round',
      'Hafıza',
      GenParams(cols: 5, rows: 5, layers: 2, shape: shape, shrink: 0.2, offsetChance: 0.2, seed: 700 + round),
    );
    final scene = sceneFor(_zenSceneLevel(round + 3));
    return GameConfig(
      mode: GameMode.memory,
      layout: layout.size >= 24
          ? layout
          : generateLayout('hafiza_$round', 'Hafıza', GenParams(cols: 5, rows: 5, layers: 2, shape: 'kare', seed: round)),
      seed: DateTime.now().microsecondsSinceEpoch & 0x1FFFFFF,
      distinctGroups: 10,
      difficulty: 0.2,
      title: 'Hafıza',
      subtitle: 'Tahta ${round + 1} · çevir, hatırla, eşle',
      level: round,
      tableTop: scene.top,
      tableBottom: scene.bottom,
      accent: scene.accent,
      pattern: scene.pattern,
      palette: TilePalette.byId(Progress.instance.tileSet),
    );
  }

  factory GameConfig.daily(DateTime d) {
    final spec = dailySpec(d);
    return GameConfig(
      mode: GameMode.daily,
      layout: spec.layout,
      seed: spec.seed,
      distinctGroups: spec.distinctGroups,
      difficulty: 0.48,
      title: 'Günlük Bulmaca',
      subtitle: spec.layout.name,
      tableTop: 0xFF3A1F4A,
      tableBottom: 0xFF120818,
      accent: 0xFFD98AE8,
      palette: TilePalette.byId(Progress.instance.tileSet),
      parSeconds: (spec.layout.size * 2.6).round(),
      dailyKey: dayKey(d),
      pattern: d.day % 6,
      rates: const SpecialRates(gold: 0.08, gift: 0.035, mystery: 0.08),
    );
  }

  factory GameConfig.level(int n) {
    final saved = Progress.instance.savedGame('adventure');
    if (saved != null && (saved['config'] as Map)['level'] == n)
      return GameConfig.fromSave(saved);
    final spec = levelSpec(n);
    final scene = sceneFor(n);
    final prog = Progress.instance;
    return GameConfig(
      mode: GameMode.adventure,
      layout: spec.layout,
      seed: spec.seed,
      distinctGroups: spec.distinctGroups,
      difficulty: spec.difficulty,
      title: 'Bölüm $n',
      subtitle: spec.type == LevelType.normal
          ? chapterTitle(n)
          : '${chapterTitle(n)} · ${spec.type.title}',
      levelType: spec.type,
      timeLimit: spec.timeLimit,
      boardName: spec.layout.name.startsWith('Bölüm') ? '' : spec.layout.name,
      level: n,
      tableTop: scene.top,
      tableBottom: scene.bottom,
      accent: scene.accent,
      pattern: scene.pattern,
      palette: TilePalette.byId(
        prog.chapterTiles ? chapterTileSet(n) : prog.tileSet,
      ),
      parSeconds: spec.parSeconds,
      rates: spec.rates,
    );
  }
}

class GameScreen extends StatefulWidget {
  final GameConfig config;
  const GameScreen({super.key, required this.config});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  BoardController? _c;
  Timer? _clock;
  bool _showWin = false;
  bool _showStuck = false;
  bool _newBestScore = false;
  bool _autoCompleteScheduled = false;
  LevelReward? _reward;
  int _stars = 0;

  /// İlk Işık yeteneğinden kalan bedava ipuçları.
  int _freeHints = 0;

  bool _showIntro = false;
  int _powersThisGame = 0;

  /// Zamana Karşı: eklenen ek süre ve süre doldu durumu.
  int _extraTime = 0;
  bool _timeUp = false;

  int? get _limit => cfg.timeLimit == null ? null : cfg.timeLimit! + _extraTime;
  int _tutorialStep = -1; // -1: öğretici yok
  bool get _tutorial => _tutorialStep >= 0;

  GameConfig get cfg => widget.config;
  Progress get prog => Progress.instance;
  bool get adventure => cfg.mode == GameMode.adventure;
  bool get zen => cfg.mode == GameMode.zen;
  bool get memory => cfg.mode == GameMode.memory;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final c = _c;
      c?.advanceClock(1);
      final lim = _limit;
      if (c != null &&
          lim != null &&
          !_timeUp &&
          !c.isWon &&
          c.elapsed >= lim) {
        _timeUp = true;
        c.paused = true;
        Sfx.instance.blocked();
      }
      setState(() {});
    });
  }

  /// İlk yerleşimde ekran oranına göre dizilim yönünü seçip oyunu kur.
  void _ensureGame(Size area) {
    if (_c != null || area.isEmpty) return;
    final resume = cfg.resume;
    final Game game;
    if (resume != null) {
      game = Game.fromJson(resume['game'] as Map<String, dynamic>);
    } else {
      final aspect = area.width / area.height;
      final layout = aspect > 1.32 ? cfg.layout.orientedFor(aspect) : cfg.layout;
      game = Game.newGame(
        layout,
        cfg.seed,
        distinctGroups: cfg.distinctGroups,
        difficulty: cfg.difficulty,
        trayMode: !prog.classicSolitaire && !memory,
      )..assignSpecials(cfg.rates);
      if (memory) game.makeMemory();
    }
    _c = BoardController(game, onEvent: _onEvent);
    if (memory) {
      // Kurulumda açılmış olabilecek serbest taşları da kapat.
      _c!.memory = true;
      _c!.revealed.clear();
    }
    _c!.largeTiles = prog.largeTiles;
    _c!.onSpecial = _onSpecial;
    _c!.onThaw = () => questBump('ice');
    _c!.setMode3d(prog.view3d);
    _applyTalents();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted)
        setState(
          () => _showIntro =
              resume == null && (adventure || cfg.mode == GameMode.daily),
        );
    });
    if (resume != null) {
      final c = _c!;
      c.elapsed = (resume['elapsed'] as num?)?.toDouble() ?? 0;
      c.hintsUsed = resume['hints'] as int? ?? 0;
      c.shufflesUsed = resume['shuffles'] as int? ?? 0;
      c.score = resume['score'] as int? ?? 0;
      _freeHints = resume['freeHints'] as int? ?? _freeHints;
    } else {
      prog.recordStart(cfg.mode.name);
      if (adventure && cfg.level == 1 && prog.completed == 0) {
        _tutorialStep = 0;
        Future<void>.delayed(
          const Duration(milliseconds: 2600),
          _nextTutorialPair,
        );
      }
    }
    _scheduleDemo();
  }

  int _goldEarned = 0;
  final List<String> _gifts = [];

  /// Özel taş ödülleri: altın yeşim verir, hediye rastgele bir şey çıkarır.
  void _onSpecial(int type, Offset at) {
    questBump(type == Special.gold ? 'gold' : 'gifts');
    if (type == Special.gold) {
      _goldEarned += 2;
      prog.update((p) => p.jade += 2);
      return;
    }
    final rnd = (DateTime.now().microsecondsSinceEpoch ~/ 7) % 100;
    final unlockedPowers = [
      for (final d in powers)
        if (prog.powerUnlocked(d.id)) d,
    ];
    String label;
    if (rnd < 35 && unlockedPowers.isNotEmpty) {
      final d = unlockedPowers[rnd % unlockedPowers.length];
      prog.update((p) => p.powerCounts[d.id] = p.power(d.id) + 1);
      label = '+1 ${d.name}';
    } else if (rnd < 60) {
      prog.update((p) => p.hints++);
      label = '+1 İpucu';
    } else if (rnd < 75) {
      prog.update((p) => p.shuffles++);
      label = '+1 Karıştırma';
    } else if (rnd < 95) {
      prog.update((p) => p.jade += 10);
      label = '+10 Yeşim';
    } else {
      prog.update((p) => p.jade += 50);
      label = 'BÜYÜK HEDİYE: +50 Yeşim!';
    }
    _gifts.add(label);
    _showGiftBanner(label);
  }

  String? _giftBanner;
  void _showGiftBanner(String label) {
    setState(() => _giftBanner = label);
    Future<void>.delayed(const Duration(milliseconds: 2200), () {
      if (mounted && _giftBanner == label) setState(() => _giftBanner = null);
    });
  }

  Widget _giftBannerView() => Positioned(
    left: 0,
    right: 0,
    top: MediaQuery.paddingOf(context).top + 54,
    child: IgnorePointer(
      child: Center(
        child: PopIn(
          key: ValueKey(_giftBanner),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 18, 8),
            decoration: BoxDecoration(
              color: const Color(0xFFE53935),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: const Color(0xFFFFD54F), width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black45,
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.card_giftcard_rounded,
                  color: Color(0xFFFFD54F),
                  size: 26,
                ),
                const SizedBox(width: 8),
                Text(
                  _giftBanner ?? '',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  void _nextTutorialPair() {
    final c = _c;
    if (c == null || !mounted || !_tutorial) return;
    c.showTutorial(c.game.hint(maxNodes: 1));
    setState(() {});
  }

  void _save() {
    final c = _c;
    if (c == null || c.isWon) return;
    prog.saveGame(cfg.slot, {
      'config': cfg.toJson(),
      'game': c.game.toJson(),
      'elapsed': c.elapsed,
      'hints': c.hintsUsed,
      'shuffles': c.shufflesUsed,
      'score': c.score,
      'freeHints': _freeHints,
    });
  }

  void _applyTalents() {
    final c = _c!;
    c.comboWindow = 3.2 + 0.8 * prog.talent('combo');
    _freeHints = adventure ? prog.talent('light') : 0;
  }

  int get _par => (cfg.parSeconds * (1 + 0.1 * prog.talent('calm'))).round();

  void _usePower(PowerDef d) {
    final c = _c;
    if (c == null) return;
    if (prog.power(d.id) <= 0) {
      _offerBuy(
        d.name,
        d.price,
        () => prog.update((p) => p.powerCounts[d.id] = p.power(d.id) + 1),
        () => _usePower(d),
      );
      return;
    }
    final ok = switch (d.id) {
      'lightning' => c.powerLightning(),
      'lantern' => c.powerLantern(),
      'hourglass' => c.powerHourglass(),
      'dragon' => c.powerDragon(),
      _ => false,
    };
    if (ok) {
      if (_showIntro) _showIntro = false;
      if (_showStuck && !c.game.isStuck) _showStuck = false;
      _powersThisGame++;
      prog.update((p) {
        p.powerCounts[d.id] = p.power(d.id) - 1;
        p.powersUsed++;
      });
      checkAchievements();
      questBump('powers');
      setState(() {});
    } else {
      _snack('${d.name} şu an kullanılamıyor.');
    }
  }

  /// Geliştirme: YESIM_DEMO ile ekran görüntüsü için hamle canlandırır.
  void _scheduleDemo() {
    final demo = Platform.environment['YESIM_DEMO'];
    if (demo == null) return;
    Future<void>.delayed(const Duration(milliseconds: 2600), () {
      final c = _c;
      if (c == null || !mounted) return;
      if (demo == '3') {
        c.hint();
        return;
      }
      if (demo == 'timeup') {
        final h = c.game.hint();
        if (h != null) {
          c.tapAt(c.toView(c.slotRect(h.$1).center));
          c.tapAt(c.toView(c.slotRect(h.$2).center));
        }
        setState(() => _extraTime = -((cfg.timeLimit ?? 3) - 2));
        return;
      }
      if (demo == '3d') {
        c.setMode3d(true);
        return;
      }
      if (demo == '3dtap') {
        c.setMode3d(true);
        Future<void>.delayed(const Duration(milliseconds: 1500), () {
          final h = c.game.hint();
          if (h == null) return;
          Offset ctr(int i) {
            final q = c.quads3d[i]!;
            return (q[0] + q[1] + q[2] + q[3]) / 4;
          }

          final before = c.board.remaining;
          c.tapAt(ctr(h.$1));
          c.tapAt(ctr(h.$2));
          debugPrint(
            '3B dokunma testi: ${before - c.board.remaining == 2 ? "BAŞARILI" : "BAŞARISIZ"}',
          );
        });
        return;
      }
      if (demo == '3drot') {
        c.setMode3d(true);
        c.orbit(const Offset(70, -20));
        return;
      }
      if (demo == 'zoom') {
        c.zoomAt(Offset(c.viewSize.width * 0.5, c.viewSize.height * 0.4), 2.2);
        return;
      }
      if (demo == 'win') {
        c.debugCelebrate();
        return;
      }
      if (demo == 'lightning') {
        c.powerLightning();
        return;
      }
      if (demo == 'lantern') {
        c.powerLantern();
        return;
      }
      if (demo == 'dragon') {
        c.powerDragon();
        return;
      }
      final h = c.game.hint();
      if (h == null) return;
      c.tapAt(c.toView(c.slotRect(h.$1).center));
      if (demo == '2') c.tapAt(c.toView(c.slotRect(h.$2).center));
    });
  }

  void _onEvent(BoardEvent e) {
    if (!mounted) return;
    if (e == BoardEvent.matched || e == BoardEvent.changed) {
      if (e == BoardEvent.matched && _tutorial) {
        _tutorialStep++;
        _c!.showTutorial(null);
        if (_tutorialStep < 3) {
          Future<void>.delayed(
            const Duration(milliseconds: 700),
            _nextTutorialPair,
          );
        } else {
          _tutorialStep = -1;
        }
      }
      if (e == BoardEvent.matched) {
        final c = _c!;
        prog.matchesTotal++;
        if (c.combo > prog.bestCombo) prog.bestCombo = c.combo;
        questBump('matches');
        if (c.combo == 5) questBump('combo5');
        checkAchievements();
      }
      _save();
      setState(() {});
      return;
    }
    if (e == BoardEvent.won) {
      prog.clearGame(cfg.slot);
      prog.recordWin(cfg.mode.name, _c!.elapsed);
      if (memory) questBump('memoryWins');
      Future<void>.delayed(const Duration(milliseconds: 3000), () {
        questBump('wins');
        if (_stars == 3) questBump('stars3');
      });
      final cw = _c!;
      Future<void>.delayed(
        const Duration(milliseconds: 2600),
        () => noteWin(
          tiles: cw.board.size,
          seconds: cw.elapsed,
          helped: cw.hintsUsed + cw.shufflesUsed + _powersThisGame > 0,
        ),
      );
      final c = _c!;
      if (!zen && c.score > prog.bestScore) {
        _newBestScore = prog.bestScore > 0;
        prog.update((p) => p.bestScore = c.score);
      } else {
        _newBestScore = false;
      }
      final secs = c.elapsed;
      final helps = c.hintsUsed + c.shufflesUsed;
      _stars = (helps == 0 && secs <= _par)
          ? 3
          : (helps <= 1 || secs <= _par * 1.5)
          ? 2
          : 1;
      if (adventure) {
        _reward = completeLevel(cfg.level!, _stars);
      } else if (cfg.mode == GameMode.daily) {
        final first = !prog.dailyDone.contains(cfg.dailyKey);
        final jade =
            (first ? 20 + _stars * 5 : 3) * (Progress.festival ? 2 : 1);
        prog.update((p) {
          p.dailyDone.add(cfg.dailyKey!);
          p.jade += jade;
          p.gamesWon++;
        });
        _reward = LevelReward(
          0,
          _stars,
          jade,
          0,
          0,
          false,
          first,
          const [],
          const {},
        );
      } else {
        prog.update((p) => p.gamesWon++);
      }
      if (zen) {
        // Zen: ödül kartı yok; fişeklerden sonra yeni tahta kendiliğinden gelir.
        prog.update((p) => p.zenBoards++);
        Future<void>.delayed(const Duration(milliseconds: 3200), () {
          if (!mounted) return;
          Navigator.of(context).pushReplacement(
            fadeRoute(GameScreen(config: GameConfig.zen((cfg.level ?? 0) + 1))),
          );
        });
        return;
      }
      // Önce havai fişekler görünsün, ödül kartı sonra gelsin.
      Future<void>.delayed(const Duration(milliseconds: 2600), () {
        if (mounted) setState(() => _showWin = true);
      });
    } else {
      setState(() => _showStuck = true);
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _c?.dispose();
    super.dispose();
  }

  String _fmt(double s) {
    final t = s.floor();
    return '${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}';
  }

  // ---- Yardımlar (macerada stoklu, serbest oyunda sınırsız) ---------------

  bool get _hintLocked => adventure && !prog.isUnlocked('hint');
  bool get _shuffleLocked => adventure && !prog.isUnlocked('shuffle');

  void _useHint() {
    final c = _c;
    if (c == null) return;
    if (_hintLocked) return _lockedInfo('hint');
    if (adventure && _freeHints > 0) {
      _freeHints--;
    } else if (adventure) {
      if (prog.hints <= 0) {
        _offerBuy('ipucu', 20, () => prog.update((p) => p.hints++), _useHint);
        return;
      }
      prog.update((p) => p.hints--);
    }
    c.hint();
    setState(() {});
  }

  void _useShuffle() {
    final c = _c;
    if (c == null) return;
    if (_shuffleLocked) return _lockedInfo('shuffle');
    if (adventure) {
      if (prog.shuffles <= 0) {
        _offerBuy(
          'karıştırma',
          30,
          () => prog.update((p) => p.shuffles++),
          _useShuffle,
        );
        return;
      }
      prog.update((p) => p.shuffles--);
    }
    c.shuffle();
    setState(() {});
  }

  void _lockedInfo(String id) {
    final u = prog.unlockFor(id);
    if (u != null) _snack('${u.title} ${u.level}. bölümde açılır.');
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            msg,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF0E4A3B),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _offerBuy(
    String what,
    int price,
    VoidCallback grant,
    VoidCallback then,
  ) async {
    final can = prog.jade >= price;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFFFBF0),
        title: Text(
          '${what[0].toUpperCase()}${what.substring(1)} hakkın bitti',
        ),
        content: Text(
          can
              ? '$price yeşim karşılığında bir $what alabilirsin. Sende ${prog.jade} yeşim var.'
              : 'Bölümleri bitirerek yeşim ve sandık ödülleri kazanırsın. Takılırsan "son çözülebilir an" her zaman ücretsizdir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          if (can)
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('$price yeşim'),
            ),
        ],
      ),
    );
    if (ok == true) {
      prog.update((p) => p.jade -= price);
      grant();
      then();
    }
  }

  void _restart() {
    final old = _c;
    if (old == null) return;
    setState(() {
      _showWin = false;
      _showStuck = false;
      _newBestScore = false;
      _autoCompleteScheduled = false;
      _reward = null;
      _timeUp = false;
      _extraTime = 0;
      old.paused = false;
      prog.clearGame(cfg.slot);
      final seed = adventure || cfg.mode == GameMode.daily
          ? cfg.seed
          : DateTime.now().microsecondsSinceEpoch & BoardCode.maxSeed;
      final fresh = Game.newGame(
          old.game.layout,
          seed,
          geometry: old.game.geo,
          distinctGroups: cfg.distinctGroups,
          difficulty: cfg.difficulty,
          trayMode: !prog.classicSolitaire && !memory,
        )..assignSpecials(cfg.rates);
      if (memory) fresh.makeMemory();
      old.newGame(fresh);
      _applyTalents();
    });
    prog.recordStart(cfg.mode.name);
  }

  /// Serbest Oyun tahtasının paylaşılabilir kodu (yoksa null).
  String? get _boardCode {
    final c = _c;
    if (cfg.mode != GameMode.free || cfg.freeChoice == null || c == null) return null;
    if (c.game.seed > BoardCode.maxSeed) return null;
    return BoardCode(cfg.freeChoice!, cfg.freeDiff ?? 1, c.game.seed).encode();
  }

  void _next() {
    final n = (cfg.level ?? 0) + 1;
    Navigator.of(context)
        .pushReplacement(fadeRoute(GameScreen(config: GameConfig.level(n))));
  }

  // ---- Yerleşim ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final simple = prog.simpleMode;
    return Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.keyZ, control: true): _Undo(),
        SingleActivator(LogicalKeyboardKey.keyY, control: true): _Redo(),
        SingleActivator(LogicalKeyboardKey.keyH): _Hint(),
        SingleActivator(LogicalKeyboardKey.keyS): _Shuffle(),
        SingleActivator(LogicalKeyboardKey.escape): _Back(),
        SingleActivator(LogicalKeyboardKey.arrowLeft): _FocusMove(Offset(-1, 0)),
        SingleActivator(LogicalKeyboardKey.arrowRight): _FocusMove(Offset(1, 0)),
        SingleActivator(LogicalKeyboardKey.arrowUp): _FocusMove(Offset(0, -1)),
        SingleActivator(LogicalKeyboardKey.arrowDown): _FocusMove(Offset(0, 1)),
        SingleActivator(LogicalKeyboardKey.tab): _FocusNext(false),
        SingleActivator(LogicalKeyboardKey.tab, shift: true): _FocusNext(true),
        SingleActivator(LogicalKeyboardKey.enter): _Activate(),
        SingleActivator(LogicalKeyboardKey.numpadEnter): _Activate(),
        SingleActivator(LogicalKeyboardKey.space): _Activate(),
      },
      child: Actions(
        actions: {
          _Undo: CallbackAction<_Undo>(onInvoke: (_) => _c?.undo()),
          _Redo: CallbackAction<_Redo>(onInvoke: (_) => _c?.redo()),
          _Hint: CallbackAction<_Hint>(onInvoke: (_) => _useHint()),
          _Shuffle: CallbackAction<_Shuffle>(onInvoke: (_) => _useShuffle()),
          _FocusMove: CallbackAction<_FocusMove>(onInvoke: (i) => _c?.focusMove(i.dir)),
          _FocusNext: CallbackAction<_FocusNext>(onInvoke: (i) => _c?.focusNext(back: i.back)),
          _Activate: CallbackAction<_Activate>(onInvoke: (_) => _c?.activateFocused()),
          _Back: CallbackAction<_Back>(
            onInvoke: (_) => Navigator.maybePop(context),
          ),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            body: Stack(
              children: [
                Positioned.fill(
                  child: !simple
                      ? RepaintBoundary(child: cfg.scenery)
                      : const RepaintBoundary(
                          child: CustomPaint(painter: _VitaFeltTablePainter()),
                        ),
                ),
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, bounds) {
                      final sideTools =
                          bounds.maxWidth >= 700 &&
                          bounds.maxWidth >= bounds.maxHeight * 1.5;
                      return Column(
                        children: [
                          _topBar(bounds.maxWidth),
                          Expanded(
                            child: sideTools
                                ? Row(
                                    children: [
                                      Expanded(child: _playfield()),
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 6,
                                        ),
                                        child: LayoutBuilder(
                                          builder: (_, area) => _boardToolbar(
                                            area.maxHeight,
                                            vertical: true,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : _playfield(),
                          ),
                          if (!sideTools) _boardToolbar(bounds.maxWidth),
                        ],
                      );
                    },
                  ),
                ),
                if (_tutorial) _tutorialBanner(),
                if (_giftBanner != null) _giftBannerView(),
                if (_showIntro) _introCard(),
                if (_showStuck) _stuckCard(),
                if (_timeUp) _timeUpCard(),
                if (_showWin && _c != null)
                  Positioned.fill(
                    child: RewardOverlay(
                      reward: _reward,
                      stars: _stars,
                      seconds: _c!.elapsed,
                      hints: _c!.hintsUsed,
                      title: adventure
                          ? '${cfg.title} tamam!'
                          : 'Tahta temizlendi!',
                      extras: [
                        if (memory)
                          _c!.memoryMisses == 0
                              ? 'Hiç yanlış çevirmeden!'
                              : 'Yanlış çevirme: ${_c!.memoryMisses}',
                        if (!zen && _c!.score > 0)
                          _newBestScore
                              ? 'Skor: ${_c!.score} · Yeni Rekor!'
                              : 'Skor: ${_c!.score}',
                        if (_goldEarned > 0)
                          'Altın taşlar: +$_goldEarned yeşim',
                        for (final g in _gifts) 'Hediye: $g',
                      ],
                      accent: Color(cfg.accent),
                      code: _boardCode,
                      onNext: adventure
                          ? _next
                          : cfg.mode == GameMode.daily
                          ? () => Navigator.of(context).maybePop()
                          : memory
                          ? () => Navigator.of(context).pushReplacement(
                              fadeRoute(GameScreen(config: GameConfig.memory((cfg.level ?? 0) + 1))))
                          : _restart,
                      nextLabel: adventure
                          ? 'Sonraki bölüm'
                          : cfg.mode == GameMode.daily
                          ? 'Takvime dön'
                          : memory
                          ? 'Sonraki tahta'
                          : 'Yeni oyun',
                      onReplay: _restart,
                      onMenu: () => Navigator.of(context).maybePop(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _playfield() {
    return LayoutBuilder(
      builder: (context, bounds) {
        _ensureGame(bounds.biggest);
        final c = _c;
        if (c == null) return const SizedBox.shrink();
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              BoardView(
                controller: c,
                palette: cfg.palette,
                dimBlocked: prog.dim,
                cornerIndex: prog.cornerIndex,
                highlightMatches: prog.highlightMatches,
              ),
              ListenableBuilder(
                listenable: c,
                builder: (context, _) {
                  final canAuto = c.canAutoComplete &&
                      !_showWin &&
                      !_showStuck &&
                      !_timeUp &&
                      !_showIntro;
                  if (canAuto && prog.autoCompleteAuto && !_autoCompleteScheduled) {
                    _autoCompleteScheduled = true;
                    Future<void>.delayed(const Duration(milliseconds: 320), () {
                      _autoCompleteScheduled = false;
                      if (mounted && c.canAutoComplete) {
                        c.startAutoComplete();
                      }
                    });
                  }
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      if (canAuto && !prog.autoCompleteAuto)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: PopIn(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(28),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFF7DFA4),
                                      Color(0xFFD8A64F),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: jadeIvory,
                                    width: 1.5,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0xAA000D08),
                                      blurRadius: 16,
                                      offset: Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(28),
                                    onTap: () {
                                      c.startAutoComplete();
                                      setState(() {});
                                    },
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 10,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.auto_awesome_rounded,
                                            color: jadeNight,
                                            size: 20,
                                          ),
                                          SizedBox(width: 7),
                                          Text(
                                            'Otomatik Bitir',
                                            style: TextStyle(
                                              color: jadeNight,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _topBar(double width) {
    final c = _c;
    Widget buildContent() {
      final remaining = c?.game.activeTiles ?? cfg.layout.size;
      final total = c?.board.size ?? cfg.layout.size;
      final pairs = c == null ? 0 : c.board.availableMoves().length;
      final wide = width >= 620;
      final showSubtitle = cfg.subtitle.isNotEmpty;
      final comboRatio = (!zen && !prog.simpleMode && c != null && c.combo >= 2)
          ? c.comboRemaining
          : 0.0;
      final comboActive = comboRatio > 0 && c != null;
      final title = Text(
        cfg.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: jadeIvory,
          fontFamily: 'Fraunces',
          fontSize: wide ? 19 : 16,
          fontWeight: FontWeight.w800,
          height: 1.05,
        ),
      );
      final subtitle = Text(
        cfg.subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: jadeGold,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      );
      final timed = _limit;
      final elapsed = c?.elapsed ?? 0;
      final time = timed == null ? elapsed : (timed - elapsed).clamp(0.0, 9999.0);
      final timeColor = c != null && c.timeFrozen
          ? const Color(0xFF91DAF7)
          : timed != null && time < 15
          ? const Color(0xFFFFADA1)
          : jadeIvory;
      final scoreValue = comboActive
          ? (width >= 520
                ? 'KOMBO x${c.combo} · ${c.score}'
                : 'x${c.combo} · ${c.score}')
          : '${c?.score ?? 0}';
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Geri dön',
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: jadeIvory,
                        size: 21,
                      ),
                    ),
                    Expanded(
                      child: wide
                          ? Row(
                              children: [
                                Flexible(child: title),
                                if (showSubtitle) ...[
                                  const SizedBox(width: 12),
                                  Flexible(child: subtitle),
                                ],
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [title, if (showSubtitle) subtitle],
                            ),
                    ),
                    if (!zen) ...[
                      _chip(
                        comboActive
                            ? Icons.auto_awesome_rounded
                            : Icons.workspace_premium_rounded,
                        scoreValue,
                        label: comboActive ? 'Aktif kombo ve puan' : 'Puan',
                        color: comboActive
                            ? (c.combo >= 5
                                  ? const Color(0xFFFFD54F)
                                  : const Color(0xFF9BF0D4))
                            : const Color(0xFFFFE09E),
                        borderColor: comboActive
                            ? (c.combo >= 5
                                  ? const Color(0xFFFFD54F)
                                  : const Color(0xFF66DDB1))
                            : null,
                      ),
                      const SizedBox(width: 5),
                    ],
                    _chip(
                      Icons.apps_rounded,
                      '$remaining',
                      label: 'Kalan taş',
                    ),
                    const SizedBox(width: 5),
                    if (!prog.simpleMode && width >= 420) ...[
                      _chip(
                        Icons.link_rounded,
                        '$pairs',
                        label: 'Açık çift',
                      ),
                      const SizedBox(width: 5),
                    ],
                    if (zen)
                      _chip(
                        Icons.spa_rounded,
                        '${prog.zenBoards}',
                        label: 'Tamamlanan tahtalar',
                      )
                    else
                      _chip(
                        timed != null || (c?.timeFrozen ?? false)
                            ? Icons.hourglass_top_rounded
                            : Icons.timer_outlined,
                        _fmt(time),
                        label: timed == null ? 'Geçen süre' : 'Kalan süre',
                        color: timeColor,
                      ),
                    _viewMenu(c),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  child: comboActive
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: comboRatio.clamp(0.0, 1.0),
                            minHeight: 2,
                            backgroundColor: Colors.white12,
                            color: c.combo >= 5
                                ? const Color(0xFFFFD54F)
                                : const Color(0xFF66DDB1),
                          ),
                        )
                      : TweenAnimationBuilder<double>(
                          tween: Tween(
                            end: total == 0 ? 0.0 : 1 - remaining / total,
                          ),
                          duration: const Duration(milliseconds: 320),
                          builder: (_, value, _) => ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: value.clamp(0.0, 1.0),
                              minHeight: 2,
                              backgroundColor: Colors.white12,
                              color: Color.lerp(
                                Color(cfg.accent),
                                jadeGold,
                                .35,
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (c == null) return buildContent();
    return ListenableBuilder(
      listenable: c,
      builder: (_, _) => buildContent(),
    );
  }

  Widget _chip(
    IconData icon,
    String value, {
    required String label,
    Color color = jadeIvory,
    Color? borderColor,
  }) {
    return Tooltip(
      message: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xCC43200F),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: borderColor ?? const Color(0x88A96B36),
            width: borderColor != null ? 1.3 : 1.0,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _viewMenu(BoardController? c) {
    return PopupMenuButton<_ViewAction>(
      enabled: c != null,
      tooltip: 'Tahta görünümü',
      icon: Icon(
        Icons.view_in_ar_rounded,
        color: c?.mode3d ?? false ? jadeGold : jadeIvory,
        size: 22,
      ),
      onSelected: (action) {
        if (c == null) return;
        switch (action) {
          case _ViewAction.toggle3d:
            prog.update((p) => p.view3d = !c.mode3d);
            c.setMode3d(prog.view3d);
          case _ViewAction.toggleLargeTiles:
            prog.update((p) => p.largeTiles = !p.largeTiles);
            c.setLargeTiles(prog.largeTiles);
          case _ViewAction.zoomIn:
            c.zoomStep(1.35);
          case _ViewAction.zoomOut:
            c.zoomStep(1 / 1.35);
          case _ViewAction.fit:
            c.resetZoom();
            c.resetOrbit();
        }
        setState(() {});
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _ViewAction.toggle3d,
          child: Text(c?.mode3d ?? false ? '2B görünüm' : '3B görünüm'),
        ),
        PopupMenuItem(
          value: _ViewAction.toggleLargeTiles,
          child: Text(
            prog.largeTiles ? 'Standart taş boyutu' : 'Büyük taş boyutu',
          ),
        ),
        const PopupMenuItem(value: _ViewAction.zoomIn, child: Text('Yakınlaş')),
        const PopupMenuItem(value: _ViewAction.zoomOut, child: Text('Uzaklaş')),
        const PopupMenuItem(
          value: _ViewAction.fit,
          child: Text('Tahtayı sığdır'),
        ),
      ],
    );
  }

  Widget _boardToolbar(double span, {bool vertical = false}) {
    final c = _c;
    final unlockedPowers = [
      if (adventure && !prog.simpleMode)
        for (final power in powers)
          if (prog.powerUnlocked(power.id)) power,
    ];
    final slotWidth = !vertical && span < 360 ? 48.0 : 55.0;
    final height = prog.simpleMode ? 58.0 : 48.0;
    final inlinePowers =
        span >=
        (4 + unlockedPowers.length) * (vertical ? height : slotWidth) + 28;
    final direction = vertical ? Axis.vertical : Axis.horizontal;
    Widget tool(
      String label,
      IconData icon,
      VoidCallback? onTap, {
      bool locked = false,
      int? count,
      String? tooltip,
      Color tone = jadeIvory,
    }) => _BoardTool(
      label: label,
      icon: locked ? Icons.lock_outline_rounded : icon,
      onTap: onTap,
      count: count,
      width: slotWidth,
      height: height,
      tone: tone,
      tooltip: tooltip,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 4),
      child: Material(
        color: const Color(0xF2462110),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xB3B2733B), width: 1.3),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: vertical
              ? const EdgeInsets.symmetric(vertical: 3)
              : const EdgeInsets.symmetric(horizontal: 3),
          child: SingleChildScrollView(
            scrollDirection: direction,
            child: Flex(
              direction: direction,
              mainAxisSize: MainAxisSize.min,
              children: [
                tool(
                  'Geri al',
                  Icons.undo_rounded,
                  c != null && c.game.canUndo ? () => setState(c.undo) : null,
                ),
                tool(
                  'İpucu',
                  Icons.lightbulb_outline_rounded,
                  c == null ? null : _useHint,
                  locked: _hintLocked,
                  count: adventure && !_hintLocked ? prog.hints : null,
                  tone: c != null &&
                          !c.isWon &&
                          !_hintLocked &&
                          c.hintPair == null &&
                          ((c.time - c.lastActionTime > 14) ||
                              (c.board.availableMoves().length <= 1 &&
                                  c.board.remaining > 2))
                      ? jadeGold
                      : jadeIvory,
                ),
                tool(
                  'Karıştır',
                  Icons.shuffle_rounded,
                  c == null ? null : _useShuffle,
                  locked: _shuffleLocked,
                  count: adventure && !_shuffleLocked ? prog.shuffles : null,
                ),
                tool(
                  adventure ? 'Baştan' : 'Yeni',
                  adventure ? Icons.replay_rounded : Icons.add_rounded,
                  c == null ? null : _restart,
                ),
                if (unlockedPowers.isNotEmpty) ...[
                  if (vertical)
                    const SizedBox(
                      width: 30,
                      child: Divider(height: 12, color: Color(0x457AA488)),
                    )
                  else
                    const SizedBox(
                      height: 24,
                      child: VerticalDivider(
                        width: 12,
                        color: Color(0x457AA488),
                      ),
                    ),
                  if (inlinePowers)
                    for (final power in unlockedPowers)
                      tool(
                        power.name,
                        power.icon,
                        c == null ? null : () => _usePower(power),
                        count: prog.power(power.id),
                        tooltip: '${power.name} · ${power.description}',
                        tone: Color.lerp(power.color, jadeIvory, .45)!,
                      )
                  else
                    PopupMenuButton<PowerDef>(
                      enabled: c != null,
                      tooltip: 'Güçler',
                      padding: EdgeInsets.zero,
                      onSelected: _usePower,
                      itemBuilder: (_) => [
                        for (final power in unlockedPowers)
                          PopupMenuItem(
                            value: power,
                            child: Row(
                              children: [
                                Icon(power.icon, color: power.color, size: 21),
                                const SizedBox(width: 10),
                                Text('${power.name} · ${prog.power(power.id)}'),
                              ],
                            ),
                          ),
                      ],
                      child: SizedBox(
                        width: slotWidth,
                        height: height,
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.bolt_rounded, size: 21, color: jadeGold),
                            Text(
                              'Güçler',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: jadeIvory,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const _tutorialTexts = [
    'Üstü açık taşlara dokunarak üstteki 5 gözlü ahşap yuvaya gönder; aynı iki taş yuvada buluşunca patlar!',
    'Harika! Bir taşı kaldırınca altındaki katman açılır. Yuvada aynı anda en fazla 5 taş tutabilirsin.',
    'Süper! Takılırsan Geri Al ve İpucu düğmeleri hep aşağıda.',
  ];

  Widget _tutorialBanner() {
    final i = _tutorialStep.clamp(0, _tutorialTexts.length - 1);
    return Positioned(
      left: 16,
      right: 16,
      top: MediaQuery.paddingOf(context).top + 54,
      child: IgnorePointer(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          transitionBuilder: (c, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, -0.4),
                end: Offset.zero,
              ).animate(a),
              child: c,
            ),
          ),
          child: Container(
            key: ValueKey(i),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xF0FFFBF0),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black38,
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                const Mascot(size: 54, mood: MascotMood.talk),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _tutorialTexts[i],
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF16233A),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Bölüm başında hedefleri gösteren kart; kendiliğinden kaybolur ve ilk dokunuşu yutmaz.
  Widget _introCard() {
    final par = _par;
    final mm = '${par ~/ 60}:${(par % 60).toString().padLeft(2, '0')}';
    return Positioned.fill(
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          if (_showIntro) setState(() => _showIntro = false);
        },
        child: IgnorePointer(
          child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(
            milliseconds: cfg.levelType == LevelType.normal ? 2600 : 3800,
          ),
          onEnd: () {
            if (mounted) setState(() => _showIntro = false);
          },
          builder: (_, t, _) {
            final inT = Curves.easeOutBack.transform((t / 0.2).clamp(0.0, 1.0));
            final out = ((t - 0.8) / 0.2).clamp(0.0, 1.0);
            return Opacity(
              opacity: (1 - out),
              child: Container(
                color: Colors.black.withValues(alpha: 0.25 * (1 - out)),
                alignment: const Alignment(0, -0.2),
                child: Transform.translate(
                  offset: Offset(0, -out * 60),
                  child: Transform.scale(
                    scale: 0.6 + 0.4 * inT,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        color: Color.lerp(Color(cfg.accent), Colors.black, 0.3),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: const Color(0xFFFFD98A),
                          width: 2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black54,
                            blurRadius: 30,
                            offset: Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            cfg.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            cfg.levelType == LevelType.normal
                                ? cfg.subtitle
                                : chapterTitle(cfg.level ?? 1),
                            style: const TextStyle(
                              color: Color(0xFFFFE9B8),
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (cfg.boardName.isNotEmpty)
                            Text(
                              '${cfg.boardName} tahtası',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          if (cfg.levelType != LevelType.normal) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x33000000),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0x66FFD98A),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    levelTypeIcon(cfg.levelType),
                                    color: const Color(0xFFFFD98A),
                                    size: 26,
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          cfg.levelType.title,
                                          style: const TextStyle(
                                            color: Color(0xFFFFD98A),
                                            fontWeight: FontWeight.w900,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Text(
                                          cfg.levelType.description,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var k = 0; k < 3; k++)
                                Transform.scale(
                                  scale: Curves.elasticOut.transform(
                                    ((t - 0.12 - k * 0.06) / 0.2).clamp(
                                      0.0,
                                      1.0,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.star_rounded,
                                    color: Color(0xFFFFC107),
                                    size: 30,
                                  ),
                                ),
                              const SizedBox(width: 8),
                              Text(
                                'yardımsız, $mm içinde',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      ),
    );
  }

  Widget _timeUpCard() {
    final canBuy = prog.jade >= 20;
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.45),
        alignment: Alignment.center,
        child: PopIn(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBF0),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFB3362C), width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.hourglass_empty_rounded,
                  size: 54,
                  color: Color(0xFFB3362C),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Süre doldu!',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_c!.board.remaining} taş kaldı. Biraz daha süre ister misin?',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15, color: Colors.black54),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: canBuy
                          ? () => setState(() {
                              prog.update((p) => p.jade -= 20);
                              _extraTime += 30;
                              _timeUp = false;
                              _c!.paused = false;
                            })
                          : null,
                      icon: const Icon(Icons.more_time_rounded),
                      label: const Text('+30 sn · 20 yeşim'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _restart,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Baştan'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stuckCard() {
    final trayFull = _c?.game.isTrayFull ?? false;
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.45),
        alignment: Alignment.center,
        child: PopIn(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBF0),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFB2733B), width: 2),
              boxShadow: const [
                BoxShadow(
                  blurRadius: 40,
                  color: Colors.black45,
                  offset: Offset(0, 16),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  trayFull
                      ? Icons.inventory_2_rounded
                      : Icons.extension_off_rounded,
                  size: 52,
                  color: trayFull
                      ? const Color(0xFFB3541E)
                      : const Color(0xFF1F7A63),
                ),
                const SizedBox(height: 10),
                Text(
                  trayFull ? '5 taş yuvası doldu!' : 'Hamle kalmadı',
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  trayFull
                      ? 'Üstteki 5 göz eşleşmeyen taşlarla doldu. Son hamleleri geri alıp farklı bir taş seçebilir ya da karıştırabilirsin.'
                      : 'Çözülebilir son ana ücretsiz dönebilir ya da taşları karıştırabilirsin.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15, color: Colors.black54),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    if (trayFull && (_c?.game.canUndo ?? false))
                      FilledButton.icon(
                        onPressed: () {
                          setState(() => _showStuck = false);
                          _c!.undo();
                        },
                        icon: const Icon(Icons.undo_rounded),
                        label: const Text('Son taşı geri al'),
                      ),
                    FilledButton.icon(
                      onPressed: () {
                        setState(() => _showStuck = false);
                        _c!.rewindToSolvable();
                      },
                      icon: const Icon(Icons.history_rounded),
                      label: Text(
                        trayFull ? 'Yuvayı boşalt (Geri sar)' : 'Son çözülebilir an',
                      ),
                    ),
                    if (!_shuffleLocked)
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() => _showStuck = false);
                          if (trayFull && (_c?.game.canUndo ?? false)) {
                            _c!.undo();
                          }
                          _useShuffle();
                        },
                        icon: const Icon(Icons.shuffle_rounded),
                        label: Text(
                          adventure
                              ? 'Karıştır (${prog.shuffles})'
                              : 'Karıştır',
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: _restart,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Baştan'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

IconData levelTypeIcon(LevelType t) => switch (t) {
  LevelType.treasure => Icons.diamond_rounded,
  LevelType.timed => Icons.hourglass_bottom_rounded,
  LevelType.iceStorm => Icons.ac_unit_rounded,
  LevelType.mysteryNight => Icons.help_center_rounded,
  LevelType.boss => Icons.workspace_premium_rounded,
  LevelType.lockKey => Icons.key_rounded,
  LevelType.normal => Icons.circle,
};

class _Undo extends Intent {
  const _Undo();
}

class _Redo extends Intent {
  const _Redo();
}

class _Hint extends Intent {
  const _Hint();
}

class _Shuffle extends Intent {
  const _Shuffle();
}

class _Back extends Intent {
  const _Back();
}

/// Klavye: ok tuşlarıyla serbest taşlar arasında gezinme.
class _FocusMove extends Intent {
  final Offset dir;
  const _FocusMove(this.dir);
}

class _FocusNext extends Intent {
  final bool back;
  const _FocusNext(this.back);
}

class _Activate extends Intent {
  const _Activate();
}

class _BoardTool extends StatelessWidget {
  final String label;
  final String? tooltip;
  final IconData icon;
  final VoidCallback? onTap;
  final int? count;
  final double width;
  final double height;
  final Color tone;

  const _BoardTool({
    required this.label,
    required this.icon,
    required this.onTap,
    required this.width,
    required this.height,
    required this.tone,
    this.count,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final color = onTap == null ? tone.withValues(alpha: .42) : tone;
    return Tooltip(
      message: tooltip ?? label,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: height,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: height > 50 ? 26 : 21, color: color),
                  if (count != null)
                    Positioned(
                      left: 15,
                      top: -3,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFFC93A2B),
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(
                            color: const Color(0xFFFFE0A3),
                            width: 0.8,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Text(
                            count! > 0 ? '$count' : '+',
                            style: const TextStyle(
                              color: jadeIvory,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: color,
                      fontSize: height > 50 ? 12 : 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Vita Mahjong tarzı ferah, göz yormayan zümrüt yeşili keçe masa zemini.
class _VitaFeltTablePainter extends CustomPainter {
  const _VitaFeltTablePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    // Sol-üstten yumuşak stüdyo ışığı alan zümrüt keçe masa geçişi
    canvas.drawRect(
      all,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.48, -0.58),
          radius: 1.42,
          colors: [
            Color(0xFF239B6E),
            Color(0xFF177653),
            Color(0xFF10593F),
            Color(0xFF0B412D),
          ],
          stops: [0.0, 0.36, 0.74, 1.0],
        ).createShader(all),
    );

    // İnce gömme masa bordürü ve köşe lotus süsü (çok zarif, düşük kontrastlı)
    final padX = size.width * 0.042;
    final padTop = size.height * 0.14;
    final padBot = size.height * 0.12;
    if (size.width > padX * 2 + 60 && size.height > padTop + padBot + 60) {
      final frame = RRect.fromRectAndRadius(
        Rect.fromLTRB(padX, padTop, size.width - padX, size.height - padBot),
        const Radius.circular(14),
      );
      canvas.drawRRect(
        frame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0x28042217),
      );
      canvas.drawRRect(
        frame.inflate(1.2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = const Color(0x1E6AE0B0),
      );
      // Köşelerde çok soluk kabartma çiçek rozeti
      final ornament = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0x146AE0B0);
      for (final c in [
        Offset(frame.left + 20, frame.top + 20),
        Offset(frame.right - 20, frame.top + 20),
        Offset(frame.left + 20, frame.bottom - 20),
        Offset(frame.right - 20, frame.bottom - 20),
      ]) {
        for (var k = 0; k < 4; k++) {
          canvas.drawCircle(
            c + Offset(k.isEven ? (k == 0 ? 5 : -5) : 0, k.isOdd ? (k == 1 ? 5 : -5) : 0),
            6,
            ornament,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
