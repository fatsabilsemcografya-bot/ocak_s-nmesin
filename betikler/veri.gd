# =====================================================================
# veri.gd  -  VERİ YÜKLEYİCİ
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# veri/ klasöründeki dosyaları okur:
#   iller.json          : 81 ilin harita sınırları ve komşuları (elle değiştirmeyin)
#   oyun_illeri.csv     : oyundaki 21 il, coğrafi işaretli yemekleri ve malzemeleri
#   miras_alanlari.csv  : her ilin kültürel ve doğal miras alanları
#   sorular.csv         : miras alanlarında sorulan çoktan seçmeli sorular
#   siralama.csv        : yol sınavı - sıralama soruları (değerler cevaptan sonra görünür)
#   karsilastirma.csv   : yol sınavı - "hangisi daha yüksek/büyük/eski?" soruları
#   eslestirme.csv      : yol sınavı - eşleştirme soruları
#   sehir_profilleri.csv: her şehrin coğrafyası (zemin, ufuk, ağaç, ev tipi, hava)
#   gorsel_kaynaklari.csv : gorseller/ klasöründeki her fotoğrafın sahibi ve lisansı
#   model_kaynaklari.csv  : modeller/ ve dokular/ klasöründeki 3D dosyaların kaynağı
# CSV ayırıcısı noktalı virgüldür (;), Türkçe Excel böyle kaydeder.
# =====================================================================
extends Node

var iller: Dictionary = {}          # plaka -> {plaka, ad, merkez, poligonlar, komsular}
var harita_boyutu: Vector2
var oyun_illeri: Dictionary = {}    # plaka -> {il, bolge, yemek, malzemeler}
var miras_alanlari: Array = []      # her biri {plaka, alan, tur}
var sorular: Array = []             # her biri {plaka, soru, a, b, c, d, dogru}
var siralama_sorulari: Array = []   # her biri {soru, ogeler, degerler}
var karsilastirma: Array = []       # her biri {grup, soru, ad, deger, birim}
var eslestirme: Array = []          # her biri {konu, soru, sol, sag}
var sehir_profilleri: Dictionary = {}  # plaka -> {zemin, ufuk, agac, ev, hava, ozel, aciklama}
var gorsel_kaynaklari: Dictionary = {}  # dosya adı -> {dosya, eser, yazar, lisans, sayfa}
var model_kaynaklari: Array = []    # 3D modeller ve dokular: {klasor, ad, yazar, lisans, sayfa, kullanim}

const BOLGELER := ["Marmara", "Ege", "Akdeniz", "İç Anadolu", "Karadeniz", "Doğu Anadolu", "Güneydoğu Anadolu"]

# v0.9: 81 ilin coğrafi bölgesi (bölge ipucu ve renklendirme için)
const BOLGE_PLAKALARI := {
	"Marmara": [10, 11, 16, 17, 22, 34, 39, 41, 54, 59, 77],
	"Ege": [3, 9, 20, 35, 43, 45, 48, 64],
	"Akdeniz": [1, 7, 15, 31, 32, 33, 46, 80],
	"İç Anadolu": [6, 18, 26, 38, 40, 42, 50, 51, 58, 66, 68, 70, 71],
	"Karadeniz": [5, 8, 14, 19, 28, 29, 37, 52, 53, 55, 57, 60, 61, 67, 69, 74, 78, 81],
	"Doğu Anadolu": [4, 12, 13, 23, 24, 25, 30, 36, 44, 49, 62, 65, 75, 76],
	"Güneydoğu Anadolu": [2, 21, 27, 47, 56, 63, 72, 73, 79],
}


# İl adına ek: ekli("Adana", "e") -> Adana'ya · ekli("Muş", "den") -> Muş'tan
# ek: "e" (nereye), "de" (nerede), "den" (nereden)
func ekli(ad: String, ek: String) -> String:
	var kucuk := ad.replace("I", "ı").replace("İ", "i").to_lower()
	var son_unlu := "e"
	for harf in kucuk:
		if harf in "aeıioöuü":
			son_unlu = harf
	if son_unlu in "aıou":                  # büyük ünlü uyumu: kalın ünlüden sonra a
		ek = ek.replace("e", "a")
	var son := kucuk.right(1)
	if ek.length() == 1 and son in "aeıioöuü":
		ek = "y" + ek                       # kaynaştırma harfi: Adana-y-a
	elif ek.begins_with("d") and son in "fstkçşhp":
		ek = "t" + ek.substr(1)             # ünsüz benzeşmesi: Muş'tan
	return ad + "'" + ek


