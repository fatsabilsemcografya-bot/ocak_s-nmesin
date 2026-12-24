# =====================================================================
# olcme.gd  -  ÖLÇME MODÜLÜ: ÖN TEST / SON TEST / KALICILIK (v1.0)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Bu dosya ekran çizmez; test sorularını okur, cevapları saklar, puanlar,
# başka bilgisayarların sonuçlarını birleştirir.
#   Ekranlar: ogretmen.gd (öğretmen paneli), uygulama.gd (öğrenci girişi),
#             test_ekrani.gd (test), harita_etkinligi.gd (oyunsuz etkinlik),
#             katilim.gd + sunucu.gd + qr.gd (telefonla, QR kodla katılma)
#
# İSİM YAZILMAZ. Her öğrencinin bir KODU vardır: şube harfi + numara (X07).
# Aynı öğrenci ön testte, son testte ve kalıcılıkta AYNI kodu kullanır;
# kazanım puanı (son - ön) bu sayede hesaplanır. Kod-isim listesi yalnızca
# öğretmende, kâğıtta durur.
# =====================================================================
extends Node

const EN_KISA_SIFRE := 6            # öğretmen şifresi en az kaç karakter olsun
const TEST_SURESI_DK := 40           # her testin süresi (dakika)
const EN_COK_OGRENCI := 40           # bir şubede en çok kaç kod olsun
const SUBELER := ["X", "Y"]          # iki araştırma şubesi (hangisinin oyun grubu olduğu kurayla belli olur)
const PILOT := "P"                   # soruların denendiği üçüncü şube (yalnızca test çözer)

# Uygulamanın aşamaları
const ASAMALAR := {
	"on": "ÖN TEST",
	"oyun": "OYUN",
	"harita": "HARİTA ETKİNLİĞİ",
	"son": "SON TEST",
	"kalici": "KALICILIK TESTİ",
}
const TESTLER := ["on", "son", "kalici"]     # bu aşamalarda başarı testi çözülür

const KLASOR := "user://olcme/"
const AYAR_DOSYASI := KLASOR + "ayarlar.json"
const SIFRE_DOSYASI := KLASOR + "sifre.json"     # öğretmen şifresinin özeti (şifrenin kendisi yazılmaz)
const SONUC_DOSYASI := KLASOR + "testler.csv"
const GORUS_DOSYASI := KLASOR + "gorusler.csv"
const DIS_OYUN_DOSYASI := KLASOR + "oyun_kayitlari.csv"   # başka bilgisayarlardan eklenen oyun kayıtları
const SILINEN_DOSYASI := KLASOR + "silinenler.csv"        # silinen testler burada kalır
const GORUS_BASLIK := "bilgisayar;kod;tarih;soru1;soru2;soru3;soru4"
const OYUN_BASLIK := "bilgisayar;tarih;oturum;saat;sure_sn;oyuncu;eylem;il;sonuc"

var sorular: Array = []        # testte kullanılan sorular (test_sorulari.csv, kullan = evet)
var form_no: String = ""       # soruların özeti; sorular değişirse bu da değişir
var asama: String = ""         # açık olan aşama ("" = serbest oyun, araştırma dışı)
var sube: String = "X"         # şu an laboratuvarda olan şube
var oyun_subesi: String = ""   # kurada oyun grubu çıkan şube ("" = henüz kura çekilmedi)
var bilgisayar: String = ""    # bu bilgisayarın kısa adı (ör. B482)
var oyuncu_kodlari: Array = [] # oyun aşamasında bu bilgisayarda oynayanların kodları (oyuncu sırasıyla)
var ogrenci_sayisi: Dictionary = {}   # grup harfi -> kaç öğrenci (yoksa EN_COK_OGRENCI)
var aktif_kod: String = ""     # şu an test çözen öğrencinin kodu


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(KLASOR)
	sorular = Veri.csv_oku("res://veri/test_sorulari.csv").filter(func(s): return s["kullan"] == "evet")
	var hepsi := ""
	for s in sorular:
		hepsi += s["soru"] + s["a"] + s["b"] + s["c"] + s["d"] + s["dogru"]
	form_no = hepsi.md5_text().left(5)
	ayarlari_yukle()


