# Görsel kaynakları, lisanslar ve yapay zekâ beyanı

## Gezginin Defteri

`gorseller/defter/` klasöründeki dokuz temsili çizim, seçilen Gezginin Defteri tasarımından hareketle OpenAI ImageGen ile üretildi ve WebP biçiminde paketlendi.

- `defter` açılış sayfasında birlikte haritayı inceleyen iki çocuk gezgini, `sofra` aynı çocukları mutfakta gösterir. `bilet` otobüs ve tramvay seçeneklerini içerir.
- `not` kâğıt dokusunu ve bantlı kartı, `atlas` haritanın suluboya zeminini, `levha` üç boyutlu tabelaların ve sergi panosunun çizimini içerir.
- `gezgin` miras duraklarında manzarayı seyreden iki çocuğu gösterir. `rehber` panoların yanındaki iki çocuk için kullanılır. Oyun, konuşma kartlarındaki portreleri de bu çizimden alır.
- `sumela` Trabzon sayfasının solundaki manzara çizimidir. Bu çizimlerdeki ayrıntılar coğrafi ölçüm veya belge amacı taşımaz.
- Diğer miras duraklarının fonları mevcut galeriden alınır. Oyun bu fonları ekrana sığdırır ve renkleri kâğıt dokusuyla harmanlar. Sağdaki kartta görselin kaynağı veya temsili çizim uyarısı yer alır. Dosya, eser, yazar ve lisans bağlantıları [görsel kaynakları tablosundadır](veri/gorsel_kaynaklari.csv). Fotoğraflardan üretilen uyarlamalar ilgili fotoğrafın lisansına tabidir.
- Başlıklarda [Lora](https://github.com/cyrealtype/Lora-Cyrillic) ve açıklamalarda [Source Sans 3](https://github.com/adobe-fonts/source-sans) kullanılır. İkisi de SIL Open Font License 1.1 ile dağıtılır. [Lora lisansı](yazitipi/Lora-OFL.txt) ve [Source Sans 3 lisansı](yazitipi/SourceSans3-OFL.txt) projeye dâhildir.

## Şehir maketleri ve önceki görsel varlıklar

`gorseller/anadolu/` altındaki özgün oyun çizimleri OpenAI ImageGen ile üretildi ve WebP olarak paketlendi. Bu dosyalar temsili çizimlerdir. Bilgi kartlarındaki fotoğraflar, kaynakları ve temsili çizim uyarıları ayrı tutulur.

- `sofra` eski açılış sahnesidir. `portre` aşçının konuşma kartı, `ustalar` lokantanın önündeki aşçı figürü için kullanılır.
- `bahce`, `tarla`, `ufuk` ve `yoresel` ağaç, tarım ürünü, gökyüzü ve uzak dağ çizimlerini içerir.
- `doku` atlasındaki dokuz yüzey evlerde, yollarda, mutfakta ve tabelalarda kullanılır. `pazar` atlasında 16 malzeme çizimi bulunur.
- `miras` atlasında Sümela Manastırı, Selimiye Camii, Efes Celsus Kütüphanesi ve Erciyes Dağı yer alır. Bu çizimler mimari veya coğrafi ölçüm kaynağı değildir.
- `durak` kiremit çatılı miras panosuydu. `sayfa` çini köşeli rehber sayfası, `pencere` lale işlemeli fotoğraf çerçevesi, `levha` bakır kenarlı bilgi ve yönlendirme şeritleri için hazırlanmıştı. Bu dosyalar önceki sürüme aittir.
- Önceki sürümde başlıklarda [Fraunces](https://github.com/undercasetype/Fraunces) kullanılıyordu. Copyright 2018 The Fraunces Project Authors. [SIL Open Font License 1.1](yazitipi/Fraunces-OFL.txt).

## Önceki sürümden gelen içerikler
Önceki sürümdeki görseller açık lisanslı kaynaklardan (Wikimedia Commons: CC0, Kamu Malı, CC BY, CC BY-SA) veya TÜBİTAK 2204 Yapay Zekâ Beyanı kapsamında Google üretken görsel altyapısı desteğiyle özgün oyun varlığı olarak hazırlanmıştır.

- **21 Coğrafi İşaretli Yemek Görseli (`gorseller/yemek_*.png`):** `1024×1024` çözünürlüklü, arka plansız (şeffaf alfa kanallı) stüdyo bakır sahan / ceviz tahta sunumlarıdır. Her dosyanın kaynağı, yazarı ve lisansı `veri/gorsel_kaynaklari.csv` tablosunda ve oyun içindeki **"Kaynaklar ve lisanslar"** ekranında eksiksiz listelenir.
- **42 Miras Alanı ve Galeri Görseli (`gorseller/alan_*.jpg`, `galeri_*.jpg`):** Tamamı yüksek çözünürlüklü (`1200px–1920px`) kültürel ve doğal miras görselleridir. Eksik konu kalmamıştır (42/42 tam).
- **Arayüz Madalyon Rozetleri (`ui_logo_ocak.png`, `ui_muhur_ci.png`, `ui_ikon_kulturel.png`, `ui_ikon_dogal.png`):** Proje ekibi için vektörel şeffaf PNG olarak üretilmiştir.
- **Harita ve 3B Modeller:** İl sınırları Natural Earth (kamu malı), kabartma zemin Mapzen Terrain Tiles (SRTM/GMTED/ETOPO1/EU-DEM), 3B modeller ve yüzey dokuları Poly Haven ve Kenney (CC0); ayrıntılar `MODEL_KAYNAKLARI.md` ve `veri/model_kaynaklari.csv` dosyalarındadır.

> Tam ve güncel satır bazlı atıf listesi için `veri/gorsel_kaynaklari.csv` dosyasını veya oyun içindeki **Kaynaklar ve lisanslar** penceresini açabilirsiniz.
