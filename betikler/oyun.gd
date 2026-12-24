# =====================================================================
# oyun.gd  -  OYUNUN KURALLARI VE DURUMU
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# OYUN NASIL OYNANIR? (v0.9)
#   1. Herkes Ordu'dan yola çıkar. Her turun başında bir OLAY KARTI açılır.
#   2. SİPARİŞ: "Sipariş Al" deyince kırmızı ışık illerde koşar, 3 sipariş
#      kartı açılır. Kartta yemeğin fotoğrafı var ama il adı GİZLİ.
#   3. İLİ BUL: Oyuncu yemeğin ilini haritada bulur (2 tıklama hakkı).
#      Yanlışta "sıcak/soğuk" ipucu gelir. Bulamazsa öteki oyuncular
#      sırayla KAPMA hakkı kazanır.
#   4. ROTA: Komşu illere tıklayarak Ordu'dan hedefe rota çizilir; piyon
#      zıplar. En kısa rotayı bulan "Kervan Ustası" olur.
#   5. ŞEHİR: Önce LOKANTA, sonra iki miras alanı. Doğru cevaba rehber
#      yöre pazarından bir ürün hediye eder, pasaporta da DAMGA basılır.
#   6. MUTFAK: Ürünleri tamamlanan yemek kendiliğinden pişer.
#   7. En çok LEZZET PUANI toplayan kazanır.
# =====================================================================
extends Node

const OYUNCU_RENKLERI := [Color(0.9, 0.15, 0.1), Color(0.1, 0.4, 0.95), Color(0.1, 0.7, 0.25), Color(0.65, 0.2, 0.8)]
const OYUNCU_RENK_ADLARI := ["Kırmızı", "Mavi", "Yeşil", "Mor"]
const KAYIT_DOSYASI := "user://oyun_kaydi.json"
const MASKESIZ_ILK_KELIMELER := ["İskender"]   # yer adı olmayan yemek adı başları (gizlenmez)

var oyuncular: Array = []    # her oyuncu: {no, konum, dolap, yemekler, bonus, seri, sefler, damgalar}
                             #   dolap: plaka -> toplanan malzemeler listesi
                             #   yemekler: pişirilen yemeklerin plakaları
                             #   bonus: yemek/ürün dışındaki ek puanlar
                             #   damgalar: gezi pasaportundaki "plaka_alanSirasi" damgaları
var sira: int = 0            # sırası gelen oyuncu (0'dan başlar)
var tur: int = 1
var hedef: int = 0           # bu sıradaki sipariş ili (plaka)
var alan_kalan_soru: Dictionary = {}  # miras alanı adı -> o alanda kalan soru hakkı
var lokanta_goruldu: bool = false     # bu şehirde lokantaya gidildi mi? (önce lokanta!)
var yola_cikti: bool = false # bu sırada sipariş alındı mı?
var oyun_bitti: bool = false
var sorulan_sorular: Array = []  # bu oyunda sorulmuş soruların metni (aynı soru tekrar gelmesin)
var ders_modu: bool = false  # true: 3 tur (40 dk), false: 5 tur
var olay: Dictionary = {}    # bu turun olay kartı {kod, baslik, metin, bolge}
var olay_gosterilecek: bool = false   # yeni olay kartı ekranda henüz gösterilmedi mi?
var sira_gosterilecek: bool = false   # "Sıra Oyuncu X'te" afişi gösterilmedi mi?
var son_bolge_sefleri: Array = []     # son pişirmede kazanılan "Bölge Şefi" bölgeleri
var son_gunun_lezzeti: bool = false   # son pişirmede günün lezzeti pişti mi?

# İli bulma aşamasının durumu
var bul_deneme: int = 0              # sırası gelen oyuncunun kaç kez tıkladığı
var bul_baslangic_ms: int = 0        # sipariş kartının seçildiği an