func il_bolgesi(plaka: int) -> String:
	for b in BOLGE_PLAKALARI:
		if plaka in BOLGE_PLAKALARI[b]:
			return b
	return ""


func _ready() -> void:
	# İlk açılışta Godot temayı TTF dosyalarından önce okur.
	# Yazı tipini içe aktarma tamamlanınca, ilk sahneden önce bağla.
	var tema: Theme = load("res://veri/tema.tres")
	tema.default_font = load("res://yazitipi/kalin.tres")
	harita_yukle()
	for satir in csv_oku("res://veri/oyun_illeri.csv"):
		var malzemeler: Array = []
		for sutun in ["malzeme1", "malzeme2", "malzeme3", "malzeme4"]:
			if satir.get(sutun, "") != "":
				malzemeler.append(satir[sutun])
		oyun_illeri[int(satir["plaka"])] = {
			"plaka": int(satir["plaka"]), "il": satir["il"], "bolge": satir["bolge"],
			"yemek": satir["yemek"], "malzemeler": malzemeler, "gorsel": satir.get("gorsel", ""),
			"bilgi": satir.get("bilgi", ""), "tarif_adi": satir.get("tarif_adi", "")}
	miras_alanlari = csv_oku("res://veri/miras_alanlari.csv")
	sorular = csv_oku("res://veri/sorular.csv")
	for satir in csv_oku("res://veri/siralama.csv"):
		siralama_sorulari.append({"soru": satir["soru"],
			"ogeler": [satir["oge1"], satir["oge2"], satir["oge3"], satir["oge4"]],
			"degerler": [satir.get("deger1", ""), satir.get("deger2", ""), satir.get("deger3", ""), satir.get("deger4", "")]})
	karsilastirma = csv_oku("res://veri/karsilastirma.csv")
	eslestirme = csv_oku("res://veri/eslestirme.csv")
	for satir in csv_oku("res://veri/sehir_profilleri.csv"):
		sehir_profilleri[int(satir["plaka"])] = satir
	for satir in csv_oku("res://veri/gorsel_kaynaklari.csv"):
		gorsel_kaynaklari[satir["dosya"]] = satir
	model_kaynaklari = csv_oku("res://veri/model_kaynaklari.csv")
	print("Veri yüklendi: %d il haritası, %d oyun ili, %d soru" % [iller.size(), oyun_illeri.size(), sorular.size()])


# 81 ilin sınırlarını okur. Sınırlar açık kaynak, kamu malı bir haritadan alındı.
func harita_yukle() -> void:
	var metin := FileAccess.get_file_as_string("res://veri/iller.json")
	var json = JSON.parse_string(metin)
	harita_boyutu = Vector2(json["genislik"], json["yukseklik"])
	for il in json["iller"]:
		var poligonlar: Array = []
		for duz_liste in il["poligonlar"]:
			var noktalar := PackedVector2Array()
			for i in range(0, duz_liste.size(), 2):
				noktalar.append(Vector2(duz_liste[i], duz_liste[i + 1]))
			poligonlar.append(noktalar)
		var komsular: Array = []
		for k in il["komsular"]:
			komsular.append(int(k))
		iller[int(il["plaka"])] = {"plaka": int(il["plaka"]), "ad": il["ad"],
			"merkez": Vector2(il["merkez"][0], il["merkez"][1]),
			"poligonlar": poligonlar, "komsular": komsular}


