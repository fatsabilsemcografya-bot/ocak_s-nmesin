# Ocak Sönmesin – Dijital Oyun: Öğrenci Rehberi (v1.2: Gezginin Defteri tasarımı ve telefon düzeni)

> Sürüm: v1.2 (25 Aralık 2026). Gezginin Defteri tasarımı ile v1.1 işlevleri birleştirildi; oyunun kuralları ve test soruları değişmedi.
> Raporda motor adı yazılmaz; "açık kaynak oyun motoru" denir (danışman kararı, 26 Kasım).
> Bu iskelet, test sorularının ilk taslağı ve arka plansız stüdyo görsel varlıklarının bir bölümü yapay zekâ desteğiyle hazırlandı. Her dosyanın başında bu beyan var. Değiştirdiğiniz yerleri kendi kodunuzla işaretleyin (YZ beyanı için).

## 0000. v1.2'de yeni olanlar (25 Aralık – telefon düzeni ve doğal arazi)

**Dikkat:** Telefon düzeni bilgisayarda, telefon benzetimiyle denendi. Uygulamadan önce gerçek telefonda ve okulun tahtasında deneyin.

| Ne değişti? | Nasıl çalışır? | Hangi dosya? |
|---|---|---|
| **Dik ve yatay telefon** | Oyun ekranın biçimine bakar, kartları ve düğmeleri ona göre dizer. Telefon döndürülünce düzen de değişir. | ekran.gd (yeni), her ekranın `yerlestir()` işlevi |
| **Büyüyen harita** | Türkiye açılışta ekrana sığar. İki parmak, fare tekerleği ya da **+ / − / Tümü** düğmeleri haritayı büyütüp küçültür. Rota çizerken bulunduğunuz il, komşuları ve hedef birlikte görünür. | harita.gd → sigan_uzaklik() |
| **Doğal arazi** | Kanyon, dağ, mağara, höyük ve göl kıyısı kutu yerine inişli çıkışlı yüzeylerle çizilir. | arazi.gd (yeni) |
| **Sıradaki durak** | Şehirde gidilecek durağın numarası hafifçe büyüyüp küçülür. Yürürken aynı düğmeye bir daha basınca gezgin koşar. | sehir.gd, karakter.gd |
| **Doğru fotoğraflar** | Adana Taşköprü, Selimiye, Siirt Ulu Camii, Botan Vadisi, Ballıca, Meke ve Adana kebabı görselleri gerçek ve doğru yere ait fotoğraflarla değiştirildi. Rakoczi Müzesi'nden başka ülkedeki bir yapının fotoğrafı çıkarıldı. | veri/gorsel_kaynaklari.csv |

**Jüriye tek cümle:** "Oyun ekranın enini boyunu ölçüyor; harita kamerasının uzaklığını, Türkiye tam sığacak biçimde kendisi hesaplıyor."

## 000. v1.1'de yeni olanlar (25 Aralık – dokunmatik ekran)

Oyun artık akıllı tahta ve tablet gibi dokunmatik ekranlarda parmakla da oynanır. Fareyle oynanış aynı kaldı.

**Dikkat:** Dokunma bilgisayarda benzetimle denendi, gerçek bir dokunmatik ekranda henüz denenmedi. Uygulamadan önce okulun tahtasında deneyin. Telefon düzeni v1.2 ile geldi.

| Ne eklendi? | Nasıl çalışır? | Hangi dosya? |
|---|---|---|
| **Haritada parmak** | Tek dokunuş ili seçer, tek parmakla sürüklemek haritayı kaydırır, iki parmak yakınlaştırır. Kaydırırken il seçilmez. | harita.gd |
| **Küçük illeri kolay seçme** | Parmak iki ilin arasına denk gelirse seçim yapılmaz, hak da gitmez; harita oraya büyür, sonra ilin üstüne dokunulur. | harita.gd → parmakla_sec() |
| **+ / − düğmeleri** | v1.2'den beri her ekranda görünür. | harita.gd |
| **Dolap bilgisi** | Rafa dokununca malzeme listesi açılır, başka yere dokununca kapanır. | mutfak.gd |
| **Büyük düğmeler** | Ekrana ilk dokunuşta düğmeler parmağa göre yükselir. | dokunma.gd (yeni) |
| **🔊 düğmesi** | Klavyesi olmayan ekranda sesi açıp kapatır (klavyede M). | ses.gd |
| **İl adlarının ekleri** | "Adana'ya", "Trabzon'a", "Muş'tan": ünlü uyumu ve ünsüz benzeşmesi kodla bulunur. | veri.gd → ekli() |
| **Pürüzsüz küçük yazı** | Küçük l, ı, i harflerindeki çentik giderildi. Yazı tipinin içine "parçalar üst üste biniyor" işareti kondu, harflerin biçimi değişmedi. | yazitipi/Baloo2.ttf |

**Jüriye tek cümle:** "Parmak fare imlecinden kalın olduğu için program parmağın altındaki birkaç noktaya birden bakıyor; hangi il olduğu belli değilse yanlış seçmek yerine haritayı büyütüyor."

## 00. v1.0'da yeni olanlar (22 Aralık – ölçme modülü)

Program artık öğretmenin seçtiği **aşamadan** açılır: ön test → oyun (ya da harita etkinliği) → son test → kalıcılık testi. Aşama seçilmediyse eskisi gibi doğrudan mutfak açılır (serbest oyun).

