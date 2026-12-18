import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state/progress.dart';
import '../update/update_sheet.dart';
import '../update/updater.dart';
import 'mascot.dart';
import 'widgets.dart';

const appVersion = '1.0.0';
const repoUrl = 'https://github.com/07erkanoz/yesim';
const lifeosUrl = 'https://lifeos.com.tr';

/// Hakkında: Yeşim'i ve parçası olduğu LifeOS'u tanıtır.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  @override
  Widget build(BuildContext context) {
    final p = Progress.instance;
    const h = TextStyle(color: Color(0xFFFFD98A), fontSize: 17, fontWeight: FontWeight.w900);
    const body = TextStyle(color: Colors.white, fontSize: 14.5, height: 1.45);
    Widget section(IconData icon, String title, List<Widget> children) => Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xE60C2E28),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0x55FFD98A)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, color: const Color(0xFFFFD98A), size: 22),
              const SizedBox(width: 8),
              Text(title, style: h),
            ]),
            const SizedBox(height: 8),
            ...children,
          ]),
        );
    Widget bullet(String t) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('•  ', style: TextStyle(color: Color(0xFF9BF0D4), fontWeight: FontWeight.w900)),
            Expanded(child: Text(t, style: body)),
          ]),
        );
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Backdrop.scene(p.currentLevel, animate: !p.powerSave)),
        SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
              const Text('Hakkında', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
            ]),
            Expanded(
              child: ContentWidth(child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                // Başlık: ikon, ad, sürüm
                Center(
                  child: Column(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: Image.asset('assets/icon/yesim_icon.png', width: 112, height: 112),
                    ),
                    const SizedBox(height: 10),
                    const Text('Yeşim Mahjong',
                        style: TextStyle(
                            fontFamily: 'Fraunces',
                            color: Colors.white,
                            fontSize: 30,
                            fontVariations: [FontVariation('wght', 900)])),
                    FutureBuilder<String>(
                      future: Updater.currentVersion().catchError((_) => appVersion),
                      builder: (_, v) => Text('Sürüm ${v.data ?? appVersion} · ücretsiz · reklamsız',
                          style: const TextStyle(color: Color(0xFF9BF0D4), fontWeight: FontWeight.w800)),
                    ),
                    if (Updater.supported)
                      TextButton.icon(
                        onPressed: () => checkForUpdatesManually(context),
                        icon: const Icon(Icons.system_update_rounded, color: Color(0xFFFFD98A)),
                        label: const Text('Güncellemeleri denetle',
                            style: TextStyle(color: Color(0xFFFFD98A), fontWeight: FontWeight.w800)),
                      ),
                  ]),
                ),
                const SizedBox(height: 16),
                const MascotSays(
                  text: 'Ben Yeşo! Bu oyunu LifeOS ailesi için yaptık. Taşlarımızı, duraklarımızı, müziğimizi bile '
                      'tek tek çizdik ve yazdık. İyi eğlenceler!',
                  size: 96,
                ),
                const SizedBox(height: 14),
                section(Icons.extension_rounded, 'Yeşim nedir?', [
                  const Text(
                      'Yeşim, klasik Mahjong eşleştirme bulmacasının özenle hazırlanmış, zengin animasyonlu bir yorumu. '
                      'Aynı iki serbest taşı bul, eşleştir, tahtayı temizle.',
                      style: body),
                  const SizedBox(height: 8),
                  bullet('24 durak ve 480 bölümlük macera; ardından bitmeyen Usta Turları'),
                  bullet('Zen, 3\'lü Tepsi, Bağla ve Serbest Oyun modları'),
                  bullet('Her tahta çözülebilir üretilir; takılırsan "son çözülebilir an" hep ücretsiz'),
                  bullet('Güçler, yetenekler, günlük görevler, şans çarkı, çini albümü ve başarımlar'),
                  bullet('Durak durak değişen taş modelleri ve gerçek 3B görünüm'),
                ]),
                section(Icons.computer_rounded, 'LifeOS\'un bir parçası', [
                  const Text(
                      'Yeşim, LifeOS\'un oyunlarından biridir. LifeOS; Türkçe arayüzü, kendi Mağaza\'sı, araçları ve '
                      'uygulamalarıyla bilgisayarı sade, güvenli ve kendi dilimizde kullanmak için hazırlanmış bir '
                      'çalışma ortamıdır.',
                      style: body),
                  const SizedBox(height: 8),
                  bullet('LifeOS\'ta Yeşim\'i LifeOS Mağaza kurar ve günceller; ayrıca bir şey yapmana gerek yok.'),
                  bullet('LifeOS Küpler ve Gölge Oyunu da LifeOS ailesinin öteki oyunlarıdır.'),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () => _open(lifeosUrl),
                    icon: const Icon(Icons.open_in_new_rounded, color: Color(0xFFFFD98A)),
                    label: const Text('lifeos.com.tr', style: TextStyle(color: Color(0xFFFFD98A), fontWeight: FontWeight.w800)),
                  ),
                ]),
                section(Icons.devices_rounded, 'Nerelerde oynanır?', [
                  bullet('LifeOS bilgisayarlar: LifeOS Mağaza\'dan'),
                  bullet('Android telefon ve tabletler: LifeOS Mağaza\'daki bağlantıdan ya da sürüm sayfasından APK'),
                  bullet('Windows ve iPhone/iPad sürümleri hazırlanıyor'),
                  bullet('İlerlemen her cihazda kendi içinde saklanır; çevrimiçi hesap ileride gelecek'),
                ]),
                section(Icons.shield_rounded, 'Gizlilik', [
                  const Text(
                      'Reklam yok, satın alma yok, izleme yok. Yeşim hiçbir kişisel veri toplamaz ve internet olmadan '
                      'tamamen çalışır. İlerlemen yalnızca bu cihazda tutulur. Android\'de günde bir kez yalnızca '
                      'GitHub\'daki son sürüm numarasına bakar (Ayarlar\'dan kapatılabilir); hiçbir bilgi gönderilmez.',
                      style: body),
                ]),
                section(Icons.favorite_rounded, 'Emeği geçenler', [
                  bullet('Tasarım ve geliştirme: LifeOS'),
                  bullet('Taş, çini ve maskot çizimleri: oyunun kendi kodunda üretilen özgün vektör çizimler'),
                  bullet('Ses ve müzik: açılışta kodla sentezlenir, hazır kayıt kullanılmaz'),
                  bullet('Yazı tipleri: Fraunces ve Nunito (SIL Open Font License)'),
                  bullet('Flutter ile yapıldı'),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () => _open(repoUrl),
                    icon: const Icon(Icons.code_rounded, color: Color(0xFFFFD98A)),
                    label: const Text('Kaynak ve sürümler', style: TextStyle(color: Color(0xFFFFD98A), fontWeight: FontWeight.w800)),
                  ),
                ]),
              ])),
            ),
          ]),
        ),
      ]),
    );
  }
}
