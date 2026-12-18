import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/levels.dart';
import '../core/tile.dart';
import 'powers.dart';

/// Masa temaları (serbest oyunda seçilir; macerada bölümün masası kullanılır).
class TableTheme {
  final String id, name;
  final int top, bottom, accent;
  final String? unlockId;
  const TableTheme(this.id, this.name, this.top, this.bottom, this.accent, [this.unlockId]);
}

/// Masalar: her durağa ulaşınca o durağın masası koleksiyona eklenir.
final tableThemes = [
  const TableTheme('yesim', 'Yeşim', 0xFF14483F, 0xFF061B19, 0xFF2E9A7E),
  for (final c in chapters.skip(1))
    TableTheme('masa_${c.index}', c.name, c.tableTop, c.tableBottom, c.color, 'chapter_${c.index}'),
];

/// Oyuncunun kalıcı ilerlemesi. Tamamen yerel, internet gerekmez.
class Progress extends ChangeNotifier {
  static final Progress instance = Progress._();
  Progress._();

  SharedPreferences? _prefs;

  /// Tamamlanan en yüksek bölüm.
  int completed = 0;
  final Map<int, int> stars = {};
  int jade = 0;
  int hints = 3;
  int shuffles = 2;
  String tileSet = 'klasik';
  String theme = 'yesim';
  bool sound = true;
  bool powerSave = false;
  bool cornerIndex = false;
  double dim = 0.05;
  bool largeTiles = true;
  bool highlightMatches = false;
  bool autoCompleteAuto = false;
  bool classicFlowerSeason = false;

  /// false = Vita 5 taş yuvalı mod (varsayılan), true = tepsisiz klasik Mahjong.
  bool classicSolitaire = false;
  bool music = false;
  int gamesWon = 0;
  int bestSeconds = 0;
  int bestScore = 0;

  /// Güç stokları ve yetenek seviyeleri.
  final Map<String, int> powerCounts = {};
  final Map<String, int> talentLevels = {};

  /// Başarım istatistikleri.
  int matchesTotal = 0;
  int zenBoards = 0;
  int trayWins = 0, linkWins = 0;
  int bestCombo = 0;
  int powersUsed = 0;
  int sessionWins = 0; // kaydedilmez

  /// Haftalık etkinlik: haftanın pazartesisi, ilerleme, ödül alındı mı.
  String eventWeek = '';
  int eventProgress = 0;
  bool eventDone = false;

  /// Oyuncunun dizilim editöründe çizdiği dizilimler (custom_layout.dart biçimi).
  final List<Map<String, dynamic>> customLayouts = [];

  /// Mod başına istatistik (adventure, free, daily, zen, tray, link).
  final Map<String, ModeStats> modeStats = {};
  ModeStats statsFor(String mode) => modeStats.putIfAbsent(mode, ModeStats.new);

  /// Yeni bir oyun başladı (devam edilen kayıtlar sayılmaz).
  void recordStart(String mode) => update((p) {
        final s = p.statsFor(mode);
        s.played++;
        s.last = DateTime.now().toIso8601String().substring(0, 10);
      });

  /// Oyun kazanıldı; [seconds] oyun süresi.
  void recordWin(String mode, double seconds) => update((p) {
        final s = p.statsFor(mode);
        s.won++;
        if (s.played < s.won) s.played = s.won;
        if (seconds > 0) {
          s.totalSeconds += seconds;
          if (s.bestSeconds == 0 || seconds < s.bestSeconds) s.bestSeconds = seconds;
        }
      });
  final Set<String> flags = {};
  final Set<String> achievements = {};
  int flag(String f) => flags.contains(f) ? 1 : 0;

  bool simpleMode = false;

  /// Android: günde bir kez GitHub'dan yeni sürüm denetimi.
  bool autoUpdate = true;
  String lastUpdateCheck = '';

  /// "Sonra" denen sürüm ve günü (3 gün yeniden sorulmaz).
  String updateSnooze = '';

