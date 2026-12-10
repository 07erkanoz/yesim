# Mahjong Solitaire — Görsel Kalite ("Game Feel / Juice") ve Flutter Teknik Altyapı Araştırması (2026)

Bu rapor; **Linux, Windows, Android ve iOS** platformlarında çalışacak, görsel cila ve dokunsal hissiyat bakımından *Vita Mahjong*, *Mahjong Titan* ve *Mahjongg Dimensions* gibi rakipleri belirgin biçimde aşmayı hedefleyen bir **Mahjong Solitaire** oyunu için tasarım ve mühendislik rehberidir. Tüm Flutter sürüm ve paket verileri **Aralık 2026** itibarıyla doğrulanmıştır.

---

## 1. Rakip Analizi ve Farklılaşma Hedefi

| Oyun | Güçlü Yönleri | Zayıf Yönleri | Bizim Üstünlük Hedefimiz |
| :--- | :--- | :--- | :--- |
| **Vita Mahjong** | Büyük, yüksek kontrastlı, erişilebilir taşlar; sakinleştirici atmosfer; kombo parıltıları. | Aşırı reklam kesintileri; düz/tekdüze 2B his; derinlik, ışık ve gerçekçi taş fiziği eksikliği. | Aynı erişilebilirlik ve okunabilirlik + gerçek 2.5D malzeme derinliği, dinamik ışık/gölge ve reklamsız/akıcı tempo. |
| **Mahjong Titan** | Temiz, dikkati dağıtmayan klasik düzen; hızlı başlangıç. | Neredeyse sıfır animasyon ("tıkla ve yok ol"); statik gölgeler; modern mikro-geri bildirim ve tema zenginliği yok. | Masaüstü klasik netliğini korurken her dokunuşta canlı, yaylı ve tatmin edici mikro-animasyonlar. |
| **Mahjongg Dimensions** | Gerçek 3B döndürme derinliği, enerjik kombo temposu. | Görsel karmaşa ve yön kaybı; zaman baskısının rahatlatıcı deneyimi bozması. | 3B karmaşasına düşmeden izometrik/2.5D katman derinliği, zarif paralaks ve seçilebilir tempo (Zen + Zamana Karşı). |

**Temel ilke:** *Monument Valley*'nin mimari ışık-gölge zarafeti + *Two Dots*'un elastik mikro-etkileşim inceliği + *Royal Match*'in kesintisiz hamle sırası (input queuing) ve ödüllendirici patlama hissiyatı, Mahjong taşlarının fiziksel ağırlığıyla (fildişi/bambu/yeşim) birleştirilmelidir.

---

## 2. "Game Feel / Juice" — Görsel, İşitsel ve Dokunsal Tasarım Rehberi

Bulmaca oyunlarında "juice" rastgele ekran sallama değil; **anlık tepki (0 ms gecikme hissi), fiziksel ağırlık yanılsaması ve görsel-işitsel-haptik eşzamanlılık** demektir. Hiçbir harekette `Curves.linear` kullanılmamalıdır.

### 2.1. Taş Etkileşim ve Eşleşme Animasyonları (Somut Süre ve Easing Tablosu)