| Ne eklendi? | Neden? | Hangi dosya? |
|---|---|---|
| **Öğretmen paneli** (şifreyi öğretmen ilk açılışta belirler): test grubu (deney / kontrol / pilot), öğrenci sayısı ve aşama seçilir; sonuçlar görünür, USB'ye kaydedilir, birleştirilir. | Öğretmen her şeyi tek ekrandan yönetsin. | ogretmen.gd |
| **Öğrenci girişi:** isim yerine kod (X07). | Anonimlik. Kod aynı kalınca son − ön hesaplanır. | uygulama.gd |
| **Test ekranı:** 20 soru, 40 dakika, kendiliğinden kayıt. Puan gösterilmez. | Aynı test üç kez uygulanıyor; cevaplar öğrenilmesin. | test_ekrani.gd |
| **Oyunsuz harita etkinliği:** aynı 21 il, aynı bilgi; puan ve soru yok. | Kontrol grubu aynı bilgiyi aynı bilgisayarda görsün. | harita_etkinligi.gd |
| **Puanlama, kayıt, birleştirme** | Ekranlardan ayrı dursun, kolay anlatılsın. | olcme.gd |
| **QR kodla katılma:** telefon tahtadaki QR'ı okutur, öğrenci kodunu seçer, öğretmen başlatınca test açılır. | Bilgisayar yetmese de herkes aynı anda çözsün. Cevaplar internete değil, aynı Wi-Fi'daki öğretmen bilgisayarına gider. | katilim.gd (ekran), sunucu.gd (bağlantı), qr.gd (QR çizimi), veri/katilim.html (telefon sayfası) |
| **Test soruları** (`kullan` = evet / yedek) | Soruyu kod yazmadan değiştirin. | veri/test_sorulari.csv |
| Trabzon ile Erzurum'un komşuluğu kaldırıldı. | Bu iki il komşu değil (arada Bayburt ve Rize var). | veri/iller.json |

**Dikkat:** Ön testten sonra `test_sorulari.csv` değişmez. Program soruların özetini (`form_no`) saklar, farklı sorularla çözülen testleri birleştirmez.

**Jüriye tek cümle:** "Her öğrencinin bir kodu var; program iki testteki doğru sayılarını saklıyor, biz de son testten ön testi çıkarıp kazanım puanını buluyoruz."

**"QR nasıl çalışıyor?" sorusuna cevap:** "QR'ın içinde öğretmen bilgisayarının ağdaki adresi yazıyor. Telefon bu adresten soru sayfasını alıyor, cevapları aynı bilgisayara gönderiyor. İnternet kullanılmıyor, isim sorulmuyor, doğru cevaplar telefona hiç gitmiyor."

**Sizin işiniz:** Soruları okuyun, düzeltin, 21 ilin bilgilerini tescil belgelerinden doğrulayın, uzman görüşü alın.

## 0. v0.9'da yeni olanlar (11 Aralık – Lezzet Haritası)

Araştırma özeti (forumlar ve oyun inceleme siteleri): harita tek bakışta okunmalı, bilgi oyunun **kendisi** olmalı (ödül değil), bekleyen oyuncu da oynamalı, toplanan şeyler (damga, rozet) çocukları oyunda tutar.

| Ne değişti? | Neden? | Hangi dosya? |
|---|---|---|
| **Düz harita.** İller krem, sınırlar ince koyu çizgi, deniz açık turkuaz. Kabartma dokusu ve ahşap çerçeve kalktı. **Kırmızı ışık animasyonu korundu:** seçilen il kırmızı yanıp yükselir. Fare üstündeki il maviye döner. | Kalabalık 3B harita küçük ekranda okunmuyordu. | harita.gd, harita_ekrani.tscn |
| **Sipariş kartı.** "Sipariş Al" → kırmızı ışık illerde koşar → 3 kart: yemeğin fotoğrafı ve adı, ama il adı **▢▢▢** ile gizli (ör. "▢▢▢ Mantısı"). | Coğrafi işaretli yemeği tanımak oyunun ilk hamlesi oldu. | oyun.gd → kart_cek(), maskeli_ad() |
| **İli bul.** Yemeğin ilini haritada tıklayın: 2 hak, 1. tıklama +5, 2. tıklama +3. Yanlışta **sıcak/soğuk** ipucu ("♨ Sıcak! 2 il uzakta"). 💡 bölge ipucu −2 puan. | Yakınlık ipucu, yanlışı öğrenmeye çevirir. | oyun.gd → bul_dene(), sicaklik() |
| **Kapma.** Bulamazsanız öteki oyuncular sırayla birer kez dener; bulan +3. Kimse bulamazsa doğru il kırmızı yanıp söner. | Bekleyen oyuncu sıkılmasın. | harita_ekrani.gd |
| **Rota çiz.** Komşu illere tıklayarak hedefe gidin. En kısa yol = 🐪 **Kervan Ustası** +3. Yanlış yöne gidince 🧭 pusula kendiliğinden açılır. (Eski "yol sınavı = zar" kaldırıldı.) | Komşuluk bilgisi doğrudan hamle oldu. | oyun.gd → rota_puani() |
| **Soru kartı.** Şehirde soru ekranın ortasında açılır: solda miras alanının fotoğrafı kartpostal olarak, sağda büyük soru ve 4 renkli, numaralı cevap (1-2-3-4 tuşları). Doğru cevap yeşil yanar. | Eski ekranda yazılar küçük ve dağınıktı. Her seçenek kendi numarasıyla ayırt edilebilir. | sehir.gd → soru_sor() |
| **📘 Gezi pasaportu.** Her doğru cevap o miras alanının **damgasını** basar (21 il × 2 = 42 damga, bölge bölge). Mutfakta "Gezi pasaportum" düğmesi. | Koleksiyon, oyuna geri dönme isteği yaratır. | oyun.gd → damgalar, mutfak.gd → pasaportu_ac() |
| **Harita renklenir.** Yemeği pişirilen il bölge rengine boyanır, üstüne yemek rozeti konur. | Oyun boyunca ilerleme görünür. | harita.gd → il_rengi() |
| **Yeni olaylar.** 🐪 Kervan Yolu (rota bonusu ×2), ⏱ Hızlı Servis (10 sn içinde bulana +2), 🧭 Usta Rehber (herkese bölge ipucu). | Her tur farklı hissettirsin. | kurallar.gd → OLAYLAR |
| **Şef Desteği.** Puanı en düşük oyuncu bölge ipucunu bedava alır. | Geride kalan oyundan kopmasın. | oyun.gd → geride_mi() |
| **⭐ Günün Lezzeti.** Her gün başka bir yemek; pişirene +5. | Sınıfta "bugünün yemeği" konuşulsun. | oyun.gd → gunun_lezzeti() |

**Puanlar (kurallar.gd):** yemek 10 · ürün 1 · ili bulma 5/3 · kapma 3 · Kervan Ustası 3 · Bölge Şefi 5 · Günün Lezzeti 5 · 3'lü seri 1.

**Denetim (araclar/denetim.gd):** 0 SORUN. Otomatik oyun 3 oyuncuyla bitiyor (ortalama rota 4,2 il). 81 ilin bölgesi tanımlı.
## 0-v08. v0.8'de yeni olanlar (11 Aralık – oyun daha hızlı ve daha eğlenceli)

