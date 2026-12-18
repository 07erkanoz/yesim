import 'package:material_ui/material_ui.dart';

import '../state/powers.dart';
import '../state/progress.dart';
import 'widgets.dart';

/// Güçler (satın alınır, oyunda harcanır) ve kalıcı yetenekler (seviye atlar).
class TalentsScreen extends StatefulWidget {
  const TalentsScreen({super.key});

  @override
  State<TalentsScreen> createState() => _TalentsScreenState();
}

class _TalentsScreenState extends State<TalentsScreen> {
  Progress get p => Progress.instance;
  String? _flash; // az önce yükseltilen/alınan öğe

  void _buyPower(PowerDef d) {
    if (p.jade < d.price) return _poor(d.price);
    setState(() {
      p.update((p) {
        p.jade -= d.price;
        p.powerCounts[d.id] = p.power(d.id) + 1;
      });
      _flash = d.id;
    });
  }

  void _upgrade(TalentDef t) {
    final lvl = p.talent(t.id);
    if (lvl >= 3) return;
    final cost = t.cost[lvl];
    if (p.jade < cost) return _poor(cost);
    setState(() {
      p.update((p) {
        p.jade -= cost;
        p.talentLevels[t.id] = lvl + 1;
      });
      _flash = t.id;
    });
  }

  void _poor(int need) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF0E4A3B),
        content: Text('$need yeşim gerekiyor. Bölümleri bitirerek yeşim kazan!'),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final talentsOpen = p.isUnlocked('talents');
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Backdrop.scene(p.currentLevel, animate: !p.powerSave)),
        SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
              const Text('Yetenekler', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
              const Spacer(),
              JadeCounter(value: p.jade),
              const SizedBox(width: 12),
            ]),
            Expanded(
              child: ContentWidth(child: ListView(padding: const EdgeInsets.all(16), children: [
                const _Head('Güçler', 'Oyun sırasında tek dokunuşla kullanılır.'),
                for (var i = 0; i < powers.length; i++)
                  PopIn(delay: Duration(milliseconds: 60 * i), child: _powerCard(powers[i])),
                const SizedBox(height: 18),
                const _Head('Kalıcı yetenekler', 'Bir kez geliştir, her bölümde işe yarasın.'),
                if (!talentsOpen)
                  Text('${p.unlockFor('talents')!.level}. bölümde açılır.',
                      style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
                for (var i = 0; i < talents.length; i++)
                  Opacity(
                    opacity: talentsOpen ? 1 : 0.45,
                    child: PopIn(delay: Duration(milliseconds: 240 + 60 * i), child: _talentCard(talents[i], talentsOpen)),
                  ),
              ])),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _icon(IconData icon, Color col, {double size = 52}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.3, -0.4),
            colors: [Color.lerp(col, Colors.white, 0.45)!, col, Color.lerp(col, Colors.black, 0.45)!],
          ),
          border: Border.all(color: Colors.white70, width: 2),
          boxShadow: [BoxShadow(color: col.withValues(alpha: 0.5), blurRadius: 12)],
        ),
        child: Icon(icon, color: Colors.white, size: size * 0.55),
      );

  Widget _card({required Widget child, required bool flash}) => TweenAnimationBuilder<double>(
        key: ValueKey(flash ? DateTime.now().millisecondsSinceEpoch : 0),
        tween: Tween(begin: flash ? 1 : 0, end: 0),
        duration: const Duration(milliseconds: 700),
        builder: (_, v, ch) => Transform.scale(
          scale: 1 + 0.04 * v,
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Color.lerp(Colors.white.withValues(alpha: 0.08), const Color(0x66FFD98A), v),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white24),
            ),
            child: ch,
          ),
        ),
        child: child,
      );

  Widget _powerCard(PowerDef d) {
    final open = p.powerUnlocked(d.id);
    final flash = _flash == d.id;
    if (flash) _flash = null;
    return _card(
      flash: flash,
      child: Row(children: [
        Opacity(opacity: open ? 1 : 0.4, child: _icon(open ? d.icon : Icons.lock_rounded, d.color)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(d.name, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(width: 8),
              if (open)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                  decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(10)),
                  child: Text('x${p.power(d.id)}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
                ),
            ]),
            Text(open ? d.description : '${d.unlockLevel}. bölümde açılır',
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ]),
        ),
        if (open)
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1C7560), padding: const EdgeInsets.symmetric(horizontal: 12)),
            onPressed: () => _buyPower(d),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const JadeGem(size: 16),
              const SizedBox(width: 4),
              Text('${d.price}', style: const TextStyle(fontWeight: FontWeight.w900)),
            ]),
          ),
      ]),
    );
  }

  Widget _talentCard(TalentDef t, bool open) {
    final lvl = p.talent(t.id);
    final flash = _flash == t.id;
    if (flash) _flash = null;
    return _card(
      flash: flash,
      child: Row(children: [
        _icon(t.icon, t.color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.name, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Row(children: [
              for (var k = 0; k < 3; k++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutBack,
                  margin: const EdgeInsets.only(right: 4),
                  width: k < lvl ? 26 : 20,
                  height: 8,
                  decoration: BoxDecoration(
                    color: k < lvl ? t.color : Colors.white24,
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: k < lvl ? [BoxShadow(color: t.color, blurRadius: 6)] : null,
                  ),
                ),
            ]),
            const SizedBox(height: 4),
            Text(lvl < 3 ? 'Sonraki: ${t.levels[lvl]}' : '${t.levels[2]} (en üst)',
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ]),
        ),
        if (lvl < 3 && open)
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB8862E), padding: const EdgeInsets.symmetric(horizontal: 12)),
            onPressed: () => _upgrade(t),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.arrow_upward_rounded, size: 16),
              const JadeGem(size: 16),
              const SizedBox(width: 3),
              Text('${t.cost[lvl]}', style: const TextStyle(fontWeight: FontWeight.w900)),
            ]),
          ),
      ]),
    );
  }
}

class _Head extends StatelessWidget {
  final String title, sub;
  const _Head(this.title, this.sub);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: Color(0xFFFFD98A), fontSize: 18, fontWeight: FontWeight.w900)),
          Text(sub, style: const TextStyle(color: Colors.white60, fontSize: 13)),
        ]),
      );
}