  /// Oyunda 3B görünüm açık mı.
  bool view3d = false;

  /// Macerada durağın kendi taş modelini kullan (varsayılan açık).
  bool chapterTiles = true;

  /// Bir taş seti açık mı: ulaşılan durakların setleri ve açılış listesi.
  bool tileSetUnlocked(String id) {
    // Erişilebilirlik setleri baştan açık.
    if (id == 'klasik' || id == 'kontrast' || id.startsWith('renkkor_')) return true;
    for (var k = 0; k * levelsPerChapter < completed + 1; k++) {
      if (chapterTileSet(k * levelsPerChapter + 1) == id) return true;
    }
    return isUnlocked('set_$id');
  }

  /// Setin açılacağı bölüm (durak seti ya da açılış listesi).
  int tileSetUnlockLevel(String id) {
    for (var k = 0; k < 24; k++) {
      if (chapterTileSet(k * levelsPerChapter + 1) == id) return k * levelsPerChapter + 1;
    }
    return unlockFor('set_$id')?.level ?? 999;
  }

  /// Hafta Sonu Festivali: cumartesi ve pazar yeşim ödülleri iki kat.
  static bool get festival => DateTime.now().weekday >= DateTime.saturday;

  /// Şans çarkının son çevrildiği gün.
  String lastSpin = '';
  bool get canSpin {
    final n = DateTime.now();
    final k = '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
    return lastSpin != k && isUnlocked('wheel');
  }

  /// Okunan durak hikâyeleri (durak numarası, turlar dahil).
  final Set<int> storiesSeen = {};

  /// Günlük görevler.
  String questDay = '';
  final Map<String, int> questProgress = {};
  final Set<int> questDone = {};
  bool questBonus = false;

  /// Çini albümü: kazanılan parçalar ('sayfa:parça').
  final Set<String> albumPieces = {};
  bool hasPiece(int page, int i) => albumPieces.contains('$page:$i');
  int piecesOn(int page) => [for (var i = 0; i < 9; i++) if (hasPiece(page, i)) i].length;

  /// Bitirilen günlük bulmacalar (yyyy-aa-gg).
  final Set<String> dailyDone = {};

  int power(String id) => powerCounts[id] ?? 0;
  int talent(String id) => talentLevels[id] ?? 0;
  bool powerUnlocked(String id) => isUnlocked('power_$id');

  int get currentLevel => completed + 1;

  bool isUnlocked(String id) {
    if (id.startsWith('chapter_')) {
      return completed + 1 > int.parse(id.substring(8)) * levelsPerChapter;
    }
    for (final u in unlocks) {
      if (u.id == id) return completed + 1 >= u.level;
    }
    return true; // listede olmayanlar baştan açık
  }

