# Mahjong Solitaire Rakip Oyunlar Araştırma Raporu

> **Amaç:** Flutter ile **Linux, Windows, Android ve iOS** platformlarında çalışacak, rakiplerinden üstün, yüksek erişilebilirlikli ve zengin animasyonlu bir Mahjong Solitaire oyunu tasarlamak için pazardaki lider rakiplerin, türevlerin ve masaüstü/bağımsız alternatiflerin derinlemesine analizi.
>
> **Kaynaklar:** App Store & Google Play mağaza sayfaları ve kullanıcı yorumları, Reddit topluluk tartışmaları (`r/iosgaming`, `r/AndroidGaming`, `r/mobilegameology`, `r/gamedev`, `r/zenmatch`), Microsoft/Xbox destek forumları, YouTube oynanış incelemeleri ve açık kaynak masaüstü dokümantasyonları.

---

## İçindekiler

1. [Vita Mahjong (Vita Studio) — Ana Referans](#1-vita-mahjong-vita-studio--ana-referans)
2. [Mahjong Titan (Kristanix Games)](#2-mahjong-titan-kristanix-games)
3. [Mahjong Epic (Kristanix Games)](#3-mahjong-epic-kristanix-games)
4. [Microsoft Mahjong (Microsoft Casual Games)](#4-microsoft-mahjong-microsoft-casual-games)
5. [Mahjongg Dimensions (Arkadium — 3D)](#5-mahjongg-dimensions-arkadium--3d)
6. [Mahjong Journey (G5 Entertainment)](#6-mahjong-journey-g5-entertainment)
7. [Mahjong Club (GamoVation)](#7-mahjong-club-gamovation)
8. [Tile Match Türevleri: Zen Match, Triple Tile / Tile Master, Tile Connect](#8-tile-match-türevleri-zen-match-triple-tile--tile-master-tile-connect)
9. [Öne Çıkan Diğer Popüler Oyunlar](#9-öne-çıkan-diğer-popüler-oyunlar)
   - [9.1. Mahjong Solitaire (MobilityWare)](#91-mahjong-solitaire-mobilityware)
   - [9.2. Mahjong Treasure Quest (Vizor Apps)](#92-mahjong-treasure-quest-vizor-apps)
   - [9.3. Mahjong City Tours (Jam City)](#93-mahjong-city-tours-jam-city)
   - [9.4. Masaüstü & Bağımsız Referanslar (KMahjongg, GNOME Mahjongg, Leon's Mahjong)](#94-masaüstü--bağımsız-referanslar-kmahjongg-gnome-mahjongg-leons-mahjong)
10. [Kapsamlı Karşılaştırma Tablosu](#10-kapsamlı-karşılaştırma-tablosu)
11. [Bizim Oyunun Bunları Yenmek İçin Yapması Gerekenler](#11-bizim-oyunun-bunları-yenmek-için-yapması-gerekenler)

---

## 1. Vita Mahjong (Vita Studio) — Ana Referans

Vita Studio'nun (Vita Solitaire, Vita Sudoku, Vita Word Search) amiral gemisi olan **Vita Mahjong**, özellikle 55+ yaş grubunu ve göz yormayan, stressiz bulmaca arayan oyuncuları hedefleyerek aylık milyonlarca indirmeye ulaşan pazar lideri konumundadır.

* **Temel Oynanış ve Varyantlar:** Klasik 2'li eşleştirme Mahjong Solitaire (en az bir yanı açık ve üstü boş taşlar). Zaman baskısı olmadan oynanabilen "Zen" akışı temeldir; ardışık hızlı eşleştirmelerle tetiklenen **Super Combo** çarpanı mevcuttur. Klasik modun yanında hafıza ve odaklanma odaklı **Active Mind** (kısa süre gösterilen taşları hatırlama / özel hafıza eşleştirme) seviyeleri sunar.
* **Layout Sayısı ve Çeşitliliği:** Yüzlerce geleneksel (kaplumbağa/piramit) ve modern yaratıcı tahta dizilimi. Erken bölümler büyük ve seyrek dizilimlerle başlatılır, ilerledikçe çok katmanlı yapılar derinleşir.
* **İlerleme Sistemi:** Doğrusal seviye merdiveni, yolculuk/tema bölümleri, kupa koleksiyonları, açılabilir profil çerçeveleri ve avatarlar. Hikâye anlatımı yoktur; ilerleme hissi seviye sayısı, kupa ve sezonluk koleksiyonlarla verilir.
* **Günlük Görev / Etkinlikler:** Her gün yenilenen **Günlük Mücadele** (aylık kupa/rozet biriktirme) ve dönemsel temalı iş birlikleri (ör. *DreamWorks Kung Fu Panda* temalı taş setleri, özel tahtalar ve avatarlar).
* **İpucu / Karıştır / Geri Al Mekanikleri:** Ücretsiz olarak erişilebilen **İpucu (Hint)**, **Sınırsız Geri Al (Undo)** ve **Karıştır (Shuffle)** araçları bulunur. Ayrıca oynanabilir (açık) taşları vurgulama ayarı mevcuttur. İleri seviyelerde ekstra hak veya takviye için ödüllü video reklam sunulur.
* **Görsel Stil ve Animasyonlar:** Sıcak, yalın, ferah ve dağınıklıktan uzak arayüz. Eşleşen taşlar yumuşak bir "pop" / parıltı ve hafif parçacık efektiyle kaybolur; kamera kaydırma ve yakınlaştırma yumuşaktır. Aşırı parlayan/yüksek hızlı efektlerden bilinçli olarak kaçınılır.
* **Ses / Müzik:** Kısık, yatıştırıcı akustik arka plan müziği; dokunma ve eşleştirme anlarında sert olmayan, yumuşak tık/çan sesleri. Podcast veya televizyon eşliğinde oynanabilecek kadar arka planda kalır.
* **Erişilebilirlik (Ana Güçlü Yönü):**
  * Standart rakiplerden belirgin biçimde **büyük taşlar (oversized tiles)** ve büyük puntolu, yüksek kontrastlı tipografi.
  * Telefon ve tablet (dikey/yatay) ekranlara temiz ölçeklenme.
  * Oynanabilir taşları vurgulama ve geleneksel Çin karakterleri yerine **Amerikan iskambil/sembol tarzı** alternatif taş görünümü seçebilme.
  * *Eksik yönü:* Gerçek bir renk körlüğü (Deuteranopia/Protanopia/Tritanopia) ön ayarı veya taş boyutu ince ayar kaydırıcısı sınırlıdır.
* **Çözülebilirlik Garantisi:** Başlangıç ve orta seviyelerde rahat çözülebilir akış ve karıştırma desteği vardır. Ancak ileri seviyelerde Reddit'te oyuncular, gömülü taş yığınları yüzünden oyunun stratejiden çıkıp şansa/karıştırmaya bağımlı hale geldiğini belirtmektedir.
* **Para Kazanma:** Hibrit F2P. Seviyeler arası zorunlu geçiş (interstitial) reklamları + takviye için ödüllü reklamlar. Yaklaşık **5–6 USD tek seferlik "Reklamları Kaldır"** paketi mevcuttur (bu paket zorunlu geçiş reklamlarını kaldırır ancak isteğe bağlı ödüllü reklam butonları kalır).
* **Kullanıcıların EN ÇOK Övdüğü Şeyler:**
  * *"Büyük taşlar sayesinde gözlüğümü takmadan bile rahatça oynayabiliyorum."* (App Store / Google Play — yaşlı kullanıcılar ve onların yakınları)
  * Süre baskısı olmaması, sınırsız geri al ve sakinleştirici atmosfer.
  * Çevrimdışı (offline) oynanabilmesi.
* **Kullanıcıların EN ÇOK Şikâyet Ettiği Şeyler:**
  * **Agresif ve yaşlıları tuzağa düşüren reklamlar (1 numaralı şikâyet):** İlerledikçe artan reklam sıklığı, kapatması zor etkileşimli "demo" reklamlar. Reddit'te yaşlı akrabalarının tabletine (ör. Amazon Fire) Vita Mahjong kuran kullanıcılar, reklam ağlarının sahte indirme/zararlı yönlendirme döngülerine soktuğunu raporluyor.
  * **Gizlilik / veri toplama eleştirileri:** Reddit `r/iosgaming` ve `r/AndroidGaming` başlıklarında uygulamanın gereksiz cihaz/finansal/kişi verisi izinleri istemesi sıkça eleştiriliyor.
  * **Güncelleme sonrası denge bozulmaları:** `r/mobilegameology` yorumlarında ileri seviyelerin mantık bulmacasından çıkıp "şans oyununa" dönmesi ve güncellemelerin temel mekaniği/ödülleri bozması şikâyet ediliyor.

---

## 2. Mahjong Titan (Kristanix Games)

Kristanix Games'in dikey (portrait) telefon kullanımına odaklanan, sade ve dev içerikli klasiğidir. App Store ve Google Play'de 4.7–4.9 puan bandında tutunmayı başaran en istikrarlı oyunlardan biridir.

* **Temel Oynanış ve Varyantlar:** Saf klasik Mahjong Solitaire (144 taş, ikili eşleştirme). Süre baskısını dayatmaz; hız ve hamle verimliliğine göre 3 yıldız değerlendirmesi sunar.
* **Layout Sayısı ve Çeşitliliği:** **3.000'den fazla** ücretsiz ve ek paketli tahta dizilimi. Düzenli olarak yeni tahtalar eklenir.
* **İlerleme Sistemi:** Harita veya hikâye yoktur; kategori/paket bazlı tahta listesi ve her tahta için 3 yıldız toplama sistemi vardır.
* **Günlük Görev / Etkinlikler:** Her gün bir yeni **Günlük Bulmaca (Daily Puzzle)** yayınlanır. Büyük çaplı canlı etkinlik (LiveOps) yoktur.
* **İpucu / Karıştır / Geri Al Mekanikleri:** Temel İpucu, Geri Al ve Karıştır seçenekleri sunulur; oyun içi para/can duvarı arkasında kilitli değildir.
* **Görsel Stil ve Animasyonlar:** Keskin **1080p HD** grafikler, 8 adet büyük ve net taş seti, 8 arka plan (ahşap/doku/sade gradyan). Animasyonlar çok minimal ve seri (hızlı temizlenme odaklı); görsel şölen yerine işlevsellik ve tepkisellik ön plandadır.
* **Ses / Müzik:** Geleneksel sakin arka plan döngüsü ve belirgin, keskin "tık/çıt" (plastik/kemik taş) tıklama efektleri.
* **Erişilebilirlik:** **Dikey (portrait) ekranda** tek elle oynanabilecek kadar okunaklı büyük taş setleri, yüksek kontrastlı sade arka planlar, çevrimdışı çalışma. Özel renk körlüğü filtresi veya dinamik büyütme/yakınlaştırma kısıtlıdır.
* **Çözülebilirlik Garantisi:** **Güçlü yönü.** Kristanix, tüm bulmacaların matematiksel olarak en az bir çözüm yoluna sahip olacak şekilde üretildiğini açıkça vurgular.
* **Para Kazanma:** Ücretsiz + bölüm sonu/menü geçiş reklamları (oyun sırasında ekrana girmemeye özen gösterir). Ek tahta paketleri ve reklam kaldırma için tek seferlik IAP mevcuttur. Ayrıca **Google Play Pass** kapsamındadır.
* **Kullanıcıların EN ÇOK Övdüğü Şeyler:**
  * *"Can/enerji yok, ödeme duvarı yok, uçakta internetsiz 3.000 tahta oynayabiliyorum."*
  * Temiz arayüz, yüksek okunaklılık ve Google Play Pass ile tamamen reklamsız oynanabilmesi.
* **Kullanıcıların EN ÇOK Şikâyet Ettiği Şeyler:**
  * Son yıllarda özellikle bir tahtada 3 yıldız alınamadığında veya yeniden denerken video reklamların sıklaşması.
  * Klasik Mahjong tutkunlarının bazı geleneksel/tarihi dizilimlerin eksikliğini eleştirmesi.
  * Animasyon ve ilerleme hissinin modern rakiplere göre fazla "kuru/düz" kalması.

---

## 3. Mahjong Epic (Kristanix Games)

Mahjong Titan ile aynı motoru, sanat dilini ve içerik havuzunu paylaşan kardeş oyundur; temel farkı **yatay (landscape) ekran ve tablet/geniş ekran** ergonomisi için tasarlanmış olmasıdır.

* **Temel Oynanış ve Varyantlar:** Saf klasik Mahjong Solitaire; Titan ile aynı kurallar ve 3 yıldız sistemi.
* **Layout Sayısı ve Çeşitliliği:** 1.600–3.000+ tahta kütüphanesi (platform ve paketlere göre). Geniş yatay tahtalar bu sürümde çok daha ferah görünür.
* **İlerleme Sistemi:** Paket/zorluk seçimi ve yıldız tamamlama; hikâye veya meta-oyun yok.
* **Günlük Görev / Etkinlikler:** Günlük yeni bulmaca.
* **İpucu / Karıştır / Geri Al Mekanikleri:** Standart İpucu, Geri Al, Karıştır.
* **Görsel Stil ve Animasyonlar:** 1080p HD, 8+ taş seti ve 20+ manzara/doku arka planı. Animasyonlar hızlı ama sadedir; efekt zenginliği düşüktür.
* **Ses / Müzik:** Titan ile benzer; net taş çarpışma sesi ve dingin fon müziği.
* **Erişilebilirlik:** Yatay modda daha geniş taş alanı sunduğu için tablet ve masaüstüne yakın ekranlarda çok rahattır; ancak telefonu dik tutmayı seven oyuncular için kullanışsızdır (Titan ve Epic'in iki ayrı uygulama olması başlı başına bir kullanıcı bölünmesidir).
* **Çözülebilirlik Garantisi:** Tersine üretim (reverse-deal) ile **çözülebilirlik garantili** tahtalar.
* **Para Kazanma:** Ücretsiz (reklam destekli), tek seferlik reklamsız/paket IAP'leri ve **Google Play Pass** desteği.
* **Kullanıcıların EN ÇOK Övdüğü Şeyler:**
  * Reddit'te (`r/AndroidGaming`) sıkça *"reklamsız sürümü veya Play Pass ile piyasadaki en dürüst, en kapsamlı Mahjong"* olarak önerilmesi.
  * Çevrimdışı çalışma ve binlerce tahta.
* **Kullanıcıların EN ÇOK Şikâyet Ettiği Şeyler:**
  * Dikey (portrait) mod desteği olmaması nedeniyle telefondan tek elle oynanamaması.
  * Ücretsiz sürümde reklamların zamanla artması ve görsel/animasyon tasarımının 2010'lar hissiyatında kalması.

---

## 4. Microsoft Mahjong (Microsoft Casual Games)

Windows kullanıcılarının doğal olarak tanıdığı, Xbox ekosistemiyle bütünleşik ve görsel/işitsel cilası en yüksek klasik Mahjong oyunlarından biridir (Windows, Android, iOS; Linux'ta resmi olarak yok).

* **Temel Oynanış ve Varyantlar:** Klasik modda 4 zorluk seviyesi (Kolay–Uzman). En büyük farkı, standart eşleştirmenin yanına eklediği **5 özel oyun varyantıdır:**
  1. *Classic* (tahtayı temizle)
  2. *Golden Tiles* (gizli altın çiftleri açığa çıkarıp eşleştir)
  3. *Lightning Tiles* (geri sayımlı şimşek taşlarını süre bitmeden eşleştir)
  4. *Score Attack* (süre içinde çarpan zincirleriyle hedef puana ulaş)
  5. *Match Attack* (süreye karşı hedef sayıda eşleştirme yap)
* **Layout Sayısı ve Çeşitliliği:** Klasik kaplumbağa ve temalı şekillerden oluşan geniş, düzenli güncellenen tahta koleksiyonu. Mobil sürümde favori tahtaları yer imine ekleme özelliği vardır.
* **İlerleme Sistemi:** Xbox başarımları (Achievements), seviye/XP sistemi, küresel liderlik tabloları, aylık bronz/gümüş/altın/elmas rozetleri ve açılabilir tema/taş setleri.
* **Günlük Görev / Etkinlikler:** Her gün **5 farklı Günlük Mücadele** (yukarıdaki özel modların karması). Aylık takvim tamamlama döngüsü son derece güçlü bir elde tutma (retention) motorudur.
* **İpucu / Karıştır / Geri Al Mekanikleri:** Güçlü geri al, karıştır ve ipucu butonları. Uzman başarımları, İpucu/Karıştır/Geri Al kullanmadan bitirmeyi ödüllendirir. Premium abonelere oyun başına ekstra karıştırma hakkı verilir.
* **Görsel Stil ve Animasyonlar:** **Sınıfının en iyilerinden.** Doğa ve huzur temalı (bambu ormanı, kiraz çiçekleri, su bahçesi) yüksek çözünürlüklü 3D derinlikli ortamlar; taşlar eşleştiğinde zarif parçacık/solma efektleri, yumuşak ışık geçişleri ve pürüzsüz arayüz animasyonları.
* **Ses / Müzik:** Doğa sesleriyle harmanlanmış meditatif enstrümantal müzik; gerçek seramik/fildişi taşların birbirine değmesini andıran, sert olmayan, tok ve tatmin edici "clack" sesleri.
* **Erişilebilirlik:** Geleneksel Çin karakterlerinin yanı sıra temiz ve yüksek kontrastlı modern/Riichi esintili taş setleri, net seçili taş vurgusu. Ancak telefon ekranlarında taşlar Vita Mahjong kadar büyük değildir ve kapsamlı renk körlüğü profili eksiktir.
* **Çözülebilirlik Garantisi:** Tersine üretimle başlangıçta en az bir çözüm yolu garanti edilir; ancak yanlış sırayla taş kaldırıldığında tahta kilitlenebilir (bu durumda karıştırma veya geri alma gerekir).
* **Para Kazanma:** Ücretsiz sürümde banner ve video reklamlar. Reklamsız deneyim için **Microsoft Casual Games Premium aboneliği** (aylık/yıllık; tek seferlik satın alma yok). Premium: reklamsız oyun, 2x coin/XP, geçmiş günlük takvimlere erişim ve ekstra karıştırma verir.
* **Kullanıcıların EN ÇOK Övdüğü Şeyler:**
  * *"Ses tasarımı, doğa temaları ve taş tıklama hissi piyasadaki en kaliteli Mahjong."*
  * Her gün gelen 5 çeşitli günlük görev (özellikle Golden Tiles ve Lightning Tiles monotonluğu kırıyor).
  * Xbox bulut kaydı ve başarımlar.
* **Kullanıcıların EN ÇOK Şikâyet Ettiği Şeyler:**
  * **Platformlar arası abonelik uyumsuzluğu:** Windows'ta alınan Premium aboneliğin Android/iOS'ta geçmemesi (ve tam tersi) kullanıcıları çok öfkelendiriyor.
  * **Premium olmasına rağmen reklam görünmesi:** Microsoft Store / Xbox hesap senkronizasyon hataları yüzünden para ödeyen kullanıcıların tekrar reklam görmesi ve oturum sıfırlamak zorunda kalması.
  * **Tek seferlik satın alma olmaması:** Sadece basit bir Mahjong için sürekli aylık abonelik ödenmesinin istenmesi.
  * Linux desteğinin bulunmaması.

---

## 5. Mahjongg Dimensions (Arkadium — 3D)

Arkadium tarafından geliştirilen, geleneksel 2B yığın yerine **döndürülebilir 3B küp/piramit** yapısıyla türü yenileyen ve özellikle web/AARP/Washington Post kitlesinde kültleşmiş 3D Mahjong lideridir.

* **Temel Oynanış ve Varyantlar:** 3B blok/küp üzerinde en az iki bitişik yüzü açık (sağı/solu kilitli olmayan) özdeş küp taşları eşleştirme. Oyuncu küpü parmak kaydırma, ekran okları veya klavye ok tuşlarıyla döndürerek görünmeyen yüzleri tarar.
  * **Süre ve Hız Odaklı:** Standart modda geri sayım sayacı vardır (ör. 350 saniye).
  * **Speed Match Combo:** 3 saniye içinde arka arkaya yapılan eşleştirmeler 2x puan verir.
  * **Multi Match Bonusu:** Aynı sembol/desen grubundan art arda eşleştirme 5x'e kadar çarpan sağlar.
* **Layout Sayısı ve Çeşitliliği:** Küp, piramit, kule ve katmanlı geometrik 3B formlar. Düz Mahjong kadar binlerce desen yoktur; çeşitlilik boyut ve küp geometrisinden gelir.
* **İlerleme Sistemi:** Bölüm geçtikçe büyüyen küpler, yüksek skor kovalamaca ve liderlik tabloları. Hikâye veya harita yoktur.
* **Günlük Görev / Etkinlikler:** Web ve uygulama tarafında günlük yüksek skor/etkinlik döngüleri (Arkadium portalı içi turnuvalar).
* **İpucu / Karıştır / Geri Al Mekanikleri:** Bölüm başına genellikle 1 ücretsiz **Karıştır (Shuffle)** hakkı; geri alma mantığı hız odaklı yapıda geri plandadır.
* **Görsel Stil ve Animasyonlar:** Temiz, parlak 3B küp render'ı; akıcı 90 derece dönüş animasyonları ve çarpan bildirimleri. Masaüstü klavye/fare ile döndürme oldukça tatmin edicidir.
* **Ses / Müzik:** Hızlı ve enerjik eşleştirme sesleri, kombo yükseldikçe artan tonda (pitch shifting) geri bildirimler; klasik Zen havasından ziyade arcade ritmi taşır.
* **Erişilebilirlik:** **Zayıf nokta.** Sürekli 3B döndürme + sıkı zamanlayıcı bazı oyuncularda **görsel yorgunluk ve hareket/uzamsal baş dönmesi** yaratır. Yaşlı veya sakin tempo arayan kitle için erişilebilirliği düşüktür.
* **Çözülebilirlik Garantisi:** Küpler çözülebilir olarak kurulur; tıkanma durumunda sınırlı karıştırma sunulur.
* **Para Kazanma:** Web/mobilde ücretsiz reklam destekli model + **Arkadium Advantage aboneliği** (reklamsız deneyim ve **süresiz/untimed mod** aboneliğin arkasına kilitlenmiştir).
* **Kullanıcıların EN ÇOK Övdüğü Şeyler:**
  * *"Klasik Mahjong'a taze bir 3B bakış açısı; Speed Match ve 5x kombolar inanılmaz bağımlılık yapıyor."*
  * Uzamsal hafızayı zorlayan gerçek bir beyin egzersizi hissi.
* **Kullanıcıların EN ÇOK Şikâyet Ettiği Şeyler:**
  * **Süresiz (Untimed) modun ödeme duvarında olması:** Rahatça 3B Mahjong oynamak isteyen oyuncular, sadece sayacı kapatmak için Arkadium Advantage aboneliği istenmesine sert tepki gösteriyor.
  * **Süre stresi ve baş dönmesi:** Geri sayım altında küpü hızla döndürmek göz yoruyor.
  * Oturum arası yoğun reklamlar.

---

## 6. Mahjong Journey (G5 Entertainment)

G5 Entertainment'ın klasik Mahjong'u **hikâye kampanyası, dünya turu ve zengin güçlendiricilerle** birleştiren yüksek prodüksiyonlu mobil/masaüstü oyunudur.

* **Temel Oynanış ve Varyantlar:** Klasik eşleştirme üzerine kurulu; ancak altın taş bulma, engelli/kilitli taşlar, hız/kombo barına dayalı 3 yıldız hedefi gibi casual-puzzle mekanikleri içerir.
* **Layout Sayısı ve Çeşitliliği:** **Binlerce seviye** ve **70'in üzerinde farklı taş seti** ile görsel çeşitlilik açısından pazarın en zengin oyunlarındandır.
* **İlerleme Sistemi:** **Hikâye + Dünya Haritası.** Kayıp anne-babasını arayan genç bir kız ve kedisinin Yasak Şehir, Tac Mahal, Fuji Dağı, Virupaksha Tapınağı gibi dünya simgelerini gezdiği bölümlü kampanya. Bölüm geçtikçe yeni şehirler, kültürel arka planlar ve taş setleri açılır.
* **Günlük Görev / Etkinlikler:** Düzenli sezonluk etkinlikler, özel jeton/koleksiyon görevleri ve haftalık turnuvalar.
* **İpucu / Karıştır / Geri Al Mekanikleri:** Klasik araçların yanında Candy Crush tarzı **güçlendiriciler (Boosters)**:
  * *Firecracker (Havai Fişek/Roket):* Birden fazla çifti anında patlatır.
  * *Frost (Buz/Kar Tanesi):* Kombo sayacını geçici olarak dondurur.
  * *Eye (Göz/İpucu):* Açık ve eşleşebilir taşları gösterir.
  * *Shuffle & Undo:* Sınırlı/tüketilebilir ekonomi içinde yer alır.
* **Görsel Stil ve Animasyonlar:** Zengin illüstrasyonlu dünya haritaları, kültürel detaylar, havai fişek ve buz efektleriyle görkemli animasyonlar. Ancak ekrandaki HUD ve promosyon ikonları kalabalıktır.
* **Ses / Müzik:** Ziyaret edilen ülkeye/kültüre uyumlu atmosferik müzikler ve patlama/eşleşme efektleri.
* **Erişilebilirlik:** Taş setleri sanatsal açıdan güzel olsa da bazıları fazla süslü olduğu için küçük ekranlarda ayırt edilmesi zorlaşabilir. Yaşlı odaklı büyük taş/sade arayüz önceliği yoktur.
* **Çözülebilirlik Garantisi:** Başlangıç seviyeleri akıcıdır; ancak ileri seviyelerde booster harcatmak üzere tasarlanmış dik zorluk duvarları bulunur.
* **Para Kazanma:** Ağır F2P + **Gümüş/Altın aylık yenilenen abonelikler** + altın/booster/etkinlik jetonu paketleri. Çevrimdışı oynanabilir ancak ekonomi çevrimiçi kampanyalara bağlıdır.
* **Kullanıcıların EN ÇOK Övdüğü Şeyler:**
  * *"70'ten fazla taş seti ve dünya haritası muhteşem; grafik kalitesi çok yüksek."*
  * Hikâye ve görsel koleksiyon hissinin uzun süre motive etmesi.
* **Kullanıcıların EN ÇOK Şikâyet Ettiği Şeyler:**
  * **Ödeme duvarları (Paywall) ve zorluk sıçramaları:** İleri seviyelerde güçlendirici (havai fişek, karıştır) satın almadan geçmenin neredeyse imkânsızlaşması.
  * **Agresif pop-up promosyonlar:** Oyun açılışında ve bölüm aralarında sürekli paket/abonelik reklam pencereleri çıkması.
  * **Hesap taşıma sürtünmesi:** Facebook girişinin kaldırılıp "G5 Friends" hesabına geçişte yaşanan ilerleme aktarma sorunları.

---

## 7. Mahjong Club (GamoVation)

Hollandalı GamoVation stüdyosunun geliştirdiği, klasik Mahjong Solitaire'i **sosyal kulüpler ve devasa seviye sayısıyla** birleştiren (mobil + tarayıcı) çok yüksek puanlı (4.7–4.9) bir rakiptir.

* **Temel Oynanış ve Varyantlar:** 144 taşa kadar klasik Mahjong Solitaire. Oyuncunun kendi tercihine göre **süresiz/puansız rahat mod** ya da **süre + yıldız + kombo puanlı mod** seçebilmesi çok beğenilen bir esnekliktir.
* **Layout Sayısı ve Çeşitliliği:** **5.000 ila 10.000+ seviye**, farklı dünya manzaraları ve şekilli mozaik tahtaları.
* **İlerleme Sistemi:** Harita/manzara aşamaları, seviye ilerlemesi, **Kulüp (Club) sistemi** (takım kurma, sohbet etme, iş birliğiyle haftalık taç/ödül kasma).
* **Günlük Görev / Etkinlikler:** Günlük bulmacalar, haftalık kulüp turnuvaları ve temalı parça toplama (mozaik tamamlama) etkinlikleri.
* **İpucu / Karıştır / Geri Al Mekanikleri:** Coin ile alınan veya kazanılan yardımcılar: **İpucu**, **Karıştır**, **El Feneri (Flashlight — kapalı/engelli taşları ve eşleşmeleri görmeye yardımcı)** ve **Bomba (otomatik temizleme)**.
* **Görsel Stil ve Animasyonlar:** Temiz, modern, parlak 2.5B taşlar ve manzara arka planları; yumuşak ve tatmin edici eşleşme animasyonları.
* **Ses / Müzik:** Dingin, rahatlatıcı ses paleti; rahatsız etmeyen hafif tıklama efektleri.
* **Erişilebilirlik:** Temiz grafikler ve çevrimdışı mod desteği artıdır; ancak küçük telefon ekranlarında çok katmanlı yığınların derinliğini (hangi taşın üstte olduğunu) ayırt etmenin zorlaştığı yönünde şikâyetler vardır.
* **Çözülebilirlik Garantisi:** Çözülebilir tahta üretimi + coin/booster destekli kurtarma araçları.
* **Para Kazanma:** Reklamlar (geçiş + ödüllü + yer yer banner), tek seferlik **"Reklamları Kaldır"** IAP'si, coin/booster paketleri ve **Kumbara (Piggy Bank)** ekonomi döngüsü.
* **Kullanıcıların EN ÇOK Övdüğü Şeyler:**
  * *"Kulüp sistemi sayesinde tek başına oynanan bir oyunda sosyal bağ kurabiliyorum."*
  * Süreli/süresiz oyun stilini oyuncunun seçebilmesi ve 10.000'e varan devasa içerik.
  * Çevrimdışı oynanabilmesi.
* **Kullanıcıların EN ÇOK Şikâyet Ettiği Şeyler:**
  * **Reklamsız sürüm alanlara "Kumbara" sürprizi:** "No Ads" paketini satın alan kullanıcılar, güncellemelerle kazanılan coin'lerin bir kısmının tekrar gerçek parayla kırılması gereken "Piggy Bank" içine hapsedilmesini açgözlü buluyor.
  * **Güncelleme sonrası artan reklam sıklığı** ve hafta sonu turnuva ödüllerinin / kulüp sunucu bağlantısının kopması.
  * Nadir de olsa güncelleme sonrası ilerlemenin sıfırlanması bug'ları.
  * Küçük ekranda katman derinliği (z-depth) okunaklılığının düşmesi.

---

## 8. Tile Match Türevleri: Zen Match, Triple Tile / Tile Master, Tile Connect

Mağazalarda "Mahjong" aramalarında üst sıralara yerleşen ancak **klasik Mahjong Solitaire'den yapısal olarak ayrılan** dev gelirli türevlerdir. Örneğin Türkiye çıkışlı Good Job Games'in geliştirdiği **Zen Match**, Moon Active tarafından 100–150 milyon dolar bandında satın alınmıştır; **Triple Tile** (Tripledot) ise devasa kullanıcı kazanım bütçeleriyle listelerin zirvesindedir.

### 8.1. Mekanik Farklar
* **Zen Match / Triple Tile / Tile Master (3'lü Tepsi Eşleştirme):**
  * Geleneksel Çin sembolleri yerine herkesin anında tanıdığı 3B meyve, çiçek, eşya ikonları kullanılır (öğrenme eşiği sıfır).
  * 2 taş değil **3 özdeş taş** eşleştirilir.
  * Dokunulan taş ekranın altındaki **7 yuvalı tepsiye (tray/dock)** gider; tepside 3 aynı taş birikince patlar. Tepsi dolarsa kaybedersiniz.
  * Yanların açık olması şart değildir; yalnızca **üstü örtülü olmayan** herhangi bir taş alınabilir.
* **Tile Connect (Onet / Yol Bağlama):**
  * 2'li eşleştirme yapılır ama iki taş arasında **en fazla iki 90 derecelik dönüş yapan boş bir yol** bulunması gerekir. Katmanlı 3B yığın yerine düz ızgara (grid) mantığındadır.

### 8.2. Ortak Özellikler ve Değerlendirme
* **Layout & İlerleme:** Binlerce seviye; *Zen Match*'te bölüm geçtikçe kazanılan puanlarla **Zen odaları dekore etme / bitki yetiştirme** meta-döngüsü bulunur.
* **Günlük Görev / Etkinlikler:** Günlük bulmacalar, koleksiyon albümleri, sezon geçişleri (Season Pass), anlık bildirimli zaman sınırlı etkinlikler.
* **Yardımcılar:** Geri Al, Karıştır, Otomatik 3'lü Eşleştir (Sihirli Değnek) ve 8. geçici tepsi yuvası — hepsi sınırlı tüketilebilir eşyadır.
* **Görsel Stil & Animasyonlar:** **Pazarın en "juicy" (tatmin edici) animasyonlarına sahiptirler.** Taşların kavisli yörüngeyle tepsiye uçması, tepsideki diğer taşların yaylı (spring) fizikle kayması, 3'lü birleşmede parlama/büyüme/patlama hissi ve haptik (titreşim) geri bildirim oyuncuda çok güçlü bir dopamin döngüsü yaratır.
* **Ses / Müzik:** Yumuşak ahşap/bambu tıklamaları, 3'lü temizlemede yükselen armonik akorlar, huzurlu ambient müzik (özellikle Zen Match).
* **Erişilebilirlik:** Büyük ve evrensel ikonlar sayesinde sembol okuma kolaydır; ancak renk/şekil yoğunluğu artan ileri seviyelerde ve katı 7 yuvalı tepsi cezasında yaşlı oyuncular çabuk tıkanır.
* **Çözülebilirlik Garantisi:** **En zayıf ve en tartışmalı alan.** Üstteki taşları açmadan altta ne olduğunu bilmediğiniz için tam bilgi (perfect information) oyunu değildir. 100–200. seviyeden sonra zorluk yapay olarak dikleşir; oyuncu tek bir yanlış seçimle veya şanssız katman dağılımıyla matematiksel çıkmaza girer.
* **Para Kazanma:** Çok agresif hibrit F2P. Can/yaşam sistemi, zorunlu geçiş reklamları, 30–60 saniyelik ödüllü reklamlar (devam etmek/geri almak için), booster/coin paketleri ve "Reklamları Kaldır" paketi.
* **Kullanıcıların EN ÇOK Övdüğü Şeyler:**
  * *"Taşların tepsiye uçup 3'lü patlama animasyonu ve sesi inanılmaz tatmin edici; ilk 50 seviye gerçekten terapi gibi."*
  * Çin karakterlerini öğrenmeye gerek kalmadan 5 saniyede anlaşılması.
  * Zen Match'te oda dekore etme döngüsünün verdiği sakinleştirici amaç hissi.
* **Kullanıcıların EN ÇOK Şikâyet Ettiği Şeyler:**
  * **"Hileli / Rigged" zorluk duvarları:** Reddit'te (`r/zenmatch`, `r/MobileGaming`, `r/SwagBucks`) en çok tekrarlanan eleştiri: *"Adı Zen ama 100. seviyeden sonra para harcatmak veya reklam izletmek için kasten imkânsız hale geliyor."*
  * **"Oyundan çok reklam izliyorum":** Her yenilgide veya tek bir geri al hamlesi için 30–60 saniyelik reklam izleme zorunluluğu; reklamı kapatmak için uygulamadan çıkınca ilerlemenin silinmesi.
  * **Karanlık tasarım kalıpları (Dark Patterns):** Bölüm bittiği anda butonların kayarak oyuncuyu yanlışlıkla "Reklam izle" veya "Booster satın al" tuşuna bastırması; sosyal medyadaki yanıltıcı "bilerek başarısız olan" reklamlar.
  * **Etkinlik ve bildirim yorgunluğu:** Sakin olması beklenen oyunun sürekli açılan pop-up etkinliklerle baskı yaratması.

---

## 9. Öne Çıkan Diğer Popüler Oyunlar

### 9.1. Mahjong Solitaire (MobilityWare)
* **Oynanış & Layout:** Klasik ikili eşleştirme; geleneksel ve iskambil tarzı taş setleri, detaylı istatistik takibi (kazanma serisi, en iyi süre).
* **İlerleme & Günlük Görev:** Günlük Mücadele takvimi, taç/kupa biriktirme, açılabilir arka planlar ve temalar.
* **Yardımcılar & Çözülebilirlik:** İpucu, Geri Al, Karıştır ve hamle kalmadığında otomatik karıştırma. Ancak rastgele dağıtılan geleneksel tahtalarda kilitlenme yaşanabiliyor.
* **Görsel / Ses / Erişilebilirlik:** Temiz, düzenli arayüz; büyük yazı/taş erişilebilirlik seçenekleri.
* **Para Kazanma:** Banner + bölüm arası video reklamlar; reklamsız oyun ve geçmiş/gelecek günlük görevler için **aylık/3 aylık/yıllık abonelik**.
* **Övgü / Şikâyet:** *Övülen:* Pürüzsüz arayüz ve kapsamlı istatistikler. *Şikâyet:* Tek seferlik alım yerine abonelik zorunluluğu, abonelik geri yükleme sorunları, internet varken "bağlantı gerekli" hatası ve güncelleme sonrası taç/seri istatistiklerinin silinmesi.

### 9.2. Mahjong Treasure Quest (Vizor Apps)
* **Oynanış & Layout:** 7.000+ klasik ve özel Mahjong seviyesi + **keşif haritası (expedition)** + **malikâne restorasyonu** hibriti.
* **İlerleme & Hikâye:** Genç cadı Sophie ve konuşan kedisi Oliver ile ~100 temalı keşif haritasında engelleri (ağaç, buz, kaya) kaldırıp aile malikânesini onarma.
* **Yardımcılar & Ekonomi:** Dinamit, ön-güçlendiriciler, karıştır, geri al. Haritada engel kırmak **enerji** harcar; enerji kazanmak için Mahjong tahtaları çözülür.
* **Görsel & Ses:** Yüksek prodüksiyonlu fantastik 2B sanat, sıcak "cozy" atmosfer.
* **Para Kazanma:** Ağır IAP (enerji, dinamit, zaman kısaltıcı paketler) + isteğe bağlı reklamlar.
* **Övgü / Şikâyet:** *Övülen:* Zengin sanat yönetimi, hikâye ve keşif motivasyonu. *Şikâyet:* Enerjinin birkaç dakikada tükenmesi, dev engellerin günler süren grind gerektirmesi, paralı dinamitlerin vaat edilenden az alan temizlemesi ve dinamit kullanırken çökme hataları.

### 9.3. Mahjong City Tours (Jam City)
* **Oynanış & Layout:** 3.000–6.000+ seviye; Paris, Tokyo, New York gibi dünya şehirlerinde klasik Mahjong + engelli hedefler ve hatıra/taş koleksiyonu. Çevrimdışı destekli.
* **Günlük Görev & Etkinlikler:** *City Pass*, *Tower-Top Treasures*, *Cruise Tours*, koleksiyon görevleri, haftalık liderlik tabloları ve sosyal kulüpler.
* **Para Kazanma:** Zorunlu geçiş reklamından ziyade IAP (coin, booster, rastgele ödül kutuları) + isteğe bağlı ödüllü video reklamlar.
* **Övgü / Şikâyet:** *Övülen:* Çok yüksek puan (4.8), şık şehir temaları, zorunlu pop-up reklamların görece az olması. *Şikâyet:* "Yükleniyor" ekranında donma/çökme, ödüllü reklamların haftalarca çalışmaması, ileri seviyelerde ödeme duvarı ve yetersiz müşteri desteği.

### 9.4. Masaüstü & Bağımsız Referanslar (KMahjongg, GNOME Mahjongg, Leon's Mahjong)
Bizim oyunumuz **Linux + Windows + Android + iOS** hedefli olduğu için masaüstü ve bağımsız (indie) referanslar kritik önemdedir:
* **KMahjongg (KDE — Linux & Windows):** Tamamen ücretsiz, reklamsız, açık kaynak. Çok sayıda klasik düzen, tema/taş seti desteği ve **dahili Tahta Düzenleyici (Layout Editor)** ile öne çıkar. *Eksikleri:* Modern animasyon ve ses tasarımının zayıf/kuru olması, eski Qt masaüstü estetiği ve mobil eşleniğinin olmaması.
* **GNOME Mahjongg (Linux — GTK4/libadwaita):** Reklamsız, anında açılan, dikkat dağıtmayan minimalist masaüstü klasiği. *Eksikleri:* Rastgele tahta dağıtımında kilitlenme yaşanabilmesi, ipuçlarının süre/puan cezası vermesi, az sayıda görsel tema ve sıfır ilerleme/animasyon zenginliği.
* **Leon's Mahjong (iOS / Android — Bağımsız):** Reddit'te (`r/iosgaming`, `r/AndroidGaming`) sıkça "gizli hazine" olarak önerilen ~1 USD tek seferlik ücretli, **sıfır reklamlı**, piksel sanatlı ve farklı modlar içeren oyun. *Eksikleri:* Dikey mod eksikliği ve masaüstü desteğinin olmaması.
* **Çıkarım:** Linux ve Windows masaüstünde **modern animasyonlu, yüksek ses kalitesine sahip, çözülebilirlik garantili, mobil ile çapraz platform (cross-platform) çalışan** neredeyse hiçbir çağdaş Mahjong Solitaire rakibi yoktur (Microsoft Mahjong sadece Windows'ta ve abonelik/reklam şikâyetleriyle dolu).

---

## 10. Kapsamlı Karşılaştırma Tablosu

| Oyun | Platform | Temel Mekanik | Layout / Seviye | İlerleme / Meta | Günlük / Etkinlik | Animasyon & Görsel | Erişilebilirlik | Çözülebilirlik Garantisi | Para Kazanma | Ana Şikâyet |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Vita Mahjong** | Android, iOS | Klasik 2'li + Active Mind (hafıza) | Yüzlerce düzen & seviye | Seviye, kupa, çerçeve | Günlük görev + IP etkinlikleri | Sade, sakin, yumuşak | **Çok yüksek** (dev taş, yüksek kontrast) | Kısmi (ileri seviyede şans şikâyeti) | Reklam + ~$5–6 reklamsız IAP | Agresif/aldatıcı reklamlar, veri gizliliği |
| **Mahjong Titan** | Android, iOS | Saf klasik 2'li (Dikey) | 3.000+ tahta | Paket & 3 yıldız | Günlük bulmaca | 1080p HD, sade & hızlı | İyi (dikey büyük taşlar) | **Evet** (tersine üretim) | Reklam + paket/reklamsız + Play Pass | Sıklaşan reklamlar, kuru sunum |
| **Mahjong Epic** | Android, iOS | Saf klasik 2'li (Yatay) | 1.600–3.000+ tahta | Paket & 3 yıldız | Günlük bulmaca | 1080p HD, sade & hızlı | Orta (yalnız yatay) | **Evet** (tersine üretim) | Reklam + paket/reklamsız + Play Pass | Dikey mod yok, eski arayüz |
| **Microsoft Mahjong** | Windows, Android, iOS | Klasik + 5 özel mod | Geniş klasik/temalı havuz | XP, Xbox başarımları, rozet | **5 Günlük Görev/gün** | **Üst düzey** doğa 3D & parçacık | Orta-İyi (modern taş setleri) | **Evet** (başlangıçta garantili) | Reklam + Aylık/Yıllık Abonelik | Platformlar arası geçmeyen abonelik, aboneye reklam bug'ı |
| **Mahjongg Dimensions** | Web, Android, iOS | **3B Küp**, süreli, Speed/Multi kombo | Geometrik 3B küpler | Yüksek skor, liderlik | Günlük/portal etkinlikleri | Akıcı 3B dönüş, arcade hissi | Düşük (süre stresi & baş dönmesi) | Orta (1 karıştırma) | Reklam + Abonelik (süresiz mod kilitli) | Süresiz modun paralı olması, zaman baskısı |
| **Mahjong Journey** | Mobil, Win/Mac | Klasik + booster & engeller | Binlerce seviye, **70+ taş seti** | Dünya turu + hikâye | Sezonluk etkinlik & turnuva | Çok zengin ama kalabalık HUD | Düşük-Orta (süslü taşlar) | Zayıf (booster odaklı zorluk) | Ağır IAP + Aylık Abonelik | Zorluk/ödeme duvarı, pop-up bombardımanı |
| **Mahjong Club** | Web, Android, iOS | Klasik (süreli/süresiz seçilebilir) | 5.000–10.000+ seviye | Manzara + **Sosyal Kulüp** | Günlük + haftalık kulüp | Temiz, parlak 2.5B | Orta (küçük ekranda katman derinliği zor) | İyi + booster (el feneri/bomba) | Reklam + Reklamsız + Kumbara | Reklamsız alana Kumbara dayatması, reklam artışı |
| **Zen Match / Triple Tile** | Android, iOS | **3'lü eşleştirme**, 7 yuvalı tepsi | Binlerce seviye | Oda dekorasyonu / harita | Yoğun LiveOps & Pass | **En akıcı / juicy** fizik & VFX | Orta (evrensel ikon, sert tepsi cezası) | **Hayır** (kısmi bilgi + yapay duvar) | Çok agresif reklam + can + IAP | "Hileli" duvarlar, 60 sn reklam, dark pattern |
| **Tile Connect** | Android, iOS | 2'li yol bağlama (max 2 dönüş) | Binlerce düz grid | Seviye & tema | Günlük görev | Hızlı bağlantı çizgisi VFX | Orta (düz ızgara kolay okunur) | Karışık | Ağır reklam + booster IAP | Aşırı reklam, tekrarlayıcı yapı |
| **Mahjong Solitaire (MW)** | Android, iOS | Klasik 2'li | Geniş günlük & klasik havuz | İstatistik, seri, taç | Günlük takvim | Temiz, klasik | İyi (büyük yazı/taş) | Kısmi (otomatik karıştırma) | Reklam + Abonelik | Abonelik zorunluluğu, seri/istatistik kaybı |
| **Mahjong Treasure Quest** | Android, iOS | Klasik + keşif + üs inşa | 7.000+ seviye, ~100 harita | Hikâye, malikâne onarımı | Aylık keşif görevleri | Yüksek kalite 2B sanat | Düşük-Orta | Booster odaklı | Ağır enerji/dinamit IAP | Çok hızlı biten enerji, ağır grind |
| **Mahjong City Tours** | Android, iOS | Klasik + engel & hatıra | 3.000–6.000+ seviye | Şehir turu & koleksiyon | City Pass, turnuva, kulüp | Cilalı, modern | Orta | Booster odaklı | IAP + ödüllü reklam | Yükleme donmaları, bozuk reklam/destek |
| **KMahjongg / GNOME** | Linux (+Win KDE) | Saf klasik 2'li | ~30–100+ (+Editör KDE'de) | Yok (yalnız skor/süre) | Yok | Minimal/eski, animasyon yok | Orta (tema değiştirilebilir) | Zayıf-Orta (rastgele kilitlenme) | **Tamamen Ücretsiz / Açık Kaynak** | Kuru görsel/ses, kilitlenen tahtalar, mobil yok |

---

## 11. Bizim Oyunun Bunları Yenmek İçin Yapması Gerekenler

Pazardaki en büyük çelişki şudur: **Erişilebilir ve dürüst olan oyunlar (Titan, Epic, KMahjongg) görsel/animasyon açısından kuru ve eski; görsel/animasyon açısından tatmin edici olanlar (Zen Match, Journey, Microsoft) ise ya agresif reklam/abonelik tuzağıyla oyuncuyu bezdiriyor ya da Linux/çapraz platform desteği sunmuyor.**

Flutter'ın tek kod tabanıyla (Linux, Windows, Android, iOS) 60/120 FPS özel shader ve animasyon gücünü kullanarak bu boşluğu doğrudan kapatabiliriz. İşte öncelik sırasına göre yapmamız gerekenler:

### Öncelik 0 (P0 — Temel Fark Yaratan, Olmazsa Olmazlar)

1. **Matematiksel Olarak %100 Çözülebilir Tahta Üreticisi + Akıllı "Tıkanma Önleyici":**
   * Rastgele dağıtılan tahtaların ~%40'ı baştan çözülemezdir. Her tahtayı **tersine üretim (reverse-deal) + doğrulayıcı çözücü** ile %100 çözülebilir garantisiyle üretmeliyiz.
   * Oyuncuya iki seçenek sunulmalı: *Adil/Garantili Mod* (varsayılan) ve saf gelenekçiler için *Klasik Rastgele Mod*.
   * Oyuncu kendi hamleleriyle çıkmaza girdiğinde, "çözülebilir son duruma geri dön (Akıllı Geri Al)" veya cezasız "Karıştır" sunulmalı; asla para harcatmak için kasten kilitlenen "rigged" tahtalar olmamalı.
2. **Sınıfının En İyisi Erişilebilirlik ve Okunaklılık (Vita Mahjong'u Geçmek İçin):**
   * **Dinamik Taş Boyutu ve Otomatik Akıllı Yakınlaştırma:** Tahtadaki dış taşlar temizlendikçe kalan taşların otomatik ve yumuşakça büyüyerek ekranı doldurması (özellikle telefonlarda dev konfor).
   * **Oynanabilir Taş Vurgulama & Kilitli Taş Karartma (Toggle):** Kapalı taşları yumuşakça gölgeleyip yalnızca açık taşları netleştirme seçeneği + katman derinliğini (Z-ekseni) anında belli eden belirgin 3B yan kenar renk kodlaması (Mahjong Club'ın küçük ekran sorununa kesin çözüm).
   * **Gerçek Renk Körlüğü Desteği + Çoklu Sembol Seti:** Sadece renk değil; şekil, köşe numarası/harf indeksi (1–9, N/S/E/W) ve yüksek kontrastlı (Deuteranopia/Protanopia/Tritanopia uyumlu) taş paletleri. Geleneksel Çin seti, Modern Yüksek Kontrastlı set, İskambil/Sayısal set ve Doğa/İkon seti.
   * **Tek Uygulamada Kusursuz Dikey + Yatay + Masaüstü Düzeni:** Kristanix gibi Titan (dikey) ve Epic (yatay) diye bölünmeden, responsive tasarım ile telefonda tek elle dikey, tablette yatay, Linux/Windows'ta geniş ekran + fare/klavye kısayollarıyla kusursuz deneyim.
3. **Zengin, "Juicy" Ama Göz Yormayan Animasyon ve Ses Tasarımı (Zen Match + Microsoft Kalitesi):**
   * Taş seçildiğinde hafif yükselme ve yumuşak ışık halesi; eşleşen iki taşın havada kısa bir yay çizerek buluşup zarif bir parıltı/yaprak/parçacık efektiyle (GPU/Flutter FragmentShader destekli) çözünmesi.
   * **Katmanlı Fiziksel Ses Tasarımı:** Gerçek bambu/fildişi taşların birbirine çarpma seslerinin rastgele mikro-varyasyonları (aynı mekanik sesin tekrara düşmemesi için) + kombo uzadıkça armonik pentatonik tonda yükselen hafif çanlar + doğa sesleri (yağmur, bambu rüzgârı, şömine) mikseri.
   * Erişilebilirlik için **"Azaltılmış Hareket (Reduced Motion)"** anahtarı ve animasyon hızı ayarı (Hızlı / Dengeli / Zen).
4. **Dürüst, Reklam Tuzağı Olmayan ve Gizlilik Dostu İş Modeli:**
   * **Sıfır aldatıcı reklam, sıfır karanlık kalıp (dark pattern), sıfır can/enerji duvarı.**
   * Masaüstü (Linux/Windows) ve mobil arasında **tek hesap / tek seferlik makul ücret** (veya adil, abonelik dayatmayan "Ömür Boyu Tam Sürüm") — Microsoft Mahjong ve MobilityWare'in abonelik nefretine karşı en büyük silahımız.
   * Tamamen **çevrimdışı (offline-first)** çalışma; gereksiz izin ve veri takibi yok.

### Öncelik 1 (P1 — Elde Tutma, Çeşitlilik ve Yenilik)

5. **Esnek Tempo: "Zen (Süresiz)" + "Kombo/Skor" + Özel Varyant Modları:**
   * Varsayılan olarak **süre baskısız, stressiz Zen modu** (Vita ve Mahjong Club'ın en sevilen yönü), ancak isteyenler için tek tıkla açılan süre/skor/yıldız modu.
   * Microsoft Mahjong'un başarısından ilhamla monotonluğu kıran **özel bulmaca modları**:
     * *Altın Taşlar (Golden Tiles)*
     * *Hafıza / Aktif Zihin (Vita'nın Active Mind fikrinin geliştirilmiş hali)*
     * *Zamanlı Yıldırım / Hız Kombo Modu*
     * *Opsiyonel "3'lü Tepsi (Zen Match)" yan modu* — tek uygulamada hem klasik Mahjong Solitaire hem modern Triple-Match sevenleri yakalamak için!
6. **Günlük Mücadele Takvimi ve Anlamlı ama Baskısız İlerleme:**
   * Her gün garantili çözülebilir, tüm dünyada aynı tohumla (deterministic seed) oluşturulan **Günlük Bulmaca** (aylık rozet ve geçmiş günlere ücretsiz/adil erişim).
   * Zorla pop-up açmayan, sakin bir **Dünya/Bahçe Yolculuğu** (bölümleri bitirdikçe yeni atmosferik arka planlar, ahşap/yeşim taş materyalleri ve ambient müzik parçaları açılır).
7. **Akıllı Yardımcılar ve Ceza Vermeyen Öğrenme:**
   * Sınırsız **Geri Al** (hamle geçmişi kaydırıcısı ile istenen adıma dönme).
   * **Akıllı İpucu:** Sadece rastgele bir çift göstermek yerine, tahtayı kilitlemeyen (çözüme giden) en stratejik çifti vurgular; hatta oyuncuya *neden* iyi bir hamle olduğunu opsiyonel küçük bir ipucuyla öğretebilir.
   * **Açık Eşleşme Sayacı:** Üst barda kaç adet oynanabilir çift kaldığını anlık gösterme (oyuncunun boşuna ekranı tarayıp göz yormasını önler).

### Öncelik 2 (P2 — Uzun Vadeli Üstünlük ve Topluluk)

8. **Dahili Tahta Düzenleyici (Layout Editor) ve Paylaşım (KMahjongg'un Modern Hali):**
   * Özellikle Linux/Windows masaüstü ve tablet kullanıcıları için kendi tahta şeklini çizip kısa bir kod/JSON ile arkadaşlarıyla paylaşabilme; topluluk seçkisi tahtalar.
9. **Gerçek Çapraz Platform Bulut Senkronizasyonu ve Yerel Yedek:**
   * Linux bilgisayarda başladığın bir tahtaya veya günlük seriye telefonda (Android/iOS) ya da Windows'ta kaldığın yerden devam edebilme + isteğe bağlı şifresiz yerel dışa aktarma (MobilityWare/Club'daki "ilerlemem silindi" krizine kesin çözüm).
10. **İsteğe Bağlı 3D Kamera / İzometrik Perspektif Geçişi (Mahjongg Dimensions Dokunuşu):**
    * Standart 2.5B üstten görünümün yanında, özel bir "3B Küp / Döndürülebilir Piramit" oyun modu — ancak Arkadium'un aksine **tamamen süresiz/rahat seçeneği ücretsiz** ve yumuşak kamera geçişli olarak sunulmalı.

---

*Rapor Sonu — Bu belge, tasarım ve teknik mimari aşamaları için temel rakip referansı olarak hazırlanmıştır.*
