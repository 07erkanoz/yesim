import 'package:material_ui/material_ui.dart';

import '../audio/sfx.dart';
import '../state/progress.dart';
import '../update/update_sheet.dart';
import '../update/updater.dart';
import 'about_screen.dart';
import 'widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Progress get p => Progress.instance;

  void _set(void Function(Progress) f) => setState(() => p.update(f));

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16);
    const sub = TextStyle(color: Colors.white60, fontSize: 13);
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Backdrop.scene(p.currentLevel, animate: !p.powerSave)),
        SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
              const Text('Ayarlar', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
            ]),
            Expanded(
              child: ListView(padding: const EdgeInsets.all(12), children: [
                SwitchListTile(
                  title: const Text('Ses', style: style),
                  value: p.sound,
                  onChanged: (v) => _set((p) {
                    p.sound = v;
                    Sfx.instance.enabled = v;
                  }),
                ),
                SwitchListTile(
                  title: const Text('Müzik', style: style),
                  subtitle: const Text('Sakin, kodla üretilmiş ortam müziği', style: sub),
                  value: p.music,
                  onChanged: (v) => _set((p) {
                    p.music = v;
                    Sfx.instance.setMusic(v);
                  }),
                ),
                SwitchListTile(
                  title: const Text('Durak taşları', style: style),
                  subtitle: const Text('Macerada her durağın kendi taş modeli kullanılır', style: sub),
                  value: p.chapterTiles,
                  onChanged: (v) => _set((p) => p.chapterTiles = v),
                ),
                SwitchListTile(
                  title: const Text('Sade Mod', style: style),
                  subtitle: const Text('Büyük düğmeler, az ayrıntı; büyükler için ideal', style: sub),
                  value: p.simpleMode,
                  onChanged: (v) => _set((p) => p.simpleMode = v),
                ),
                SwitchListTile(
                  title: const Text('Pil tasarrufu', style: style),
                  subtitle: const Text('Hareketli arka planı durdurur', style: sub),
                  value: p.powerSave,
                  onChanged: (v) => _set((p) => p.powerSave = v),
                ),
                SwitchListTile(
                  title: const Text('Köşe işaretleri', style: style),
                  subtitle: const Text('Taşların köşesine sayı ve takım işareti ekler (renk körlüğü için)', style: sub),
                  value: p.cornerIndex,
                  onChanged: (v) => _set((p) => p.cornerIndex = v),
                ),
                ListTile(
                  title: const Text('Kilitli taşları karart', style: style),
                  subtitle: Slider(
                    value: p.dim,
                    max: 0.5,
                    divisions: 10,
                    onChanged: (v) => _set((p) => p.dim = v),
                  ),
                ),
                if (Updater.supported) ...[
                  SwitchListTile(
                    title: const Text('Güncellemeleri denetle', style: style),
                    subtitle: const Text('Günde bir kez GitHub\'dan yeni sürüme bakar; hiçbir bilgi gönderilmez', style: sub),
                    value: p.autoUpdate,
                    onChanged: (v) => _set((p) => p.autoUpdate = v),
                  ),
                  ListTile(
                    leading: const Icon(Icons.system_update_rounded, color: Color(0xFFFFD98A)),
                    title: const Text('Şimdi denetle', style: style),
                    onTap: () => checkForUpdatesManually(context),
                  ),
                ],
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded, color: Color(0xFFFFD98A)),
                  title: const Text('Hakkında', style: style),
                  subtitle: const Text('Yeşim ve LifeOS, sürüm, gizlilik, emeği geçenler', style: sub),
                  trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white54),
                  onTap: () => Navigator.of(context).push(fadeRoute(const AboutScreen())),
                ),
                const SizedBox(height: 24),
                Center(
                  child: TextButton.icon(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('İlerlemeyi sıfırla?'),
                          content: const Text('Tüm bölümler, yıldızlar ve yeşimler silinir.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
                            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sıfırla')),
                          ],
                        ),
                      );
                      if (ok == true) {
                        _set((p) {
                          p.completed = 0;
                          p.stars.clear();
                          p.jade = 0;
                          p.hints = 3;
                          p.shuffles = 2;
                          p.tileSet = 'klasik';
                          p.theme = 'yesim';
                        });
                      }
                    },
                    icon: const Icon(Icons.restart_alt_rounded, color: Colors.white54),
                    label: const Text('İlerlemeyi sıfırla', style: TextStyle(color: Colors.white54)),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}