func yeni_oyun(oyuncu_sayisi: int, ders: bool = false) -> void:
	oyuncular.clear()
	for i in oyuncu_sayisi:
		oyuncular.append(yeni_oyuncu(i + 1))
	ders_modu = ders
	sira = 0
	tur = 1
	hedef = 0
	yola_cikti = false
	oyun_bitti = false
	sorulan_sorular.clear()
	olay = {}
	olay_cek()
	sira_gosterilecek = true
	Kayit.yaz(0, "oyun_basladi", "", "%d oyuncu, %s" % [oyuncu_sayisi, "ders modu" if ders else "tam oyun"])
	Olcme.oyuncu_kodlarini_yaz()   # v1.0: ölçme sırasında oyuncuların kodları (isim değil)
	kaydet()


func yeni_oyuncu(no: int) -> Dictionary:
	return {"no": no, "konum": Kurallar.BASLANGIC_PLAKA, "dolap": {}, "yemekler": [],
		"bonus": 0, "seri": 0, "sefler": [], "damgalar": []}


func tur_sayisi() -> int:
	return Kurallar.DERS_TUR_SAYISI if ders_modu else Kurallar.TUR_SAYISI


func aktif() -> Dictionary:
	return oyuncular[sira]


func il_adi(plaka: int) -> String:
	return Veri.iller[plaka]["ad"]


func oyuncu_adi(i: int = -1) -> String:
	if i < 0:
		i = sira
	return "Oyuncu %d (%s)" % [i + 1, OYUNCU_RENK_ADLARI[i % 4]]


# --- OLAY KARTLARI ---------------------------------------------------
func olay_cek() -> void:
	var secilen: Dictionary = Kurallar.OLAYLAR.pick_random().duplicate()
	if olay.get("kod", "") != "" and Kurallar.OLAYLAR.size() > 1:
		while secilen["kod"] == olay["kod"]:   # aynı olay art arda gelmesin
			secilen = Kurallar.OLAYLAR.pick_random().duplicate()
	if secilen["kod"] == "festival":
		var bolgeler: Array = []
		for p in Veri.oyun_illeri:
			if not Veri.oyun_illeri[p]["bolge"] in bolgeler:
				bolgeler.append(Veri.oyun_illeri[p]["bolge"])
		secilen["bolge"] = bolgeler.pick_random()
	secilen["metin"] = String(secilen["metin"]).replace("{bolge}", secilen.get("bolge", ""))
	olay = secilen
	olay_gosterilecek = true
	Kayit.yaz(0, "olay", "", secilen["kod"])


func olay_mu(kod: String) -> bool:
	return olay.get("kod", "") == kod


# --- GÜNÜN LEZZETİ (her gün başka bir yemek, sınıf panosu için) -------
func gunun_lezzeti() -> int:
	var tarih := Time.get_date_dict_from_system()
	var anahtarlar: Array = Veri.oyun_illeri.keys()
	anahtarlar.sort()
	var gun: int = tarih["year"] * 372 + tarih["month"] * 31 + tarih["day"]
	return anahtarlar[gun % anahtarlar.size()]


# --- 2. SİPARİŞ KARTLARI ---------------------------------------------
# Seçilebilir iller: oyundaki 21 il; bulunduğun il ve yemeğini zaten yaptığın iller hariç.
func secilebilir_iller() -> Array:
	var oyuncu := aktif()
	return Veri.oyun_illeri.keys().filter(func(p): return p != oyuncu["konum"] and not p in oyuncu["yemekler"])


func mesafe(a: int, b: int) -> int:
	return maxi(0, Veri.rota(a, b).size() - 1)


# Sipariş kartında ve "İli bul" görevinde yemeğin adı ili ele vermesin.
# Eskiden il adı "▢▢▢" ile kapatılıyordu; yazı tipinde bu işaret olmadığı için
# ekranda "?" çıkıyordu. Artık yemeği anlatan bir "tarif adı" gösterilir
# (veri/oyun_illeri.csv, tarif_adi sütunu; öğrenciler değiştirebilir).
# Sütun boşsa ve yemeğin adı ili ele vermiyorsa (ör. İskender Kebabı) gerçek ad yazılır.
func maskeli_ad(plaka: int) -> String:
	var il: Dictionary = Veri.oyun_illeri[plaka]
	var tarif: String = il.get("tarif_adi", "")
	if tarif != "" and not Veri.ili_ele_veriyor(tarif, plaka):
		return tarif
	if not Veri.ili_ele_veriyor(il["yemek"], plaka) and il["yemek"].split(" ")[0] in MASKESIZ_ILK_KELIMELER:
		return il["yemek"]
	return "Gizemli Lezzet"


