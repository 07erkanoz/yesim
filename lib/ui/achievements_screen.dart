import 'package:material_ui/material_ui.dart';

import '../state/achievements.dart';
import '../state/progress.dart';
import 'widgets.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Progress.instance;
    final done = achievements.where((a) => p.achievements.contains(a.id)).length;
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Backdrop.scene(p.currentLevel, animate: !p.powerSave)),
        SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
              const Text('Başarımlar', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
              const Spacer(),
              Text('$done / ${achievements.length}',
                  style: const TextStyle(color: Color(0xFFFFD98A), fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(width: 16),
            ]),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: achievements.length,
                itemBuilder: (_, i) {
                  final a = achievements[i];
                  final got = p.achievements.contains(a.id);
                  final v = a.progress(p).clamp(0, a.target);
                  return PopIn(
                    delay: Duration(milliseconds: 40 * i),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: got ? const Color(0x33FFD98A) : Colors.white.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: got ? const Color(0xFFFFD98A) : Colors.white24),
                      ),
                      child: Row(children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: got
                                ? const RadialGradient(
                                    center: Alignment(-0.3, -0.4),
                                    colors: [Color(0xFFFFF1C1), Color(0xFFFFC94A), Color(0xFFB8862E)])
                                : null,
                            color: got ? null : Colors.white12,
                          ),
                          child: Icon(a.icon, color: got ? const Color(0xFF5A3A00) : Colors.white38, size: 28),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(a.title,
                                style: TextStyle(
                                    color: got ? Colors.white : Colors.white70, fontSize: 16, fontWeight: FontWeight.w900)),
                            Text(a.description, style: const TextStyle(color: Colors.white60, fontSize: 13)),
                            if (!got && a.target > 1) ...[
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: v / a.target,
                                  minHeight: 6,
                                  backgroundColor: Colors.white12,
                                  color: const Color(0xFFFFC94A),
                                ),
                              ),
                              Text('$v / ${a.target}', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                            ],
                          ]),
                        ),
                        Column(children: [
                          const JadeGem(size: 18),
                          Text('${a.reward}',
                              style: TextStyle(
                                  color: got ? const Color(0xFF9BF0D4) : Colors.white54, fontWeight: FontWeight.w900)),
                        ]),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