func csv_oku(yol: String) -> Array:
	var sonuc: Array = []
	var dosya := FileAccess.open(yol, FileAccess.READ)
	if dosya == null:
		push_error("Dosya açılamadı: " + yol)
		return sonuc
	var basliklar := dosya.get_csv_line(";")
	if basliklar.size() > 0:
		basliklar[0] = basliklar[0].replace("﻿", "")  # Excel'in görünmez işareti
	while not dosya.eof_reached():
		var satir := dosya.get_csv_line(";")
		if satir.size() < basliklar.size():
			continue
		var kayit := {}
		for i in basliklar.size():
			kayit[basliklar[i].strip_edges()] = satir[i].strip_edges()
		sonuc.append(kayit)
	return sonuc


# Bir ilin miras alanlarını verir.
func ilin_alanlari(plaka: int) -> Array:
	return miras_alanlari.filter(func(a): return int(a["plaka"]) == plaka)


# ---------------------------------------------------------------------
# SORULAR
# Soru şu biçimde döner: {metin, secenekler: [4 seçenek], dogru: 0-3}
# ---------------------------------------------------------------------
func soru_sec(plaka: int, alan: String = "") -> Dictionary:
	var havuz: Array = []
	# 1) sorular.csv'den: önce BU MİRAS ALANININ soruları (her alanda 3 tane)
	for s in sorular:
		if int(s["plaka"]) == plaka and (alan == "" or s.get("alan", "") == alan):
			havuz.append(csv_sorusu(s))
	var yeni: Array = havuz.filter(func(x): return not x["metin"] in Oyun.sorulan_sorular)
	# 2) Alanın soruları bittiyse: otomatik sorular + genel kültür (plaka 0)
	if yeni.is_empty():
		var bolge: String = oyun_illeri[plaka]["bolge"]
		yeni.append(secenekli_soru("%s hangi coğrafi bölgemizdedir?" % oyun_illeri[plaka]["il"], bolge, BOLGELER))
		var tum_iller: Array = oyun_illeri.values().map(func(o): return o["il"])
		for a in ilin_alanlari(plaka):
			if not ili_ele_veriyor(a["alan"], plaka):   # "Van Kalesi hangi ilde?" cevabı söyler
				yeni.append(secenekli_soru("%s hangi ilimizdedir?" % a["alan"], oyun_illeri[plaka]["il"], tum_iller))
		# Yemek adları çoğu zaman il adını taşır; bu yüzden ad yerine malzeme sorulur
		var malzeme_sorusu := yemek_malzeme_sorusu(plaka)
		if not malzeme_sorusu.is_empty():
			yeni.append(malzeme_sorusu)
		for s in sorular:
			if int(s["plaka"]) == 0:
				yeni.append(csv_sorusu(s))
		yeni = yeni.filter(func(x): return not x["metin"] in Oyun.sorulan_sorular)
		if yeni.is_empty():
			yeni = havuz
	var secilen: Dictionary = yeni.pick_random()
	# Seçenekleri karıştır (aynı soru gelse bile A, B, C, D yerleri değişsin)
	var dogru_cevap: String = secilen["secenekler"][secilen["dogru"]]
	var karisik: Array = secilen["secenekler"].duplicate()
	karisik.shuffle()
	return {"metin": secilen["metin"], "secenekler": karisik, "dogru": karisik.find(dogru_cevap)}


func csv_sorusu(s: Dictionary) -> Dictionary:
	return {"metin": s["soru"], "secenekler": [s["a"], s["b"], s["c"], s["d"]],
		"dogru": "abcd".find(s["dogru"].to_lower())}


# Bir miras alanında toplanacak ürünler: 1. alan -> 1. ve 2. ürün, 2. alan -> 3. ve 4. ürün
func alanin_urunleri(plaka: int, alan_sirasi: int) -> Array:
	var m: Array = oyun_illeri[plaka]["malzemeler"]
	return m.slice(alan_sirasi * Kurallar.ALAN_URUN, (alan_sirasi + 1) * Kurallar.ALAN_URUN)