| Ne değişti? | Neden? | Hangi dosya? |
|---|---|---|
| **3 hedef kartından seçim.** Rastgele il yerine "🎲 KART ÇEK" ile 3 Lezzet Tapu Kartı açılır: biri yakın il, biri ürünlerini toplamaya başladığınız il. Siz seçersiniz. | Şans yerine strateji. Yarım kalan yemeği tamamlamak mümkün oldu. | `oyun.gd` → `kart_cek()` |
| **Yol sınavı = zar.** Süre yok: **adım = 2 + doğru sayısı** (0 doğru 2 adım, 4 doğru 6 adım). 4/4 yapan **altın 🧭 pusula** ile en kısa yolu görür. | Süre yarışında yavaş tıklayan çocuk geride kalıyordu; artık bilgi kazandırıyor. | `kurallar.gd`, `harita_ekrani.gd` |
| **Yarım yolculuk korunur.** Adım biterse piyon bekler; sonraki turda **aynı hedefe** devam edilir. | Önceden hedef her tur yeniden çekiliyordu, emek boşa gidiyordu. | `oyun.gd` |
| **Olay kartları.** Her turun başında 1 kart: Rüzgâr (+1 adım), Yol Çalışması (−1 adım), Festival (o bölgede çift puan), Bilgi Yarışması, Pusula, Bereket (+1 soru). | Her tur farklı geçsin, sürpriz olsun. | `kurallar.gd` → `OLAYLAR` |
| **⭐ Lezzet Puanı.** Yemek 10 · ürün 1 · aynı bölgeden 2 yemek "Bölge Şefi" +5 · sınavda 4/4 +2 · art arda 3+ doğru seri +1. | Sadece yemek sayısı sayılınca çoğu oyun berabere bitiyordu. | `kurallar.gd`, `oyun.gd` → `puan()` |
| **Ses.** Tıklama, zıplama, doğru/yanlış, kart, pişirme, zafer ve ocak ateşi. **M** tuşu ya da 🔊 düğmesi sesi kapatır. Sesler kodla üretilir, telif yok. | Geri bildirim ve heyecan. | `ses.gd` (yeni) |
| **Ders modu (3 tur, ~40 dk)** ve **Tam oyun (5 tur)**. | Bir ders saatine sığsın. | `mutfak.gd` |
| **Otomatik kayıt + "Kaldığınız yerden devam".** | Ders zili çalınca oyun kaybolmasın. | `oyun.gd` → `kaydet()/yukle()` |
| **Hızlandırma:** şehirde karakter daha hızlı yürür; **1-2-3-4** tuşları cevap verir, **Enter** devam ettirir; alan bitince düğme sizi öbür alana / mutfağa götürür; tahtada "⏭ Sırayı Devret" ile mutfağa uğramadan sıra geçer; ürünleri tamamlanan yemek **kendiliğinden pişer** (konfeti!). | Bir turu kısaltmak. | `sehir.gd`, `harita_ekrani.gd`, `mutfak.gd` |
| **Okunurluk:** soru sorulurken fotoğraf galerisi gizlenir; masadaki yemek adları büyüdü; harita üstündeki oyuncu kartlarında puan görünür. | Kalabalık ekran dikkat dağıtıyordu. | — |
| **Dürüst görsel etiketi:** yapay zekâ ile üretilen 5 miras görselinin altında "⚠ Temsili çizim, gerçek fotoğraf değildir" yazar. | Çocuklar YZ çizimini gerçek yer sanmasın. Bu 5 görsel gerçek fotoğrafla değiştirilecek (bkz. §6). | `veri.gd` → `gorsel_kaynagi()` |
| **Hata düzeltmeleri:** galeri çerçeve gölgelendiricisindeki derleme hatası giderildi; şehir yükleme hızı için malzemeler önbelleğe alındı. | — | `veri/cerceve_ui.gdshader`, `ev.gd`, `doga.gd`... |
| **Denetim aracı:** `araclar/denetim.gd` veriyi kontrol eder, otomatik bir oyun oynar ve 21 şehri açar. CSV değiştirdikten sonra çalıştırın: `Godot... --headless --path . --script res://araclar/denetim.gd` | Hatayı jüriden önce siz bulun. | `araclar/denetim.gd` (yeni) |

**Sizin işiniz (v1.0'a kadar):** Denetim aracı, doğru şıkkın belirgin biçimde en uzun olduğu 12 soru listeliyor (150 sorunun %37'sinde doğru şık en uzun). Bu sorularda yanlış şıkları biraz uzatın ya da doğru şıkkı kısaltın; hedef %30'un altı. Çocuklar "en uzun şık doğrudur" kuralını çabuk keşfeder.

## 0-eski. v0.7'de yeni olanlar (11 Aralık – UI/UX, Şeffaf Görseller ve Monopoly Tarzı Tahta)

| Alan | v0.7'de yapılan iyileştirme |
|---|---|
| **Monopoly Tarzı Piyonlu Harita Tahtası** | 81 illi 3B kabartma Türkiye haritasının hiçbir coğrafi özelliği bozulmadan çevresine **ceviz ve pirinç işlemeli kutu oyunu tahtası çerçevesi** eklendi. **Ordu (52)** altın `★ BAŞLANGIÇ` hanesi oldu; **21 gastronomi ili** 7 coğrafi bölge renginde Monopoly tarzı durak madalyonlarıyla işaretlendi. Oyuncular **3B lake/pirinç kutu oyunu piyonlarıyla (`betikler/piyon.gd`)** temsil edilir; piyonlar komşu illere **parabolik yay çizerek zıplar**, arkalarında **altın rota izi** bırakır ve geçilebilecek **komşu iller yeşil adım halkalarıyla** parlar. |
| **Lezzet Tapu Kartı ve Oyuncu Kartları** | Haritada bir gastronomi durağının üstüne gelince sol tarafta bölge renkli **Monopoly Lezzet Tapu Kartı** (yemek görseli, 4 ürünü ve 2 miras alanı) açılır; üst çubukta tüm oyuncuların piyon rengi, konumu ve pişirdiği yemek sayısı canlı kartlarda görünür. |
| **21/21 Arka Plansız (`.png`) Stüdyo Yemek Görselleri** | Eksik 5 yemek tamamlandı; 21 coğrafi işaretli yemeğin tamamı `1024×1024` **şeffaf arka planlı (`.png`)** foto-gerçekçi bakır sahan / ceviz sunum tahtası biçiminde yenilendi. Masadaki yuvarlak ahşap tabaklarda kare fotoğraf etiketi görüntüsü kaldırıldı (`TRANSPARENCY_ALPHA`). |
| **42/42 Yüksek Çözünürlüklü Miras Görselleri** | Görseli eksik 5 miras alanı (`Ballıca Mağarası, Selimiye Camii, Uçmakdere, Spil Dağı, Dülük Tabiat Parkı`) ve düşük çözünürlüklü 8 miras alanı en az `1200–1920 piksel` yüksek çözünürlüğe yükseltildi. |
| **Kritik UI/UX Düzeltmeleri** | *Haritada Bul* mini oyununda cevabı ele veren soru kalıbı ve haritayı kapatan büyük panel düzeltildi; şehir soru ekranında şık seçilince soru metninin kaybolması önlendi; `SagPanel` ile `AltCubuk` çakışması giderildi; 3B aşçı/rehber portre kadrajı ve ışığı düzeltildi; mutfakta oyun içi **"❓ Nasıl Oynanır?"** rehberi, gölgesiz net dolap görünümü ve çoklu ekran oranı (`Anchor`) uyumu sağlandı. |

