import 'package:material_ui/material_ui.dart';

import 'dart:io';

import 'audio/sfx.dart';
import 'dev/diag.dart';
import 'dev/snapshot.dart';
import 'state/achievements.dart';
import 'state/progress.dart';
import 'ui/about_screen.dart';
import 'ui/achievement_toast.dart';
import 'ui/achievements_screen.dart';
import 'ui/album_screen.dart';
import 'ui/link_screen.dart';
import 'ui/modes_screen.dart';
import 'ui/tray_screen.dart';
import 'ui/collection_screen.dart';
import 'ui/daily_screen.dart';
import 'ui/free_play_screen.dart';
import 'ui/game_screen.dart';
import 'ui/home_screen.dart';
import 'ui/journey_screen.dart';
import 'ui/talents_screen.dart';
import 'ui/wheel_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Progress.instance.load();
  // Geliştirme: YESIM_PROGRESS=N ile (kaydetmeden) ilerlemiş bir oyuncuyu taklit et.
  final fake = int.tryParse(Platform.environment['YESIM_PROGRESS'] ?? '');
  if (fake != null) {
    final p = Progress.instance;
    p.noSave = true;
    p.simpleMode = Platform.environment['YESIM_SIMPLE'] == '1';
    p.completed = fake;
    p.jade = 640;
    for (final id in ['lightning', 'lantern', 'hourglass', 'dragon']) {
      p.powerCounts[id] = 3;
    }
    p.talentLevels['combo'] = 2;
    p.talentLevels['jade'] = 1;
    for (var i = 0; i < 9; i++) {
      if (i != 4) p.albumPieces.add('0:$i');
      if (i.isEven) p.albumPieces.add('1:$i');
    }
  }
  await Sfx.instance.init();
  Sfx.instance.enabled = Progress.instance.sound;
  // Müzik arka planda üretilir; arayüz beklemez.
  Sfx.instance.setMusic(Progress.instance.music && Platform.environment['YESIM_SHOT'] == null);
  final diag = Platform.environment['YESIM_DIAG'] == '1';
  // Eski sürümlerden gelen ilerleme için kazanılmış başarımları ver.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    // Geliştirme taklidinde (YESIM_PROGRESS) başarım bildirimi çıkmasın.
    if (!Progress.instance.noSave) Future<void>.delayed(const Duration(milliseconds: 1500), checkAchievements);
  });
  runApp(SnapshotHost(child: diag ? const Directionality(textDirection: TextDirection.ltr, child: DiagScene()) : const YesimApp()));
}

class YesimApp extends StatelessWidget {
  const YesimApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Yeşim Mahjong',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1F7A63)),
        useMaterial3: true,
        fontFamily: 'Nunito',
      ),
      home: _startScreen(),
      builder: (context, child) => AchievementToastHost(child: child ?? const SizedBox()),
    );
  }
}

/// Geliştirme: YESIM_SCREEN=journey|free|coll|level:N ile doğrudan aç.
Widget _startScreen() {
  final s = Platform.environment['YESIM_SCREEN'] ?? '';
  if (s == 'journey') return const JourneyScreen();
  if (s == 'free') return const FreePlayScreen();
  if (s == 'coll') return const CollectionScreen();
  if (s == 'talents') return const TalentsScreen();
  if (s == 'daily') return const DailyScreen();
  if (s == 'ach') return const AchievementsScreen();
  if (s == 'wheel') return const WheelScreen();
  if (s == 'album') return const AlbumScreen();
  if (s == 'modes') return const ModesScreen();
  if (s == 'about') return const AboutScreen();
  if (s == 'tray') return const TrayScreen();
  if (s == 'link') return const LinkScreen();
  if (s == 'zen') return GameScreen(config: GameConfig.zen(0));
  if (s.startsWith('level:')) return GameScreen(config: GameConfig.level(int.parse(s.substring(6))));
  return const HomeScreen();
}
