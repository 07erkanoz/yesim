import 'package:material_ui/material_ui.dart';

import '../core/levels.dart';
import '../state/progress.dart';
import '../update/update_sheet.dart';
import '../update/updater.dart';
import 'about_screen.dart';
import 'achievements_screen.dart';
import 'album_screen.dart';
import '../state/events.dart';
import '../state/quests.dart';
import 'collection_screen.dart';
import 'daily_screen.dart';
import 'game_screen.dart';
import 'jade_style.dart';
import 'modes_screen.dart';
import 'journey_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'talents_screen.dart';
import 'wheel_screen.dart';
import 'widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Progress get p => Progress.instance;

  @override
  void initState() {
    super.initState();
    p.addListener(_changed);
    // Android: günde bir kez sessizce yeni sürüm denetle; varsa şık kartla sor.
    Future<void>.delayed(const Duration(seconds: 3), _autoUpdateCheck);
  }

  Future<void> _autoUpdateCheck() async {
    if (!Updater.supported || !p.autoUpdate || !mounted) return;
    final now = DateTime.now();
    final today = '${now.year}-${now.month}-${now.day}';
    if (p.lastUpdateCheck == today) return;
    try {
      final info = await Updater.check();
      p.update((p) => p.lastUpdateCheck = today);
      if (info == null || !mounted) return;
      // "Sonra" denen sürüm 3 gün sorulmaz
      final parts = p.updateSnooze.split('|');
      if (parts.length == 2 && parts[0] == info.version) {
        final since = DateTime.tryParse(parts[1]);
        if (since != null && now.difference(since).inDays < 3) return;
      }
      p.update(
        (p) => p.updateSnooze = '${info.version}|${now.toIso8601String()}',
      );
      final currentVersion = await Updater.currentVersion();
      if (mounted) await showUpdateSheet(context, info, currentVersion);
    } catch (_) {
      // Çevrimdışıyken sessiz kal; oyun internetsiz çalışır.
    }
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    p.removeListener(_changed);
    super.dispose();
  }

  Future<void> _go(Widget w) async {
    await Navigator.of(context).push(fadeRoute(w));
    if (mounted) setState(() {});
  }

  String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final chapter = chapterOf(p.currentLevel);
    if (p.simpleMode) {
      return Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            Backdrop.scene(p.currentLevel, animate: !p.powerSave),
            SafeArea(child: _simple(chapter)),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0E1E1A),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) {
            final wide = bounds.maxWidth >= 900;
            final inset = bounds.maxWidth < 440 ? 16.0 : 28.0;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(inset, 8, inset, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _topRow(),
                      const SizedBox(height: 20),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: _adventure(chapter, wide: true),
                            ),
                            const SizedBox(width: 24),
                            Expanded(flex: 4, child: _menu()),
                          ],
                        )
                      else ...[
                        _adventure(chapter, wide: false),
                        const SizedBox(height: 22),
                        _menu(),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _simple(Chapter ch) {
    Widget big(
      String label,
      String sub,
      IconData icon,
      Color col,
      VoidCallback onTap,
    ) => Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 110,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: col,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white54, width: 2),
            boxShadow: [
              BoxShadow(
                color: Color.lerp(col, Colors.black, 0.4)!,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 54),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      children: [
        Align(
          alignment: Alignment.topRight,
          child: IconButton(
            iconSize: 34,
            onPressed: () => _go(const SettingsScreen()),
            icon: const Icon(Icons.settings_rounded, color: Colors.white),
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  children: [
                    const Text(
                      'Yeşim Mahjong',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Fraunces',
                        color: jadeIvory,
                        fontSize: 40,
                      ),
                    ),
                    const SizedBox(height: 16),
                    big(
                      'Oyna',
                      'Bölüm ${p.currentLevel}',
                      Icons.play_arrow_rounded,
                      Color(ch.color),
                      () => _go(
                        GameScreen(config: GameConfig.level(p.currentLevel)),
                      ),
                    ),
                    if (p.isUnlocked('daily'))
                      big(
                        'Günün Bulmacası',
                        'Her gün yeni tahta',
                        Icons.calendar_month_rounded,
                        const Color(0xFFA35CB8),
                        () => _go(const DailyScreen()),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _questsEntry() {
    final quests = questsToday();
    final done = quests.where((q) => questValue(q) >= q.target).length;
    return _entry(
      'Günlük Görevler',
      Icons.task_alt_rounded,
      detail: '$done/${quests.length} tamamlandı',
      onTap: () => showModalBottomSheet<void>(
        context: context,
        backgroundColor: jadeNight,
        showDragHandle: true,
        builder: (_) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: _questsCard(),
          ),
        ),
      ),
    );
  }

  Widget _questsCard() {
    final qs = questsToday();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: const Color(0xE60C2E28),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x55FFD98A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.task_alt_rounded,
                color: Color(0xFFFFD98A),
                size: 22,
              ),
              const SizedBox(width: 8),
              const Text(
                'Günlük Görevler',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              Icon(
                p.questBonus
                    ? Icons.redeem_rounded
                    : Icons.card_giftcard_rounded,
                color: p.questBonus ? Colors.white38 : const Color(0xFFFFD98A),
                size: 22,
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final q in qs)
            Builder(
              builder: (_) {
                final v = questValue(q);
                final done = v >= q.target;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        done ? Icons.check_circle_rounded : q.kind.icon,
                        color: done ? const Color(0xFFE2A93B) : Colors.white70,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              q.text,
                              style: TextStyle(
                                color: done ? Colors.white54 : Colors.white,
                                fontWeight: FontWeight.w700,
                                decoration: done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 3),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(end: v / q.target),
                                duration: const Duration(milliseconds: 700),
                                builder: (_, t, _) => LinearProgressIndicator(
                                  value: t,
                                  minHeight: 6,
                                  backgroundColor: Colors.white12,
                                  color: done
                                      ? const Color(0xFFE2A93B)
                                      : const Color(0xFF9BF0D4),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      const JadeGem(size: 16),
                      Text(
                        ' ${q.reward}',
                        style: const TextStyle(
                          color: Color(0xFF9BF0D4),
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _topRow() {
    final stars = p.stars.values.fold<int>(0, (a, b) => a + b);
    return LayoutBuilder(
      builder: (context, bounds) {
        final narrow = bounds.maxWidth < 410;
        return Row(
          children: [
            Expanded(
              child: Text(
                narrow ? 'Yeşim' : 'Yeşim Mahjong',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Fraunces',
                  color: jadeIvory,
                  fontSize: narrow ? 24 : 29,
                ),
              ),
            ),
            Tooltip(
              message: 'Yıldızlar',
              child: Row(
                children: [
                  const Icon(Icons.star_rounded, color: jadeGold, size: 17),
                  const SizedBox(width: 3),
                  Text(
                    '$stars',
                    style: const TextStyle(
                      color: jadeIvory,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            JadeCounter(value: p.jade, size: 19),
            PopupMenuButton<String>(
              tooltip: 'Ayarlar ve bilgiler',
              icon: const Icon(Icons.more_horiz_rounded, color: jadeIvory),
              onSelected: (item) => _go(switch (item) {
                'settings' => const SettingsScreen(),
                'achievements' => const AchievementsScreen(),
                'stats' => const StatsScreen(),
                _ => const AboutScreen(),
              }),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'settings', child: Text('Ayarlar')),
                PopupMenuItem(value: 'achievements', child: Text('Başarımlar')),
                PopupMenuItem(value: 'stats', child: Text('İstatistikler')),
                PopupMenuItem(value: 'about', child: Text('Hakkında')),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _adventure(Chapter chapter, {required bool wide}) {
    final level = p.currentLevel;
    final reached = (level - 1) % levelsPerChapter;
    final stage = sceneStage(level);
    final chapterColor = Color(chapter.color);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x50000000),
            blurRadius: 28,
            offset: Offset(0, 13),
          ),
        ],
      ),
      child: Material(
        color: const Color(0xFF172D25),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0x40599A7A)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: wide ? 1.72 : 1.88,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/scenes/yesim-home.webp',
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, .2),
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Color(0x080D1F16),
                          Color(0xFF172D25),
                        ],
                        stops: [0, .65, 1],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                wide ? 25 : 16,
                0,
                wide ? 25 : 16,
                wide ? 25 : 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: Image.asset(
                          ChapterScenery.artwork(chapter.index),
                          width: 53,
                          height: 53,
                          fit: BoxFit.cover,
                          alignment: Alignment(stage.isEven ? -.5 : .5, 0),
                          excludeFromSemantics: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Macera · Bölüm $level',
                              style: const TextStyle(
                                color: Color(0xFFB7CDBF),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              chapterTitle(level),
                              style: TextStyle(
                                fontFamily: 'Fraunces',
                                color: jadeIvory,
                                fontSize: wide ? 34 : 26,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: reached / levelsPerChapter,
                            minHeight: 4,
                            color: Color.lerp(chapterColor, jadeGold, .35),
                            backgroundColor: const Color(0xFF335345),
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Text(
                        '$reached/$levelsPerChapter',
                        style: const TextStyle(
                          color: Color(0xFFC0D2C6),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () =>
                        _go(GameScreen(config: GameConfig.level(level))),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFDECA93),
                      foregroundColor: const Color(0xFF14241B),
                      minimumSize: const Size(0, 46),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 23),
                    label: Text(
                      p.completed == 0 ? 'Maceraya başla' : 'Maceraya devam et',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: () => _go(const JourneyScreen()),
                    icon: const Icon(Icons.map_outlined, size: 19),
                    label: const Text('Macera haritası'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFE7DBB9),
                      minimumSize: const Size(0, 42),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _entry(
    String label,
    IconData icon, {
    String? detail,
    VoidCallback? onTap,
  }) {
    return Material(
      color: const Color(0xFF172B23),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0x3D7AA488)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 93),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  onTap == null ? Icons.lock_outline_rounded : icon,
                  size: 21,
                  color: const Color(0xFFD5BE85),
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFFF7EDCF),
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (detail != null)
                  Text(
                    detail,
                    style: const TextStyle(
                      color: Color(0xFFB1C6B7),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Haftalık etkinlik kartı: hedef, ilerleme, kalan gün; dokununca ayrıntı.
  Widget _eventEntry() {
    final e = eventThisWeek();
    final v = eventValue();
    final left = eventDaysLeft();
    return _entry(
      e.title,
      e.icon,
      detail: p.eventDone ? 'Tamamlandı · ödül alındı' : '$v/${e.target} · $left gün kaldı',
      onTap: () => showModalBottomSheet<void>(
        context: context,
        backgroundColor: jadeNight,
        showDragHandle: true,
        builder: (_) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(e.icon, color: const Color(0xFFFFD98A)),
                const SizedBox(width: 8),
                Text(e.title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                const Spacer(),
                Text('$left gün kaldı', style: const TextStyle(color: Colors.white60, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 10),
              Text(e.text(e.target), style: const TextStyle(color: Color(0xFFFFFBF0), fontSize: 15)),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: v / e.target,
                  minHeight: 12,
                  backgroundColor: Colors.white12,
                  color: const Color(0xFFE2A93B),
                ),
              ),
              const SizedBox(height: 6),
              Text('$v / ${e.target}', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              Text(
                p.eventDone
                    ? 'Bu haftanın ödülü alındı. Pazartesi yeni etkinlik başlar.'
                    : 'Ödül: $weeklyReward yeşim ve $weeklyRewardHints ipucu. Her pazartesi yeni etkinlik.',
                style: const TextStyle(color: Color(0xFF9BF0D4), fontWeight: FontWeight.w700),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _menu() {
    final freeSave = p.savedGame('free');
    final daily = p.isUnlocked('daily');
    final modes = p.isUnlocked('freeplay');
    final items = [
      if (freeSave != null)
        _entry(
          'Serbest oyuna dön',
          Icons.replay_rounded,
          detail: '${(freeSave['config'] as Map)['title']}',
          onTap: () => _go(GameScreen(config: GameConfig.fromSave(freeSave))),
        ),
      _entry(
        'Günlük Bulmaca',
        Icons.calendar_month_outlined,
        detail: !daily
            ? '${p.unlockFor('daily')!.level}. bölümde açılır'
            : p.dailyDone.contains(_todayKey())
            ? 'Bugün tamam'
            : 'Bugünün tahtası',
        onTap: daily ? () => _go(const DailyScreen()) : null,
      ),
      _entry(
        'Oyun Modları',
        Icons.dashboard_customize_outlined,
        detail: modes
            ? 'Zen, Hafıza, Tepsi, Bağla, Serbest'
            : '${p.unlockFor('freeplay')!.level}. bölümde açılır',
        onTap: modes ? () => _go(const ModesScreen()) : null,
      ),
      if (p.completed >= 2) _questsEntry(),
      if (p.completed >= 2) _eventEntry(),
      _entry(
        'Çini Albümü',
        Icons.auto_stories_outlined,
        onTap: () => _go(const AlbumScreen()),
      ),
      _entry(
        'Koleksiyon',
        Icons.style_outlined,
        detail: 'Taş setleri ve masalar',
        onTap: () => _go(const CollectionScreen()),
      ),
      _entry(
        'Yetenekler',
        Icons.auto_awesome_outlined,
        onTap: () => _go(const TalentsScreen()),
      ),
      if (p.isUnlocked('wheel'))
        _entry(
          'Şans Çarkı',
          Icons.casino_outlined,
          detail: p.canSpin ? 'Bugünkü hediye hazır' : 'Yarın yeniden çevir',
          onTap: () => _go(const WheelScreen()),
        ),
      _entry(
        'Yarış',
        Icons.emoji_events_outlined,
        detail: p.isUnlocked('race')
            ? 'Hazırlanıyor'
            : '${p.unlockFor('race')!.level}. bölümde açılır',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Keşfet',
          style: TextStyle(
            fontFamily: 'Fraunces',
            color: jadeIvory,
            fontSize: 26,
          ),
        ),
        const SizedBox(height: 10),
        if (Progress.festival) ...[
          const Text(
            'Hafta sonu festivali · Yeşim ödülleri iki kat',
            style: TextStyle(
              color: Color(0xFFDEC389),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
        ],
        LayoutBuilder(
          builder: (context, bounds) {
            final cols = bounds.maxWidth >= 560
                ? 3
                : bounds.maxWidth >= 270
                ? 2
                : 1;
            final width = (bounds.maxWidth - (cols - 1) * 10) / cols;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final item in items) SizedBox(width: width, child: item),
              ],
            );
          },
        ),
      ],
    );
  }
}