# ---------------------------------------------------------------------
# AYARLAR (program kapanıp açılınca aşama unutulmasın)
# ---------------------------------------------------------------------
func ayarlari_yukle() -> void:
	var a = null
	if FileAccess.file_exists(AYAR_DOSYASI):
		a = JSON.parse_string(FileAccess.get_file_as_string(AYAR_DOSYASI))
	if a is Dictionary:
		asama = a.get("asama", "")
		sube = a.get("sube", "X")
		oyun_subesi = a.get("oyun_subesi", "")
		bilgisayar = a.get("bilgisayar", "")
		oyuncu_kodlari = a.get("oyuncu_kodlari", [])
		ogrenci_sayisi = a.get("ogrenci_sayisi", {})
	if bilgisayar == "":
		bilgisayar = "B%d" % randi_range(100, 999)
		ayarlari_kaydet()


func ayarlari_kaydet() -> void:
	var dosya := FileAccess.open(AYAR_DOSYASI, FileAccess.WRITE)
	if dosya:
		dosya.store_string(JSON.stringify({"asama": asama, "sube": sube, "oyun_subesi": oyun_subesi,
			"bilgisayar": bilgisayar, "oyuncu_kodlari": oyuncu_kodlari, "ogrenci_sayisi": ogrenci_sayisi}))


# ---------------------------------------------------------------------
# ÖĞRETMEN ŞİFRESİ
# Şifre kodda durmaz; öğretmen paneli ilk açtığında kendisi belirler.
# Dosyaya şifre değil, geri çevrilemeyen özeti (SHA-256) yazılır.
# "Tuz" rastgele bir ektir: aynı şifre her bilgisayarda farklı özet verir.
# Şifre unutulursa SIFRE_DOSYASI silinir; test sonuçları silinmez.
# ---------------------------------------------------------------------
func sifre_var_mi() -> bool:
	return FileAccess.file_exists(SIFRE_DOSYASI)


func sifre_ozeti(sifre: String, tuz: String) -> String:
	var ozet := tuz + sifre
	for i in 20000:     # çok kez tekrarlanır ki deneyerek bulmak yavaşlasın
		ozet = (tuz + ozet).sha256_text()
	return ozet


# false = dosyaya yazılamadı
func sifre_belirle(sifre: String) -> bool:
	var tuz := Crypto.new().generate_random_bytes(16).hex_encode()
	var dosya := FileAccess.open(SIFRE_DOSYASI, FileAccess.WRITE)
	if dosya == null:
		return false
	dosya.store_string(JSON.stringify({"tuz": tuz, "ozet": sifre_ozeti(sifre, tuz)}))
	return dosya.get_error() == OK


func sifre_dogru_mu(sifre: String) -> bool:
	if not sifre_var_mi():
		return false
	var k = JSON.parse_string(FileAccess.get_file_as_string(SIFRE_DOSYASI))
	return k is Dictionary and k.has("tuz") and k.has("ozet") and sifre_ozeti(sifre, k["tuz"]) == k["ozet"]


# Etkin gruptaki bütün kodlar: ["X01", "X02", ...]
func grup_kodlari() -> Array:
	return range(1, int(ogrenci_sayisi.get(sube, EN_COK_OGRENCI)) + 1).map(kod_yap)


func kod_yap(numara: int) -> String:
	return "%s%02d" % [sube, numara]


# "X07" biçiminde mi?
func kod_gecerli_mi(kod: String) -> bool:
	return kod.length() == 3 and kod[0] in SUBELER + [PILOT] and kod.substr(1).is_valid_int() \
		and int(kod.substr(1)) >= 1 and int(kod.substr(1)) <= EN_COK_OGRENCI


func grup_adi(sube_harfi: String) -> String:
	if sube_harfi == PILOT:
		return "pilot"
	if oyun_subesi == "":
		return ""
	return "oyun" if sube_harfi == oyun_subesi else "kontrol"


# ---------------------------------------------------------------------
# PUANLAMA: her doğru 1 puan, yanlış ve boş 0 puan
# cevaplar: soru sayısı kadar harf, ör. ["a", "-", "c", ...]  ("-" = boş)
# ---------------------------------------------------------------------
func puanla(cevaplar: Array) -> Dictionary:
	var puan := {"A": 0, "B": 0, "toplam": 0, "bos": 0}
	for i in sorular.size():
		if cevaplar[i] == "-":
			puan["bos"] += 1
		elif cevaplar[i] == sorular[i]["dogru"]:
			puan[sorular[i]["bolum"]] += 1
			puan["toplam"] += 1
	return puan


