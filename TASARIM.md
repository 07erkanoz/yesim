# Oyun Tasarım Belgesi (taslak v0.1)

Kaynaklar: `arastirma/01-rakip-oyunlar.md`, `02-gorsel-ve-teknik.md`, `03-tasarim-ve-pazar.md`
Çalışma adı: **Yeşim** (değiştirilebilir)

## 0. Bağlam
**LifeOS Linux dağıtımının parçası, tamamen ücretsiz** bir oyun. Reklam, satın alma, izleyici yok. Ücretsiz olması kaliteden ödün demek değil: dağıtımın vitrin uygulamalarından biri olacak.
Birincil platform Linux masaüstü (LifeOS); Android, Windows ve iOS da desteklenir.

## 1. Konum
Pazar ikiye bölünmüş: dürüst/çözülebilir oyunlar (Titan, Epic, KMahjongg) görsel olarak kuru; şık olanlar (Zen Match, Microsoft Mahjong, Journey) reklam, enerji duvarı ve abonelikle oyuncuyu yoruyor.
**Biz: en şık + en dürüst + en erişilebilir Mahjong, tek kodla 4 platformda.**

Üç sütun:
1. **His (juice):** Her dokunuş animasyonlu, sesli, haptikli; ama sakin, göz yormayan.
2. **Güven:** %100 çözülebilir tahta, sınırsız geri al, karanlık kalıp yok, tamamen çevrimdışı.
3. **Erişilebilirlik:** Büyük taş, Sade Mod, renk körlüğü paletleri, "neden kilitli?" göstergesi.

## 2. Oynanış
- Klasik Mahjong Solitaire (144 taş, çiçek/mevsim grupları), serbest taş kuralı.
- Hızlı tahtalar: 72/108 taş, büyük taşlı.
- Modlar: **Zen** (süresiz, varsayılan), **Meydan Okuma** (süre/kombo, isteğe bağlı), **Günlük Bulmaca**.
- Sonraki sürüm: Shisen-Sho (bağla), 3'lü Tepsi, Hafıza modu.
- Tahta üretimi: ters inşa (soyma + geri izleme), deterministik seed → her tahta çözülebilir, paylaşılabilir kod (`KALE-7492`).
- Yardımlar (ücretsiz, sınırsız): geri al/ileri al, akıllı ipucu (hangi taşları açacağını gösterir), çözülebilir karıştırma, "son çözülebilir ana dön", otomatik bitiş.

## 3. İlerleme (sakin, zorlamasız)
- **Yolculuk haritası:** Özgün temalı duraklar (ör. Çini Atölyesi, Bambu Ormanı, Fener Çarşısı, Gece Bahçesi…). Her durak 10–15 dizilim; bitirince yeni taş seti / masa teması / müzik açılır. Enerji yok, bekleme yok.
- **Günlük bulmaca takvimi:** Aylık hedef, kaçırılan günleri telafi, ay sonu koleksiyon rozeti.
- Yıldızlar (hamle verimi + süre, Zen'de yalnız tamamlama), başarımlar, kişisel istatistikler.

## 4. Görsel ve his
- 2.5D taşlar: fildişi yüz + eğimli yan + renkli taban şeridi, katmana göre artan yumuşak gölge, oynanamayan taşlarda ayarlanabilir karartma.
- **Dağıtım:** taşlar katman katman dalga halinde yerine oturur (8–12 ms gecikmeli, tık sesleriyle).
- **Seçim:** hafif kalkış + parıltı (shader), hover'da masaüstünde hafif yükselme.
- **Eşleşme:** kalkış (60 ms easeOutBack) → birbirine Bezier uçuş (150 ms) → 30 ms hit-stop + şok halkası + temaya özel parçacık. Girdi engellenmez; oyuncu hemen devam eder.
- **Kombo:** pentatonik yükselen tınılar, ±%4 pitch, stereo konum; x3+ kombolarda ışık izi → Rive kombo rozeti.
- **Kilitli taş:** taş titrer, engelleyen taşlar kehribar çerçeveyle yanıp söner.
- **Akıllı kamera:** taşlar azaldıkça kalanlara yumuşak yakınlaşma; mobilde basılı tut = büyüteç.
- **Karıştırma:** taşlar merkeze toplanıp spiral dağılır.
- **Final:** slow-mo son eşleşme, altın patlama, temaya özel kutlama yağmuru, kademeli yıldız dolumu.
- Canlı arka planlar (hafif shader: su, sis, ateş böceği), gece modu, 3 kademe grafik kalitesi (eski cihazlar için).
- Özgün vektörel taş setleri: Klasik, Süper Kontrast, Anadolu Çini, Botanik, Ahşap.

## 5. Erişilebilirlik ve ergonomi
- Sade Mod (tek tuş: büyük Oyna / Günün Bulmacası / taş boyutu).
- Renk körlüğü paletleri, köşe rakam/harf indeksi, taş boyutu ayarı.
- Parmak toleransı (en yakın serbest taşa öncelik), yanlış dokunma koruması.
- Dikey telefon, yatay tablet, geniş masaüstü için ayrı yerleşimler; tahtalar oryantasyona göre ölçeklenir.
- Masaüstü: hover, sağ tık = geri al, klavye kısayolları, boştayken sıfır CPU.

## 6. Teknoloji (sürümler pub.dev'de doğrulandı)
- Flutter 3.50 / Dart 3.14, Impeller.
- Oyun sahnesi: **saf Flutter** — `CustomPainter` + `Canvas.drawAtlas` + kendi `Ticker` kontrolcüsü (Flame yok; olay güdümlü oyun, boşta sıfır yük).
- Efekt: `FragmentProgram` + `flutter_shaders`, kendi nesne havuzlu parçacık sistemi.
- HUD/kutlama: `rive`, `flutter_animate`.
- Ses: `flutter_soloud` (düşük gecikme, pitch, panning; Linux'ta GStreamer derdi yok).
- Durum: `flutter_riverpod` + `freezed`; sahne animasyonu ayrı kontrolcüde.
- Kayıt: `drift` + `sqlite3` (oyun, geri al yığını, istatistik), `shared_preferences`.
- Diğer: `go_router`, `window_manager`, `vector_graphics`, `HapticFeedback`.
- Çözücü/üretici: saf Dart, ağır işler Isolate'te; birim testli.

## 7. Yol haritası
- **Aşama 0 – Çekirdek motor:** veri modeli, dizilim formatı, çözülebilir üretici, çözücü/ipucu, testler.
- **Aşama 1 – Oynanabilir tahta:** çizim, seçim/eşleşme animasyonları, ses, geri al, karıştırma, responsive yerleşim.
- **Aşama 2 – Cila:** parçacık/shader, dağıtım ve final koreografisi, taş setleri, temalar.
- **Aşama 3 – Meta:** ana menü, yolculuk haritası, günlük bulmaca, istatistik, ayarlar/erişilebilirlik, kayıt.
- **MVP çıkışı:** 4 platform.
- **v1.x:** bulut senkron, seed paylaşımı, Shisen-Sho, başarımlar. **v2:** 3'lü Tepsi, dizilim editörü.

## 8. Açık sorular
1. ~~Gelir modeli~~ → Karar: ücretsiz, LifeOS'un parçası.
2. Oyun adı (çalışma adı: Yeşim).
3. LifeOS paketleme biçimi (pacman paketi / Flatpak / dağıtım imajına dahil) — Aşama 3'te netleşecek.
4. Not: iOS derlemesi için macOS (veya bulut CI) gerekir; Windows derlemesi de Windows makinesi/CI ister. Linux ve Android burada derlenebilir.