# Görev kartında adın altına yazılan malzeme ipucu
func malzeme_ipucu(plaka: int) -> String:
	return "Malzemeler: " + ", ".join(Veri.oyun_illeri[plaka]["malzemeler"])


# 3 kart: biri ürün toplamaya başlanmış il (varsa), festival turunda biri
# festival bölgesinden, varsa biri günün lezzeti; gerisi rastgele.
func kart_cek() -> Array:
	var oyuncu := aktif()
	var havuz := secilebilir_iller()
	havuz.shuffle()
	var kartlar: Array = []
	var ekle := func(liste: Array):
		for p in liste:
			if not p in kartlar and kartlar.size() < Kurallar.KART_SAYISI:
				kartlar.append(p)
				return
	ekle.call(havuz.filter(func(p): return oyuncu["dolap"].has(p)))
	if olay_mu("festival"):
		ekle.call(havuz.filter(func(p): return Veri.oyun_illeri[p]["bolge"] == olay.get("bolge", "")))
	if randf() < 0.5:
		ekle.call(havuz.filter(func(p): return p == gunun_lezzeti()))
	for p in havuz:
		if kartlar.size() >= Kurallar.KART_SAYISI:
			break
		if not p in kartlar:
			kartlar.append(p)
	kartlar.shuffle()
	return kartlar


func siparis_sec(plaka: int) -> void:
	hedef = plaka
	yola_cikti = true
	bul_deneme = 0
	bul_baslangic_ms = Time.get_ticks_msec()
	Kayit.yaz(aktif()["no"], "siparis", il_adi(plaka), Veri.oyun_illeri[plaka]["yemek"])
	kaydet()


# --- 3. İLİ BUL --------------------------------------------------------
# Geride kalan oyuncu (puanı en düşük olan, herkes eşit değilse) "Şef Desteği" alır.
func geride_mi(i: int) -> bool:
	if oyuncular.size() < 2 or tur < 2:
		return false
	var puanlar: Array = oyuncular.map(func(o): return puan(o))
	return puan(oyuncular[i]) == puanlar.min() and puanlar.min() < puanlar.max()


func bolge_ipucu_var_mi() -> bool:
	return olay_mu("pusula") or geride_mi(sira)


# Tıklanan ilin hedefe uzaklığına göre ipucu (çocuklar için "sıcak-soğuk" oyunu)
func sicaklik(plaka: int) -> String:
	var m := mesafe(plaka, hedef)
	if m <= 1:
		return "🔥 Çok sıcak! Tıkladığın il, aradığın ilin KOMŞUSU."
	if m <= 3:
		return "♨ Sıcak! Çok yaklaştın (%d il uzakta)." % m
	if m <= 5:
		return "🌤 Ilık. Biraz daha ara (%d il uzakta)." % m
	return "❄ Soğuk! Haritanın başka bir yerine bak (%d il uzakta)." % m


# Sırası gelen oyuncunun tıklaması.
# Döndürür: {dogru, puan, bitti (hakkı kalmadı mı), ipucu}
func bul_dene(plaka: int) -> Dictionary:
	var oyuncu := aktif()
	bul_deneme += 1
	var sonuc := {"dogru": plaka == hedef, "puan": 0, "bitti": false, "ipucu": ""}
	if sonuc["dogru"]:
		var p := Kurallar.PUAN_BUL_ILK if bul_deneme == 1 else Kurallar.PUAN_BUL_IKINCI
		if bul_deneme == 1 and olay_mu("bilgi"):
			p += 2
		if olay_mu("hizli") and (Time.get_ticks_msec() - bul_baslangic_ms) / 1000.0 <= Kurallar.HIZLI_SERVIS_SN:
			p += 2
		oyuncu["bonus"] += p
		sonuc["puan"] = p
		sonuc["bitti"] = true
	else:
		sonuc["ipucu"] = sicaklik(plaka)
		sonuc["bitti"] = bul_deneme >= Kurallar.BUL_HAKKI
	Kayit.yaz(oyuncu["no"], "il_bul", il_adi(hedef), "%s %d. deneme (%s)" % ["dogru" if sonuc["dogru"] else "yanlis", bul_deneme, il_adi(plaka)])
	kaydet()
	return sonuc