  Unlock? unlockFor(String id) {
    if (id.startsWith('chapter_')) {
      final k = int.parse(id.substring(8));
      return Unlock(k * levelsPerChapter + 1, id, '${chapters[k].name} masası', '');
    }
    for (final u in unlocks) {
      if (u.id == id) return u;
    }
    return null;
  }

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    // Kural ve dizilim mimarisi Vita 5-taş yuvalı okunaklı piramit yapıya geçti:
    // önceki sürümün derin yığınlı kayıtlı yarım oyunlarını temizle ki yeni dengeli tahta açılsın.
    if ((_prefs!.getInt('rules') ?? 1) < 4) {
      for (final slot in ['adventure', 'free', 'daily']) {
        await _prefs!.remove('save_$slot');
      }
      await _prefs!.setInt('rules', 4);
    }
    final raw = _prefs!.getString('progress');
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      completed = j['completed'] as int? ?? 0;
      stars
        ..clear()
        ..addAll(((j['stars'] as Map?) ?? {}).map((k, v) => MapEntry(int.parse(k as String), v as int)));
      jade = j['jade'] as int? ?? 0;
      hints = j['hints'] as int? ?? 3;
      shuffles = j['shuffles'] as int? ?? 2;
      tileSet = j['tileSet'] as String? ?? 'klasik';
      theme = j['theme'] as String? ?? 'yesim';
      sound = j['sound'] as bool? ?? true;
      powerSave = j['powerSave'] as bool? ?? false;
      cornerIndex = j['cornerIndex'] as bool? ?? false;
      final savedDim = (j['dim'] as num?)?.toDouble();
      final cleanMigrated = j['vitaClean2'] as bool? ?? false;
      dim = (!cleanMigrated || savedDim == null) ? 0.05 : savedDim;
      largeTiles = j['largeTiles'] as bool? ?? true;
      highlightMatches = j['highlightMatches'] as bool? ?? false;
      autoCompleteAuto = j['autoCompleteAuto'] as bool? ?? false;
      classicFlowerSeason = j['classicFS'] as bool? ?? false;
      classicSolitaire = j['classicSolitaire'] as bool? ?? false;
      TileFace.groupFlowersAndSeasons = classicFlowerSeason;
      gamesWon = j['gamesWon'] as int? ?? 0;
      bestScore = j['bestScore'] as int? ?? 0;
      powerCounts
        ..clear()
        ..addAll(((j['powers'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, v as int)));
      matchesTotal = j['matches'] as int? ?? 0;
      zenBoards = j['zen'] as int? ?? 0;
      trayWins = j['trayWins'] as int? ?? 0;
      linkWins = j['linkWins'] as int? ?? 0;
      bestCombo = j['bestCombo'] as int? ?? 0;
      eventWeek = j['eventWeek'] as String? ?? '';
      eventProgress = j['eventProg'] as int? ?? 0;
      eventDone = j['eventDone'] as bool? ?? false;
      customLayouts
        ..clear()
        ..addAll(((j['custom'] as List?) ?? []).map((e) => (e as Map).cast<String, dynamic>()));
      modeStats
        ..clear()
        ..addAll(((j['modeStats'] as Map?) ?? {})
            .map((k, v) => MapEntry(k as String, ModeStats.fromJson((v as Map).cast<String, dynamic>()))));
      powersUsed = j['powersUsed'] as int? ?? 0;
      simpleMode = j['simple'] as bool? ?? false;
      lastSpin = j['lastSpin'] as String? ?? '';
      chapterTiles = j['chapterTiles'] as bool? ?? true;
      view3d = j['view3d'] as bool? ?? false;
      autoUpdate = j['autoUpdate'] as bool? ?? true;
      lastUpdateCheck = j['lastUpdateCheck'] as String? ?? '';
      updateSnooze = j['updateSnooze'] as String? ?? '';
      music = (j['vitaClean2'] as bool? ?? false) ? (j['music'] as bool? ?? false) : false;
      storiesSeen
        ..clear()
        ..addAll(((j['stories'] as List?) ?? []).cast<int>());
      questDay = j['questDay'] as String? ?? '';
      questProgress
        ..clear()
        ..addAll(((j['questProg'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, v as int)));
      questDone
        ..clear()
        ..addAll(((j['questDone'] as List?) ?? []).cast<int>());
      questBonus = j['questBonus'] as bool? ?? false;
      albumPieces
        ..clear()
        ..addAll(((j['album'] as List?) ?? []).cast<String>());
      flags
        ..clear()
        ..addAll(((j['flags'] as List?) ?? []).cast<String>());
      achievements
        ..clear()
        ..addAll(((j['ach'] as List?) ?? []).cast<String>());
      dailyDone
        ..clear()
        ..addAll(((j['daily'] as List?) ?? []).cast<String>());
      talentLevels
        ..clear()
        ..addAll(((j['talents'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, v as int)));
    } catch (e) {
      debugPrint('İlerleme okunamadı: $e');
    }
  }

  /// Geliştirme taklidinde diske yazma.
  bool noSave = false;

  Future<void> save() async {
    notifyListeners();
    if (noSave) return;
    await _prefs?.setString(
        'progress',
        jsonEncode({
          'completed': completed,
          'stars': stars.map((k, v) => MapEntry('$k', v)),
          'jade': jade,
          'hints': hints,
          'shuffles': shuffles,
          'tileSet': tileSet,
          'theme': theme,
          'sound': sound,
          'powerSave': powerSave,
          'cornerIndex': cornerIndex,
          'dim': dim,
          'vitaDim': true,
          'vitaClean2': true,
          'largeTiles': largeTiles,
          'highlightMatches': highlightMatches,
          'autoCompleteAuto': autoCompleteAuto,
          'classicFS': classicFlowerSeason,
          'classicSolitaire': classicSolitaire,
          'gamesWon': gamesWon,
          'bestScore': bestScore,
          'powers': powerCounts,
          'talents': talentLevels,
          'daily': dailyDone.toList(),
          'matches': matchesTotal,
          'zen': zenBoards,
          'trayWins': trayWins,
          'linkWins': linkWins,
          'bestCombo': bestCombo,
          'modeStats': modeStats.map((k, v) => MapEntry(k, v.toJson())),
          'custom': customLayouts,
          'eventWeek': eventWeek,
          'eventProg': eventProgress,
          'eventDone': eventDone,
          'powersUsed': powersUsed,
          'simple': simpleMode,
          'lastSpin': lastSpin,
          'chapterTiles': chapterTiles,
          'view3d': view3d,
          'autoUpdate': autoUpdate,
          'lastUpdateCheck': lastUpdateCheck,
          'updateSnooze': updateSnooze,
          'music': music,
          'flags': flags.toList(),
          'album': albumPieces.toList(),
          'questDay': questDay,
          'stories': storiesSeen.toList(),
          'questProg': questProgress,
          'questDone': questDone.toList(),
          'questBonus': questBonus,
          'ach': achievements.toList(),
        }));
  }

  // ---- Devam eden oyunlar (mod başına bir yuva) ----

  Map<String, dynamic>? savedGame(String slot) {
    final raw = _prefs?.getString('save_$slot');
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveGame(String slot, Map<String, dynamic> data) async =>
      _prefs?.setString('save_$slot', jsonEncode(data));

  Future<void> clearGame(String slot) async {
    await _prefs?.remove('save_$slot');
    notifyListeners();
  }

  /// Ardışık günlük bulmaca serisi (bugün ya da dün biten günden geriye).
  int get dailyStreak {
    var d = DateTime.now();
    String key(DateTime x) =>
        '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    if (!dailyDone.contains(key(d))) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (dailyDone.contains(key(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  void update(void Function(Progress p) f) {
    f(this);
    save();
  }
}

/// Bir bölüm bitince verilen ödül.
class LevelReward {
  final int level, stars, jade, hints, shuffles;
  final bool chest, firstClear, chapterClear;
  final List<Unlock> newUnlocks;

  /// Kazanılan güçler (id → adet).
  final Map<String, int> powers;

  /// Kazanılan çini parçaları (sayfa, parça) ve tamamlanan sayfalar.
  final List<(int, int)> pieces;
  final List<int> pagesDone;
  const LevelReward(this.level, this.stars, this.jade, this.hints, this.shuffles, this.chest, this.firstClear,
      this.newUnlocks, this.powers, {this.chapterClear = false, this.pieces = const [], this.pagesDone = const []});
}

LevelReward completeLevel(int level, int stars) {
  final p = Progress.instance;
  final first = level > p.completed;
  final prevStars = p.stars[level] ?? 0;
  // İlk geçişte tam ödül; tekrar oynayınca yalnızca kazanılan ek yıldızlar.
  var jade = first ? 10 + stars * 5 : (stars > prevStars ? (stars - prevStars) * 5 : 2);
  jade = (jade * (1 + 0.2 * p.talent('jade'))).round();
  if (Progress.festival) jade *= 2;
  final spec = levelSpec(level);
  final chest = first && spec.isChestLevel;
  var hints = 0, shuffles = 0;
  if (chest) {
    jade += 40;
    hints = 2;
    shuffles = 1;
  }
  final before = p.completed;
  final newLevel = first ? level : p.completed;
  // Güç ödülleri: sandıkta 1 (+ Sandık Bilgesi), ilk geçişte 3 yıldızla her 3 bölümde 1.
  final available = [for (final d in powers) if (newLevel + 1 >= d.unlockLevel) d.id];
  final gained = <String, int>{};
  void give(int k) {
    if (available.isEmpty) return;
    final id = available[(level * 7 + k * 3) % available.length];
    gained[id] = (gained[id] ?? 0) + 1;
  }
  if (chest) {
    for (var k = 0; k < 1 + p.talent('chest'); k++) {
      give(k);
    }
  }
  if (first && stars == 3 && level % 3 == 0) give(9);
  final chapterClear = first && spec.isChapterFinal;
  if (chapterClear) {
    jade += 100;
    for (final id in available) {
      gained[id] = (gained[id] ?? 0) + 1;
    }
  }
  // Yeni açılan güçlerden 2'şer hediye.
  for (final d in powers) {
    if (d.unlockLevel > before + 1 && d.unlockLevel <= newLevel + 1) {
      gained[d.id] = (gained[d.id] ?? 0) + 2;
    }
  }
  // Çini parçaları: ilk geçişte her 2 bölümde bir, sandıkta bir tane daha.
  final pieces = <(int, int)>[];
  final pagesDone = <int>[];
  int dropCount = (first && level % 2 == 0 ? 1 : 0) + (chest ? 1 : 0);
  for (var page = 0; page < 8 && dropCount > 0; page++) {
    for (var i = 0; i < 9 && dropCount > 0; i++) {
      // Sayfa içinde dağınık sırayla (yapboz hissi)
      final idx = (i * 4 + page) % 9;
      if (!p.hasPiece(page, idx) && !pieces.contains((page, idx))) {
        pieces.add((page, idx));
        dropCount--;
      }
    }
  }
  for (var page = 0; page < 8; page++) {
    final have = p.piecesOn(page) + pieces.where((x) => x.$1 == page).length;
    if (have == 9 && p.piecesOn(page) < 9) {
      pagesDone.add(page);
      jade += 150;
      for (final id in available) {
        gained[id] = (gained[id] ?? 0) + 2;
      }
    }
  }
  p.update((p) {
    for (final (pg, i) in pieces) {
      p.albumPieces.add('$pg:$i');
    }
    gained.forEach((k, v) => p.powerCounts[k] = p.power(k) + v);
    if (first) p.completed = level;
    if (stars > prevStars) p.stars[level] = stars;
    p.jade += jade;
    p.hints += hints;
    p.shuffles += shuffles;
    p.gamesWon++;
  });
  final news = [for (final u in unlocks) if (u.level > before + 1 && u.level <= p.completed + 1) u];
  return LevelReward(level, stars, jade, hints, shuffles, chest, first, news, gained,
      chapterClear: chapterClear, pieces: pieces, pagesDone: pagesDone);
}

/// Bir oyun modunun istatistiği.
class ModeStats {
  int played = 0, won = 0;
  double totalSeconds = 0, bestSeconds = 0;

  /// Son oynanan gün (yyyy-aa-gg).
  String last = '';

  ModeStats();

  double get winRate => played == 0 ? 0 : won / played;
  double get averageSeconds => won == 0 ? 0 : totalSeconds / won;

  Map<String, dynamic> toJson() => {'p': played, 'w': won, 't': totalSeconds, 'b': bestSeconds, 'l': last};

  factory ModeStats.fromJson(Map<String, dynamic> j) => ModeStats()
    ..played = j['p'] as int? ?? 0
    ..won = j['w'] as int? ?? 0
    ..totalSeconds = (j['t'] as num?)?.toDouble() ?? 0
    ..bestSeconds = (j['b'] as num?)?.toDouble() ?? 0
    ..last = j['l'] as String? ?? '';
}