# ---------------------------------------------------------------------
# TEST SONUÇLARI (testler.csv: her satır bir öğrencinin bir testi)
# ---------------------------------------------------------------------
func sonuc_basligi() -> String:
	var b := "form;kod;sube;asama;tarih;saat;sure_sn;A_dogru;B_dogru;toplam;bos;bilgisayar"
	for i in sorular.size():
		b += ";s%d" % (i + 1)
	return b


func sonuclar() -> Array:
	if not FileAccess.file_exists(SONUC_DOSYASI):
		return []
	return Veri.csv_oku(SONUC_DOSYASI)


# Bir öğrencinin bir testteki sonucu ({} = çözmemiş)
func sonuc_bul(kod: String, test: String, liste: Array = sonuclar()) -> Dictionary:
	for s in liste:
		if s["kod"] == kod and s["asama"] == test:
			return s
	return {}


# Kaydeder. Aynı kod aynı testi daha önce çözdüyse KAYDETMEZ, false döndürür.
func sonuc_kaydet(kod: String, test: String, cevaplar: Array, sure_sn: int, kaynak: String = "") -> bool:
	if not sonuc_bul(kod, test).is_empty():
		return false
	var p := puanla(cevaplar)
	var satir := [form_no, kod, kod[0], test, Time.get_date_string_from_system(), Time.get_time_string_from_system(),
		sure_sn, p["A"], p["B"], p["toplam"], p["bos"], bilgisayar if kaynak == "" else kaynak]
	return satir_ekle(SONUC_DOSYASI, sonuc_basligi(), ";".join((satir + cevaplar).map(func(x): return str(x))))


func sonuc_sil(kod: String, test: String) -> void:
	var kalan: Array = []
	for s in sonuclar():
		var satir := ";".join(s.values())
		if s["kod"] == kod and s["asama"] == test:
			satir_ekle(SILINEN_DOSYASI, sonuc_basligi(), satir)   # yanlışlıkla silinirse buradan bulunur
		else:
			kalan.append(satir)
	dosya_yaz(SONUC_DOSYASI, sonuc_basligi(), kalan)


# ---------------------------------------------------------------------
# YARIM KALAN TEST (elektrik giderse cevaplar kaybolmasın)
# ---------------------------------------------------------------------
func yarim_yolu(kod: String) -> String:
	return KLASOR + "yarim_%s_%s.json" % [kod, asama]


func yarim_kaydet(kod: String, cevaplar: Array, kalan_sn: float) -> void:
	var dosya := FileAccess.open(yarim_yolu(kod), FileAccess.WRITE)
	if dosya:
		dosya.store_string(JSON.stringify({"form": form_no, "cevaplar": cevaplar, "kalan_sn": kalan_sn}))


func yarim_oku(kod: String) -> Dictionary:
	if not FileAccess.file_exists(yarim_yolu(kod)):
		return {}
	var y = JSON.parse_string(FileAccess.get_file_as_string(yarim_yolu(kod)))
	if y is Dictionary and y.get("form", "") == form_no and y.get("cevaplar", []).size() == sorular.size():
		return y
	return {}


func yarim_sil(kod: String) -> void:
	if FileAccess.file_exists(yarim_yolu(kod)):
		DirAccess.remove_absolute(yarim_yolu(kod))


# ---------------------------------------------------------------------
# GÖRÜŞ FORMU (yalnızca oyun grubu, son testten sonra)
# ---------------------------------------------------------------------
func gorus_istenir_mi(kod: String) -> bool:
	return asama == "son" and kod[0] == oyun_subesi


func gorus_kaydet(kod: String, cevaplar: Array) -> void:
	var temiz: Array = cevaplar.map(func(c): return c.replace(";", ",").replace("\n", " ").replace("\"", "'").strip_edges())
	satir_ekle(GORUS_DOSYASI, GORUS_BASLIK, ";".join([bilgisayar, kod, Time.get_date_string_from_system()] + temiz))


