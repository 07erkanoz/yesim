import 'package:material_ui/material_ui.dart';

import '../core/daily.dart';
import '../state/progress.dart';
import 'widgets.dart';

/// Kişisel istatistikler: genel özet, mod kartları, son 30 günün günlük şeridi.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  static const _modes = [
    ('adventure', 'Macera', Icons.map_rounded, Color(0xFF1F7A63)),
    ('daily', 'Günlük Bulmaca', Icons.calendar_month_rounded, Color(0xFF2B4C8C)),
    ('zen', 'Zen', Icons.spa_rounded, Color(0xFF1F7A63)),
    ('memory', 'Hafıza', Icons.psychology_rounded, Color(0xFF2B4C8C)),
    ('free', 'Serbest Oyun', Icons.dashboard_customize_rounded, Color(0xFFB3362C)),
    ('tray', "3'lü Tepsi", Icons.view_week_rounded, Color(0xFFE2A93B)),
    ('link', 'Bağla', Icons.hub_rounded, Color(0xFF2B4C8C)),
  ];

  static String _time(double s) {
    if (s <= 0) return '—';
    final t = s.round();
    return '${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final p = Progress.instance;
    final totalPlayed = p.modeStats.values.fold<int>(0, (a, s) => a + s.played);
    final totalWon = p.modeStats.values.fold<int>(0, (a, s) => a + s.won);
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Backdrop.scene(p.currentLevel, animate: !p.powerSave)),
        SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
              const Text('İstatistikler', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
            ]),
            Expanded(
              child: ContentWidth(
                max: 820,
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  PopIn(
                    child: _panel(Row(children: [
                      _big('$totalWon', 'kazanılan oyun'),
                      _big(totalPlayed == 0 ? '—' : '%${(100 * totalWon / totalPlayed).round()}', 'kazanma oranı'),
                      _big('${p.matchesTotal}', 'eşleşme'),
                      _big('x${p.bestCombo}', 'en iyi kombo'),
                    ])),
                  ),
                  const SizedBox(height: 12),
                  PopIn(delay: const Duration(milliseconds: 60), child: _dailyStrip(p)),
                  const SizedBox(height: 12),
                  LayoutBuilder(builder: (context, cons) {
                    final cols = cons.maxWidth > 560 ? 2 : 1;
                    final w = (cons.maxWidth - (cols - 1) * 12) / cols;
                    return Wrap(spacing: 12, runSpacing: 12, children: [
                      for (var i = 0; i < _modes.length; i++)
                        SizedBox(
                          width: w,
                          child: PopIn(
                            delay: Duration(milliseconds: 100 + 50 * i),
                            child: _modeCard(_modes[i], p.modeStats[_modes[i].$1] ?? ModeStats()),
                          ),
                        ),
                    ]);
                  }),
                  const SizedBox(height: 10),
                  const Text('İstatistikler bu cihazda tutulur; bu sürümden önce oynanan oyunlar sayılmaz.',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12)),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _panel(Widget child) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xE60C2E28),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0x66FFD98A)),
        ),
        child: child,
      );

  Widget _big(String value, String label) => Expanded(
        child: Column(children: [
          Text(value,
              style: const TextStyle(
                  fontFamily: 'Fraunces', color: Color(0xFFFFD98A), fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ]),
      );

  Widget _dailyStrip(Progress p) {
    final today = DateTime.now();
    final days = [for (var i = 29; i >= 0; i--) DateTime(today.year, today.month, today.day - i)];
    final done = days.where((d) => p.dailyDone.contains(dayKey(d))).length;
    return _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Text('Son 30 gün · Günlük Bulmaca',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
        const Spacer(),
        Text('$done / 30  ·  seri ${p.dailyStreak}',
            style: const TextStyle(color: Color(0xFFFFD98A), fontWeight: FontWeight.w800, fontSize: 13)),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        for (final d in days)
          Expanded(
            child: Container(
              height: 18,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: p.dailyDone.contains(dayKey(d)) ? const Color(0xFF9BF0D4) : Colors.white12,
                border: d.day == today.day && d.month == today.month
                    ? Border.all(color: const Color(0xFFFFD98A), width: 1.5)
                    : null,
              ),
            ),
          ),
      ]),
    ]));
  }

  Widget _modeCard((String, String, IconData, Color) m, ModeStats s) {
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(children: [
            Text(k, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            const Spacer(),
            Text(v, style: const TextStyle(color: Color(0xFFFFFBF0), fontWeight: FontWeight.w800, fontSize: 13)),
          ]),
        );
    return _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: m.$4, shape: BoxShape.circle),
          child: Icon(m.$3, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 10),
        Text(m.$2, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
      ]),
      const SizedBox(height: 8),
      row('Oynanan / kazanılan', '${s.played} / ${s.won}'),
      row('Kazanma oranı', s.played == 0 ? '—' : '%${(100 * s.winRate).round()}'),
      row('Ortalama süre', _time(s.averageSeconds)),
      row('En iyi süre', _time(s.bestSeconds)),
    ]));
  }
}