## 1. Kurulum (10 dakika)
1. godotengine.org/download adresinden **Godot 4.7.2, Standard** sürümünü indirin (".NET" olanı DEĞİL). Kurulum yok; zip'i açıp çalıştırın.
2. Godot'ta **İçe Aktar** → bu klasördeki `project.godot` dosyasını seçin.
3. ▶ (F5) ile oyunu başlatın.

## 2. Oyun nasıl oynanır?

1. Defterden **Ders modu** (3 tur) veya **Tam oyun** (5 tur) biletini seçin. **2, 3 veya 4** oyuncu puluna dokunup **Yola çık** düğmesine basın. Herkes Ordu’dan başlar.
2. Mutfakta **Sipariş Al** ile haritaya geçin. Olay kartını okuyun ve sağ alttaki **Sipariş al** puluna basın. İl adı gizlenen üç yemekten birini seçin.
3. Yemeğin ilini haritada bulun. İki deneme hakkınız var. Bulamazsanız diğer oyuncular sırayla birer deneme yapar.
4. Hedefe ulaşmak için komşu illeri seçin. Kesik kırmızı çizgi geçtiğiniz yolu gösterir. En kısa yol size Kervan Ustası bonusu kazandırır.
5. Şehirde önce lokantaya gidin. Aşçının **alışveriş listesi** dört ürünü iki durağa ayırır. Her durakta rehberin notunu okuyup soruları cevaplayın. **1–4** ile cevap verip **Enter** ile ilerleyebilirsiniz. Her alanda normalde üç soru hakkınız vardır.
6. Mutfağa dönünce tamamlanan yemekler pişer. **Masa** ile bütün tabakları, **Dolap** ile eksik ürünleri ve **Gezi pasaportum** ile damgaları görün. **Sırayı Devret** ile diğer oyuncuya geçin.
7. Son tur bittiğinde en çok lezzet puanı toplayan kazanır. Puanlar eşitse daha çok yemek pişiren öne geçer.

## 2a. v0.6'da yeni olanlar (danışman geri bildirimi, 8 Aralık)

| Geri bildirim | Ne yaptık? |
|---|---|
| Şehirlerin hepsi aynı görünüyor | Her il için **coğrafya profili** yazıldı (`veri/sehir_profilleri.csv`): zemin (çimen, ova, bozkır, kar, kurak toprak), ufuk (deniz, göl, yeşil dağ, karlı dağ, volkan, tepe, düz ova), ağaç türü (ladin, fındık, zeytin, kavak, narenciye, palmiye, fıstık, elma...), tarla (gül, bağ, pamuk, ayçiçeği, haşhaş, buğday, karpuz), nehir ve hava. Kenney evleri yerine **9 yöresel ev tipi** kodla yapıldı (`betikler/ev.gd`): Karadeniz ahşap evi, Osmanlı çıkmalı evi, Ege badanalı evi, Akdeniz taş evi, Kayseri koyu kesme taş, Konya kerpiç, Doğu taş evi (toprak dam, kışın kar), Diyarbakır **siyah bazalt** (beyaz taş şeritli), Antep krem kesme taş. |
| Tabelalar çok uzak | Giriş tabelası ve yön levhası artık **yolun hemen yanında**, kamera girişte alçaktan ve yakından bakıyor. Direkler levhanın arkasına alındı, yazılar Lora ve Source Sans 3 ile yazıldı. |
| Dokularda sıkıntı | Asıl sebep bulundu: dokularda **mipmap kapalıydı**, uzaktaki tuğla/taş karıncalanıyordu. 115 dokuda açıldı. |
| Bilgi panosunda tek resim | Miras alanında **kartpostal biçimli fotoğraf galerisi** (◀ ▶, kendiliğinden kayar) ve 3D'de 3 çerçeveli **sergi panosu**. Galeri fotoğrafları `gorseller/galeri_<plaka>_<alan sırası>_<n>.jpg`; yenisi eklenince oyun kendisi bulur. |
| Rehber anlatsın | **İki çocuk gezgin** panonun yanında bekler. İlk miras alanını kız gezgin, ikinciyi erkek gezgin tanıtır. Konuşan çocuğun portresini yuvarlak çerçevede görebilirsiniz (`miras_alanlari.csv` → `rehber`). Lokantada **aşçı** yemeği anlatır (`oyun_illeri.csv` → `bilgi`). |
| Sıralama soruları çok klasik | **Yol sınavı**: 5 oyun türü (`betikler/yol_oyunu.gd`). Aynı tür arka arkaya gelmez. Sıralamada cevaptan sonra yıllar/yükseklikler görünür. |
| Miras ürünlerini şekillendir | Her ürünün **3D şekli** var (`betikler/urun.gd`): un çuvalı, domates, biber, patlıcan, sarımsak, soğan, kâsede yoğurt/pirinç/nohut, et, kaburga, döner, peynir tekerleği, süt güğümü, ekmek, pide, tereyağı, baharat kapları, tarçın, şerbet, kadayıf, ot demeti, meşe odunu... Lokanta tezgahında, alanlardaki sehpada ve **mutfak dolabında** bu şekiller duruyor. Kazanılan ürün karakterin üstünde büyüyüp döner. |
| Soru/ürün sayısı eşit olsun | Her il **4 ürün**; her miras alanı **2 ürün + 3 soru** (`Kurallar.ALAN_URUN`, `ALAN_SORU_HAKKI`). `sorular.csv`'de `alan` sütunu eklendi: **42 alanın her birinde tam 3 soru** (126 soru) + 24 genel soru. |
| Önce lokanta | Lokanta giriş yolunun üstünde; oraya gidilmeden miras alanı düğmeleri kilitli. |
| Renkler | Kültürel miras turkuaz, doğal miras yeşil, lokanta kırmızı. Düğmeler, rozetler, panel kenarları bu renklerde. Evlerde renkli pencere kanatları ve saksı çiçekleri, yollarda arnavut kaldırımı ve renkli çiçeklikler. |