# Kapma: sırası gelen oyuncu bulamazsa öteki oyuncular sırayla birer tıklama yapar.
func kapma_sirasi() -> Array:
	var liste: Array = []
	for k in range(1, oyuncular.size()):
		liste.append((sira + k) % oyuncular.size())
	return liste


func kapma_dene(oyuncu_i: int, plaka: int) -> Dictionary:
	var dogru := plaka == hedef
	if dogru:
		oyuncular[oyuncu_i]["bonus"] += Kurallar.PUAN_KAPMA
	Kayit.yaz(oyuncular[oyuncu_i]["no"], "kapma", il_adi(hedef), "dogru" if dogru else "yanlis")
	kaydet()
	return {"dogru": dogru, "puan": Kurallar.PUAN_KAPMA if dogru else 0, "ipucu": "" if dogru else sicaklik(plaka)}


# --- 4. ROTA ÇİZ --------------------------------------------------------
# Bulunduğun ilin komşularından, hedefe EN KISA yol üzerinde olanlar
func en_kisa_yon(konum: int, hedef_il: int) -> Array:
	var kalan := mesafe(konum, hedef_il)
	return Veri.iller[konum]["komsular"].filter(func(k): return mesafe(k, hedef_il) == kalan - 1)


# Tıklanan ile gitmeyi dener. Sonuç: "komsu_degil", "ilerledi" ya da "vardi"
func ilerle(plaka: int) -> String:
	var oyuncu := aktif()
	if not plaka in Veri.iller[oyuncu["konum"]]["komsular"]:
		return "komsu_degil"
	oyuncu["konum"] = plaka
	if plaka == hedef:
		alan_kalan_soru.clear()
		for alan in Veri.ilin_alanlari(plaka):
			alan_kalan_soru[alan["alan"]] = alan_soru_hakki()
		lokanta_goruldu = false
		oyuncu["seri"] = 0
		Kayit.yaz(oyuncu["no"], "vardi", il_adi(plaka), "")
		kaydet()
		return "vardi"
	kaydet()
	return "ilerledi"


# Rota bitince: en kısa yolla gelen "Kervan Ustası" bonusu alır. Puanı döndürür.
func rota_puani(atilan_adim: int, en_kisa: int) -> int:
	if atilan_adim > en_kisa:
		return 0
	var p := Kurallar.PUAN_ROTA * (2 if olay_mu("ruzgar") else 1)
	aktif()["bonus"] += p
	Kayit.yaz(aktif()["no"], "kervan_ustasi", il_adi(hedef), "%d adim" % atilan_adim)
	kaydet()
	return p


func alan_soru_hakki() -> int:
	return Kurallar.ALAN_SORU_HAKKI + (1 if olay_mu("bereket") else 0)


# --- 5. MİRAS ALANI SORUSU -> MALZEME + PASAPORT DAMGASI --------------
func eksik_malzeme(oyuncu: Dictionary, plaka: int) -> String:
	var toplanan: Array = oyuncu["dolap"].get(plaka, [])
	for malzeme in Veri.oyun_illeri[plaka]["malzemeler"]:
		if not malzeme in toplanan:
			return malzeme
	return ""


# Bir miras alanında henüz toplanmamış ürün ("" = o alanın ürünleri tamam)
func alanin_eksik_urunu(oyuncu: Dictionary, plaka: int, alan_sirasi: int) -> String:
	var toplanan: Array = oyuncu["dolap"].get(plaka, [])
	for urun in Veri.alanin_urunleri(plaka, alan_sirasi):
		if not urun in toplanan:
			return urun
	return ""