# ---------------------------------------------------------------------
# OYUN KAYDI: hangi oyuncu hangi kod? (kayit.gd dosyasına yazılır)
# ---------------------------------------------------------------------
func oyuncu_kodlarini_yaz() -> void:
	if asama != "oyun" or oyuncu_kodlari.size() != Oyun.oyuncular.size():
		return
	for i in oyuncu_kodlari.size():
		Kayit.yaz(i + 1, "oyuncu_kodu", "", oyuncu_kodlari[i])


# Bu bilgisayardaki ve eklenen bütün oyun kayıtlarının satırları
func oyun_satirlari() -> Array:
	var satirlar: Array = dosya_satirlari(DIS_OYUN_DOSYASI)
	for ad in DirAccess.get_files_at("user://"):
		if not (ad.begins_with("kayit_") and ad.ends_with(".csv")):
			continue
		var tarih := ad.trim_prefix("kayit_").left(10)
		for s in dosya_satirlari("user://" + ad):
			# Yalnızca bugünkü biçimdeki kayıtlar (7 sütun); çok eski sürümlerinki alınmaz
			if s.count(";") == 6:
				satirlar.append("%s;%s;%s" % [bilgisayar, tarih, s])
	return satirlar


# Bir öğrencinin oynadığı oyunlarda varılan farklı il sayısı (kod -> sayı)
func gorulen_il_sayilari() -> Dictionary:
	var oturumlar := {}    # oturum -> o an oynayan kodlar
	var iller := {}        # kod -> {il: true}
	var baslik := OYUN_BASLIK.split(";")
	for satir in oyun_satirlari():
		var h: PackedStringArray = satir.split(";")
		var oturum := h[0] + h[1] + h[2]
		var eylem := h[baslik.find("eylem")]
		if eylem in ["oyun_basladi", "kayit_yuklendi"]:
			oturumlar[oturum] = []
		elif eylem == "oyuncu_kodu":
			oturumlar.get_or_add(oturum, []).append(h[baslik.find("sonuc")])
		elif eylem == "vardi":
			for kod in oturumlar.get(oturum, []):
				iller.get_or_add(kod, {})[h[baslik.find("il")]] = true
	var sayilar := {}
	for kod in iller:
		sayilar[kod] = iller[kod].size()
	return sayilar


# ---------------------------------------------------------------------
# ANALİZ TABLOSU: her satır bir öğrenci
# ---------------------------------------------------------------------
func ozet_basligi() -> String:
	return "kod;sube;grup;on_A;on_B;on_toplam;son_A;son_B;son_toplam;kalici_A;kalici_B;kalici_toplam;kazanim_A;kazanim_B;kazanim_toplam;gorulen_il"


func ozet_satirlari() -> Array:
	var liste := sonuclar()
	var iller := gorulen_il_sayilari()
	var kodlar: Array = []
	for s in liste:
		if not s["kod"] in kodlar:
			kodlar.append(s["kod"])
	kodlar.sort()
	var satirlar: Array = []
	for kod in kodlar:
		var h: Array = [kod, kod[0], grup_adi(kod[0])]
		for test in TESTLER:
			var s := sonuc_bul(kod, test, liste)
			for sutun in ["A_dogru", "B_dogru", "toplam"]:
				h.append(s.get(sutun, ""))
		for k in 3:     # kazanım = son test - ön test (ikisi de varsa)
			h.append(str(int(h[6 + k]) - int(h[3 + k])) if h[3 + k] != "" and h[6 + k] != "" else "")
		h.append(str(iller.get(kod, "")))
		satirlar.append(";".join(h))
	return satirlar


# ---------------------------------------------------------------------
# DIŞARI VERME VE BİRLEŞTİRME (USB bellekle bilgisayardan bilgisayara)
# ---------------------------------------------------------------------
# Seçilen klasörün içine yeni bir klasör açar, 4 dosya yazar. "" = yazılamadı
func disa_ver(hedef_klasor: String) -> String:
	var zaman := Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	var yol := hedef_klasor.path_join("olcme_%s_%s" % [bilgisayar, zaman])
	if DirAccess.make_dir_recursive_absolute(yol) != OK:
		return ""
	var tamam := dosya_yaz(yol.path_join("testler.csv"), sonuc_basligi(), dosya_satirlari(SONUC_DOSYASI))
	tamam = dosya_yaz(yol.path_join("gorusler.csv"), GORUS_BASLIK, dosya_satirlari(GORUS_DOSYASI)) and tamam
	tamam = dosya_yaz(yol.path_join("oyun_kayitlari.csv"), OYUN_BASLIK, oyun_satirlari()) and tamam
	tamam = dosya_yaz(yol.path_join("analiz_tablosu.csv"), ozet_basligi(), ozet_satirlari()) and tamam
	return yol if tamam else ""