| Olay | Görsel Davranış | Süre | Önerilen Easing (`Flutter Curve`) | Ek Efekt |
| :--- | :--- | :--- | :--- | :--- |
| **Tahtaya Dizilim (Cascading Deal)** | Taşlar katman katman (`z=0` -> `z=4`) ve sol-üstten sağ-alta dalga halinde (`8-12 ms` gecikmeli) 18px yukarıdan düşer, `0.92 -> 1.0` ölçeklenir. | Taş başı `220 ms` (toplam ~`650-850 ms`) | `Curves.easeOutCubic` (konum) + `Curves.easeOutBack` (hafif yerleşme) | Ardışık yumuşak ahşap/kemik dizilme sesi ("prrrt"). |
| **Fare Üzerine Gelme (Hover — Masaüstü)** | Serbest taş `2.5-3.5 px` yukarı kalkar, gölgesi yumuşar ve yayılır, üst kenarda ince sıcak parlama belirir. | `110 ms` (giriş), `140 ms` (çıkış) | `Curves.easeOutQuad` | Çok hafif fısıltı düzeyinde temas sesi (isteğe bağlı, kapalı/düşük). |
| **Taş Seçme (Select)** | Taş önce `1.0 -> 0.95` mikro-basılma (`35 ms` anticipation), ardından `1.07` ölçek ve `6-8 px` yükselme; seçili taş çevresinde altın/yeşim nefes alan hale (glow). | `160 ms` (basılma `35 ms` + kalkış `125 ms`) | `Curves.easeOutBack` (overshoot ~1.12) | Net yüksek frekanslı fildişi "tık" + hafif haptik (`selectionClick`). |
| **Seçimi İptal Etme (Deselect)** | Taş yerine yumuşakça oturur, gölge tekrar sıkılaşır. | `130 ms` | `Curves.easeInOutCubic` | Daha düşük perdeli yumuşak "tok" oturma sesi. |
| **Kilitli Taşa Tıklama (Blocked Tile)** | Yatay eksende sönümlenen mikro titreme (`±4 px`, 2.5 salınım); taşın sol/sağ veya üstündeki engelleyen taşlar kısa süre (`220 ms`) sıcak kehribar/kırmızı çerçeveyle yanıp söner (oyuncuya *neden* kilitli olduğunu öğretir!). | `240 ms` | `Curves.elasticOut` veya sönümlü sinüs (`sin(t * 5π) * (1-t)`) | Boğuk ahşap "tık-tık" + çift hafif haptik. |
| **Yanlış Eşleşme (Mismatch)** | İki taş kısa süre birbirine doğru hafif çekilir gibi yapıp (`40 ms`) geriye seker ve `±5 px` titrer; ilk seçilen taş sıfırlanır (veya ayara göre ikinci taş yeni seçim olur). | `260 ms` | `Curves.easeOutQuad` + sönümlü sinüs | Tok, nötr (rahatsız etmeyen) düşük tonlu çift vuruş. |
| **Başarılı Eşleşme — Uçuş ve Çarpışma (Match)** | **3 aşamalı:** (1) Her iki taş `60 ms` içinde hafifçe kalkıp (`1.12x`) parlar; (2) Bezier yayı çizerek orta noktada (veya serbest taş boşluğunda) `150 ms` içinde kavuşur (hafif ±6° karşıt dönüş); (3) Çarpışma anında `25-35 ms` **mikro hit-stop** + parlak ışık halkası (shockwave) + parçacık patlaması ve `110 ms` ölçek-küçülme/çözülme (`1.18 -> 0.0`). | Toplam `330-360 ms` (**Input queuing aktif:** oyuncu `100. ms`'den itibaren sonraki taşı seçebilir!) | Kalkış: `Curves.easeOutBack`; Uçuş: `Curves.easeInCubic`; Kaybolma: `Curves.easeInBack` | Keskin, doyurucu "şak!" + armonik çan/koto tınısı + `lightImpact`/`mediumImpact` haptik. |
| **İpucu (Hint)** | Eşleşebilir iki taş aynı anda nefes alan altın bir ışıkla (`1.0 -> 1.06 -> 1.0`) 2 kez vurgulanır ve aralarında ince ışıklı kavisli bir ark (energy ribbon) geçer. | Döngü `900 ms` | `Curves.easeInOutSine` | Yumuşak rüzgar çanı (chime). |
| **Geri Alma (Undo)** | Son eşleşen iki taş, kayboldukları orta noktadan ters Bezier yayıyla yuvalarına uçar ve hafif yaylanarak oturur. | `260 ms` | `Curves.easeOutCubic` + `Curves.easeOutBack` | Tersine yumuşak "whoosh" + yerleştirme sesi. |
| **Karıştırma (Shuffle)** | Tüm kalan taşlar spiral/merkez çekimiyle merkeze toplanır (`240 ms`), dönerek harmanlanır (`140 ms`) ve yeni konumlarına katmanlı biçimde dağılır (`260 ms`). | `640 ms` | `Curves.easeInOutQuart` + `Curves.easeOutBack` | Gerçek Mahjong taş karıştırma hışırtısı (tile wash). |

> **Royal Match Sırrı — Kesintisiz Hamle Sırası (Non-Blocking Input):** Oyuncu bir çifti eşleştirdiğinde animasyon bitmeden (350 ms beklemeden) hemen bir sonraki çifti tıklayabilmelidir. Eşleşen taşlar mantıksal tahtadan **anında** kaldırılır (altındaki ve yanındaki taşlar anında serbest kalır), ancak görsel katmanda "uçan/çözülen hayalet taş" olarak animasyonunu bağımsız tamamlar. Bu tek detay, oyunun akıcılığını iki katına çıkarır.

### 2.2. Parçacık Sistemi ve Görsel Efektler
- **Eşleşme Patlaması:** Çarpışma noktasından 12–20 adet yönlü parçacık (altın kıvılcımlar, tema temelli kiraz çiçeği yaprakları, bambu yaprakları veya yeşim ışıkları). Hızları `Curves.easeOutExpo` ile yavaşlar, boyutları küçülür.
- **Genişleyen Şok Halkası (Shockwave Ring):** İnce, yüksek parlaklıklı bir çember `180 ms` içinde `0.4x -> 2.4x` büyürken opaklığı `0.85 -> 0.0` iner.
- **Puan / Enerji İzleri (Trailing Sparks):** Kombo ≥ 3 olduğunda çarpışma noktasından çıkan 2–3 ışıklı kürecik, Bezier eğrisiyle üstteki puan/kombo göstergesine uçar (`380 ms`, `Curves.easeInOutCubic`); ulaştığında sayaç `1.0 -> 1.18 -> 1.0` (`140 ms`, `Curves.easeOutBack`) zıplar.
- **Ortam Parçacıkları (Ambient Life):** Arka planda çok düşük opaklıklı (%10–20) ve yavaş süzülen toz zerrecikleri, kiraz çiçeği yaprakları veya fener kıvılcımları. Gözü yormaz ama tahtanın "yaşayan bir masa" gibi hissettirmesini sağlar.

### 2.3. Kombo Geri Bildirimi (Akış ve Momentum)
- **Kombo Penceresi:** Son eşleşmeden sonra `4.5 - 6.0 sn` içinde yeni eşleşme yapılırsa kombo artar (`x2`, `x3`, `x4`, ...). Bu süre ince, zarif bir dairesel/çizgisel ışık çubuğuyla gösterilir (panik yaratmayan sıcak altın renk; son 1.5 saniyede hafif nabız).
- **Kademeli Tırmanış:**
  - `x2 - x3`: Yüzen `+200` / `x2` metni (`450 ms`, yukarı süzülme + `easeOutBack` giriş), hafif altın parıltı.
  - `x4 - x6`: Parçacık sayısı %40 artar, şok halkası çift katmanlı olur, kombo rozeti sıcak turuncu/yeşim parlar.
  - `x7+` ("Usta Akışı / Zen Flow"): Ekran kenarlarında çok hafif sıcak vinyet parlaması (vignette pulse), eşleşme anında 2 px mikro-sarsıntı (yalnızca ayarlarda açıksa), daha zengin armonik akor.

### 2.4. Ses Tasarımı (İşitsel Cila)
Mahjong'un en ikonik tatmini **gerçek taşların çarpma sesidir**.
- **Çok Katmanlı Foley:** Tek bir ses yerine iki bileşenli katman: (a) Taş gövdesinin sert çarpma sesi (kısa, 40–80 ms, kemik/bambu/seramik), (b) Eşleşmeye eşlik eden ince müzikal tını (kalimba, guzheng/koto teli veya kristal çan).
- **Machine-Gun Etkisini Önleme:** Aynı tıklama örneği her seferinde `±%4` perde (pitch) ve `±%6` ses seviyesi mikro-rastgeleleştirmesiyle çalınır (veya 3–4 varyasyon havuzundan rastgele seçilir).
- **Pentatonik Kombo Ölçeği:** Arka arkaya eşleşmelerde müzikal tını doğu pentatonik dizisinde yükselir (`C5 -> D5 -> E5 -> G5 -> A5 -> C6 -> D6 -> E6`). `x8` sonrasında oktavlı sıcak akor çalar. Bu, oyuncuda farkında olmadan güçlü bir dopamin ritmi oluşturur.
- **Stereo Panning:** Taş ekranın solunda eşleşirse ses hafif sola (`-0.35`), sağında eşleşirse hafif sağa (`+0.35`) kaydırılır.
- **Dinamik Ortam ve Filtreleme:** Tema bazlı hafif ortam sesleri (uzak yağmur, rüzgar, bambu hışırtısı, çay evi ambiyansı). Duraklatma menüsü açıldığında ortam müziğine gerçek zamanlı **low-pass filtre** uygulanarak ses yumuşakça "arka odaya" çekilir.

### 2.5. Haptik Tasarım (Dokunsal Dil)
| Olay | iOS (Taptic Engine) | Android (VibrationEffect) | Masaüstü (Linux/Windows) |
| :--- | :--- | :--- | :--- |
| Taş seçme | `selectionClick` | Kısa keskin darbe (`12 ms`, düşük amplitüd) | Yok — görsel mikro-basılma + net foley sesiyle telafi |
| Kilitli taş | İkili `lightImpact` (`0 ms`, `55 ms`) | Çift kısa titreşim (`[0, 15, 45, 15]`) | Engelleyen taş vurgusu + boğuk çift ses |
| Eşleşme (`x1-x3`) | `lightImpact` | `20 ms` orta amplitüd | Şok halkası + keskin "clack" |
| Yüksek kombo (`x4+`) | `mediumImpact` + `40 ms` sonra `lightImpact` | Çift kademeli darbe (`[0, 25, 35, 15]`) | Ekran kenarı sıcak nabız + zengin akor |
| Seviye tamamlama | 3'lü ritmik başarı deseni (`success`) | Artan ritmik desen | Tam ekran kutlama koreografisi |

*Not:* Ayarlarda "Haptik Titreşim" ve "Hareketi Azalt (Reduce Motion)" anahtarları mutlaka bulunmalıdır.

### 2.6. Ekran Geçişleri ve Seviye Sonu Kutlamaları
- **Ekran Geçişleri:** Keskin sayfa zıplamaları yerine paylaşımlı arka plan dokusu korunur; menü kartları `280 ms` (`Curves.easeOutQuart`) içinde hafif ölçek (`0.96 -> 1.0`) ve opaklıkla açılır. Duraklatma ve ayar pencereleri arka planı yumuşakça bulanıklaştıran (`ImageFilter.blur` veya düşük maliyetli yarı saydam koyu perde) yüzen kartlar olarak gelir.
- **Seviye Sonu Kutlaması (Choreographed Finale):**
  1. **Son Çift Vurgusu:** Tahtada son 2 taş kaldığında hafif bir gerilim/parıltı hissi; son eşleşmede kamera tahtaya `%6` yumuşakça yakınlaşır, `80 ms` dramatik yavaşlatma (slow-mo) ile altın patlama gerçekleşir.
  2. **Kutlama Yağmuru:** Tema uyumlu kutlama parçacıkları (kiraz çiçeği / altın konfeti / uçan dilek fenerleri).
  3. **Kademeli Özet Kartı:** Kart `300 ms` sonra gelir; yıldızlar (`1 -> 2 -> 3`) her biri `180 ms` arayla ve artan perdeyle (`easeOutBack`) yerine oturur; puan, süre bonusu ve en yüksek kombo sayacı `600 ms` içinde akıcı biçimde sayar.

### 2.7. 2.5D Taş Görünümü, Işık/Gölge ve Tema Çeşitliliği
- **3 Katmanlı 2.5D Taş Geometrisi:**
  1. **Üst Yüzey (Face):** Hafif sıcak fildişi/krem gradyan (`#FFFDF7 -> #F3ECE0`), `1 px` parlak üst-sol iç kenar vurgusu (top-left bevel highlight), yüksek kontrastlı keskin semboller.
  2. **Eğimli Yan ve Alt Duvar (Extrusion):** Taş kalınlığını veren `dx` (yatay derinlik) ve `dy` (dikey derinlik) ofseti (tipik oran: taş genişliğinin `%10–13`'ü kadar). Sol/sağ ve alt yan yüzeyler farklı tonlanarak ışık yönünü (ör. sol-üstten gelen 45° sıcak ışık) hissettirir.
  3. **Alt Taban Şeridi (Backing Layer):** Gerçek Mahjong taşlarının ikonik yeşil/bambu/yeşim veya ahşap sırt katmanı! Bu ince renk şeridi taşları birbirinden anında ayırır ve 2.5D derinliği dramatik biçimde artırır.
- **Katman Bazlı Işık & Gölge (Monument Valley Etkisi):**
  - **Yüksekliğe Bağlı Gölge:** `z=0` katmanında dar ve koyu temas gölgesi (ambient occlusion); `z=4` katmanında daha uzun ve yumuşak düşen gölge.
  - **Katman Ton Ayrımı (Depth Cueing):** Alt katmanlardaki taşlar üst katmanlara göre çok hafif (`%3–5` katman başına) daha soğuk/koyu tonlanır; böylece oyuncu bir bakışta hangi taşın yukarıda olduğunu sezgisel olarak anlar.
  - **Kilitli Taş İpucu (Opsiyonel Ayar):** Serbest olmayan taşlar çok hafif matlaştırılabilir (%8–12 koyulaştırma); "Klasik/Zor Mod"da kapatılabilir, "Rahat/Erişilebilir Mod"da açık gelir.
  - **Dinamik Parlama (Specular Sheen):** Seçili taşta veya fare gezdirildiğinde taş yüzeyinden çapraz geçen ince bir ışık şeridi (shader ile).
- **Tema ve Taş Seti Çeşitliliği:**
  - **Arka Plan Temaları:** (1) *Zen Bambu Avlusu* (sıcak ahşap + yumuşak yeşil), (2) *Bahar Kiraz Çiçeği* (pastel taş + uçuşan taçyapraklar), (3) *İmparatorluk Yeşimi* (koyu zümrüt masa + altın aksan), (4) *Gece Fenerleri* (göz yormayan koyu mod / gece teması), (5) *Minimalist Keten* (sıfır dikkat dağıtıcı, yüksek kontrast).
  - **Taş Setleri:** *Klasik Fildişi-Yeşim*, *Büyük Sembollü / Yüksek Kontrastlı (Vita benzeri erişilebilirlik)*, *Abanoz & Altın (Karanlık Mod)*, *Porselen Mavi-Beyaz*.

---

## 3. Flutter Teknik Altyapı Değerlendirmesi (2026 Güncel)

Aralık 2026 itibarıyla güncel stabil sürüm **Flutter 3.50.x (3.50.2)** ve **Dart 3.14.x**'tir. Önemli platform gelişmeleri:
- Impeller artık iOS, Android (API 29+), Windows ve Linux'un tamamında varsayılan render motorudur.
- Dart 3.14'te 128-bit SIMD donanım hızlandırması (parçacık/vektör matematiği için 4x'e varan hız artışı) ve kararlı **FFIgen/JNIgen** desteği mevcuttur.
- Flutter 3.50'de `material.dart` / `cupertino.dart` çekirdekten ayrılarak bağımsız paketlere (`material_ui`, `cupertino_ui`) taşınmaya başlamıştır; yeni projede UI tasarım sistemini kendi özel oyun bileşenlerimize (Design Tokens) yaslamak uzun vadeli yükseltmeleri kolaylaştırır.

### 3.1. Flame Motoru vs. Saf Flutter Widget vs. `CustomPainter` + Hibrit Yaklaşım

| Kriter | Saf Flutter Widget Ağacı (`Stack` + 144 `Positioned`) | Flame Motoru (`flame ^1.38.x`) | **Önerilen: Hibrit (`CustomPainter` / `RenderBox` Tahta + Flutter UI)** |
| :--- | :--- | :--- | :--- |
| **144 Taş Çizim Hızı** | Orta-Düşük. Her taş için widget/element/renderObject; animasyonlarda rebuild yükü ve jank riski. | Çok Yüksek. Doğrudan Canvas + SpriteBatch; 60/120 FPS. | **En Yüksek.** Statik katman `ui.Picture` önbelleği + `Canvas.drawAtlas` tek draw call; boşta **%0 CPU/GPU**. |
| **Boşta Pil & Isınma** | Düşük (event-driven). | Sürekli `update/render` döngüsü çalışır (elle `pauseEngine` yönetimi gerektirir). | **Sıfıra yakın.** Yalnızca aktif animasyon/parçacık varken `Ticker` döner; durunca uyur. |
| **Masaüstü Fare/Klavye/UI** | Mükemmel (doğal Flutter). | Orta. Flutter overlay'leri ile Flame bileşenleri arasında köprü (`flame_riverpod`, input çakışması) gerekir. | **Mükemmel.** `MouseRegion`, `Shortcuts`, `Actions`, `Focus`, `Semantics` doğrudan doğal Flutter içinde. |
| **2.5D İzometrik Sıralama & Hit-Test** | `Stack` sırası + `GestureDetector` ile mümkün ama 2.5D ofsetli gölge/parçacık/kamera zoom zorlaşır. | `CameraComponent` ve `IsometricTileMap` yararlı ama Mahjong'un yarım-ızgaralı (half-grid) 3B kuralları yine özel yazılır. | **Tam Kontrol.** 150–250 satır temiz Dart ile 3B yarım-ızgara projeksiyonu, Painter's Algorithm, özel AABB hit-test ve akıllı kamera zoom. |
| **Bağımlılık & Karmaşıklık** | En düşük. | Orta-Yüksek (motor yaşam döngüsü, Flame v1 -> v2 geçiş riski). | **Düşük-Orta.** Sıfır motor kilidi (lock-in), Flutter güncellemeleriyle %100 uyum. |

**Net Karar:** Mahjong Solitaire özünde **olay güdümlü (event-driven)**, sabit 144 taşlı 2.5D katmanlı bir bulmaca oyunudur; gerçek zamanlı fizik çarpışmalı bir aksiyon/platform oyunu değildir. Bu nedenle **Saf Flutter `CustomPainter` (veya özel `LeafRenderObjectWidget`) + Kontrollü `Ticker` + `Canvas.drawAtlas` + Flutter UI/HUD** hibrit mimarisi en hızlı, en az pil tüketen, masaüstü-mobil uyumu en yüksek ve bakımı en kolay çözümdür. *(Not: İleride gerçek zamanlı fizik tabanlı mini-oyunlar eklenmeyecekse Flame'e gerek yoktur.)*

### 3.2. Impeller Durumu ve Platform Bazlı Performans Stratejisi

- **iOS:** Metal üzerinde tamamen olgun ve zorunludur. 120Hz ProMotion ekranlarda kusursuz çalışır.
- **Android (Modern & Eski Cihazlar):**
  - API 29+ cihazlarda **Vulkan** birincil arka uçtur; shader derleme takılması (shader jank) tamamen ortadan kalkmıştır.
  - Eski Android cihazlarda (API < 29) veya sorunlu Vulkan sürücülü yongalarda (bazı PowerVR / giriş seviyesi Mali GPU'lar) Impeller otomatik olarak **OpenGL ES** fallback yoluna geçer.
  - **Eski Android Önlemleri:**
    1. Taş gölgelerini her karede `MaskFilter.blur` ile hesaplamak yerine, önceden oluşturulmuş **yumuşak gölge dokusunu (9-slice veya sprite)** atlas içinden `drawAtlas` ile çizmek (GPU maliyeti 10x düşer!).
    2. `canvas.saveLayer` çağrılarından (özellikle 144 taş üzerinde) kesinlikle kaçınmak.
    3. 3 kademeli **Grafik Kalitesi Ayarı** sunmak (*Yüksek*: tam shader + ortam parçacıkları + 120fps; *Orta*: standart parçacıklar, temel shader; *Düşük/Pil Tasarrufu*: statik arka plan, shadersız temiz efektler).
- **Windows ve Linux Masaüstü:**
  - Flutter 3.47 ile Impeller (Vulkan) Windows ve Linux'ta varsayılan hale gelmiş, Flutter 3.50.2 hotfix ile Windows eşzamanlı GPU çökmesi ve Linux kilitlenme sorunları giderilmiştir.
  - **Linux Dikkat Noktası:** Linux'ta X11/Wayland, eski NVIDIA kapalı sürücüleri ve sanal/yazılım render'layıcılar (`llvmpipe`, Mesa SVGA3D) arasında ciddi sürücü parçalanması vardır. Özellikle ağır tam ekran fragment shader'ları bazı Linux kurulumlarında kare süresini şişirebilir.
  - **Önlem:** Ağır görsel efektler ve fragment shader'lar opsiyonel/kademeli tasarlanmalı; kullanıcı ayarlarından tek tıkla "Düşük GPU / Uyumluluk Modu"na geçilebilmelidir. Test aşamasında Linux'ta hem Wayland hem X11, hem de Intel/AMD/NVIDIA üzerinde doğrulama yapılmalıdır.

### 3.3. Fragment Shader (`FragmentProgram`) Kullanımı
Impeller, `.frag` (FLSL/GLSL) dosyalarını derleme zamanında (AOT) **MSL (iOS)** ve **SPIR-V/Vulkan (Android/Windows/Linux)** formatına çevirir; çalışma zamanında takılma yapmaz.
- **Önerilen Kullanım Alanları (Yüksek Etki / Düşük Maliyet):**
  1. **Taş Yüzeyi Parlama (Specular Sheen):** Yalnızca seçili taşın veya hover altındaki taşın dikdörtgenine uygulanır (küçük alan -> çok düşük piksel maliyeti).
  2. **Eşleşme Çözülmesi & Altın Parıltı (Match Glow / Dissolve):** Yalnızca eşleşen 2 taşın çarpışma bölgesinde (`~250x250 px` kırpılmış alan).
  3. **Arka Plan Işık Süzmesi / Su Haresi:** Düşük çözünürlüklü arka plan dokusu veya düşük frekanslı basit matematik (ağır döngülü Perlin gürültüsü yerine hafif trigonometrik dalga), *Yüksek* grafik modunda aktif.
- **Altın Kurallar:**
  - Shader'ı tüm 4K masaüstü ekranına her kare çalıştırmaktan kaçının; her zaman efektin sınırlarına sıkı kırpın (`canvas.clipRect`).
  - Dart tarafında her kare yeni liste oluşturarak GC baskısı yapmayın; uniform değerlerini önceden ayrılmış `Float32List` veya doğrudan sabit indeksli `setFloat()` çağrılarıyla gönderin.

### 3.4. Rive ve Lottie Entegrasyonu
2026 itibarıyla her iki kütüphane de **Linux, Windows, Android ve iOS**'ta tam desteklidir:
- **Rive (`rive ^0.14.11`):** `rive_native` motoru sayesinde 4 platformun tamamında yerel hızda çalışır. En büyük gücü **State Machine** yapısıdır: kombo sayacı alev/fener animasyonu, yıldızların dinamik dolumu, rozet/başarım açılışları, interaktif ana menü öğeleri için idealdir.
- **Lottie (`lottie ^3.8.1` veya `dotlottie_flutter ^0.3.0`):** Saf Dart (`lottie`) olması nedeniyle platform bağımlılığı yoktur; tek yönlü hazır kutlama veya öğretici (tutorial) animasyonlarında pratiktir.
- **Mimari Kural:** Oyun tahtasındaki 144 taşı Rive/Lottie ile çizmek **yanlıştır** (bellek ve CPU israfı). Taşlar `Canvas` + sprite atlas ile; **HUD kutlamaları, yıldız/kupa animasyonları, kombo göstergesi ve menü süslemeleri Rive ile** yapılmalıdır.

### 3.5. Parçacık Sistemleri
- Hazır paketler (`newton_particles ^0.4.1`, `flutter_confetti ^0.9.2`) hızlı başlangıç sağlar; ancak eşleşme parçacıklarının taşlarla aynı kamera/zoom koordinat sisteminde olması ve sıfır GC baskısıyla 120 FPS çalışması için **özel nesne havuzlu (Object-Pooled) bir `ParticleSystem` sınıfı (~200 satır Dart)** yazmak çok daha üstündür.
- Sabit boyutlu (ör. 256 parçacık) önceden ayrılmış bir dizi (veya `Float32List` yapısı) kullanılarak tek bir `canvas.drawAtlas()` çağrısıyla kıvılcım, taçyaprak ve şok halkası çizilebilir. Seviye sonu konfetileri için aynı sistemin genişletilmiş yayıcıları (emitter) veya istenirse `flutter_confetti` kullanılabilir.

### 3.6. Ses Paketleri ve Platform Karşılaştırması

| Paket | 2026 Sürüm | 4 Platform Desteği | Gecikme & Oyun Özellikleri | Linux Bağımlılık Riski |
| :--- | :--- | :--- | :--- | :--- |
| **`flutter_soloud`** *(Önerilen)* | `^5.5.2` | Android, iOS, Linux, Windows (tam, Dart FFI) | **Ultra düşük gecikme** (C++ SoLoud + miniaudio); gerçek zamanlı **pitch shift**, hız, **3D/stereo pan**, **Freeverb/Biquad low-pass** DSP filtreleri, dahili OGG/WAV/MP3/FLAC çözücü, çoklu ses havuzu. | **Düşük.** Yalnızca derleme sırasında `libasound2-dev` (ALSA) gerekir; ek GStreamer eklentisi aramaz. |
| `audioplayers` | `^6.x` | 4 platform (Platform Channel) | Orta gecikme; pitch/DSP/panning sınırlı; çok hızlı ardışık tıklamalarda kanal yükü. | **Yüksek.** GStreamer dev paketleri ve hedef sistemde `gst-plugins-good/libav` gerektirir; Snap Flutter kurulumlarında sık sık derleme kırılır. |
| `flame_audio` | `^2.12.2` | 4 platform (`audioplayers` tabanlı) | `audioplayers` kısıtlarını miras alır. | Yüksek (GStreamer). |
| `just_audio` | `^0.10.6` | Mobil güçlü; Linux/Windows ek üçüncü parti adaptör (`just_audio_media_kit` vb.) gerektirir. | Müzik/podcast akışı için mükemmel, kısa oyun SFX çarpışmaları için ağır. | Orta-Yüksek (`libmpv` / medya kütüphanesi). |

**Net Karar:** **`flutter_soloud ^5.5.2`** tek başına hem sıfır gecikmeli taş seslerini (pitch-shift, pentatonik kombo ölçeği, stereo panning), hem de kesintisiz döngülü (gapless loop) arka plan müziklerini ve menü low-pass filtresini 4 platformda tek kod tabanıyla çözer. Kısa SFX'ler **WAV / bellek içi OGG**, uzun ortam müzikleri **diskten akışlı OGG** olarak yüklenmelidir.

### 3.7. Haptik Paketleri
- **Birincil:** Flutter'ın dahili `services.dart` -> `HapticFeedback` (`selectionClick`, `lightImpact`, `mediumImpact`, `heavyImpact`) — sıfır ek bağımlılık, iOS Taptic Engine ile doğrudan uyumlu, masaüstünde güvenli no-op.
- **Gelişmiş (İsteğe Bağlı):** Özel amplitüd ve ritmik desenler (ör. kilitli taş çift darbe, seviye sonu başarı deseni) için **`haptic_feedback ^0.9.0+2`** (Flutter 3.47+ / Android API 24+ uyumlu) veya **`vibration ^3.3.0`**. Masaüstünde otomatik devre dışı bırakılan ince bir `HapticService` soyutlaması arkasına saklanmalıdır.

### 3.8. Durum Yönetimi (State Management)
- **Uygulama ve Meta-Durum:** **`flutter_riverpod ^3.5.x`** (veya ekip tercihi BLoC ise `flutter_bloc ^9.1.x`). Riverpod 3; sadeleştirilmiş `Ref`, otomatik yaşam döngüsü yönetimi, güçlü test edilebilirlik ve `freezed ^4.0.1` ile kusursuz değişmez (immutable) durum modellemesi sunar.
  - Yöneteceği veriler: Aktif tema, ses/haptik/grafik ayarları, skor, kombo sayısı, kalan hamle/taş sayısı, seviye ilerlemesi, günlük görevler, istatistikler.
- **Yüksek Frekanslı (60/120 FPS) Sahne Durumu — KRİTİK AYRIM:** Taş animasyon ilerlemeleri (`t: 0..1`), uçan taş koordinatları, parçacık pozisyonları, kamera zoom/pan matrisi ve shader zamanı **kesinlikle Riverpod/BLoC üzerinden `notify` edilmemelidir!** Bunlar doğrudan oyun tahtasına bağlı hafif bir `BoardSceneController` (`ChangeNotifier` / `Listenable` olarak `CustomPainter(repaint: controller)`) içinde yönetilir. Böylece animasyon karelerinde **0 adet widget rebuild** olur.

### 3.9. Kayıt (Save / Persistence) Çözümleri
2026 ekosisteminde önemli uyarı: **Orijinal `hive` ve orijinal `isar` paketleri terk edilmiştir — kesinlikle kullanılmamalıdır.**

- **Önerilen Birincil Veritabanı — `drift ^2.35.x` + `sqlite3 ^3.9.2` (`drift_flutter`):**
  - Linux, Windows, Android ve iOS'ta tamamen kararlı, SQLite tabanlı, derleme zamanı tip güvenli (type-safe) sorgular ve şema göçü (migration) desteği.
  - Saklayacağı veriler: Devam eden oyun anlık görüntüsü (tahta durumu, tohum/seed, süre, skor, **tam Undo yığını**), tamamlanan bölümler ve yıldızlar, günlük bulmaca takvimi, istatistikler (ortalama süre, en yüksek kombo, kazanma oranı), açılan temalar/başarımlar.
- **Basit Tercihler — `shared_preferences ^2.5.3` (`SharedPreferencesAsync`):**
  - Ses/müzik düzeyleri, haptik açık/kapalı, grafik kalitesi, seçili tema/taş seti, masaüstü son pencere boyutu.
- **Alternatif (NoSQL tercih edilirse):** `hive_ce ^2.23.x` + `hive_ce_flutter ^2.6.x` (aktif topluluk çatalı, Dart 3 & `IsolatedHive` destekli) veya `isar_community` / `isar_plus`. Ancak istatistik sorguları, günlük takvim filtreleri ve yıllarca bozulmayacak şema göçü için **Drift (SQLite)** uzun vadede açık ara en güvenilir seçimdir.

### 3.10. 144 Taşlık Katmanlı Layout'ta Çizim ve Hit-Test Mimarisi

#### A. 3B Yarım-Izgara (Half-Grid) Koordinat Sistemi
Klasik Mahjong taşları birbirinin yarım genişliği/yüksekliği kadar kaydırılabilir (ör. Kaplumbağa/Turtle düzeninde en üstteki tek taş 4 taşın tam ortasında oturur).
- Her taş bir tam sayı üçlüsüyle temsil edilir: `(gx, gy, gz)` — burada bir taş genişliği `2` birim `gx`, yüksekliği `2` birim `gy`, kalınlığı `1` birim `gz` kaplar.
- **Serbestlik (Free Tile) Kuralı:** Bir taş ancak ve ancak:
  1. Üstünde (`gz + 1`) kendisiyle `|dx| < 2 && |dy| < 2` çakışan hiçbir taş yoksa, **VE**
  2. Ya solunda (`gx - 2, |dy| < 2, aynı gz`) ya da sağında (`gx + 2, |dy| < 2, aynı gz`) hiçbir taş yoksa serbesttir.
- **O(1) Serbestlik Güncellemesi:** Oyun başında her taş için `ustKomsu`, `solKomsu`, `sagKomsu` listeleri (toplam 144 düğümlü statik komşuluk grafı) oluşturulur. Bir taş kaldırıldığında yalnızca komşularının serbestlik bayrağı güncellenir — hesaplama maliyeti mikrosaniye düzeyindedir.

#### B. Painter's Algorithm (Doğru 2.5D Çizim Sırası)
Eğer ışık sol-üstten geliyorsa ve taşların **sol-alt** (veya sağ-alt) 2.5D kenar kalınlıkları görünüyorsa, taşların birbirini doğru örtmesi için kesin sıralama anahtarı kullanılır:
- **Sağ-alt derinlik (ekstrüzyon `+dx, +dy`)** için çizim sırası (arkadan öne):
  1. `gz` artan (önce alt katmanlar: `0 -> 4`)
  2. `gx` azalan (veya sol-üst derinlikse artan) ve `gy` artan — genel kural: kameranın baktığı köşenin **tersinden** başlayıp öndeki köşeye doğru sıralamak (`sortKey = gz * 10000 + gy * 100 - gx` veya ekstrüzyon yönüne göre `+gx`).
- Bu sıralama yalnızca oyun başında 1 kez yapılır (taşlar yer değiştirmediği sürece statik liste sırası değişmez!).

#### C. Çift Katmanlı Çizim & Atlas Önbellekleme
1. **Taş Atlası (`TileAtlasBuilder`):** Oyun açıldığında veya pencere `devicePixelRatio` / tema değiştiğinde, `vector_graphics ^1.3.1` (derlenmiş ikili SVG `.vec`) sembolleri + 2.5D taş gövde + yumuşak gölge yüksek çözünürlüklü tek bir `ui.Image` sprite atlasına render edilip bellekte saklanır.
2. **Statik Tahta Önbelleği (`ui.Picture`):** O an hareket etmeyen tüm taşlar `ui.PictureRecorder` ile tek bir `ui.Picture` nesnesine çizilir. Bu önbellek yalnızca **bir taş seçildiğinde, eşleştiğinde, hover değiştiğinde veya tahta yeniden boyutlandığında** yenilenir (144 taşın `drawAtlas` ile kaydı < 0.3 ms!).
3. **Dinamik Ön Katman:** Her animasyon karesinde yalnızca: (a) önbellekli statik `ui.Picture`, (b) seçili/uçan 1–4 dinamik taş + parlama shader'ı, (c) havuzlanmış parçacıklar (`drawAtlas`) ve yüzen puan yazıları çizilir.

#### D. Hassas Hit-Test ve Dokunmatik Tolerans
- **Hit-Test Sırası:** Çizim sırasının **tam tersi** (en önden en arkaya, üst katmandan alta). İlk isabet eden taşın **üst yüz (face)** dikdörtgeni (`Rect`) seçilir. 144 taş için döngü < 0.04 ms sürer.
- **Dokunmatik "Akıllı Mıknatıs" (Fat-Finger Forgiveness):** Mobilde parmak ucu geniştir. İlk hit-test kilitli bir taşın kenarına veya boşluğa düşerse, dokunma noktasının `12-16 dp` yarıçapı içindeki **serbest taşlar** kontrol edilir; en yakın serbest taşın yüzeyi bu yarıçapa giriyorsa otomatik o seçilir. Oyuncu "tıkladım ama algılamadı" hissini asla yaşamaz!

### 3.11. Çoklu Ekran, Oran ve Giriş (Dokunma + Fare + Klavye) Stratejisi

#### Ekran Boyutlarına ve Oranlara Uyum
| Form Faktörü | Yerleşim ve Kamera Stratejisi |
| :--- | :--- |
| **Telefon Dikey (Portrait, 9:19.5)** | Üstte tek satır ince HUD (skor, kombo, menü), altta ince eylem çubuğu (Geri Al, İpucu, Karıştır); ekranın **%82+'sı** tahtaya ayrılır. Geniş yatay düzenler (ör. klasik 15 sütunlu Kaplumbağa) ya **dikey-özel düzenlerle** ya da 90° döndürülmüş görünüm + **çift parmak pinch-to-zoom** ile sunulur. |
| **Dinamik Otomatik Yakınlaştırma (Auto-Fit Zoom)** | Dış kenardaki taşlar temizlendikçe aktif taşların kapsayıcı kutusu (bounding box) küçülür. Kamera yumuşakça (`450 ms`, `Curves.easeInOutCubic`) kalan taşlara yakınlaşır; taşlar oyun ilerledikçe **daha büyük ve rahat** görünür! *(İsteğe bağlı ayar olarak kapatılabilir.)* |
| **Tablet (4:3 / 16:10)** | Masaüstü benzeri ferah görünüm, büyük taşlar, kenar boşluklarında tema arka planı nefes alır. |
| **Masaüstü Geniş Ekran (Linux / Windows, 16:9 - 21:9)** | HUD sol/sağ kenarlara veya ince üst şeride yerleştirilir; tahta dikey yüksekliğin tamamını kullanır. `window_manager ^0.7.2` ile minimum pencere boyutu (`960x640`), tam ekran (`F11`) ve son pencere boyut/konumunu hatırlama sağlanır. |

#### Çoklu Giriş (Input) Desteği
- **Dokunma:** Tek dokunuş seç/eşle; uzun basma (`350 ms`) taşın büyütülmüş önizlemesini ve sembol adını gösterir (yeni başlayanlar için harika!); iki parmak zoom/pan; çift dokunuş kamerayı sıfırlar.
- **Fare (Masaüstü):** `MouseRegion` ile serbest taş hover animasyonu + `SystemMouseCursors.click`; sağ tık seçimi iptal eder; fare tekerleği imleç merkezli zoom yapar; orta tuş/sürükle ile pan.
- **Klavye (Masaüstü + Erişilebilirlik):** Ok tuşları / `WASD` yalnızca **serbest taşlar** arasında en yakın yöne atlar; `Space`/`Enter` seçer; `H` ipucu; `Z` veya `Ctrl+Z` geri al; `R` karıştır; `Esc` duraklat; `F11` tam ekran.

---

## 4. Önerilen Mimari ve Güncel (2026) Paket Listesi

### 4.1. Katmanlı Mimari Özeti

```mermaid
flowchart TB
    subgraph UI["1. Sunum & HUD Katmanı (Flutter Widgets)"]
        Menus["Menüler, Tema Seçici, Ayarlar, Günlük Görevler"]
        HUD["Skor, Kombo Göstergesi (Rive), Eylem Çubuğu"]
        Input["Shortcuts/Actions (Klavye) + MouseRegion + GestureDetector"]
    end

    subgraph Scene["2. Oyun Sahnesi & Render Katmanı (60/120 FPS)"]
        Controller["BoardSceneController (Ticker — Yalnız Aktifken Çalışır)"]
        Painter["BoardCustomPainter (Statik ui.Picture + drawAtlas)"]
        FX["Havuzlu Parçacık Sistemi + FragmentProgram Shader'lar"]
        Atlas["TileAtlasBuilder (vector_graphics -> Yüksek DPI ui.Image)"]
    end

    subgraph Domain["3. Saf Dart Oyun Çekirdeği (Platform Bağımsız)"]
        Grid["3B Yarım-Izgara & O(1) Komşuluk Grafı"]
        Gen["Çözülebilir Layout Üretici (Tersine Kurulum / Solvable Deal)"]
        Logic["Eşleşme, Kombo, Puan, İpucu & Undo Yığını"]
    end

    subgraph Infra["4. Altyapı & Platform Servisleri"]
        Audio["AudioService (flutter_soloud — FFI, Pitch, Pan, DSP)"]
        Haptic["HapticService (HapticFeedback / haptic_feedback)"]
        Storage["SaveRepository (drift SQLite + shared_preferences)"]
        Desktop["DesktopWindowService (window_manager)"]
    end

    UI <-->|"Riverpod 3 (Meta Durum)"| Domain
    Input --> Controller
    Controller --> Painter
    Controller --> FX
    Atlas --> Painter
    Controller <--> Domain
    Controller --> Audio
    Controller --> Haptic
    Domain <--> Storage
    UI --> Desktop
```

*Not: Çözülebilirlik garantisi (Solvable Deal) için taşlar rastgele dağıtılmamalı; Saf Dart çekirdeği içinde en üst/dış katmanlardan geriye doğru eşleştirerek (reverse-generation) %100 çözülebilir tahtalar üretilmeli ve bu işlem büyük düzenlerde `Isolate.run` ile arka planda yapılmalıdır.*

### 4.2. Önerilen Paket Listesi (Aralık 2026 Doğrulanmış)

| Kategori | Paket | Önerilen Sürüm | 4 Platform | Bakım Durumu | Gerekçe |
| :--- | :--- | :--- | :---: | :---: | :--- |
| **Durum Yönetimi** | `flutter_riverpod` | `^3.5.0` | Tam | 🟢 Aktif | Meta-durum, bağımlılık enjeksiyonu, test kolaylığı; 60/120fps render döngüsünden temiz ayrım. |
| **Veri Modelleme** | `freezed` / `freezed_annotation` | `^4.0.1` | Tam | 🟢 Aktif | Değişmez (immutable) taş, hamle, oyun anlık görüntüsü ve tema modelleri (Dart 3.14 uyumlu). |
| **Ses Motoru** | `flutter_soloud` | `^5.5.2` | Tam (FFI) | 🟢 Aktif | Sıfır gecikme, gerçek zamanlı pitch-shift (pentatonik kombo), stereo pan, DSP filtreler, Linux'ta GStreamer derdi yok. |
| **Vektör Taşlar** | `vector_graphics` + `vector_graphics_compiler` | `^1.3.1` / `^1.3.4` | Tam | 🟢 Aktif | Derleme zamanında ikili `.vec` formatına çevrilen SVG'ler; taş atlasını her DPI'da jilet gibi keskin ve hızlı üretir. |
| **HUD / Kutlama Animasyonları** | `rive` | `^0.14.11` | Tam (`rive_native`) | 🟢 Aktif | State Machine destekli kombo/yıldız/başarım/menü animasyonları; masaüstü Linux & Windows tam destekli. |
| **UI Mikro-Animasyon** | `flutter_animate` | `^4.5.0` | Tam | 🟢 Aktif | Menü kartları, butonlar ve özet ekranındaki kademeli (staggered) UI geçişlerini temiz ve okunaklı yazar. |
| **Özel Shader Yardımcıları** | `flutter_shaders` | `^0.1.3` | Tam (Impeller) | 🟢 Aktif | `FragmentProgram` yükleme ve `AnimatedSampler` entegrasyonunu sadeleştirir (çekirdek `dart:ui` ile birlikte). |
| **Haptik** | Dahili `HapticFeedback` + (ops.) `haptic_feedback` | SDK / `^0.9.0+2` | Mobil (Masaüstü no-op) | 🟢 Aktif | iOS Taptic Engine ve Android `VibrationEffect` için zengin dokunsal geri bildirim. |
| **Yerel Veritabanı** | `drift` + `drift_flutter` + `sqlite3` | `^2.35.0` / `^3.9.2` | Tam (FFI) | 🟢 Aktif | Devam eden oyunlar, tam Undo geçmişi, istatistikler, günlük bulmaca ve başarımlar için kaya gibi sağlam SQLite. |
| **Tercihler** | `shared_preferences` | `^2.5.3` | Tam | 🟢 Aktif | Modern `SharedPreferencesAsync` API ile ses, grafik kalitesi ve tema ayarları. |
| **Navigasyon** | `go_router` | `^18.2.0` | Tam | 🟢 Aktif | Flutter ekibinin resmi yönlendiricisi; masaüstü derin bağlantı ve özel sayfa geçişleriyle uyumlu. |
| **Masaüstü Pencere** | `window_manager` | `^0.7.2` | Linux, Windows (macOS) | 🟢 Aktif | Minimum boyut, tam ekran (`F11`), pencere boyutu/konumu kaydetme (`nativeapi` tabanlı güncel mimari). |
| **Dosya Yolları** | `path_provider` | `^2.1.5` | Tam | 🟢 Aktif | SQLite veritabanı ve yerel önbellek dizinleri için standart. |

### 4.3. Uzak Durulması Gereken Paketler / Tuzaklar (2026)
- **`hive` (orijinal) ve `isar` (orijinal):** Bakımları durmuştur; kullanılacaksa yalnızca `drift` (tercih edilen) veya topluluk çatalları (`hive_ce`, `isar_community`) değerlendirilmelidir.
- **`audioplayers` / `flame_audio` (Linux hedefi için):** Linux'ta GStreamer bağımlılığı ve hedef sistemdeki kodek eksikliği riski taşır; ayrıca gerçek zamanlı pitch-shift ve düşük gecikmeli DSP sunmaz.
- **144 Taş için Saf `Stack` + `AnimatedPositioned`:** Taş sayısı arttıkça gölge, 2.5D derinlik, kamera zoom ve parçacık senkronizasyonu pahalılaşır; `CustomPainter` + `drawAtlas` her açıdan üstündür.
- **Her Karede `MaskFilter.blur` veya `saveLayer`:** Eski Android (OpenGL fallback) ve entegre GPU'lu dizüstülerde FPS'i yarıya indirir; gölgeler mutlaka önceden çizilmiş (pre-baked) atlas dokusu olmalıdır.