func kalan_soru(alan: String) -> int:
	return alan_kalan_soru.get(alan, 0)


func festival_ili_mi(plaka: int) -> bool:
	return olay_mu("festival") and Veri.oyun_illeri.has(plaka) and Veri.oyun_illeri[plaka]["bolge"] == olay.get("bolge", "")


func damga_var_mi(oyuncu: Dictionary, plaka: int, alan_sirasi: int) -> bool:
	return "%d_%d" % [plaka, alan_sirasi] in oyuncu.get("damgalar", [])


# Cevabı işler. Döndürür: {urun, bonus, seri, damga (yeni damga basıldı mı)}
func cevap_ver(dogru: bool, alan: String, alan_sirasi: int, soru_metni: String = "") -> Dictionary:
	var oyuncu := aktif()
	alan_kalan_soru[alan] = kalan_soru(alan) - 1
	sorulan_sorular.append(soru_metni)   # bu soru bu oyunda bir daha gelmesin
	Kayit.yaz(oyuncu["no"], "soru_" + alan, il_adi(hedef), "1" if dogru else "0")
	var sonuc := {"urun": "", "bonus": 0, "seri": 0, "damga": false}
	if not dogru:
		oyuncu["seri"] = 0
		kaydet()
		return sonuc
	oyuncu["seri"] += 1
	sonuc["seri"] = oyuncu["seri"]
	if oyuncu["seri"] >= 3:
		sonuc["bonus"] += Kurallar.PUAN_SERI
	if festival_ili_mi(hedef):
		sonuc["bonus"] += 2
	oyuncu["bonus"] += sonuc["bonus"]
	if not damga_var_mi(oyuncu, hedef, alan_sirasi):
		oyuncu["damgalar"].append("%d_%d" % [hedef, alan_sirasi])
		sonuc["damga"] = true
	var urun := alanin_eksik_urunu(oyuncu, hedef, alan_sirasi)
	if urun != "":
		if not oyuncu["dolap"].has(hedef):
			oyuncu["dolap"][hedef] = []
		oyuncu["dolap"][hedef].append(urun)
	sonuc["urun"] = urun
	kaydet()
	return sonuc


# --- 6. MUTFAK -------------------------------------------------------
func yemek_hazir_mi(oyuncu: Dictionary, plaka: int) -> bool:
	return eksik_malzeme(oyuncu, plaka) == "" and not plaka in oyuncu["yemekler"]


func hazir_yemekler(oyuncu: Dictionary) -> Array:
	return oyuncu["dolap"].keys().filter(func(p): return yemek_hazir_mi(oyuncu, p))


# Malzemesi tamam olan bütün yemekleri pişirir; pişen yemeklerin adlarını döndürür.
# Aynı bölgeden 2. yemeği pişiren "Bölge Şefi" olur (son_bolge_sefleri).
func pisir() -> Array:
	var oyuncu := aktif()
	var pisenler: Array = []
	son_bolge_sefleri.clear()
	son_gunun_lezzeti = false
	for plaka in hazir_yemekler(oyuncu):
		oyuncu["yemekler"].append(plaka)
		pisenler.append(Veri.oyun_illeri[plaka]["yemek"])
		if plaka == gunun_lezzeti():
			oyuncu["bonus"] += Kurallar.PUAN_GUNUN_LEZZETI
			son_gunun_lezzeti = true
		Kayit.yaz(oyuncu["no"], "pisirdi", il_adi(plaka), "")
	var sayac := {}
	for p in oyuncu["yemekler"]:
		var b: String = Veri.oyun_illeri[p]["bolge"]
		sayac[b] = sayac.get(b, 0) + 1
	for b in sayac:
		if sayac[b] >= 2 and not b in oyuncu["sefler"]:
			oyuncu["sefler"].append(b)
			oyuncu["bonus"] += Kurallar.PUAN_BOLGE_SEFI
			son_bolge_sefleri.append(b)
	kaydet()
	return pisenler


