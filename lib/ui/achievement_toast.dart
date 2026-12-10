import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../audio/sfx.dart';
import '../state/achievements.dart';
import 'widgets.dart';

/// Uygulamanın her yerinde, yeni başarımı yukarıdan kayan madalyayla duyurur.
class AchievementToastHost extends StatefulWidget {
  final Widget child;
  const AchievementToastHost({super.key, required this.child});

  @override
  State<AchievementToastHost> createState() => _AchievementToastHostState();
}

class _AchievementToastHostState extends State<AchievementToastHost> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 3400));
  AchievementDef? _current;

  @override
  void initState() {
    super.initState();
    achievementQueue.addListener(_pump);
    _a.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        setState(() => _current = null);
        _pump();
      }
    });
  }

  void _pump() {
    if (_current != null) return;
    final q = achievementQueue.value;
    if (q.isEmpty) return;
    achievementQueue.value = q.sublist(1);
    setState(() => _current = q.first);
    Sfx.instance.win();
    _a.forward(from: 0);
  }

  @override
  void dispose() {
    achievementQueue.removeListener(_pump);
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = _current;
    return Stack(children: [
      widget.child,
      if (a != null)
        AnimatedBuilder(
          animation: _a,
          builder: (context, _) {
            final t = _a.value;
            final inT = Curves.easeOutBack.transform((t / 0.15).clamp(0.0, 1.0));
            final outT = Curves.easeInCubic.transform(((t - 0.85) / 0.15).clamp(0.0, 1.0));
            final y = -140 + 140 * inT - 160 * outT;
            final spin = (t / 0.35).clamp(0.0, 1.0);
            return Positioned(
              top: MediaQuery.paddingOf(context).top + 12 + y,
              left: 16,
              right: 16,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 420),
                    padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
                    decoration: BoxDecoration(
                      color: const Color(0xF2382A10),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFFFD98A), width: 2),
                      boxShadow: [
                        BoxShadow(
                            color: const Color(0xFFFFC94A).withValues(alpha: 0.35 + 0.2 * math.sin(t * 20)),
                            blurRadius: 24),
                        const BoxShadow(color: Colors.black54, blurRadius: 16, offset: Offset(0, 8)),
                      ],
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: Row(children: [
                        // Dönerek gelen madalya
                        Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.002)
                            ..rotateY((1 - Curves.easeOutCubic.transform(spin)) * math.pi * 4),
                          child: Container(
                            width: 54,
                            height: 54,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                center: Alignment(-0.3, -0.4),
                                colors: [Color(0xFFFFF1C1), Color(0xFFFFC94A), Color(0xFFB8862E)],
                              ),
                            ),
                            child: Icon(a.icon, color: const Color(0xFF5A3A00), size: 30),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                            Text(a.label,
                                style: TextStyle(
                                    color: Color(0xFFFFD98A), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 2)),
                            Text(a.title,
                                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                            Text(a.description, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          ]),
                        ),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          const JadeGem(size: 20),
                          Text(' +${a.reward}',
                              style: const TextStyle(color: Color(0xFF9BF0D4), fontWeight: FontWeight.w900, fontSize: 16)),
                        ]),
                      ]),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
    ]);
  }
}
