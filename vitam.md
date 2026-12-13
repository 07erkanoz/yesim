# Vita Mahjong vs. Yeşim (Projeler/oyun) — Kapsamlı Kıyaslama ve Geliştirme Raporu

> **Amaç:** Projemiz **Yeşim**'in mevcut çekirdek motorunu, görsel tahta kalitesini, oynanış mantığını ve kullanıcı deneyimini (UX) pazar lideri **Vita Mahjong** (Vita Studio) ile satır satır kıyaslamak; oyunumuzu **görsel netlik, tahta kalitesi, ergonomi ve oynanış akışı** açısından Vita Mahjong seviyesine (ve ötesine) çıkarmak için gereken somut adımları planlamak.

---

## 1. Yönetici Özeti: Nerede Duruyoruz?

Projemiz **Yeşim**, mühendislik ve içerik açısından şaşırtıcı derecede güçlü bir temele sahip:
- **Çekirdek Motor (`lib/core/`):** Ters inşa (`Generator`) ile %100 çözülebilir tahta üretimi, Zobrist özetli derinlik öncelikli çözücü (`Solver`), canlı çözüm takibi (`_advanceSolution`), "Son çözülebilir ana dön" (`rewindToSolvable`), sınırsız geri/ileri al, 2.5D + gerçek perspektif 3B kamera (`Cam3D`), 6 farklı özel taş (`gold`, `gift`, `mystery`, `ice`, `key`, `lock`), 480 bölümlük Macera, Günlük Bulmaca, Zen, 3'lü Tepsi ve Bağla modları halihazırda çalışıyor.
- **Vita Mahjong'un Gücü:** Vita Mahjong'u milyonlarca oyuncunun (özellikle 55+ yaş ve günlük rahatlatıcı bulmaca kitlesinin) bir numaralı tercihi yapan şey karmaşık özellikler değil; **tahta üzerindeki taşların devasa okunaklılığı, aktif/pasif taş ayrımının keskinliği, sıfır görsel gürültü, sürükleme/dokunma ergonomisi, otomatik bitirme (Auto-Complete), Super Combo ritmi ve masa-taş kontrastıdır.**

**Temel Teşhis:** Yeşim'in motoru ve mod zenginliği Vita Mahjong'dan **daha ileri**; ancak **tahta üzeri görsel ergonomi, taş okunaklılığı, aktif/pasif ayrımı, dokunma/sürükleme hissi ve klasik oyun içi akış cilası** konularında Vita Mahjong standardına ulaşmak için hedefli iyileştirmelere ihtiyaç var.

---

## 2. Vita Mahjong Detaylı Analizi

Vita Mahjong'un başarısını oluşturan 5 temel sütun:

1. **Maksimum Taş Boyutu (Oversized Tiles):**
   - Ekranın neredeyse tamamını tahtaya ayırır; üst/alt HUD alanları minimumdadır.
   - Taş yüzlerindeki semboller kalın hatlı, büyük puntolu ve düşük ayrıntılıdır; gözlük olmadan bile uzaktan anında ayırt edilir.
2. **Keskin Aktif / Pasif Taş Ayrımı (Active Tiles):**
   - Oynanabilir (serbest) taşlar parlak fildişi/beyaz ve net gölgelidir.
   - Üstü kapalı veya iki yanı sıkışmış pasif taşlar **belirgin şekilde karartılır/soluklaştırılır**; oyuncu tahtaya baktığı an hangi taşların oynanabilir olduğunu zihinsel hesap yapmadan görür.
3. **Sakin, Yüksek Kontrastlı Masa Zemini:**
   - Masa arka planı (koyu yeşil keçe, sıcak ahşap vb.) mat ve düşük gürültülüdür. Taşların kenarları ve gölgeleri zeminden jilet gibi ayrılır.
4. **Sürtünmesiz Oynanış Akışı & Yardımcılar:**
   - **Tıkla veya Sürükle:** İki taşa ayrı ayrı dokunmanın yanında, bir taştan diğerine sürükleyerek eşleştirme desteği.
   - **Otomatik Bitir (Auto-Complete):** Kalan taşlar tamamen açıldığında veya son birkaç çift kaldığında tek tuşla/otomatik olarak tahtayı hızlıca temizleme.
   - **İpucu (Ampul), Sınırsız Geri Al, Karıştır:** Kolay erişilir alt çubukta, büyük ikonlarla sunulur.
   - **Super Combo & Puanlama:** Ardışık hızlı eşleşmelerde puan çarpanı ve görsel/işitsel ritim artışı.
   - **Günlük Mücadele & Aylık Takvim:** Her gün tek bir net hedef ve aylık kupa/rozet döngüsü.
