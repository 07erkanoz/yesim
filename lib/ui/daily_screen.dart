import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/daily.dart';
import '../state/progress.dart';
import 'free_play_screen.dart' show LayoutThumb;
import 'game_screen.dart';
import 'widgets.dart';

/// Günlük bulmaca takvimi: bu ayın günleri, seri, aylık rozet.
class DailyScreen extends StatefulWidget {
  const DailyScreen({super.key});

  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  Progress get p => Progress.instance;
  late DateTime _sel = _today;

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  Future<void> _play(DateTime d) async {
    final saved = p.savedGame('daily');
    final cfg = saved != null && (saved['config'] as Map)['daily'] == dayKey(d)
        ? GameConfig.fromSave(saved)
        : GameConfig.daily(d);
    await Navigator.of(context).push(fadeRoute(GameScreen(config: cfg)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = _today;
    final first = DateTime(t.year, t.month, 1);
    final days = DateTime(t.year, t.month + 1, 0).day;
    final doneThisMonth = [for (var d = 1; d <= days; d++) if (p.dailyDone.contains(dayKey(DateTime(t.year, t.month, d)))) d].length;
    final spec = dailySpec(_sel);
    final selDone = p.dailyDone.contains(dayKey(_sel));
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Backdrop.scene(p.currentLevel, animate: !p.powerSave)),
        SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
              const Text('Günlük Bulmaca', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(20)),
                child: Row(children: [
                  const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF8A3D), size: 18),
                  const SizedBox(width: 4),
                  Text('${p.dailyStreak} gün', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                ]),
              ),
              const SizedBox(width: 12),
            ]),
            Expanded(
              child: ContentWidth(max: 560, child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), children: [
                Center(
                  child: Text('${monthName(t.month)} ${t.year}',
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  for (final d in const ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'])
                    Expanded(
                        child: Center(
                            child: Text(d, style: const TextStyle(color: Colors.white54, fontWeight: FontWeight.w800)))),
                ]),
                const SizedBox(height: 6),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  children: [
                    for (var k = 0; k < first.weekday - 1; k++) const SizedBox(),
                    for (var d = 1; d <= days; d++) _day(DateTime(t.year, t.month, d)),
                  ],
                ),
                const SizedBox(height: 14),
                // Aylık rozet ilerlemesi
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(18)),
                  child: Row(children: [
                    Icon(Icons.workspace_premium_rounded,
                        size: 46, color: doneThisMonth >= 20 ? const Color(0xFFFFC107) : Colors.white24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${monthName(t.month)} rozeti',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: math.min(1, doneThisMonth / 20),
                            minHeight: 10,
                            backgroundColor: Colors.white12,
                            color: const Color(0xFFFFD98A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('$doneThisMonth / 20 gün', style: const TextStyle(color: Colors.white60, fontSize: 13)),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
                Container(
                  height: 150,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(18)),
                  child: Row(children: [
                    SizedBox(width: 110, child: CustomPaint(painter: LayoutThumb(spec.layout, false), size: Size.infinite)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(spec.layout.name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                        Text('${spec.layout.size} taş', style: const TextStyle(color: Colors.white70)),
                        const SizedBox(height: 6),
                        Text(selDone ? 'Tamamlandı ✓' : 'Ödül: 20+ yeşim',
                            style: TextStyle(
                                color: selDone ? const Color(0xFF9BF0D4) : const Color(0xFFFFD98A),
                                fontWeight: FontWeight.w800)),
                      ]),
                    ),
                  ]),
                ),
              ])),
            ),
            ContentWidth(max: 560, child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: BigButton(
                label: _sel == t ? 'Bugünü oyna' : '${_sel.day} ${monthName(_sel.month)} oyna',
                sublabel: selDone ? 'Yeniden oyna' : 'Seriyi sürdür',
                icon: Icons.play_arrow_rounded,
                color: const Color(0xFF1F7A63),
                glow: !selDone,
                onTap: () => _play(_sel),
              ),
            )),
          ]),
        ),
      ]),
    );
  }

  Widget _day(DateTime d) {
    final t = _today;
    final done = p.dailyDone.contains(dayKey(d));
    final future = d.isAfter(t);
    final isToday = d == t;
    final sel = d == _sel;
    return GestureDetector(
      onTap: future ? null : () => setState(() => _sel = d),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done
              ? const Color(0xFFD98AE8)
              : future
                  ? Colors.white.withValues(alpha: 0.04)
                  : Colors.white.withValues(alpha: 0.14),
          border: Border.all(
              color: sel ? const Color(0xFFFFD98A) : (isToday ? Colors.white : Colors.transparent), width: sel ? 3 : 2),
          boxShadow: done ? const [BoxShadow(color: Color(0x88D98AE8), blurRadius: 10)] : null,
        ),
        alignment: Alignment.center,
        child: done
            ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
            : Text('${d.day}',
                style: TextStyle(
                    color: future ? Colors.white24 : Colors.white, fontWeight: FontWeight.w800)),
      ),
    );
  }
}