**Öğrencilere iş:** `sehir_profilleri.csv` ve `miras_alanlari.csv`'deki rehber metinleri ile yeni soruları kaynaklardan (il kültür turizm müdürlüğü, TÜRKPATENT, Kültür Portalı) **doğrulayın**; yanlış bulursanız CSV'yi düzeltin.

## 2a-eski. v0.5'te yeni olanlar (7 Aralık)
Kurallar **değişmedi**. Değişenler:

| Geri bildirim | Ne yaptık? |
|---|---|
| Çözünürlükler çok düşük | Oyun artık ekranın kendi çözünürlüğünde çiziliyor (1080p'de 1920×1080). Harita zemini 1280'den **5120 piksele** çıktı; gerçek yükselti verisinden yeniden çizildi. 3D model dokuları 512'den 1024 piksele çıktı. Kenar yumuşatma (MSAA 4x) ve doku süzme açıldı. Fotoğraflar 480'den 1600 piksele indiriliyor. |
| Yazılar okunmuyor | Başlıklarda **Lora**, diğer metinlerde **Source Sans 3** kullanılır. Bütün yazılar büyütüldü ve koyu kenarlıklı. Haritadaki il adları **sabit boyutlu**: kamera uzaklaşsa da küçülmez. |
| Haritadaki görseller kötü | Harita üstündeki bulanık fotoğraf kartları kaldırıldı. Yerine her oyun ilinde **küçük bayrak + il adı** var. Fareyi bir ilin üstüne getirince sol üstte yemeğin **büyük fotoğrafı** çıkıyor. |
| Sorular hep aynı | Soru bankası **10'dan 87 soruya** çıktı (her il için 3 soru + 24 genel soru), sıralama soruları **4'ten 14'e**. Oyun ayrıca kendisi soru üretiyor. **Bir oyunda sorulan soru tekrar sorulmuyor**; şıkların yeri her seferinde karışıyor. |
| Hareket eden karakter | Her oyuncunun **yürüyen bir karakteri** var (renkli halka ve numara ile). Haritada ile tıklayınca o ile yürüyor; şehirde fareyle tıklayarak ya da **W A S D** tuşlarıyla yürüyor. |
| Tabelalar ve mekânlar | Şehir girişinde Türkiye'deki gibi **il giriş tabelası** (plaka + "Hoş geldiniz"), miras alanlarında **lacivert turistik yer tabelası**, lokantada **"Coğrafi işaretli lezzet"** tabelası. Her miras alanı için türüne göre bir **3D yapı**: kale, cami, antik kent, köprü, medrese, türbe, anıt, manastır, höyük, dağ, göl, şelale (akan su), kanyon, delta, bahçe. |

### Şehirde nasıl oynanır?
- **Fareyle:** Yola tıklayın, karakter oraya yürür. Binaya ya da tabelaya tıklayınca oraya gider. Alttaki **Batıdaki alan / Lokanta / Doğudaki alan** düğmeleri de aynı işi yapar.
- **Parmakla (v1.1):** Yola, binaya ya da tabelaya dokunun; fareyle tıklamak gibi çalışır.
- **Klavyeyle:** W A S D (ya da ok tuşları).
- Karakter bir durağa varınca kamera o yapıya döner, sağda soru paneli açılır.

### Kendiniz deneyin (kod yazmadan)
- `veri/miras_alanlari.csv` → **`mekan`** sütunu: alanın şehirde hangi yapıyla gösterileceği. Yazılabilecekler: `kale, cami, antik, kopru, muze, medrese, turbe, anit, manastir, hoyuk, dag, gol, selale, kanyon, magara, delta, bahce, orman`. Örneğin Uzungöl için `gol` yerine `dag` yazıp farkı görün.
- `betikler/karakter.gd` → `hiz`: karakterin yürüme hızı.
- `betikler/harita.gd` → `KARAKTER_BOYU`: haritadaki karakterin büyüklüğü.
- `betikler/sehir.gd` başındaki sayılar: lokantanın, alanların ve girişin yeri (metre).

## 2b. v0.4'te gelenler: oyun 3D oldu
Oyunun kuralları **hiç değişmedi**. Değişen, görünüşü:

- **3D mutfak:** Ahşap zeminli, fayanslı bir mutfak. Solda **ocak** (üstünde tencere, altında yanan ateş, titreyen ışık), ortada örtülü **masa** ve sandalyeler, arka duvarda **malzeme dolabı**, tavanda lamba.
- **Masa:** Pişen her yemek için masaya gerçek bir **ahşap tabak** konur; tabağın içinde yemeğin fotoğrafı, üstünde adı yazar.
- **Dolap:** 21 il için 21 bölmeli raf. Toplanan her malzeme rafa renkli bir **kavanoz** olarak konur. Rafın arkasında yemeğin fotoğrafı durur (pişince tam renkli olur). Raf rengi: krem = eksik, sarı = pişirmeye hazır, yeşil = pişti. Farenizi bir rafın üstüne getirin: sağ altta o ilin malzeme listesi çıkar.
- **Kamera düğmeleri** (sağ alt): **Mutfak** (genel bakış), **Masa** (tabaklara yakın), **Dolap** (raflara yakın). Kamera yumuşakça kayar. Yemek pişince mutfak sayfasında son beş tabak görünür.
- **3D harita (oyun tahtası):** Türkiye haritası tahta bir masanın üstünde duran **kabartmalı bir oyun tahtasıdır**. Her il ayrı bir 3D parçadır ve üstünde gerçek dağlar/ovalar görünür.
  - Gidilebilecek iller **sarı** olur ve **yükselir**; üstlerinde bayrak ve il adı durur (v0.5).
  - RASTGELE'ye basınca kırmızı il **yukarı fırlayarak** iller arasında gezer.
  - Hedef il turuncu-kırmızı kalır, üstünde "HEDEF" yazar.
  - Oyuncular v0.5'te **yürüyen karakterlerdir** (v0.4'te piyondu).
  - Hedefe varınca kamera karaktere ve hedefe **yaklaşır**; karakter varınca şehir sahnesi açılır (v0.5).
  - **Fare tekerleği:** yakınlaş/uzaklaş. **Basılı tutup sürükle:** haritayı kaydır. Dokunmatik ekranda tek parmak kaydırır, iki parmak yakınlaştırır (v1.1).
