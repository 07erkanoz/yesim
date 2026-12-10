# Yeşim Mahjong

Yeşim, klasik Mahjong eşleştirme bulmacasının özenle hazırlanmış, zengin animasyonlu bir yorumudur.
**LifeOS ailesinin ücretsiz oyunudur:** reklam yok, satın alma yok, izleme yok; internet olmadan tamamen çalışır.

<p align="center">
  <img src="docs/ekran/ana-menu.png" width="230" alt="Ana menü">
  <img src="docs/ekran/harita.png" width="230" alt="Macera haritası ve Yeşo">
  <img src="docs/ekran/3b.png" width="230" alt="3B görünüm">
</p>

## Neler var?

- **Macera:** 24 durak, 480 bölüm, ardından bitmeyen Usta Turları. Her durağın kendi taş modeli
  (Klasik, Bahçe, Deniz, Gökyüzü, Ziyafet…), masası ve hikâyesi var; rehberimiz yeşim kaplumbağa **Yeşo**.
- **Bölüm türleri:** Zamana Karşı, Buz Fırtınası, Gizem Gecesi, Kilitli Hazine, Hazine ve Usta bölümleri;
  resimli tahtalar (kalp, lale, kubbe, kelebek, kale…).
- **Özel taşlar:** altın, hediyeli, gizemli, buzlu, kilitli ve anahtarlı taşlar.
- **Modlar:** Zen (süresiz, bitmeyen tahtalar), 3'lü Tepsi, Bağla, Serbest Oyun, Günlük Bulmaca.
- **İlerleme:** güçler (Yıldırım, Fener, Kum Saati, Ejder Nefesi), kalıcı yetenekler, günlük görevler,
  şans çarkı, çini albümü, başarımlar, koleksiyon.
- **Görünüm:** gerçek 3B görünüm, yakınlaştırma, havai fişekler; ses ve müzik açılışta kodla sentezlenir.
- **Adil oyun:** her tahta çözülebilir üretilir; takılırsan "son çözülebilir an" hep ücretsiz.
- **Erişilebilirlik:** Sade Mod, köşe işaretleri, kilitli taş karartma ayarı, büyük dokunma alanları.

## İndir

| Sistem | Nereden |
| --- | --- |
| LifeOS | LifeOS Mağaza › Oyunlar › Yeşim Mahjong |
| Android 7 ve üstü | [Sürümler](https://github.com/07erkanoz/yesim/releases/latest) sayfasındaki `.apk` |
| Windows, iPhone/iPad | Hazırlanıyor |

## Geliştirme

Flutter 3.50 ile yapıldı.

```bash
flutter pub get
flutter test                      # oyun motoru, bölümler, modlar
flutter run -d linux              # masaüstünde çalıştır
flutter build apk --release       # Android
flutter build linux --release     # LifeOS
```

Kod düzeni:

| Klasör | İçinde |
| --- | --- |
| `lib/core` | Oyun motoru (saf Dart): tahta, çözülebilir üretici, çözücü, bölümler, Tepsi ve Bağla motorları |
| `lib/ui` | Ekranlar, tahta çizimi (2B ve 3B), taş çizimleri, maskot, efektler |
| `lib/state` | İlerleme, güçler, görevler, başarımlar (cihazda saklanır) |
| `lib/audio` | Ses efektleri ve müziğin sentezi |
| `tool/icon` | Uygulama ikonu üreticisi (`flutter test tool/icon/make_icon_test.dart`) |
| `linux/packaging` | LifeOS menü girdisi ve ikonu |

Geliştirme için ekran görüntüsü: `YESIM_SHOT=cikti.png YESIM_PHONE=390x844 YESIM_SCREEN=journey`
ortam değişkenleri uygulamanın kendi görüntüsünü kaydeder (ayrıntı: `lib/dev/snapshot.dart`, `lib/main.dart`).

## Lisans ve emeği geçenler

Tasarım ve geliştirme: LifeOS. Tüm hakları saklıdır.

Yazı tipleri: [Fraunces](https://github.com/undercasetype/Fraunces) ve [Nunito](https://github.com/googlefonts/nunito),
SIL Open Font License 1.1 (`assets/fonts/OFL-*.txt`). Taş, çini, maskot çizimleri ile ses ve müzik
oyunun kendi kodunda üretilir.