5. **Kullanıcı Şikayetleri (Bizim Fırsat Alanımız):**
   - Vita Mahjong'da agresif reklamlar, gizlilik endişeleri ve ileri seviyelerde şansa/karıştırmaya zorlayan gömülü yığınlar en büyük şikayetlerdir. Yeşim'in **reklamsız, çevrimdışı ve deterministik çözülebilir** yapısı bu alanda doğrudan üstünlük sağlar.

---

## 3. Detaylı Kıyaslama: Vita Mahjong vs. Yeşim

| Özellik / Boyut | Vita Mahjong | Yeşim (Mevcut Durum) | Fark / Değerlendirme |
| :--- | :--- | :--- | :--- |
| **Taş Boyutu & Ekran Kullanımı** | Çok büyük taşlar, dar HUD, yüksek doluluk | `maxAutoFitScale` (`shortestSide / 3.6`) ve `Layout.orientedFor` var; ancak çok sütunlu dizilimlerde taşlar küçülebiliyor | **Geliştirilmeli:** Taş boyutunu büyütme seçeneği ve daha cesur otomatik yakınlaşma gerekli |
| **Aktif / Pasif Taş Ayrımı** | Pasif taşlar belirgin biçimde soluk/koyu | `dimBlocked` varsayılan değeri **`0.13`** (`BoardView`) — çok hafif kalıyor | **Kritik Eksik:** Varsayılan karartma artırılmalı (ör. `0.28–0.35`) ve taş kenar kontrastı güçlendirilmeli |
| **Taş Yüzü & Sembol Netliği** | Kalın, büyük, sade vektörler; opsiyonel büyük indeksli setler | `TilePalette` çok zengin (9+ set), ancak varsayılan `klasik` sette `inset: 0.11`, çerçeve çizgisi var ve `cornerIndex` varsayılan kapalı | **Geliştirilmeli:** "Jumbo / Vita Tarzı" yüksek kontrastlı, kalın hatlı varsayılan veya öne çıkan set eklenmeli |
| **Masa Arka Planı Kontrastı** | Mat, sade yeşil/ahşap; sıfır dikkat dağıtıcı | `Backdrop.scene` çok şık ama bazı bölümlerde/efektlerde taşlarla kontrast düşebiliyor | **Geliştirilmeli:** Oyun alanında masa dokusu hafifçe sakinleştirilmeli, taş gölgesi/kenarlığı öne çıkarılmalı |
| **Seçim & Eşleşme Vurgusu** | Parlak dolgu/çerçeve, net seçili hissi | 4 köşe çizgisi (`paintSelectionCorners`) + hafif kalkış (`lift`) | **Geliştirilmeli:** Köşe çizgilerine ek olarak hafif parlak kenarlık/ışık dolgusu seçimi daha görünür yapar |
| **Dokunma & Sürükleme** | Tıkla + Sürükleyerek eşleştir (Drag-to-Match) | `hitTest` 14 px parmak toleranslı (çok iyi), fakat sadece `onTapUp` var; sürükleyerek eşleştirme yok | **Eksik:** 2B modda (yakınlaştırma yokken) bir serbest taştan eşine sürükleyip bırakma eklenmeli |
| **Çözülebilirlik Garantisi** | Başlangıçta çözülebilir ama ileride şansa kalabiliyor | `Generator` ters inşa ile %100 çözülebilir + `Solver` + `rewindToSolvable` | **Yeşim Üstün** (ancak üreticiye zorluk/eğri kalitesi eklenmeli) |
| **Otomatik Bitir (Auto-Complete)** | Kalan taşlar açık/triviyal hale gelince otomatik temizler | **Yok** (`BoardController`'da otomatik bitirme akışı bulunmuyor) | **Kritik Eksik:** Son hamlelerde oyuncuyu yormamak için Auto-Complete eklenmeli |
| **Puan & Super Combo** | Puan sayacı + ardışık eşleşmede Super Combo çarpanı | `combo` sayacı, övgü yazıları (`Güzel! x3`) ve pentatonik ses var; **puan sistemi yok** | **Geliştirilmeli:** İsteğe bağlı/açık puan ve Super Combo göstergesi ritmi güçlendirir |
| **Çiçek / Mevsim Eşleşmesi** | Her çiçek kendi grubuyla, her mevsim kendi grubuyla eşleşir (klasik kural) | `TileFace.matches` katı: her taş sadece birebir kendi aynısıyla eşleşiyor | **Tercih/Ayar:** Klasik kuralı sevenler için "Grup Eşleşmesi (Çiçek/Mevsim)" ayarı sunulabilir |
| **Kilitli Taş Geri Bildirimi** | Hafif titreme | Taş titrer (`shake`), engelleyen taşlar kehribar yanıp söner (`flash`), özel ses çalar | **Yeşim Üstün** |
| **Erişilebilirlik (Sade Mod)** | Büyük taş + büyük butonlar temel felsefe | `simpleMode`, `cornerIndex`, `dim` kaydırıcı, `powerSave` var | **İyi**, ancak ilk açılış varsayılanları ve büyük taş odaklı düzen güçlendirilmeli |
| **Reklam & Gizlilik** | Yoğun geçiş/ödüllü reklamlar | Sıfır reklam, sıfır izleyici, %100 çevrimdışı | **Yeşim Açık Ara Üstün** |

---

## 3B. Kritik Görsel Bulgu: Üst Üste Binen Taşların (Katmanların) Neden Düzgün Görünmediği

Vita Mahjong ekran görüntüsü ile `lib/ui/board_controller.dart`, `lib/ui/board_view.dart` ve `lib/ui/tile_art.dart` kodlarımız birebir karşılaştırıldığında, üst üste binen taşların bizde dağınık/kaymış görünmesinin **4 teknik nedeni** net olarak ortaya çıkmaktadır:

1. **45° Çapraz Katman Kayması (`kD = 18` X ve Y'de aynı anda):**
   - `board_controller.dart` (`slotPos`) her `z` katmanını hem sola hem yukarı **`(-s.z * kD, -s.z * kD)`** (taş genişliğinin **%18'i** kadar) kaydırıyor. Örneğin 3. katmandaki bir taş, X ekseninde yarım taştan fazla (`54` birim) sola kayarak yan sütundaki taşın yüzünün yarısını kapatıyor; sütunlar hizasını kaybediyor.
   - **Vita Mahjong'da:** Taş kalınlığı ve katman kayması **neredeyse tamamen dikeydir (`dx ≈ 0–2%`, `dy ≈ 8–10%`)**. Bu sayede 4–5 katman üst üste binse bile sütunlar cetvel gibi düz ve simetrik kalır; alttaki taşın yalnızca altındaki yeşil taban dudağı görünür.
2. **Aşırı Büyük Çapraz Gövde Kalınlığı (`_paintBody`):**
   - `tile_art.dart` gövdeyi `(+18, +18)` piksel sağ-alta doğru 16 katmanla uzatıyor. Bu kalın sağ-yan duvar hem ekran alanından çalıyor hem de üst üste binen taşların kenarlarında kalın basamaklı çıkıntılar oluşturuyor.
   - **Vita Mahjong'da:** Sağ/sol yan duvar neredeyse yok denecek kadar incedir; derinlik hissi **alt kenardaki temiz beyaz pah + parlak yeşil taban şeridiyle** verilir.
3. **Her Taşın Komşusunun Üstüne Taşan Büyük Gölgesi (`a.shadow`):**
   - `board_view.dart` her taş için `kW + kD * 4` (`172×202`) boyutunda büyük gölgeyi doğrudan tuvale basıyor. Aynı katmandaki (`z=0`) taşların gölgesi sol/üst komşu taşların yüzünü kirletiyor; üst katmanlarda ise alttaki taşlar çamurlaşıyor.
   - **Vita Mahjong'da:** Aynı katmandaki bitişik taşlar arasında yalnızca **1–2 px net temas çizgisi** vardır; yumuşak düşme gölgesi yalnızca üst katmanların (`z > 0`) alt kenarından aşağıya doğru hafifçe düşer.
4. **Taş Yüzü Gürültüsü ve İç Çerçeve:**
   - `_paintBody` taş yüzüne 90 adet benek ve 7 adet damar çizgisi, `_paintFrame` ise iç çerçeve çiziyor. Semboller `inset: 0.11` ile küçülüyor.
   - **Vita Mahjong'da:** Taş yüzü **tertemiz parlak fildişi/beyaz**, iç çerçevesiz ve kalın hatlı büyük sembollerden oluşur.

**Çözüm Özeti:** 2B tahtada `kD` ofsetini dikey ağırlıklı hale getirmek (ör. `dx = 2..3`, `dy = 11..13`), `drawOrder` sıralamasını `z -> y -> x` yapmak, `a.shadow` taşmasını daraltmak ve taş yüzünü sadeleştirip sembolleri büyütmek tahta görünümünü doğrudan Vita Mahjong kalitesine çıkaracaktır.

---

## 4. Tahta Oyun Kalitesi ve Görsel İyileştirme Planı

Yeşim'in tahta kalitesini Vita Mahjong seviyesine çıkarmak için **Görsel**, **Oynanış Mantığı** ve **UX/Ergonomi** başlıklarında yapılması gerekenler:

### A. Görsel Kalite & Okunaklılık (En Yüksek Öncelik)

1. **Varsayılan Aktif/Pasif Taş Ayrımını Keskinleştir (`lib/ui/board_view.dart`, `lib/state/progress.dart`):**
   - Mevcut `dimBlocked` varsayılanı (`0.13`) kilitli taşları neredeyse hiç ayırmıyor.
   - **Yapılacak:** Varsayılan `dim` değerini **`0.30`–`0.35`** bandına çek. Karartma katmanının sadece düz siyah/lacivert boyamak yerine hafif doygunluk azaltıcı (desaturate) bir ton kullanmasını sağla; böylece kilitli taşlar "gölgeli/arka planda", açık taşlar ise "parlak/ön planda" durur.
   - Açık (serbest) taşların dış kenarına ince, temiz bir fildişi parlaklığı (highlight rim) ekleyerek 2.5D derinliği artır.

2. **"Büyük & Net" (Vita Standardı) Taş Stili ve Ölçekleme (`lib/ui/tile_art.dart`, `lib/ui/board_controller.dart`):**
   - `TilePalette.klasik` içinde `inset` değerini `0.11`'den **`0.07`–`0.08`**'e düşürerek sembollerin taş yüzünde daha büyük yer kaplamasını sağla.
   - Küçük/karmaşık çizgileri kalınlaştır (`strokeWidth` oranlarını artır), daire/bambu/karakter sembollerinde renk kontrastını yükselt (kırmızı, zümrüt yeşili, koyu lacivert).
   - **Yeni Palet / Varsayılan Seçenek: `Büyük Kontrast` / `Klasik Net`:** Köşe rakam/harf indeksini (`cornerIndex`) sadece renk körlüğü ayarı olarak gizlemek yerine, karakter/rüzgar/ejder taşlarında okunaklı küçük köşe indeksini opsiyonel ama kolay açılır hale getir.
   - `maxAutoFitScale` ve `boardFitPadding` değerlerini mobilde taşların daha iri görünmesi için optimize et; ayrıca **Ayarlar'a "Taş Boyutu" (Standart / Büyük)** seçeneği ekleyerek küçük tahtalarda taşları agresif biçimde büyüt.

3. **Seçili Taş Vurgusunu Güçlendir (`lib/ui/board_view.dart`):**
   - Şu an seçili taşta yalnızca köşe çizgileri ve `-3, -6` piksel kalkış var.
   - **Yapılacak:** Seçilen taşın yüzeyine hafif sıcak altın/yeşim yarı saydam dolgu (`0x28FFD54F` veya `0x222E9A7E`) ve net bir dış parlama/çerçeve ekle. Aynı zamanda seçili taşla **aynı yüze sahip diğer açık taşları hafifçe parlatma** seçeneği ("Eşleri Vurgula" — isteğe bağlı yardımcı ayar) eklenebilir.

4. **Masa Zeminini Taşla Yarışmaktan Çıkar (`lib/ui/game_screen.dart` / `widgets.dart`):**
   - Oyun ekranındaki `Backdrop.scene` arka planı menülerde harika görünse de, oyun sırasında taşların arkasında düşük kontrastlı, mat ve homojen bir keçe/ahşap vignette katmanı (`overlay`) ekleyerek taşın okunabilirliğini %100 garanti altına al.

---

### B. Oynanış Mantığı & Mahjong Motoru İyileştirmeleri

5. **Otomatik Bitir (Auto-Complete) Mekaniği (`lib/core/game.dart`, `lib/ui/board_controller.dart`, `lib/ui/game_screen.dart`):**
   - **Nasıl Çalışmalı:** Tahtadaki tüm kalan taşlar serbestse (hiçbir taşın üstünde başka taş kalmamışsa ve hepsi `isFree` durumundaysa — veya kalan taş sayısı `<= 12` olup `_solution` biliniyorsa ve üst üste binme kalmadıysa) ekranda şık bir **"Otomatik Bitir"** düğmesi belirmeli (veya ayardan otomatik tetiklenmeli).
   - Tıklandığında kalan çiftler `80–120 ms` aralıklarla sırayla havalanıp eşleşir, kombo sesleri yükselerek çalar ve final kutlamasına bağlanır. Bu, klasik Mahjong oyuncularının en sevdiği yaşam kalitesi özelliğidir.

6. **Sürükleyerek Eşleştirme (Drag-to-Match) (`lib/ui/board_view.dart`, `lib/ui/board_controller.dart`):**
   - 2B modda ve yakınlaştırma (`zoomed`) kapalıyken, oyuncu bir serbest taşa basılı tutup parmağını eşleşen diğer serbest taşın üzerine sürükleyip bıraktığında eşleşme gerçekleşmeli.
   - Sürükleme sırasında iki taş arasında hafif bir ışık çizgisi/bağlantı veya hedef taşta önizleme vurgusu göstermek, dokunmatik hissi Vita Mahjong kalitesine taşır.

7. **Akıllı Tahta Üretimi & Zorluk Eğrisi (`lib/core/generator.dart`):**
   - Mevcut `Generator.assign` her adımda rastgele serbest çift seçiyor (`rng.shuffle(free)`). Bu bazen ya çok kolay ya da dengesiz yığınlar üretebilir.
   - **Yapılacak:** Üreticiye **zorluk profili** ekle:
     - *Kolay / Erken bölümler:* Üst katmanları ve dış kenarları dengeli açan, başlangıçta en az `6–10` farklı geçerli hamle sunan dağıtım.
     - *Orta / Zor bölümler:* Başlangıç hamle sayısını kontrollü tutup katman derinliğini artıran (ancak çözülebilirliği koruyan) dağıtım.
   - **Çift Çeşitliliği & Akıllı İpucu:** `hint()` komutu yalnızca çözüm yolundaki bir çifti göstermekle kalmayıp, oyuncuya en çok yeni taş açacak hamleyi önceliklendirebilir.

8. **Puanlama ve Super Combo Çubuğu (`lib/ui/board_controller.dart`, `lib/ui/game_screen.dart`):**
   - Mevcut `combo` mantığını (`comboWindow = 3.2 sn`) görsel bir **Super Combo zaman çubuğu** ve **Skor** sayacıyla destekle (Zen modunda gizlenebilir veya sade modda kapalı tutulabilir).
   - Her eşleşme taban puan (`100`) × kombo çarpanı versin; seviye sonu özetinde yıldızların yanında yüksek skor takibi de olsun.

9. **Klasik Çiçek / Mevsim Eşleşme Kuralı Seçeneği (`lib/core/tile.dart`):**
   - `TileFace.matchGroup(int f)` şu an birebir `f` döndürüyor (her çiçek yalnızca kendisiyle eşleşiyor).
   - Geleneksel Mahjong Solitaire ve Vita Mahjong oyuncuları 4 çiçeğin birbiriyle, 4 mevsimin birbiriyle eşleşmesine alışıktır. Ayarlara **"Klasik Çiçek/Mevsim Eşleşmesi"** anahtarı eklenip, `TileFace.matchGroup` içinde çiçekler (34..37) tek gruba, mevsimler (38..41) tek gruba bağlanabilir (varsayılanı test edilip seçilebilir).

---

### C. Kullanıcı Deneyimi (UX) & Ergonomi Cilası

10. **Oyun İçi HUD & Alt Araç Çubuğu Sadeleştirmesi (`lib/ui/game_screen.dart`):**
    - Üst çubukta Vita Mahjong gibi oyuncunun en çok baktığı 3 bilgi net olmalı: **Kalan Taş**, **Açık Eşleşme Sayısı (`pairs`)** ve **Süre/Skor**.
    - Alt çubukta **Geri Al**, **İpucu**, **Karıştır** butonları büyük, tek elle ulaşılabilir ve ikon+etiket netliğinde olmalı. Macera modunda ipucu/karıştır kilitli veya sayı sınırlıysa bile, "Serbest / Zen / Günlük" modlarda Vita Mahjong gibi zahmetsiz erişim korunmalı.
    - **Otomatik Karıştırma Önerisi:** Hamle kalmadığında açılan `_stuckCard` gayet iyi; buna ek olarak sadece 1–2 hamle kaldığında veya uzun süre hamle yapılmadığında hafif bir "İpucu" parıltısı (isteğe bağlı) oyuncunun takılmasını önler.

11. **Otomatik Kamera Takibi (`_maybeRefit` in `lib/ui/board_controller.dart`):**
    - Taşlar azaldıkça kamera kalan taşlara yumuşakça yaklaşıyor (`_maybeRefit`). Şu an eşik `%10` genişlik değişimi (`< 0.1`). Taşlar azaldıkça taş boyutunun ekranda belirgin biçimde büyümesini sağlamak için bu kamera takibinin pürüzsüzlüğünü ve maksimum yakınlaşma sınırını (`maxAutoFitScale`) biraz daha cömert hale getirmek, oyun sonuna doğru taşların devasa ve çok keyifli görünmesini sağlar.

---

## 5. Öncelikli Uygulama Yol Haritası (Adım Adım)

| Öncelik | İş Paketi | Etkilenen Dosyalar | Beklenen Etki |
| :--- | :--- | :--- | :--- |
| **P0 (Hemen)** | **Katman / 2.5D İzometri Düzeltmesi:** `kD` ofsetini dikey ağırlıklı yapma (`dx ≈ 2–3`, `dy ≈ 11–13`), `drawOrder`'ı `z -> y -> x` yapma, taşmayan gölge ve temiz alt dudaklı taş gövdesi | `lib/ui/board_controller.dart`, `lib/ui/board_view.dart`, `lib/ui/tile_art.dart` | Üst üste binen taşlar Vita gibi cetvel gibi hizalı ve tertemiz görünür |
| **P0 (Hemen)** | Varsayılan pasif taş karartmasını artırma (`dim: 0.30+`) ve aktif taş kenar kontrastı | `lib/state/progress.dart`, `lib/ui/board_view.dart` | Tahtayı ilk bakışta okuma hızı %2x artar |
| **P0 (Hemen)** | Sembol boyutunu büyütme (`inset` azaltma), kalın hatlı yüksek kontrastlı varsayılan görünüm ve seçili taş dolgu vurgusu | `lib/ui/tile_art.dart`, `lib/ui/board_view.dart` | Vita Mahjong'un "büyük ve net taş" hissine doğrudan ulaşılır |
| **P0 (Hemen)** | **Otomatik Bitir (Auto-Complete)** butonu ve uçuş animasyonu | `lib/core/board.dart`, `lib/ui/board_controller.dart`, `lib/ui/game_screen.dart` | Oyun sonundaki sıkıcı tekrarları kaldırır, tatmin edici final sunar |
| **P1 (Kısa Vade)** | 2B modda **Sürükleyerek Eşleştirme (Drag-to-Match)** | `lib/ui/board_view.dart`, `lib/ui/board_controller.dart` | Mobil ve tablet oynanış hızını ve akıcılığını ciddi oranda artırır |
| **P1 (Kısa Vade)** | **Super Combo** puanlama sistemi ve kombo zaman çubuğu | `lib/ui/board_controller.dart`, `lib/ui/game_screen.dart` | Ardışık eşleşmelere ödül ve ritim katar |
| **P1 (Kısa Vade)** | Mobilde daha büyük taşlar için `maxAutoFitScale` ve "Taş Boyutu" ayarı | `lib/ui/board_controller.dart`, `lib/ui/settings_screen.dart` | Yaşlı/büyük taş seven oyuncular için tam ergonomi |
| **P2 (Orta Vade)** | `Generator` zorluk eğrisi (başlangıç açık çift sayısı kontrolü) ve opsiyonel Çiçek/Mevsim grup eşleşmesi | `lib/core/generator.dart`, `lib/core/tile.dart`, `lib/ui/settings_screen.dart` | Klasik Mahjong kurallarına tam uyum ve dengeli bölüm zorluğu |

---

## 6. Sonuç

**Yeşim**, teknik mimari (saf Flutter `CustomPainter`, Zobrist `Solver`, ters inşa `Generator`, 3B mod, zengin özel taşlar ve reklam-sız yapı) olarak Vita Mahjong'un çok ötesinde bir potansiyele sahiptir. Yukarıdaki **P0 ve P1** maddeleri uygulandığında; **Vita Mahjong'un dünyaca ünlü görsel ferahlığı ve tahta okunaklılığı**, Yeşim'in **dürüst, reklamsız, animasyonlu ve çok modlu yapısıyla** birleşerek türünün en iyi deneyimini sunacaktır.