- Ekran görüntüleri: `ekran_*.jpg` (v0.5, 1920×1080).

### 3D'nin 7 temel parçası (Godot'da sahne ağacında göreceğiniz adlar)
| Godot düğümü | Ne işe yarar? | Bizde nerede? |
|---|---|---|
| `Node3D` | 3D dünyada bir yer (konum, dönüş, boyut) | Masa, Ocak, Dolap grupları |
| `MeshInstance3D` | Görünen bir 3D şekil | Duvarlar, iller, kavanozlar |
| `Camera3D` | Ekrana neyin görüneceği | `Kamera` |
| `DirectionalLight3D` / `OmniLight3D` | Güneş ışığı / lamba ışığı | `Gunes`, `LambaIsigi`, `AtesIsigi` |
| `WorldEnvironment` | Ortam ışığı ve renk ayarı | `Ortam` |
| `Label3D` / `Sprite3D` | 3D dünyada yazı / fotoğraf | il adları, raf yazıları, tabelalar |
| `AnimationPlayer` | Modelin hazır hareketlerini oynatır (yürü, dur) | Karakterin içinde |
| `Area3D` | Farenin değdiğini anlayan görünmez kutu | Her rafın `FareAlani` |

Düğmeler ve yazılar hâlâ 2D'dir: `Arayuz` adlı katmandadır (CanvasLayer) ve 3D dünyanın önünde durur.

### Kendiniz deneyin (kod yazmadan, sayı değiştirerek)
- `betikler/harita.gd` başındaki `YUKSEKLIK_...` sayıları: illerin ne kadar yükseleceği. Örneğin `YUKSEKLIK_KIRMIZI := 0.6` yapın.
- `betikler/mutfak.gd` başındaki `KAMERA_YERLERI`: kameranın durduğu yer ve baktığı nokta (metre).
- Mutfakta bir eşyayı taşımak: Godot'da `mutfak.tscn`'i açın, eşyayı seçin, okları sürükleyin (W: taşı, E: döndür, R: boyut).

## 2c. v0.3'te gelenler
- **Gerçek harita:** Haritanın zemininde gerçek bir kabartma haritası var: dağlar, ovalar, göller ve akarsular görünür. İller yarı saydam boyanır, böylece altlarındaki yer şekilleri görünür. Kaynak: Natural Earth (kamu malı).
- **Fotoğraflar:** İl ekranında yemeğin fotoğrafı çıkar. Bir miras alanına gidince o alanın fotoğrafı gelir. Mutfaktaki raflarda yemeklerin soluk fotoğrafı durur, yemek pişince renklenir. Masada pişen yemekler fotoğraflarıyla görünür.
- **Görsel kaynakları:** Mutfaktaki "Kaynaklar ve lisanslar" düğmesi her fotoğrafın sahibini ve lisansını gösterir. Lisanslar bunu şart koşar: **bu ekranı ve fotoğrafların altındaki küçük yazıları silmeyin.** Tam liste: `GORSEL_KAYNAKLARI.md`.
- **Fotoğraf değiştirmek / eklemek:** Resmi `gorseller/` klasörüne, CSV'nin `gorsel` sütunundaki adla koyun ve `veri/gorsel_kaynaklari.csv`'ye bir satır ekleyin. Kendi çektiğiniz fotoğraflarda yazar olarak ekip kodunuzu yazın. İnternetten alacağınız fotoğraf **yalnızca** CC0, kamu malı, CC BY ya da CC BY-SA lisanslı olmalı.

## 3. Projenin haritası
| Dosya | Ne yapar? | Kim sorumlu |
|---|---|---|
| `veri/oyun_illeri.csv` | 21 il, coğrafi işaretli yemek ve en fazla 4 malzeme | Öğrenci 1 |
| `veri/miras_alanlari.csv` | Her ilin kültürel ve doğal miras alanları, şehirde hangi yapıyla görüneceği (`mekan`) | Öğrenci 1 |
| `veri/sorular.csv` | Çoktan seçmeli sorular (plaka 0 = genel kültür) | Öğrenci 2 |
| `veri/siralama.csv` | Sıralama soruları (öğeler DOĞRU sırayla yazılır) | Öğrenci 2 |
| `veri/iller.json` | 81 ilin sınırları ve komşuları (**elle değiştirmeyin**) | – |
| `gorseller/` | Harita zemini, yemek ve miras alanı fotoğrafları | Öğrenci 1 |
| `veri/gorsel_kaynaklari.csv` | Her fotoğrafın sahibi, lisansı ve adresi | Öğrenci 2 |
| `betikler/kurallar.gd` | Oyunun sayıları: tur sayısı, süreler, soru hakkı, ibare hızı | İkiniz birlikte |
| `betikler/oyun.gd` | Kurallar: hedef, süre, yolculuk, malzeme, pişirme, kazanan | Öğrenci 2 |
| `sahneler/mutfak.tscn` + `betikler/mutfak.gd` | 3D giriş sahnesi: ocak, masa (tabaklar), dolap, kamera görünümleri | Öğrenci 1 |
| `sahneler/raf.tscn` + `betikler/raf.gd` | Dolaptaki bir il rafı (3D: fotoğraf, yazı, kavanozlar) | Öğrenci 1 |
| `betikler/kavanoz.gd` | Malzeme kavanozunu kodla yapar | Öğrenci 1 |
| `modeller/`, `dokular/` | 3D modeller ve yüzey dokuları (CC0, Poly Haven ve Kenney) | – |
| `veri/model_kaynaklari.csv` | Her modelin/dokunun yazarı, lisansı, adresi | Öğrenci 2 |
| `sahneler/harita_ekrani.tscn` + `betikler/harita_ekrani.gd` | İbare, sıralama, yolculuk, fotoğraf önizleme | Öğrenci 2 |
| `betikler/harita.gd` | 81 ili 3D parçalara çevirir, bayraklar, karakterler, tıklanan ili bulur | (yalnız baştaki sayılar) |
| `sahneler/karakter.tscn` + `betikler/karakter.gd` | Yürüyen oyuncu karakteri | Öğrenci 2 |
| `sahneler/sehir.tscn` + `betikler/sehir.gd` | Hedef şehir: yollar, lokanta, miras alanları, sorular | Öğrenci 1 ve 2 |
| `betikler/mekan.gd` | Miras alanı türüne göre 3D yapı (kale, cami, şelale...) | Öğrenci 1 |
| `betikler/tabela.gd` | İl giriş, turistik yer ve lokanta tabelaları | Öğrenci 1 |
| `yazitipi/` | Lora ve Source Sans 3 yazı tipleri (OFL) | – |
| `betikler/veri.gd`, `betikler/kayit.gd` | Dosyaları okur; anonim oyun kaydı tutar | (dokunmanız gerekmez) |

