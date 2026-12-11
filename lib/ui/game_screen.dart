import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/sfx.dart';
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

enum GameMode { adventure, free, daily, zen }

/// Bir oyunun başlatılma ayarları.
class GameConfig {
  final GameMode mode;
  final Layout layout;
  final int seed;
  final int? distinctGroups;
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

  String get slot => mode.name;

  const GameConfig({
    required this.mode,
    required this.layout,
    required this.seed,
    this.distinctGroups,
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
    'par': parSeconds,
    'daily': dailyKey,
    'seed': seed,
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

  factory GameConfig.daily(DateTime d) {
    final spec = dailySpec(d);
    return GameConfig(
      mode: GameMode.daily,
      layout: spec.layout,
      seed: spec.seed,
      distinctGroups: spec.distinctGroups,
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
      final layout = cfg.layout.orientedFor(area.width / area.height);
      game = Game.newGame(layout, cfg.seed, distinctGroups: cfg.distinctGroups)
        ..assignSpecials(cfg.rates);
    }
    _c = BoardController(game, onEvent: _onEvent);
    _c!.onSpecial = _onSpecial;
    _c!.onThaw = () => questBump('ice');
    _c!.setMode3d(prog.view3d);
    _applyTalents();
    if (resume != null) {
      final c = _c!;
      c.elapsed = (resume['elapsed'] as num?)?.toDouble() ?? 0;
      c.hintsUsed = resume['hints'] as int? ?? 0;
      c.shufflesUsed = resume['shuffles'] as int? ?? 0;
      _freeHints = resume['freeHints'] as int? ?? _freeHints;
    } else {
      if (adventure || cfg.mode == GameMode.daily) {
        // Yerleşim sırasında kuruldu; kartı bir sonraki karede göster.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _showIntro = true);
        });
      }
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
    top: MediaQuery.paddingOf(context).top + 64,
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
      _reward = null;
      _timeUp = false;
      _extraTime = 0;
      old.paused = false;
      prog.clearGame(cfg.slot);
      final seed = adventure || cfg.mode == GameMode.daily
          ? cfg.seed
          : DateTime.now().microsecondsSinceEpoch & 0x7FFFFFFF;
      old.newGame(
        Game.newGame(
          old.game.layout,
          seed,
          geometry: old.game.geo,
          distinctGroups: cfg.distinctGroups,
        )..assignSpecials(cfg.rates),
      );
      _applyTalents();
    });
  }

  void _next() {
    final n = (cfg.level ?? 0) + 1;
    Navigator.of(context)
        .pushReplacement(fadeRoute(GameScreen(config: GameConfig.level(n))));
  }

  // ---- Yerleşim ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final compact = w < 430;
    final simple = prog.simpleMode;
    final contentWidth = w <= 860
        ? w
        : (860 + (w - 860) * .29).clamp(860.0, 1080.0);
    final btnSize = simple
        ? (w / 5.2).clamp(60.0, 80.0)
        : (w / 6.4).clamp(44.0, 62.0);
    return Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.keyZ, control: true): _Undo(),
        SingleActivator(LogicalKeyboardKey.keyY, control: true): _Redo(),
        SingleActivator(LogicalKeyboardKey.keyH): _Hint(),
        SingleActivator(LogicalKeyboardKey.keyS): _Shuffle(),
        SingleActivator(LogicalKeyboardKey.escape): _Back(),
      },
      child: Actions(
        actions: {
          _Undo: CallbackAction<_Undo>(onInvoke: (_) => _c?.undo()),
          _Redo: CallbackAction<_Redo>(onInvoke: (_) => _c?.redo()),
          _Hint: CallbackAction<_Hint>(onInvoke: (_) => _useHint()),
          _Shuffle: CallbackAction<_Shuffle>(onInvoke: (_) => _useShuffle()),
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
                      ? cfg.scenery
                      : Backdrop(
                          top: cfg.tableTop,
                          bottom: cfg.tableBottom,
                          accent: cfg.accent,
                          pattern: cfg.pattern,
                          animate: !prog.powerSave,
                        ),
                ),
                SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: contentWidth),
                      child: Column(
                        children: [
                          _topBar(compact),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, cons) {
                                _ensureGame(cons.biggest);
                                final c = _c;
                                if (c == null) return const SizedBox();
                                return Stack(
                                  children: [
                                    if (!simple)
                                      Positioned.fill(
                                        left: 8,
                                        right: 8,
                                        top: 6,
                                        bottom: 6,
                                        child: IgnorePointer(
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: const Color(0x6400150E),
                                              borderRadius:
                                                  BorderRadius.circular(19),
                                              border: Border.all(
                                                color: const Color(0x65E5BD70),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    Positioned.fill(
                                      // Yakınlaştırınca taşlar üst/alt çubukların üstüne taşmasın
                                      child: ClipRect(
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: compact ? 0 : 8,
                                          ),
                                          child: BoardView(
                                            controller: c,
                                            palette: cfg.palette,
                                            dimBlocked: prog.dim,
                                            cornerIndex: prog.cornerIndex,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      right: 6,
                                      top: 4,
                                      child: _viewControls(c),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          if (adventure && !simple) _powerBar(compact),
                          _bottomBar(btnSize),
                        ],
                      ),
                    ),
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
                        if (_goldEarned > 0)
                          'Altın taşlar: +$_goldEarned yeşim',
                        for (final g in _gifts) 'Hediye: $g',
                      ],
                      accent: Color(cfg.accent),
                      onNext: adventure
                          ? _next
                          : cfg.mode == GameMode.daily
                          ? () => Navigator.of(context).maybePop()
                          : _restart,
                      nextLabel: adventure
                          ? 'Sonraki bölüm'
                          : cfg.mode == GameMode.daily
                          ? 'Takvime dön'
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

  Widget _topBar(bool compact) {
    final c = _c;
    final remaining = c?.board.remaining ?? cfg.layout.size;
    final total = c?.board.size ?? cfg.layout.size;
    final pairs = c == null ? 0 : c.board.availableMoves().length;
    return Padding(
      padding: EdgeInsets.fromLTRB(compact ? 2 : 10, 4, compact ? 8 : 14, 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      cfg.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: jadeIvory,
                        fontFamily: 'Fraunces',
                        fontSize: compact ? 17 : 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (cfg.subtitle.isNotEmpty)
                      Text(
                        cfg.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: jadeGold,
                          fontSize: compact ? 11 : 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
              ),
              if (!prog.simpleMode) ...[
                _chip(Icons.link_rounded, '$pairs', compact),
                SizedBox(width: compact ? 4 : 8),
              ],
              if (zen)
                _chip(Icons.spa_rounded, '${prog.zenBoards}', compact)
              else if (_limit != null)
                _chip(
                  Icons.hourglass_bottom_rounded,
                  _fmt(
                    ((_limit! - (c?.elapsed ?? 0)).clamp(0, 9999)).toDouble(),
                  ),
                  compact,
                  tint: c != null && c.timeFrozen
                      ? const Color(0xFF5EC8F2)
                      : (_limit! - (c?.elapsed ?? 0) < 15
                            ? const Color(0xFFB3362C)
                            : const Color(0xFFB8862E)),
                )
              else
                _chip(
                  c != null && c.timeFrozen
                      ? Icons.hourglass_top_rounded
                      : Icons.timer_outlined,
                  _fmt(c?.elapsed ?? 0),
                  compact,
                  tint: c != null && c.timeFrozen
                      ? const Color(0xFF5EC8F2)
                      : null,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: total == 0 ? 0.0 : 1 - remaining / total),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => Stack(
                children: [
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: v.clamp(0.0, 1.0),
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        gradient: LinearGradient(
                          colors: [Color(cfg.accent), const Color(0xFFFFD98A)],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(
    IconData icon,
    String value,
    bool compact, {
    Color? tint,
  }) => AnimatedContainer(
    duration: const Duration(milliseconds: 400),
    padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: 5),
    decoration: BoxDecoration(
      color:
          tint?.withValues(alpha: 0.45) ?? Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: compact ? 15 : 18, color: Colors.white70),
        const SizedBox(width: 4),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, -0.6), end: Offset.zero)
                  .animate(
                    CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                  ),
              child: child,
            ),
          ),
          child: Text(
            value,
            key: ValueKey(value),
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 13 : 15,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    ),
  );

  /// Görünüm denetimleri: 3B aç/kapa, yakınlaş, uzaklaş, sığdır.
  Widget _viewControls(BoardController c) {
    Widget btn(
      IconData icon,
      String tip,
      VoidCallback onTap, {
      bool on = false,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Tooltip(
        message: tip,
        child: Material(
          color: on ? const Color(0xFFE2A93B) : const Color(0xCC0C2E28),
          shape: CircleBorder(
            side: BorderSide(
              color: on ? Colors.white : const Color(0x66FFD98A),
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              onTap();
              setState(() {});
            },
            child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(
                icon,
                size: 21,
                color: on ? const Color(0xFF16233A) : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: c,
      builder: (_, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.view_in_ar_rounded, '3B görünüm', () {
            prog.update((p) => p.view3d = !p.view3d);
            c.setMode3d(prog.view3d);
          }, on: c.mode3d),
          btn(Icons.zoom_in_rounded, 'Yakınlaş', () => c.zoomStep(1.35)),
          btn(Icons.zoom_out_rounded, 'Uzaklaş', () => c.zoomStep(1 / 1.35)),
          AnimatedOpacity(
            opacity: c.zoomed || (c.mode3d && c.yaw.abs() > 0.05) ? 1 : 0,
            duration: const Duration(milliseconds: 250),
            child: IgnorePointer(
              ignoring: !(c.zoomed || (c.mode3d && c.yaw.abs() > 0.05)),
              child: btn(Icons.fit_screen_rounded, 'Sığdır', () {
                c.resetZoom();
                c.resetOrbit();
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _powerBar(bool compact) {
    final list = [
      for (final d in powers)
        if (prog.powerUnlocked(d.id)) d,
    ];
    if (list.isEmpty) return const SizedBox(height: 4);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < list.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: PopIn(
                delay: Duration(milliseconds: 200 + i * 80),
                child: PowerButton(
                  def: list[i],
                  count: prog.power(list[i].id),
                  size: compact ? 44 : 50,
                  onTap: () => _usePower(list[i]),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _bottomBar(double size) {
    final c = _c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          PressableButton(
            icon: Icons.undo_rounded,
            label: 'Geri al',
            size: size,
            onTap: c != null && c.game.canUndo ? () => setState(c.undo) : null,
          ),
          PressableButton(
            icon: Icons.lightbulb_rounded,
            label: 'İpucu',
            size: size,
            locked: _hintLocked,
            badge: adventure && !_hintLocked ? prog.hints : null,
            onTap: c == null ? null : _useHint,
          ),
          PressableButton(
            icon: Icons.shuffle_rounded,
            label: 'Karıştır',
            size: size,
            locked: _shuffleLocked,
            badge: adventure && !_shuffleLocked ? prog.shuffles : null,
            onTap: c == null ? null : _useShuffle,
          ),
          PressableButton(
            icon: adventure ? Icons.replay_rounded : Icons.add_rounded,
            label: adventure ? 'Baştan' : 'Yeni',
            size: size,
            onTap: _restart,
          ),
        ],
      ),
    );
  }

  static const _tutorialTexts = [
    'Aynı iki taşı bul ve ikisine de dokun.',
    'Harika! Yalnızca serbest taşlar seçilebilir: üstü boş ve sağı ya da solu açık olanlar.',
    'Bir tane daha! Takılırsan ipucu ve geri al hep yanında.',
  ];

  Widget _tutorialBanner() {
    final i = _tutorialStep.clamp(0, _tutorialTexts.length - 1);
    return Positioned(
      left: 16,
      right: 16,
      top: MediaQuery.paddingOf(context).top + 70,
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

  /// Bölüm başında hedefleri gösteren kart; kendiliğinden kaybolur.
  Widget _introCard() {
    final par = _par;
    final mm = '${par ~/ 60}:${(par % 60).toString().padLeft(2, '0')}';
    return Positioned.fill(
      child: GestureDetector(
        onTap: () => setState(() => _showIntro = false),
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
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.4),
        alignment: Alignment.center,
        child: PopIn(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBF0),
              borderRadius: BorderRadius.circular(28),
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
                const Icon(
                  Icons.extension_off_rounded,
                  size: 52,
                  color: Color(0xFF1F7A63),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Hamle kalmadı',
                  style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Çözülebilir son ana ücretsiz dönebilir ya da taşları karıştırabilirsin.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: Colors.black54),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        setState(() => _showStuck = false);
                        _c!.rewindToSolvable();
                      },
                      icon: const Icon(Icons.history_rounded),
                      label: const Text('Son çözülebilir an'),
                    ),
                    if (!_shuffleLocked)
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() => _showStuck = false);
                          _useShuffle();
                        },
                        icon: const Icon(Icons.shuffle_rounded),
                        label: Text(
                          adventure
                              ? 'Karıştır (${prog.shuffles})'
                              : 'Karıştır',
                        ),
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