# Bir miras alanının galeri fotoğrafları: alan_<plaka>_<sıra>.jpg + galeri_<plaka>_<sıra>_<n>.jpg
func galeri(plaka: int, alan_sirasi: int) -> Array:
	var liste: Array = []
	var ana := "alan_%d_%d.jpg" % [plaka, alan_sirasi + 1]
	if ResourceLoader.exists("res://gorseller/" + ana):
		liste.append(ana)
	for n in range(1, 6):
		var dosya := "galeri_%d_%d_%d.jpg" % [plaka, alan_sirasi + 1, n]
		if ResourceLoader.exists("res://gorseller/" + dosya):
			liste.append(dosya)
	return liste


# İki il arasındaki EN KISA yol (komşuluklardan, genişlik öncelikli arama)
func rota(baslangic: int, bitis: int) -> Array:
	var onceki := {baslangic: 0}
	var kuyruk: Array = [baslangic]
	while not kuyruk.is_empty():
		var il: int = kuyruk.pop_front()
		if il == bitis:
			break
		for k in iller[il]["komsular"]:
			if not onceki.has(k):
				onceki[k] = il
				kuyruk.append(k)
	if not onceki.has(bitis):
		return []
	var yol: Array = [bitis]
	while yol[0] != baslangic:
		yol.push_front(onceki[yol[0]])
	return yol


# Doğru cevap + listeden 3 yanlış seçenekle soru hazırlar.
func secenekli_soru(metin: String, dogru_cevap: String, liste: Array) -> Dictionary:
	var yanlislar := liste.filter(func(x): return x != dogru_cevap)
	yanlislar.shuffle()
	var secenekler: Array = [dogru_cevap] + yanlislar.slice(0, 3)
	secenekler.shuffle()
	return {"metin": metin, "secenekler": secenekler, "dogru": secenekler.find(dogru_cevap)}


# Sıralama sorusu: {soru, ogeler (DOĞRU sırada)}
# Yarı yarıya: siralama.csv'den ya da haritadan otomatik (kuzey-güney / batı-doğu).
func siralama_sorusu_sec() -> Dictionary:
	if randf() < 0.5 and not siralama_sorulari.is_empty():
		return siralama_sorulari.pick_random()
	var plakalar: Array = oyun_illeri.keys()
	plakalar.shuffle()
	var secilen: Array = plakalar.slice(0, 4)
	if randf() < 0.5:
		secilen.sort_custom(func(a, b): return iller[a]["merkez"].y < iller[b]["merkez"].y)
		return {"soru": "İlleri KUZEYDEN GÜNEYE doğru sıralayın.", "ogeler": secilen.map(func(p): return iller[p]["ad"]), "degerler": ["", "", "", ""]}
	secilen.sort_custom(func(a, b): return iller[a]["merkez"].x < iller[b]["merkez"].x)
	return {"soru": "İlleri BATIDAN DOĞUYA doğru sıralayın.", "ogeler": secilen.map(func(p): return iller[p]["ad"]), "degerler": ["", "", "", ""]}


# ---------------------------------------------------------------------
# GÖRSELLER
# ---------------------------------------------------------------------
# gorseller/ klasöründen bir resmi yükler. Resim yoksa boş (null) döner.
func gorsel_yukle(dosya: String) -> Texture2D:
	var yol := "res://gorseller/" + dosya
	if dosya == "" or not ResourceLoader.exists(yol):
		return null
	return load(yol)


# Resmin altına yazılacak kaynak: lisans ve YZ beyanı uyumlu
func gorsel_kaynagi(dosya: String) -> String:
	if not gorsel_kaynaklari.has(dosya):
		return ""
	var k: Dictionary = gorsel_kaynaklari[dosya]
	if String(k.get("sayfa", "")).contains("wikimedia"):
		return "Fotoğraf: %s · %s · Wikimedia Commons" % [k["yazar"], k["lisans"]]
	# v0.8: Yapay zekâ ile üretilmiş görsel gerçek fotoğraf sanılmasın
	if yz_gorseli_mi(dosya):
		return "⚠ Temsili çizim (yapay zekâ ile üretildi), gerçek fotoğraf değildir"
	return "Görsel: %s · %s" % [k["yazar"], k["lisans"]]