Jüriye: **"İçerik tablolarda, kurallar bir dosyada, ekran ayrı dosyalarda."**

## 4. İçerik nasıl değiştirilir? (kod yazmadan)
CSV dosyalarını Excel'de açın. **Kaydederken "CSV UTF-8 (virgülle ayrılmış)"** seçin. Türkçe Excel noktalı virgül (;) kullanır, oyun da bunu bekler.
- **İl değiştirmek:** `oyun_illeri.csv`'de satırı değiştirin. `plaka` doğru olmalı (Ordu 52, Kayseri 38…). Haritadaki il bu plakayla bulunur.
- **Malzeme:** `malzeme1`–`malzeme4` sütunları; 3 malzemeli yemekte `malzeme4` boş kalır.
- **Soru eklemek:** `sorular.csv`'ye `plaka;soru;a;b;c;d;dogru` satırı ekleyin. `dogru` sütununa a, b, c ya da d yazın.
- Oyun ayrıca bazı soruları **kendisi üretir**: "X hangi bölgemizdedir?", "Y miras alanı hangi ilimizdedir?", "Hangisi X iline ait coğrafi işaretli bir lezzettir?" ve haritadan "İlleri kuzeyden güneye / batıdan doğuya sıralayın". Bunlar tablodaki bilgiden ve haritadan üretildiği için tablo doğruysa sorular da doğrudur.

> ⚠ **21 ilin yemekleri, malzemeleri, miras alanları ve 87 soru ÖRNEKTİR.** Her satırı TÜRKPATENT Coğrafi İşaret Platformu'ndan ve resmî kaynaklardan doğrulayın; kaynağı envanter tablosuna yazın. Listeniz farklıysa satırları kendi illerinizle değiştirin.

