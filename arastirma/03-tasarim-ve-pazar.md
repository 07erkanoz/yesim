# Mahjong Solitaire: Oyun Tasarımı, Mekanikler, Algoritmalar ve Pazar Boşlukları Araştırması

Bu belge, Flutter ile **Linux, Windows, Android ve iOS** platformlarında çalışacak özgün bir Mahjong Solitaire oyununun tasarım temellerini, kurallarını, algoritmik altyapısını, oyuncu bağlılığı stratejilerini, pazar boşluklarını ve aşamalı ürün kapsamını (MVP → v1.x → v2.0+) ortaya koyar.

> **Özgünlük İlkesi:** Bu tasarım hiçbir mevcut oyunun adını, karakterlerini, görsel sanatını veya tescilli bölüm/seviye paketlerini kopyalamaz. Klasik halka açık oyun kurallarından, akademik algoritma literatüründen ve oyuncu geri bildirimlerinden yola çıkarak sıfırdan özgün bir ürün deneyimi kurgular.

---

## 1. Mahjong Solitaire Kuralları ve Varyantları

### 1.1. Tarihsel Bağlam ve Geleneksel Mahjong'dan Farkı
* **Köken:** Tek oyunculu taş eşleştirme bulmacası olan Mahjong Solitaire, ilk kez **1981'de Brodie Lockard** tarafından PLATO sistemi üzerinde *Mah-Jongg* adıyla geliştirildi; **1986'da Activision** tarafından *Shanghai* adıyla kişisel bilgisayarlara taşınarak küresel bir klasiğe dönüştü.
* **Sık Yapılan Karışıklık:** Geleneksel Mahjong, 4 oyunculu ve Okey/Rummy benzeri el kurmaya dayalı rekabetçi bir masa oyunudur. Mahjong Solitaire ise aynı taş setini kullanan, ancak tamamen tek oyunculu ve görsel-uzamsal planlamaya dayalı bir bulmacadır. Mağaza yorumlarında bu ayrımı bilmeyen kullanıcılar zaman zaman hayal kırıklığı yaşadığından, oyun içi onboarding ekranında oyunun bir **tek oyunculu eşleştirme bulmacası** olduğu netleştirilmelidir.

### 1.2. Standart 144 Taşlık Set
Klasik Mahjong Solitaire, toplam **144 taş** ve **36 eşleşme grubundan** (her grupta 4 taş) oluşur:

| Kategori | Alt Grup | Taş Çeşidi | Adet / Çeşit | Toplam | Eşleşme Kuralı |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **Seriler (Suits)** | Bambular (Bamboo / 条) | 1–9 | 4 | 36 | Birebir aynı sayı ve seri (1 Bambu geleneksel olarak kuş motiflidir) |
| **Seriler (Suits)** | Çemberler / Noktalar (Dots / 筒) | 1–9 | 4 | 36 | Birebir aynı sayı ve seri |
| **Seriler (Suits)** | Karakterler / Sayılar (Characters / 万) | 1–9 | 4 | 36 | Birebir aynı sayı ve seri |
| **Onur Taşları** | Rüzgârlar (Doğu, Güney, Batı, Kuzey) | 4 | 4 | 16 | Birebir aynı yön |
| **Onur Taşları** | Ejderhalar (Kırmızı, Yeşil, Beyaz) | 3 | 4 | 12 | Birebir aynı ejderha |
| **Bonus Taşları** | Çiçekler (Erik, Orkide, Krizantem, Bambu) | 4 | 1 | 4 | **Kendi içinde serbest:** Herhangi iki Çiçek taşı eşleşir |
| **Bonus Taşları** | Mevsimler (İlkbahar, Yaz, Sonbahar, Kış) | 4 | 1 | 4 | **Kendi içinde serbest:** Herhangi iki Mevsim taşı eşleşir |
| **TOPLAM** | | **42 farklı yüz** | — | **144** | **36 eşleşme grubu (72 çift)** |

> **Tasarım Notu (Alt Setler):** Mobil ekranlarda büyük taşlı ve hızlı (2–4 dakikalık) oturumlar için aynı eşleşme mantığını koruyan **72 taşlık (18 grup)** ve **108 taşlık (27 grup)** küçültülmüş setler tanımlanmalıdır. Çiçek ve Mevsim taşlarının birbirleriyle serbestçe eşleştiği kuralı yeni oyuncular için en sık kafa karıştıran noktadır; bu taşlara ince bir kategori rozeti (ör. köşede küçük yaprak/güneş simgesi) eklemek öğrenme sürtünmesini sıfırlar.

### 1.3. Serbest Taş (Free Tile) Kuralı ve 3B Yarım-Grid Modeli
Klasik dizilimlerde taşlar tam ızgaraya değil **yarım-taş (half-grid)** koordinatlarına yerleşir. Örneğin klasik *Kaplumbağa (Turtle)* diziliminde 5. katmandaki tepe taşı, 4. katmandaki 4 taşın tam kesişim noktasına oturur; en soldaki ve en sağdaki kanat taşları da dikeyde yarım birim kaydırılmıştır.

Bu nedenle her taşın boyutu $2 \times 2$ yarım-birim olarak modellenir ve konumu tam sayı $(x, y, z)$ üçlüsüyle tutulur:
* **Üstten Kapalı Olmama Koşulu:** $z+1$ katmanında $|x_1 - x_2| < 2$ ve $|y_1 - y_2| < 2$ koşulunu sağlayan **hiçbir aktif taş** bulunmamalıdır.
* **En Az Bir Yanı Açık Olma Koşulu:** Aynı $z$ katmanında $|y_1 - y_2| < 2$ koşulunu sağlayan taşlardan:
  * **Sol engel:** $x_2 = x_1 - 2$ konumunda taş varsa sol kapalıdır.
  * **Sağ engel:** $x_2 = x_1 + 2$ konumunda taş varsa sağ kapalıdır.
  * Taşın serbest olması için **(Sol açık VEYA Sağ açık) VE Üst boş** olması gerekir.