func yz_gorseli_mi(dosya: String) -> bool:
	if not gorsel_kaynaklari.has(dosya):
		return false
	var k: Dictionary = gorsel_kaynaklari[dosya]
	return String(k.get("lisans", "")).contains("YZ") or String(k.get("yazar", "")).contains("YZ")


# ---------------------------------------------------------------------
# CEVABI ELE VEREN ADLAR
# "Tokat Kebabı", "Antep Lahmacunu", "Van Kalesi" gibi adlar ilin adını
# taşır. Bunları "hangi ilin?" sorusunda göstermek cevabı söylemek olur.
# Bu yüzden böyle sorularda ad yerine malzeme ya da ipucu kullanılır.
# ---------------------------------------------------------------------
# Türkçe küçük harf: "İ" -> "i", "I" -> "ı" (Godot'nun to_lower'ı Türkçe bilmez)
func kucuk_harf(metin: String) -> String:
	return metin.replace("İ", "i").replace("I", "ı").to_lower()


# Ad, ilin adını (ya da kısa adını: Afyon, Antep) içeriyor mu?
func ili_ele_veriyor(ad: String, plaka: int) -> bool:
	return adi_ele_veriyor(ad, oyun_illeri[plaka]["il"])


# Aynısı, il adını doğrudan alır ("Antep fıstığı" - "Gaziantep" -> true)
func adi_ele_veriyor(ad: String, il: String) -> bool:
	var il_adi := kucuk_harf(il)
	for kelime in kucuk_harf(ad).replace("'", " ").split(" ", false):
		if kelime.length() >= 3 and (il_adi.begins_with(kelime) or (kelime.length() >= 4 and il_adi.contains(kelime))):
			return true
	return false


# Yemeğin malzemelerinden ipucu: "kuzu eti, patlıcan, domates ve sivri biber"
func malzeme_ipucu(plaka: int) -> String:
	var m: Array = oyun_illeri[plaka]["malzemeler"].map(func(x): return kucuk_harf(x))
	if m.size() < 2:
		return ", ".join(m)
	return ", ".join(m.slice(0, m.size() - 1)) + " ve " + m[-1]


# Haritada / soruda yemeği anlatan ifade. Adı ili ele vermiyorsa adıyla,
# veriyorsa malzemeleriyle anlatılır.
func yemek_ipucu(plaka: int) -> String:
	var o: Dictionary = oyun_illeri[plaka]
	if not ili_ele_veriyor(o["yemek"], plaka):
		return "Coğrafi işaretli %s" % o["yemek"]
	return "Malzemeleri %s olan coğrafi işaretli yemek" % malzeme_ipucu(plaka)


# Herkesin kullandığı malzemeler soruda ayırt edici olmaz
const SIRADAN_MALZEMELER := ["tuz", "un", "tereyağı", "soğan", "sarımsak", "domates", "kıyma"]


func ayirt_edici_mi(malzeme: String) -> bool:
	return not kucuk_harf(malzeme) in SIRADAN_MALZEMELER


# "Tokat'ın coğrafi işaretli lezzetinde hangisi kullanılır?" (doğru: o yemeğin
# ayırt edici bir malzemesi; yanlışlar: o yemekte OLMAYAN başka malzemeler)
func yemek_malzeme_sorusu(plaka: int) -> Dictionary:
	var o: Dictionary = oyun_illeri[plaka]
	var kendi: Array = o["malzemeler"].map(func(x): return kucuk_harf(x))
	var dogrular: Array = o["malzemeler"].filter(ayirt_edici_mi)
	if dogrular.is_empty():          # hepsi sıradan malzemeyse (ör. un, kıyma, soğan) biri sorulur
		dogrular = o["malzemeler"].duplicate()
	if dogrular.is_empty():
		return {}
	var yanlislar: Array = []
	for p in oyun_illeri:
		for m in oyun_illeri[p]["malzemeler"]:
			if ayirt_edici_mi(m) and not kucuk_harf(m) in kendi and not m in yanlislar:
				yanlislar.append(m)
	var metin := "%s ilinin coğrafi işaretli lezzetinde hangi malzeme kullanılır?" % o["il"]
	return secenekli_soru(metin, dogrular.pick_random(), yanlislar)