func sirayi_devret() -> void:
	yola_cikti = false
	hedef = 0
	sira += 1
	if sira >= oyuncular.size():
		sira = 0
		tur += 1
		if tur > tur_sayisi():
			oyun_bitti = true
			Kayit.yaz(0, "oyun_bitti", "", "")
		else:
			olay_cek()
	sira_gosterilecek = not oyun_bitti
	kaydet()


# --- 7. KAZANAN ------------------------------------------------------
func malzeme_sayisi(oyuncu: Dictionary) -> int:
	var toplam := 0
	for plaka in oyuncu["dolap"]:
		toplam += oyuncu["dolap"][plaka].size()
	return toplam


func puan(oyuncu: Dictionary) -> int:
	return oyuncu["yemekler"].size() * Kurallar.PUAN_YEMEK + malzeme_sayisi(oyuncu) * Kurallar.PUAN_URUN + int(oyuncu["bonus"])


# Oyuncuları en iyiden en kötüye sıralar: önce puan, sonra yemek sayısı.
func siralama_tablosu() -> Array:
	var liste := oyuncular.duplicate()
	liste.sort_custom(func(a, b):
		if puan(a) != puan(b):
			return puan(a) > puan(b)
		return a["yemekler"].size() > b["yemekler"].size())
	return liste


# --- OTOMATİK KAYIT (elektrik giderse oyun kaybolmasın) ----------------
func kaydet() -> void:
	var veri := {"surum": "0.9", "oyuncular": oyuncular, "sira": sira, "tur": tur, "hedef": hedef,
		"yola_cikti": yola_cikti, "oyun_bitti": oyun_bitti, "sorulan_sorular": sorulan_sorular,
		"ders_modu": ders_modu, "olay": olay}
	var dosya := FileAccess.open(KAYIT_DOSYASI, FileAccess.WRITE)
	if dosya:
		dosya.store_string(JSON.stringify(veri))


func kayit_var_mi() -> bool:
	if not FileAccess.file_exists(KAYIT_DOSYASI):
		return false
	var v = JSON.parse_string(FileAccess.get_file_as_string(KAYIT_DOSYASI))
	return v is Dictionary and not v.get("oyun_bitti", true) and not v.get("oyuncular", []).is_empty()


func kayit_ozeti() -> String:
	var v = JSON.parse_string(FileAccess.get_file_as_string(KAYIT_DOSYASI))
	if not v is Dictionary:
		return ""
	return "%d oyuncu · Tur %d · %s" % [v["oyuncular"].size(), int(v["tur"]), "Ders modu" if v.get("ders_modu", false) else "Tam oyun"]


func yukle() -> bool:
	if not kayit_var_mi():
		return false
	var v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KAYIT_DOSYASI))
	oyuncular.clear()
	for o in v["oyuncular"]:
		var dolap := {}
		for k in o["dolap"]:
			dolap[int(k)] = Array(o["dolap"][k])
		var y := yeni_oyuncu(int(o["no"]))
		y["konum"] = int(o["konum"])
		y["dolap"] = dolap
		y["yemekler"] = o["yemekler"].map(func(x): return int(x))
		y["bonus"] = int(o.get("bonus", 0))
		y["sefler"] = Array(o.get("sefler", []))
		y["damgalar"] = Array(o.get("damgalar", []))
		oyuncular.append(y)
	sira = int(v["sira"])
	tur = int(v["tur"])
	Olcme.oyuncu_kodlarini_yaz()
	# Yarım kalan sipariş yeniden başlasın (mutfaktan "Sipariş Al")
	hedef = 0
	yola_cikti = false
	oyun_bitti = false
	sorulan_sorular = Array(v.get("sorulan_sorular", []))
	ders_modu = bool(v.get("ders_modu", false))
	olay = v.get("olay", {})
	olay_gosterilecek = false
	sira_gosterilecek = true
	Kayit.yaz(0, "kayit_yuklendi", "", "")
	return true