* **Kazanma / Kaybetme:** Tüm 144 taş (72 çift) temizlendiğinde oyun kazanılır. Tahtada taş kalmasına rağmen serbest taşlar arasında hiçbir geçerli eşleşme yoksa **kilitlenme (no moves)** oluşur.

### 1.4. Dizilim (Layout) Türleri
Dizilimin geometrisi yalnızca görsel bir süs değil, doğrudan stratejik derinliği ve oynanış temposunu belirler:

1. **Klasik 144 Taşlık Dizilimler:**
   * **Kaplumbağa (Turtle / Shanghai):** 5 katmanlı piramit, sol/sağda uzun kanatlar ve en üstte tek tepe taşı. En dengeli, en tanıdık referans dizilimdir.
   * **Kale / Hisar (Fortress):** Yüksek duvarlar ve derin iç katmanlar; kenarlardan merkeze erişim kısıtlıdır, taktik zorluğu yüksektir.
   * **Arena / Amfitiyatro:** Kenarları yüksek, ortası çukur dizilim; serbest taş sayısı başta azdır, açıldıkça ivmelenir.
   * **Örümcek (Spider) / Yengeç (Crab) / Ejderha (Dragon) / Balık (Fish):** Geniş yatay yayılım ve uzun kollar; yatay darboğaz yönetimini öne çıkarır.
   * **Köprü (Bridge) / Piramit (Ziggurat) / Çift Kule:** Dikkatli katman soyma gerektiren dikey ağırlıklı klasik yapılar.
2. **Modern, Mobil ve Erişilebilirlik Odaklı Dizilimler:**
   * **Portre-Dostu Kompakt Dizilimler:** Akıllı telefonların dikey (9:16 – 9:20) ekran oranına uyumlu, taşların küçülmeden ekrana sığdığı 72–108 taşlık ve 3–4 katmanlı tasarımlar.
   * **Kahve Molası (3 Dakikalık) Dizilimler:** Düşük darboğazlı, hızlı akış sunan 60–84 taşlık kısa tahtalar.
   * **Asimetrik Taktik Dizilimler:** Simetrinin getirdiği tahmini kırarak görsel tarama becerisini öne çıkaran modern bulmaca şablonları.

### 1.5. Başlıca Varyantlar ve Alternatif Modlar
Tek bir çekirdek motor üzerinde, oyuncuyu sıkmadan çeşitlilik sunabilecek kanıtlanmış varyantlar:

* **Tile-Match (3'lü Tepsi / Triple Mahjong):**
  * *Mekanik:* Üstü açık herhangi bir taş (yanı kapalı olsa bile) tek dokunuşla alttaki genellikle **7 yuvalık** toplama tepsisine alınır. Tepside aynı taştan **3 adet** biriktiğinde yok olurlar. Tepsi dolup eşleşme olmazsa oyun kaybedilir.
  * *Fark ve Çekicilik:* Tek elle dikey mobil kullanıma son derece uygundur ve öğrenme eşiği neredeyse sıfırdır. Ancak klasik Solitaire'in aksine "tepsi yönetim gerilimi" ve sınırlı alan stresi içerir.
* **Shisen-Sho (Dört Nehir / Mahjong Connect):**
  * *Mekanik:* 2B düz ızgarada (klasik olarak $18 \times 8 = 144$ taş + etrafında 1 hücrelik görünmez boş çerçeve) aynı iki taş, başka taşların üzerinden geçmeden **en fazla iki $90^\circ$ dönüş** (en çok 3 doğru parçası: düz, L, Z veya U biçimi) yapan bir çizgiyle bağlanabiliyorsa kaldırılır.
  * *Alt Varyant:* **Yerçekimli (Gravity) Shisen-Sho** — taşlar silindikçe üsttekiler aşağı kayar (veya sağa/sola toplanır), bu da dinamik ve yüksek tekrar oynanabilirlik sağlar.
* **Hedef Odaklı Kısa Varyantlar (Microsoft Mahjong ve benzerlerinde popülerleşen formatlar):**
  * *Altın / Kilitli Taş Kurtarma:* Tüm tahtayı değil, derine gömülü belirli özel çiftleri serbest bırakıp eşleştirmek yeterlidir (hızlı günlük görevler için ideal).
  * *Sisli / Gizli Katman (Hidden Layer):* Alt katmanlardaki taşların yüzü üstü açılana kadar görünmez (ileri düzey oyuncular için opsiyonel meydan okuma).
  * *Süreli Kombo / Akış Modu (İsteğe Bağlı):* Ardışık hızlı eşleşmelerde çarpan artışı — yalnızca rekabetçi/hızlı oturum isteyenler için açılabilir, varsayılan olarak kapalıdır.

---

## 2. Algoritmalar ve Teknik Yaklaşımlar

### 2.1. Hesaplama Karmaşıklığı Temeli
Genelleştirilmiş Mahjong Solitaire'in çözülebilirliğine karar vermek teorik bilgisayar biliminde son derece zordur:
* **PSPACE-Tamlık:** *Anne Condon, Joan Feigenbaum, Carsten Lund ve Peter Shor*'un temellendirdiği literatürde, genelleştirilmiş Mahjong Solitaire karar problemi **PSPACE-tam** olarak sınıflandırılır.
* **NP-Tamlık (Kısıtlı / Tam Bilgili Varyantlar):** *Michiel de Bondt (2012)* ("*Solving Mahjong Solitaire boards with peeking*") ve *David Eppstein* ile *Hearn & Demaine*'in kısıt mantığı (*Constraint Logic*) çerçeveleri, tüm taş yüzlerinin görülebildiği (peeking) ve sınırlı yığın yüksekliklerine sahip varyantların dahi **NP-tam** olduğunu göstermiştir.

**Pratik Sonuç:** 144 taşı şablona rastgele serpip ardından ileri bir çözücüyle "çözülebilir mi?" diye denemek hem yavaş hem de verimsizdir; sıkı dizilimlerde rastgele tahtaların çok büyük bölümü başlangıçtan itibaren çözülemez çıkar. Bu yüzden endüstri standardı **ters inşa / soyma (reverse construction / peeling)** yöntemidir.

### 2.2. Çözülebilir Oyun Üretme (Solvable Board Generation)

#### Yöntem A: Soyma / Ters Atama (Forward Peeling with Backtracking) — *Önerilen Çekirdek*
KMahjongg ve GNOME Mahjongg gibi klasik açık kaynak motorların da ilham verdiği en güvenilir yöntemdir:
1. **Dolu ama Yüzsüz Şablon:** Hedef dizilimin tüm 144 koordinatını "dolu ama kimliksiz" olarak başlat.
2. **Serbest Yuvaları Bul:** Mevcut dolu şablonda Mahjong kuralına göre *serbest* olan tüm yuvaları listele.
3. **Çift Seçimi ve Atama:** Serbest yuvalardan **2 yuva** seç; 72 çiftlik karıştırılmış taş havuzundan sıradaki eşleşen çifti bu iki yuvaya ata (ör. iki adet "5 Bambu" veya iki farklı "Mevsim" taşı).
4. **Soyma (Peeling):** Bu iki yuvayı şablondan geçici olarak kaldır (sanki oyuncu onları eşleştirip silmiş gibi). Bu işlem alt/iç yuvaları yeni serbest yuvalar haline getirir.
5. **Tekrar ve Doğrulama:** Tüm 144 yuva soyulana kadar 2–4. adımları tekrarla.

**Kritik Tuzaklar ve Çözümleri:**
* **Topolojik Kilitlenme (Son 2 Taş Üst Üste Kalması):** Soyma sırasında rastgele yuva seçilirse, en sonda kalan 2 yuva birbirinin üstünde (aynı $(x, y)$, farklı $z$) veya tek bir serbest yuva bırakacak biçimde sıkışabilir.
  * *Çözüm 1 (Geri İzleme / Backtracking):* Serbest yuva sayısı 2'nin altına düştüğünde son $k$ çifti geri alıp alternatif yuva çifti dene.
  * *Çözüm 2 (Yükseklik/Tıkanıklık Önceliği):* Yuva seçerken üst katmanlardaki ($z$ büyük) ve altında çok taş tutan yuvalara hafif olasılıksal ağırlık ver. Bu, piramitlerin tepeden dengeli soyulmasını sağlar ve geri izleme sayısını dramatik biçimde azaltır.
* **Dörtlü Kilit (Quad-Lock) Kalitesi:** Aynı 4'lü gruptan iki çiftin birbirinin hemen üstüne düşmesini sınırlamak, oyuncunun erken aşamada haksız çıkmaza girmesini önler.
* **Deterministik Seed (Tohum):** Tüm rastgele seçimler taşınabilir bir PRNG (ör. `xoshiro256**` veya `SplitMix64`) ve sabit bir `seed` (tohum) ile yapılır. Böylece aynı `layoutId + seed` kombinasyonu Linux, Windows, Android ve iOS'ta milimetrik olarak birebir aynı tahtayı üretir.

#### Yöntem B: Alternatif Modlar İçin Çözülebilir Üretim
* **Shisen-Sho:** 2B ızgarada tüm taşlar doluyken dış kenardan içeri doğru soyma yapılır; her adımda aralarında $\le 2$ dönüşlü boş yol (Turn-Aware BFS) bulunan iki boş-erişimli yuva değil, *mevcut dolu tahtada $\le 2$ dönüşle bağlanabilen iki dolu yuva* seçilip çift atanarak kaldırılır; tıkanırsa geri izlenir.
* **Tile-Match (3'lü Tepsi):** 144/108 taşlık şablondan her adımda **3 adet üstü açık yuva** seçilip 3'lü grup atanarak soyulur. Daha akıcı bir zorluk eğrisi için, soyma tamamlandıktan sonra 7 yuvalık tepsi simülatörüyle oynanabilirlik doğrulanır.

### 2.3. Kilitlenme (Dead-End) ve Sessiz Çıkmaz (Unwinnable State) Tespiti
İki ayrı seviyede ele alınmalıdır:

1. **Anlık Kilitlenme (Immediate No-Moves) — $O(N)$, < 0.1 ms:**
   * Her hamleden sonra aktif taşlar taranır, serbest olanlar 36 eşleşme grubuna göre sayılır.
   * Hiçbir grupta $\ge 2$ serbest taş yoksa **anlık kilitlenme** ilan edilir.
   * *Optimizasyon:* Her taşın bağımlılık komşuları (`above`, `left`, `right` listeleri) oyun başında bir kez önceden hesaplanırsa, hamle sonrası sadece komşuların serbestlik bayrağı güncellenir ($O(1)$ amortize maliyet).
2. **Sessiz Çıkmaz / Çözülemez Durum Tespiti (Soft-Lock Detection):**
   * Tahtada hâlâ eşleşebilir çiftler vardır, ancak oyuncunun önceki bir tercihi yüzünden (ör. aynı gruptaki son iki taş üst üste kalmıştır) oyun artık **matematiksel olarak kazanılamaz** durumdadır.
   * *Hızlı Budama Kuralları:*
     * Aynı eşleşme grubunda kalan son 2 taş doğrudan dikey bağımlılık zincirindeyse (biri diğerinin üstündeyse) durum **anında çözülemezdir**.
     * Daha genel vakalar için arka planda (Flutter/Dart `Isolate` içinde) düğüm bütçeli (ör. 10.000 düğüm / 50 ms) hızlı bir DFS/backtracking çözücü çalışarak "bu tahta hâlâ kazanılabilir mi?" sorusunu yanıtlar.

### 2.4. İpucu (Hint) Algoritmaları
Üç kademeli, oyuncuya gerçekten değer katan bir ipucu mimarisi:

1. **Çözücü Destekli Akıllı İpucu (Solver-Backed Smart Hint):**
   * Basit oyunlar rastgele herhangi bir açık çifti parlatır; bu bazen oyuncuyu doğrudan çıkmaza sürükler.
   * Akıllı ipucu, mevcut durumdan itibaren **Zobrist hashing + Transposition Table** destekli hızlı bir DFS çözücü çalıştırır.
   * Yalnızca **tam çözüme ulaşan bir daldaki** ilk hamleyi önerir. Eğer birden fazla kazandıran hamle varsa, en fazla kilitli taşı serbest bırakanı seçer.
   * Mevcut durum çözülemez hale gelmişse dürüstçe bildirir: *"Mevcut konumda çözüme giden yol kalmadı — son çözülebilir noktaya (3 hamle geri) dönebilir veya karıştırabilirsiniz."*
2. **Sezgisel Yedek İpucu (Heuristic Fallback):**
   * Çözücü zaman bütçesini aşarsa (çok nadir, büyük tahtanın başlarında):
     * **Öncelik 1 (Garanti Güvenli Hamle):** Aynı 4'lünün 4 taşı da serbestse (veya kalan 2 taşı da serbestse), bunları eşleştirmek *asla* durumu çözülemez yapmaz (dominance rule).
     * **Öncelik 2:** Kaldırıldığında en çok yeni taşı serbest bırakan çift.
     * **Öncelik 3:** En yüksek $z$ katmanında bulunan veya en uzun yatay sıranın ucundaki çift.
3. **Shisen-Sho Yol Bulma (Turn-Aware BFS / 3-Segment Raycast):**
   * İki taş arası en fazla 2 adet $90^\circ$ dönüşlü yol: $(x, y, \text{yön}, \text{dönüşSayısı})$ durumlu BFS veya 0-dönüş (düz hat) / 1-dönüş (L köşesi) / 2-dönüş (Z-U ışın taraması) algoritması ile mikro-saniyeler içinde bulunur ve bağlantı çizgisi animasyonlu gösterilir.

### 2.5. Çözülebilir Karıştırma (Solvable Shuffle)
Kalan taşların yüzlerini rastgele karıştırmak sıkça oyuncuyu birkaç hamle sonra tekrar kilitleyen kötü bir deneyim yaratır.
* **Doğru Yaklaşım:** Tahtada o an kalan $M$ taşın **koordinatları** yeni bir mini-şablon olarak alınır. Kalan taşların mevcut eşleşme çiftleri havuza konur ve bu mini-şablon üzerinde **Yöntem A (Soyma + Geri İzleme)** yeniden çalıştırılır.
* **Ek Kalite Kısıtı:** Karıştırma sonrasında tahtada **en az 2–3 açık eşleşme** bulunması şart koşulur.
* **Performans:** $M \le 144$ olduğundan Dart `Isolate` içinde tipik olarak **2–10 ms** sürer; kullanıcı sıfır takılma hisseder.

### 2.6. Zorluk Derecelendirme (Difficulty Rating)
Aynı *Kaplumbağa* şablonu üzerinde hem çok rahat hem de aşırı zorlu tahtalar üretilebilir. Bu yüzden zorluk yalnızca dizilimin şekline değil, **üretilen tahtanın çözüm uzayına** göre ölçülmelidir:

| Metrik | Nasıl Ölçülür? | Oyuncu Deneyimine Etkisi |
| :--- | :--- | :--- |
| **Monte Carlo Kazanma Oranı** *(En Güçlü Metrik)* | Üretilen tahtada hızlı sezgisel/rastgele bir botla 100–200 simülasyon oynanır | >%75: **Rahat**, %45–75: **Dengeli**, %15–45: **Zorlu**, <%15: **Usta** |
| **Darboğaz Sayısı (Branching = 1)** | Çözüm yolunda yalnızca 1–2 geçerli hamle kalan adım sayısı | Oyuncunun sıkışma ve gerilim hissi |
| **Çözücü Geri İzleme Sayısı** | Referans DFS çözücünün çözüme ulaşana kadar yaptığı backtrack sayısı | İleri görüş (lookahead) ihtiyacı |
| **Katman/Dörtlü Gömülme Derinliği** | Aynı 4'lünün katmanlar arası dikey çakışma ve derinlik skoru | Erken yanlış seçim tuzağı riski |

> **Üretim Stratejisi:** Seçilen zorluk seviyesine göre (ör. "Rahat", "Klasik", "Zor", "Usta") arka planda aday seed'ler üretilip hızlı Monte Carlo + darboğaz filtresinden geçirilerek tam hedef zorluktaki tahta sunulur.

### 2.7. Bilinen Referans Kaynaklar
* **Condon, A., Feigenbaum, J., Lund, C., & Shor, P.** — Genelleştirilmiş Mahjong Solitaire ve etkileşimli ispat/PSPACE karmaşıklık çerçevesi.
* **de Bondt, M. (2012)** — *Solving Mahjong Solitaire boards with peeking* (arXiv / ResearchGate): Tam bilgili Mahjong Solitaire'in NP-tamlık ispatı, budama kuralları ve çözücü analizi.
* **Hearn, R. A., & Demaine, E. D. (2009)** — *Games, Puzzles, and Computation*: Kısıt mantığı (Constraint Logic) ile bulmaca karmaşıklığı analizi.
* **Açık Kaynak Referans Mimari Örnekleri (algoritma incelemesi için):** KDE **KMahjongg** (çözülebilir üretim & dizilim formatı), **GNOME Mahjongg** (temiz soyma üreticisi), **KShisen** (Shisen-Sho yerçekimli ve çözülebilir üretim), **PySolFC** (çeşitli solitaire varyant kuralları).

---

## 3. Bağlılık ve İlerleme (Retention & Progression)

Mahjong Solitaire, doğası gereği **yüksek tekrarlı, sakin ve alışkanlık temelli** bir türdür. Bu türde oyuncuyu uzun vadede tutmanın yolu, ona stresli görev listeleri dayatmak değil; **düşük sürtünmeli bir günlük ritüel** ve anlamlı görsel/kişisel ödüller sunmaktır.

### 3.1. Başlıca Bağlılık Mekanikleri

1. **Günlük Meydan Okuma ve Aylık Takvim:**
   * Her gün deterministik seed ile tüm dünyada aynı olan 1–2 seçkin bulmaca (ör. "Günün Rahat Tahtası" ve "Günün Usta Tahtası").
   * *Kritik İyileştirme:* NYT Games ve Microsoft Mahjong'un başarılı yönünü alıp stresini atmak — **geçmiş günleri sonradan oynayabilme** ve "kesintisiz seri kırma cezası" yerine **Aylık Huzur Hedefi** (ör. ay içinde herhangi 15 veya 20 günü tamamlayınca aylık koleksiyon rozeti).
2. **Haftalık Seed Turnuvaları (İsteğe Bağlı):**
   * Haftada bir kez aynı 3 tahtayı (aynı seed!) çözen gerçek oyuncuların isteğe bağlı katılımıyla süre, hamle verimliliği veya ipuçsuz bitirme kıyaslaması. *Sahte AI rakipler kesinlikle kullanılmaz.*
3. **Sezonluk Etkinlikler (Düşük Baskılı):**
   * İlkbahar, Yaz, Sonbahar, Kış temalı kısa ve dingin mini koleksiyonlar; kaçıran oyuncular için sezon bitince kalıcı arşive taşınan (FOMO yaratmayan) tasarımlar.
4. **Koleksiyonlar ve Kültürel Ansiklopedi:**
   * Tahtaları tamamladıkça açılan özgün illüstrasyon kartpostalları, taş sembollerinin kültürel anlamlarını anlatan kısa notlar (ör. "Dört Mevsim ve Dört Çiçek neyi simgeler?").
5. **Tema, Masa ve Taş Kaplaması Açma:**
   * Oynanış gücü satmayan (pay-to-win olmayan), tamamen estetik ve erişilebilirlik odaklı ödüller: yeni taş malzemeleri (ahşap, seramik, çini, minimalist yüksek kontrast), masa dokuları ve ambiyans sesleri.
6. **Başarımlar (Achievements):**
   * Sonsuz tekrar ("10.000 taş sil") yerine ustalık ve keşif odaklı başarımlar: *"İpuçsuz ve geri almasız ilk zafer"*, *"5 farklı dizilimi tamamla"*, *"Son 10 çifti 15 saniyede temizle"*, *"Kendi dizilimini tasarla"*.
7. **Kişisel İstatistikler:**
   * Oyuncuyu başkalarıyla değil **kendi geçmişiyle** yarıştıran dingin ekran: kazanma oranı, dizilim bazlı en iyi süre/en az geri alma, ortalama oyun süresi, favori dizilim, aylık oynama ritmi.
8. **Liderlik Tabloları:**
   * Varsayılan olarak kapalı/ikincil (opt-in). Yalnızca rekabet isteyen oyuncuların girdiği, şeffaf ve yalnızca gerçek oyuncu verisine dayalı tablolar.
9. **Hikâye / Dünya Haritası / Huzurlu Atölye:**
   * *Mahjong Journey* gibi uzun hikâye haritaları belirli bir kitleyi çekse de, doğrusal zorluk duvarları (paywall/booster duvarı) oyuncuyu yorar. Bunun yerine **doğrusal olmayan "Sessiz Bahçe / Zanaat Odası"** (oynadıkça masanın etrafındaki bitkileri, fincanı, lamba ışığını veya pencere manzarasını kişiselleştirme) çok daha az yorucu ve daha yüksek duygusal bağ kurar.

### 3.2. Oyuncuyu Yormadan Tutan vs. Yoran Mekanikler

| Kategori | Oyuncuyu Yormadan Tutan (Sağlıklı Bağlılık) | Oyuncuyu Yoran / Kaçıran (Churn Sebebi) |
| :--- | :--- | :--- |
| **Zaman Baskısı** | Varsayılan **süresiz Zen**; zamanlayıcı isteğe bağlı | Zorunlu geri sayım ve süre bitince kayıp |
| **Günlük Alışkanlık** | Esnek aylık hedef + kaçırılan günleri telafi etme | 1 gün kaçırınca seriyi yakıp para/reklam isteme |
| **İlerleme Yapısı** | Özgür dizilim/zorluk seçimi + isteğe bağlı hedefler | Tek doğrusal haritada yapay zorluk duvarına toslama |
| **Güçlendiriciler** | Ücretsiz sınırsız Geri Al, dürüst Akıllı İpucu ve Karıştırma | Kasıtlı kilitli tahtada reklam/para ile ipucu satışı |
| **Arayüz & Bildirim** | Sessiz, tek tuşla oyuna giriş, günde en fazla 1 isteğe bağlı hatırlatma | Açılışta üst üste 4–5 etkinlik/teklif pop-up'ı, kırmızı nokta yağmuru |
| **Sosyal / Rekabet** | Aynı seed ile arkadaş/aile paylaşımı, şeffaf opt-in tablo | Sahte yapay zekâ rakipler ve sahte "alkış" bildirimleri |
| **Ekonomi / Enerji** | Sınırsız oynama hakkı (can/enerji yok) | 5 can sınırı, oynayabilmek için bekleme veya reklam izleme |

---

## 4. Pazar Boşlukları ve Özgün Farklılaştırıcı Fikirler

### 4.1. Hedef Kitle Profili
* **Birincil Kitle (40–75+ yaş):** Günlük zihin egzersizi, stres atma ve odaklanma arar. Göz yorgunluğuna, küçük dokunma alanlarına, karmaşık menülere ve aldatıcı reklamlara karşı son derece hassastır. Ayrıca 30–50 yaş arası aile bireyleri, anne-babalarının telefonuna/tabletine **güvenle kurabilecekleri, reklamla dolandırılmayacakları** temiz bir oyun aramaktadır.
* **İkincil Büyüyen Kitle (20–40 yaş, Cozy & Masaüstü Oyuncuları):** İş aralarında veya akşamları dingin bulmaca oynayan, Linux/Windows masaüstü + telefon/tablet arasında geçiş yapan, estetik kaliteye, ses tasarımına ve adil/reklamsız bağımsız (indie) oyunlara ödeme yapmaya istekli kitle.

### 4.2. Mağaza Yorumları ve Reddit'te Dile Getirilen Karşılanmamış İstekler
Google Play, App Store ve Reddit (`r/iosgaming`, `r/AndroidGaming`, `r/mobilegameology` vb.) tartışmalarında öne çıkan en sert 6 pazar boşluğu:

1. **Agresif, Uzun ve Aldatıcı Reklamlar (#1 Şikâyet):**
   * Ücretsiz popüler Mahjong uygulamaları (başta Vita Mahjong ve klonları) bölüm aralarında kapatılması zor tam ekran reklamlar, güçlendirici için zorunlu video duvarları ve sosyal medyada tepki çeken *"yapay zekâ doktor / bunamayı-kalp krizini önler"* türü güven kırıcı kampanyalar nedeniyle yoğun eleştiri alıyor.
   * Aile bireyleri, yaşlı yakınlarının reklam çarpı işaretine basmaya çalışırken yanlışlıkla şüpheli mağaza/web sayfalarına yönlendirilmesinden şikâyetçi.
2. **Çevrimdışı Oynama Paradoksu:**
   * Oyuncular reklamlardan kurtulmak için Reddit'te birbirine "Uçak Modu'nda oyna" tavsiyesi veriyor; ancak yaşlı kullanıcılar bunu sürekli açıp kapatamıyor veya Wi-Fi kapatınca WhatsApp/arama bildirimlerini kaçırıyor. Ayrıca pek çok oyun internet yokken günlük bulmacaları veya ilerlemeyi kilitliyor.
3. **Gerçek Çapraz Platform (Masaüstü + Mobil) Boşluğu:**
   * Kaliteli reklamsız alternatiflerin çoğu ya yalnızca Apple ekosistemine kilitli (Apple Arcade'deki *Mahjong Titan+* veya iOS/Mac'e özel *Leon's Mahjong*), ya eski arayüzlü masaüstü yazılımları (KMahjongg vb.), ya da izleyici dolu web siteleri. **Linux + Windows + Android + iOS** dörtlüsünde aynı modern kaliteyle çalışan ve ilerlemeyi senkronize eden neredeyse hiçbir lider ürün yok.
4. **Sahte Rekabet ve Karanlık Tasarım Kalıpları (Dark Patterns):**
   * Oyuncular, bazı popüler uygulamalardaki liderlik tablolarının ve "seni destekleyen oyuncular" akışının gerçek insan değil simüle edilmiş botlar olduğunu fark edip kendilerini kandırılmış hissediyor.
5. **Erişilebilirlik ve Fiziksel Kullanım Zorlukları:**
   * 144 süslü taşın küçük telefon ekranına sıkıştırılması göz yorgunluğuna ve yanlış dokunmalara (misclick) yol açıyor.
   * Renk körlüğü için şekil/indeks yedekliliği, el titremesi toleransı, kilitli taşa basıldığında neden seçilmediğinin anlatılması ve klavye/fare ergonomisi çoğu oyunda ihmal ediliyor.
6. **Gürültülü, Şişkin Arayüz:**
   * Kullanıcı sadece 5 dakika huzurla taş eşleştirmek isterken, ana ekranda 6 farklı etkinlik ikonu, 3 para birimi, çarkıfelek ve sürekli açılan satın alma pencereleriyle boğuşuyor.

---

### 4.3. Özgün Farklılaştırıcı Fikirler (18 Somut Fikir)

Aşağıdaki fikirler, yukarıdaki pazar boşluklarını doğrudan kapatacak ve oyunu mevcut rakiplerden net biçimde ayıracak şekilde tasarlanmıştır:

1. **"Sade Mod" (Tek Tuşla Büyükler / Odak Arayüzü):**
   * Ayarlardan tek anahtarla açılan mod: tüm ikincil menüleri, istatistikleri, koleksiyonları ve ekstra modları gizler. Ekranda yalnızca dev **"Oyna"**, **"Günün Bulmacası"** ve **"Taş Boyutu"** düğmeleri kalır. Çocukların anne-babalarına gönül rahatlığıyla kurabileceği rakipsiz bir özellik.
2. **Etik, Reklam-Tuzaksız ve %100 Çevrimdışı-Öncelikli Mimari:**
   * Zorunlu tam ekran/bölüm arası reklam yok, aldatıcı sağlık iddiası yok, üçüncü parti reklam izleyicisi yok. Oyun tüm dizilimleri, çözücüyü ve 365+ günlük deterministik bulmaca takvimini tamamen çevrimdışı çalıştırır (Uçak Modu hilesine gerek kalmaz). Gelir modeli: şeffaf tek seferlik tam sürüm/destekçi paketi veya reklamsız isteğe bağlı kozmetik paketler.
3. **4 Platformda Gerçek Native Deneyim + Hamle-Düzeyinde Senkron (Linux, Windows, Android, iOS):**
   * Bilgisayarda (Linux/Windows) akşam yarım bıraktığın tahtaya yatmadan önce telefonda **tam aynı hamleden** devam etme. Hesap açmak istemeyen gizlilik odaklı kullanıcılar için ek olarak **QR kod / dosya ile yerel yedek ve tahta aktarımı**.
4. **Dinamik "Akıllı Kamera" (Otomatik Yakınlaşma) + Büyüteç Önizleme:**
   * Kenarlardaki taşlar temizlendikçe tahtanın kapsadığı alan daralır; kamera bunu algılayıp kalan taşları yumuşak bir animasyonla otomatik olarak ekrana dolduracak biçimde büyütür. Ayrıca mobilde parmağı basılı tutunca taşın büyütülmüş net önizlemesini gösteren kaymaz büyüteç.
5. **Eğitici "Neden Kilitli?" ve "Neden Bu İpucu?" Geri Bildirimi:**
   * Kilitli bir taşa tıklandığında sessizce reddetmek yerine, onu engelleyen üst veya sol-sağ taşları nazikçe vurgulayarak 1 saniyelik kısa bir görsel neden gösterir (*"İki yanı kapalı"* / *"Üstünde taş var"*). Akıllı ipucu ise önerdiği çiftin **altından hangi taşları açacağını** ince bir parıltıyla anlatır.
6. **Dürüst "Sessiz Çıkmaz Koruması" ve "Son Çözülebilir Ana Dön" Tuşu:**
   * Her tahta matematiksel olarak çözülebilir üretilir. İsteğe bağlı "Koruyucu Mod" açıkken oyuncu tahtayı çözülemez hale getiren bir hamle yaptığında anında yumuşak bir uyarı alır; dilediğinde tek tıkla **"Son Çözülebilir Ana Dön"** diyerek (reklam izlemeden, ceza almadan) oyuna devam eder.
7. **Süper-Okunaklı Vektörel Sanat + Özgün Kültürel Taş Setleri:**
   * Piksel bozulması yaşamayan (4K monitörde de küçük telefonda da jilet gibi keskin) vektörel/yüksek-çözünürlüklü özgün setler: *Klasik Modern*, *Süper Büyük-Kontrast (Large-Print)*, *Anadolu Çini / İznik Esintili*, *Botanik Suluboya*, *İskandinav Ahşap Oyma*.
8. **Kapsayıcı Erişilebilirlik Paketi (Renk Körlüğü + Köşe İndeksi + Serbestlik Kaydırıcısı):**
   * Protanopi, Deuteranopi ve Tritanopi için test edilmiş renk+şekil yedekli paletler; her taşın sol üst köşesinde açık/kapalı yapılabilen net sayı/harf indeksi (ör. `B5`, `Ç3`, `D`); kilitli taşların karartma oranını oyuncunun kendi gözüne göre ayarlayabildiği **Serbest Taş Vurgu Kaydırıcısı (%0–%100)**.
9. **El Titremesi ve Yanlış Dokunma (Misclick) Koruması:**
   * İnce motor hassasiyeti olan oyuncular için ayarlanabilir dokunma gecikmesi/toleransı, yanlışlıkla çift basmayı engelleyen debouncing, kilitli taşları dokunmaya duyarsızlaştırma ve sınırsız-ücretsiz Geri Al / İleri Al.
10. **6 Haneli Tahta Kodu (Seed) ile "Aile / Arkadaş Masası":**
    * Her tahtanın paylaşılabilir kısa bir kodu vardır (ör. `KALE-7492`). Hesap, sunucu veya arkadaş listesi gerekmeden bu kodu eşinize, annenize veya arkadaşınıza mesajla atıp **birebir aynı tahtayı** çözerek süre ve hamle karşılaştırabilirsiniz.
11. **Gerçekçi ASMR Akustik ve Dokunsal (Haptic) Taş Fiziği:**
    * Tek tip mekanik bip sesi yerine; gerçek taş tıklaması, ahşap/keçe masaya sürtünme ve eşleşme tınısının hafif perde/hız varyasyonlu katmanlı ses tasarımı. İsteğe bağlı hafif ambiyans katmanları (yağmur, şömine, sakin bahçe) ve mobilde hassas dokunsal titreşim.
12. **Otomatik Bitiş (Auto-Complete) Şelalesi:**
    * Tahtanın son aşamasında kalan tüm taşlar kilitlenmeden doğrudan çözülebilir hale geldiğinde (artık stratejik karar kalmadığında), "Otomatik Tamamla" düğmesi belirir; tek tıkla kalan çiftler tatmin edici bir şelale animasyonu ve ritmik taş sesleriyle temizlenir.
13. **Üç Kardeş Mod Tek Çatı Altında (Klasik + Shisen-Sho + 3'lü Tepsi):**
    * Oyuncu aynı sakin estetik, aynı erişilebilirlik ayarları ve aynı özgün taş setleriyle dilediğinde Klasik 3B Solitaire'den **Shisen-Sho (Connect)** veya **3'lü Tepsi (Tile-Match)** moduna geçebilir — başka reklamlı uygulama indirme ihtiyacını ortadan kaldırır.
14. **Birinci Sınıf Masaüstü (Linux & Windows) Ergonomisi:**
    * Mobil uygulamanın büyütülmüş kopyası değil; fare ile üzerine gelince (hover) taşın hafifçe yükselip gölge değiştirmesi, sağ tıkla anında Geri Al, tam klavye kısayolları (`Z` geri al, `H` ipucu, `S` karıştır, `Space` duraklat, `F` tam ekran), duyarlı pencere düzeni ve boşta sıfır CPU tüketen olay-güdümlü (event-driven) çizim.
15. **Suçluluk Duygusu Olmayan Esnek Günlük Takvim:**
    * "Serin kırıldı!" baskısı yerine aylık esnek hedef (ör. 15 gün = Bronz, 22 gün = Gümüş, tüm ay = Altın) ve kaçırılan günleri istenen zamanda reklamsız tamamlama özgürlüğü.
16. **Yerleşik 3B Dizilim Editörü ve Topluluk Paylaşımı:**
    * Masaüstünde ve tablette oyuncuların katman katman kendi dizilimlerini çizip anında dahili çözülebilirlik testiyle doğrulayabildiği ve tek bir kısa metin/JSON koduyla paylaşabildiği yaratıcı atölye.
17. **Hamle Tekrarı (Replay) ve "Nerede Tıkandım?" Analizi:**
    * Tamamlanan veya kilitlenen bir oyunun hızlandırılmış tekrarını izleyebilme ve ilk çözülemez kırılma anını görme — strateji seven ve genç oyuncular için güçlü bir ustalık aracı.
18. **Baskısız "Huzurlu Masa / Bahçe" Görsel Kişiselleştirmesi:**
    * Doğrusal hikâye duvarları yerine, oynadıkça açılan zarif masaüstü detayları (farklı masa örtüleri, çay fincanı, bonsai/çiçek köşesi, gün ışığı/gece lambası tonları) ile kişisel bir sığınak hissi.

---

## 5. Önerilen Özellik Kapsamı (Aşamalı Yol Haritası)

Flutter ile tek kod tabanından 4 platforma (Linux, Windows, Android, iOS) çıkarken, ilk sürümde **kusursuz çekirdek deneyim** hedeflenmeli; mod çeşitliliği ve senkronizasyon kontrollü aşamalarla eklenmelidir.

### 5.1. MVP — v1.0 ("Kusursuz ve Güvenilir Çekirdek")
*Amaç: İlk günden Vita Mahjong ve benzerlerinden belirgin biçimde daha temiz, daha okunaklı, daha akıcı, tamamen çevrimdışı çalışabilen ve 4 platformda native hissettiren amiral gemisi çekirdek.*

* **Oynanış & Kurallar:**
  * Tam klasik Mahjong Solitaire (144 taş) + hızlı/büyük-taşlı alt setler (72 ve 108 taş).
  * 25–30 özenle dengelenmiş özgün ve klasik dizilim (Kaplumbağa, Kale, Arena, Köprü, Örümcek + portre mobil dostu kompakt dizilimler).
  * Varsayılan **Zen (süresiz)** deneyim + isteğe bağlı zamanlayıcı.
* **Algoritma Motoru (Dart + Isolate):**
  * Soyma + geri izleme tabanlı **%100 garantili çözülebilir üretim** ve deterministik `seed` sistemi.
  * Anlık kilitlenme tespiti ($O(1)$ komşu güncellemeli).
  * **Çözülebilir Karıştırma (Solvable Shuffle)** — her zaman çözülebilir ve en az 2 açık hamleli.
  * **Akıllı İpucu** (çözücü destekli + sezgisel yedek).
  * Sınırsız ücretsiz **Geri Al / İleri Al** ve **Otomatik Bitiş (Auto-Complete)**.
* **Erişilebilirlik & UX:**
  * **"Sade Mod"** (tek tuşla büyükler/odak arayüzü).
  * **Akıllı Kamera** (kalan taşlara otomatik yakınlaşma) + manuel yakınlaştırma/kaydırma + basılı tutma büyüteci.
  * Renk körlüğü dostu paletler, köşe indeksi aç/kapa, serbest taş karartma kaydırıcısı, el titremesi/yanlış dokunma koruması.
  * Eğitici *"Neden kilitli?"* görsel geri bildirimi.
* **Görsel & Ses:**
  * 3–4 özgün vektörel taş seti (Klasik Modern, Süper Büyük-Kontrast, Anadolu Çini, Minimalist Ahşap) + 3 dingin masa teması + koyu/gece modu.
  * Katmanlı doğal taş sesleri + mobilde ince haptic geri bildirim.
* **Bağlılık & Platform:**
  * Tamamen çevrimdışı çalışan **Günlük Bulmaca Takvimi** (gömülü deterministik seed, geçmiş günleri tamamlama, aylık esnek hedef).
  * Temel kişisel istatistikler (yerel kayıt).
  * Linux, Windows, Android ve iOS için tam uyumlu arayüz (masaüstünde hover, sağ tık geri al, klavye kısayolları; mobilde portre+yatay destek).
  * Sıfır agresif reklam, sıfır izleyici, yerel JSON yedek dışa/içe aktarma.

### 5.2. v1.x ("Derinlik, İkinci Mod ve Çapraz Senkron")
*Amaç: Masaüstü–mobil geçişini pürüzsüzleştirmek, stratejik derinliği artırmak ve uzun vadeli bağlılığı güçlendirmek.*

* **Çapraz Platform Senkronizasyon (İsteğe Bağlı):**
  * 4 platform arasında **hamle-düzeyinde kaldığın yerden devam**, istatistik, günlük takvim ve açılan kozmetiklerin senkronu.
  * Hesapsız kullanıcılar için QR kod ile cihazlar arası hızlı tahta/yedek aktarımı.
* **6 Haneli Tahta Kodu (Seed) Paylaşımı:** "Aile / Arkadaş Masası" — aynı tahtayı kodla paylaşıp süre/hamle kıyaslama.
* **İkinci Oyun Modu — Shisen-Sho (Connect):** Klasik ve Yerçekimli (Gravity) alt seçenekleriyle, 2-dönüşlü animasyonlu bağlantı çizgisi.
* **Sessiz Çıkmaz Koruması:** Arka planda çözücü ile *"Son Çözülebilir Ana Dön"* ve eğitici ipucu neden açıklamaları.
* **Zorluk Derecelendirme Etiketleri:** Monte Carlo simülasyonu destekli 4 net zorluk kademesi (*Rahat / Dengeli / Zorlu / Usta*).
* **İlerleme ve Koleksiyon:**
  * 60+ dizilim, yeni kültürel taş setleri, ambiyans ses katmanları (yağmur, şömine, bahçe).
  * Ustalık odaklı başarımlar ve kültürel taş ansiklopedisi/kartpostal koleksiyonu.
  * **Hamle Tekrarı (Replay)** ve kırılma anı incelemesi.

### 5.3. İleri Sürüm — v2.0+ ("Ekosistem ve Yaratıcılık")
*Amaç: Oyunu türün kalıcı, topluluk destekli ve çok modlu standart referansına dönüştürmek.*

* **Üçüncü Oyun Modu — Tile-Match (3'lü Tepsi):** 7 yuvalı modern tepsi modu (tamamen çözülebilir üretim ve reklamsız deneyimle).
* **Yerleşik 3B Dizilim Editörü:** Oyuncuların kendi dizilimlerini tasarlayıp otomatik çözülebilirlik testiyle doğrulayıp kod/dosya olarak paylaşabilmesi; küratörlü topluluk dizilim paketleri.
* **Şeffaf ve Bot'suz Haftalık Seed Turnuvaları:** Tamamen isteğe bağlı (opt-in), aynı seed üzerinde adil ve gerçek oyunculu haftalık sıralama.
* **"Huzurlu Masa / Bahçe" Kişiselleştirme Metası:** Oynadıkça açılan baskısız görsel masa/ortam öğeleri.
* **İleri Erişilebilirlik:** Tam ekran okuyucu (TalkBack, VoiceOver, Linux Orca / Windows NVDA) ve yalnızca klavye/switch ile 3B tahtada gezinme desteği.
* **Hedefli Mini Varyantlar:** Altın Taş Kurtarma ve Sisli Katman (Hidden Layer) meydan okuma modları.