## 5. Oyun kaydı (öğretmen için)
Mutfaktaki **Öğretmen kayıtları** düğmesi kayıt klasörünü açar (Windows: `%APPDATA%\Godot\app_userdata\Ocak Sönmesin\`). Dosyalar Excel'de açılır: `oturum;saat;sure_sn;oyuncu;eylem;il;sonuc` (v0.8: `sure_sn` oyunun açılışından beri geçen saniye; bir turun kaç dakika sürdüğünü buradan hesaplayın). İsim yoktur. Örneğin `siralama` satırında doğru oranı, `soru_...` satırında doğru (1) / yanlış (0) yazar.

## 6. 18 Aralık'a kadar plan
| Tarih | İş | Bitti mi? |
|---|---|---|
| 3–5 Ara | Kurulum, oyunu oynayın, her dosyanın başındaki açıklamayı okuyun | ☐ |
| 6–9 Ara | Envanterden gerçek veriler: 21 il, yemekler, malzemeler, miras alanları, sorular | ☐ |
| 10–11 Ara | Mutfağı süsleyin: eşyaların yerini değiştirin, isterseniz CC0 bir 3D model ekleyin (bkz. `MODEL_KAYNAKLARI.md`) | ☐ |
| 11 Ara | **Okul bilgisayarında 3D deneme:** oyun akıcı mı? Yavaşsa öğretmene söyleyin (gölgeler kapatılabilir) | ☐ |
| 12–13 Ara | **Oyun testi 2:** bir oyun kaç dakika sürüyor? `kurallar.gd` sayılarını ayarlayın, deftere yazın | ☐ |
| 14–15 Ara | Windows için dışa aktarma (Proje → Dışa Aktar), 8 bilgisayarda deneme | ☐ |
| 16–17 Ara | **Oyun testi 3:** kullanılabilirlik ölçümü | ☐ |
| 18 Ara | **v1.0 dondurulur** | ☐ |

## 7. Jüri sorarsa
- **"Harita nereden?"** → "İl sınırlarını kamu malı bir veri setinden (Natural Earth) aldık. Dağları ve ovaları gösteren kabartmayı açık yükselti verisinden (SRTM, NOAA, Copernicus) kendimiz çizdirdik."
- **"3D modeller nereden?"** → "Poly Haven ve Kenney'den, CC0 (kamu malı) lisanslı. Kale, cami, şelale gibi yapıları basit şekillerden kendimiz kurduk. Haritanın 3D illerini ise kendimiz, gerçek il sınırlarını yukarı çekerek kodla yaptık."
- **"Karakter neden var?"** → "Oyuncu haritada ve şehirde kendi yolculuğunu görsün; il il yürümek coğrafi konumu ve komşuluğu akılda tutuyor."
- **"Neden 3D?"** → "Mutfak ve oyun tahtası gerçek bir kutu oyununa benzesin, harita yer şekilleriyle birlikte daha kolay okunsun diye."
- **"Fotoğrafların telif hakkı?"** → "Miras fotoğraflarının çoğu Wikimedia Commons'tan, serbest lisanslı; sahibini ve lisansını oyunda ve listede yazdık. Yemek görselleri ve birkaç miras görseli yapay zekâ ile üretildi; bunu beyan ettik, miras görsellerinin altında 'Temsili çizim, gerçek fotoğraf değildir' yazıyor." *(5 YZ miras görseli gerçek fotoğrafla değiştirilince bu cevabı güncelleyin.)*
- **"Adım neden yol sınavına bağlı?"** → "Bilgi, yolculukta avantaj sağlasın diye: her doğru cevap bir adım. Süre yerine adım kullandık ki yavaş tıklayan arkadaşımız geride kalmasın."
- **"Hedefi neden kartla seçiyorsunuz?"** → "Oyuncu yakın il mi, ürünlerini topladığı il mi diye düşünsün; harita okuma ve plan yapma becerisi için."
- **"Malzeme neden miras alanından toplanıyor?"** → "Yemeği, yapıldığı yerin kültürel ve doğal mirasıyla birlikte öğrensinler diye."
- **"Kodu siz mi yazdınız?"** → "İskeleti yapay zekâ desteğiyle kurduk, beyan ettik. İçeriği, sayıları ve görselleri biz değiştirdik."

## 8. Neden böyle yaptık? (3D araştırma özeti, 7 Aralık 2026)
- **Görüntüleme yöntemi "Compatibility" (uyumluluk):** Godot belgeleri bunu eski ve düşük güçlü bilgisayarlar için önerir; okul bilgisayarlarında en hızlı çalışan yöntemdir. ([Godot: Overview of renderers](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html))
- **Hazır modeller yerine az sayıda, düşük poligonlu model:** 12 model, 512 piksel dokular. Proje küçük kalır, yavaş bilgisayarda da açılır.
- **Haritayı CSG ile değil, kodla yaptık:** Godot belgeleri CSG şekillerinin işlemciyi yorduğunu ve kenarları kesişen çokgenlerde bozulduğunu söyler; 81 il için `SurfaceTool` ile bir kez şekil üretmek daha sağlam. ([CSGPolygon3D](https://docs.godotengine.org/en/stable/classes/class_csgpolygon3d.html))
- **Tıklanan ili bulmak:** Kameradan farenin altına bir "ışın" gönderilir, haritanın yüzeyiyle kesiştiği nokta bulunur, sonra 2D sürümdeki aynı "nokta hangi ilin içinde?" testi kullanılır. ([Godot: Ray-casting](https://docs.godotengine.org/en/stable/tutorials/physics/ray-casting.html))
- **Benzer bir örnek:** Strateji oyunlarında 2D haritayı 3D'ye çevirme ([Grand Strategy Devlog #2](https://medium.com/@squashfold/converting-a-2d-scene-to-3d-in-godot-grand-strategy-devlog-2-b61fbe90d73d)).
- **Işık:** Bir ortam ışığı + bir güneş + bir lamba + ocak ateşi. Gölgeler açık; çok yavaşsa `Gunes` ve `LambaIsigi` düğümlerinde "Shadow"u kapatın. ([WorldEnvironment](https://docs.godotengine.org/en/stable/classes/class_worldenvironment.html))

## 9. v0.5 araştırma özeti: yerli ve yabancı kaynaklar (7 Aralık 2026)
**Yabancı kaynaklar**
- **Yazının her uzaklıkta okunması:** `Label3D`'nin `fixed_size` ayarı yazıyı kameraya uzaklığından bağımsız aynı boyda çizer. Harita il adlarında bunu kullandık. ([Godot: Label3D](https://docs.godotengine.org/en/stable/classes/class_label3d.html))
- **Çözünürlük:** Pencere büyüdükçe görüntünün bulanıklaşmaması için "stretch mode = canvas_items, aspect = expand" önerilir. ([Godot: Multiple resolutions](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html))
- **Kenar yumuşatma:** MSAA, Compatibility görüntüleme yönteminde de çalışır ve kenarlardaki tırtıkları giderir. ([Godot: 3D antialiasing](https://docs.godotengine.org/en/stable/tutorials/3d/3d_antialiasing.html))
- **Yürüyen karakter:** Godot'nun resmî "İlk 3D oyunun" eğitimi: karakteri hareket ettirme, kamerayı takip ettirme, animasyon. ([Your first 3D game](https://docs.godotengine.org/en/stable/getting_started/first_3d_game/index.html))
- **Animasyonlar:** Modelin içindeki hazır animasyonları `AnimationPlayer` ile oynattık. ([AnimationPlayer](https://docs.godotengine.org/en/stable/classes/class_animationplayer.html))
- **Yol bulma:** Büyük oyunlar `NavigationAgent3D` kullanır. Bizim şehrimiz artı biçiminde 4 yoldan oluştuğu için daha basit bir yöntem seçtik: karakter önce meydana, sonra gideceği yola yürür. ([Godot: 3D navigation](https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_introduction_3d.html))
- **Hazır modeller:** Kenney'in "Starter Kit" paketleri (CC0): [3D Platformer](https://github.com/KenneyNL/Starter-Kit-3D-Platformer), [City Builder](https://github.com/KenneyNL/Starter-Kit-City-Builder).
- **Yükselti verisi:** [AWS Terrain Tiles](https://registry.opendata.aws/terrain-tiles/) (Mapzen). Kabartmayı bu veriden tepe gölgesi ve yüksekliğe göre renklendirme ile çizdik.

**Türkçe kaynaklar**
- Godot'nun Türkçe belgelerinde 3D'ye giriş ve düğümler ([docs.godotengine.org/tr](https://docs.godotengine.org/tr/4.x/)).
- Türkiye'de il giriş tabelalarının biçimi (beyaz zemin, il plakası) ve kahverengi **turistik yer tabelaları** için Karayolları Genel Müdürlüğü trafik işaretleri ([kgm.gov.tr](https://www.kgm.gov.tr)).
- Coğrafi işaretli ürünler için TÜRKPATENT Coğrafi İşaret Platformu ([ci.turkpatent.gov.tr](https://ci.turkpatent.gov.tr)).

**Performans notu:** Şehir sahnesi düşük poligonlu modellerden kurulduğu için okul bilgisayarlarında da akıcı olmalı. Yavaşsa: `sehir.tscn` içindeki `Gunes` düğümünde gölgeyi kapatın, `project.godot` dosyasında MSAA zaten 2x; yine yavaşsa kapatın (0).