# Başka bilgisayardan gelen dosyaları ekler. Döndürür: ekranda gösterilecek açıklama
func dosyalari_ekle(yollar: PackedStringArray) -> String:
	var eklenen := 0
	var ayni := 0
	var uyarilar: Array = []
	for yol in yollar:
		var baslik := dosya_basligi(yol)
		if baslik.begins_with("form;kod;"):
			var liste := sonuclar()
			for s in Veri.csv_oku(yol):
				if not kod_gecerli_mi(s["kod"]) or not s["asama"] in TESTLER:
					uyarilar.append("Tanınmayan kod: %s" % s["kod"])
				elif s["form"] != form_no:
					uyarilar.append("%s: soruları farklı bir test, eklenmedi" % s["kod"])
				else:
					var eski := sonuc_bul(s["kod"], s["asama"], liste)
					if eski.is_empty():
						satir_ekle(SONUC_DOSYASI, sonuc_basligi(), ";".join(s.values()))
						liste.append(s)
						eklenen += 1
					elif eski.values() == s.values():
						ayni += 1
					else:
						uyarilar.append("%s iki kez %s çözmüş (%s ve %s); ilki kaldı" % [
							s["kod"], ASAMALAR[s["asama"]], eski["bilgisayar"], s["bilgisayar"]])
		elif baslik == GORUS_BASLIK or baslik == OYUN_BASLIK:
			var hedef := GORUS_DOSYASI if baslik == GORUS_BASLIK else DIS_OYUN_DOSYASI
			var var_olan := {}
			for s in (dosya_satirlari(GORUS_DOSYASI) if baslik == GORUS_BASLIK else oyun_satirlari()):
				var_olan[s] = true
			for s in dosya_satirlari(yol):
				if not var_olan.has(s):
					satir_ekle(hedef, baslik, s)
		elif not yol.get_file().begins_with("analiz_tablosu"):
			uyarilar.append("%s bir ölçme dosyası değil" % yol.get_file())
	var metin := "%d test eklendi, %d test zaten vardı." % [eklenen, ayni]
	if not uyarilar.is_empty():
		metin += "\nDİKKAT:\n" + "\n".join(uyarilar.slice(0, 12))
		if uyarilar.size() > 12:
			metin += "\n... ve %d uyarı daha" % (uyarilar.size() - 12)
	return metin


# ---------------------------------------------------------------------
# DOSYA YARDIMCILARI
# ---------------------------------------------------------------------
# Dosyanın sonuna bir satır ekler; dosya yoksa başlığıyla birlikte oluşturur.
func satir_ekle(yol: String, baslik: String, satir: String) -> bool:
	if not FileAccess.file_exists(yol):
		return dosya_yaz(yol, baslik, [satir])
	var dosya := FileAccess.open(yol, FileAccess.READ_WRITE)
	if dosya == null:
		return false
	dosya.seek_end()
	return dosya.store_line(satir)


func dosya_yaz(yol: String, baslik: String, satirlar: Array) -> bool:
	var dosya := FileAccess.open(yol, FileAccess.WRITE)
	if dosya == null:
		return false
	dosya.store_string(char(0xFEFF))   # Excel Türkçe harfleri doğru göstersin
	dosya.store_line(baslik)
	for s in satirlar:
		dosya.store_line(s)
	return dosya.get_error() == OK


func dosya_metni(yol: String) -> PackedStringArray:
	if not FileAccess.file_exists(yol):
		return PackedStringArray()
	return FileAccess.get_file_as_string(yol).replace(char(0xFEFF), "").replace("\r", "").split("\n", false)


func dosya_basligi(yol: String) -> String:
	var satirlar := dosya_metni(yol)
	return satirlar[0] if satirlar.size() > 0 else ""


# Başlık dışındaki satırlar
func dosya_satirlari(yol: String) -> Array:
	return Array(dosya_metni(yol)).slice(1)
