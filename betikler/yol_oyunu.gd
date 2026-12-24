# =====================================================================
# yol_oyunu.gd  -  BİLGİ MOLASI mini oyunları (v0.9: ana akıştan çıkarıldı, yedek olarak duruyor)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Hedef il seçilince 5 farklı oyundan biri gelir:
#   "sirala"   : 4 öğeyi doğru sıraya koy
#   "rota"     : bulunduğun ilden hedefe EN KISA yolda illerin geçiş sırası
#   "eslestir" : soldakileri sağdakilerle eşleştir
#   "ikili"    : 4 tur "Hangisi daha yüksek / büyük / önce?"
#   "harita"   : cevabı ele vermeyen coğrafya/kültür/gastronomi ipucuyla ili haritada bul
# =====================================================================
extends PanelContainer

signal bitti(dogru: int)

const TURLER := {
	"sirala": ["SIRALAMA", Color(0.15, 0.40, 0.80)],
	"rota": ["ROTA BİLMECESİ", Color(0.06, 0.52, 0.54)],
	"eslestir": ["EŞLEŞTİRME", Color(0.52, 0.20, 0.65)],
	"ikili": ["HANGİSİ DAHA...?", Color(0.86, 0.42, 0.08)],
	"harita": ["HARİTADA BUL", Color(0.14, 0.54, 0.24)],
}
const ESLESME_RENKLERI := [
	Color(0.88, 0.28, 0.28),
	Color(0.18, 0.52, 0.88),
	Color(0.90, 0.62, 0.10),
	Color(0.24, 0.68, 0.34),
]

# İl adını ele vermeyen özgün gastronomi ipuçları (Haritada Bul modu için)
const LEZZET_IPUCLARI := {
	61: "Akçaabat ilçesinin sarımsaklı ve bayat ekmekli ünlü ızgara köftesi hangi ilimizindir?",
	60: "Patlıcan, domates, biber ve kuzu etinin özel taş fırında şişte pişirildiği kebap hangi ilimizindir?",
	55: "Bafra ilçesinin ince, uzun ve kapalı açılan tereyağlı kıymalı pidesi hangi ilimizindir?",
	16: "Pide üstünde ince döner eti, domates sosu, kızgın tereyağı ve yoğurtla sunulan İskender kebabı hangi ilimizindir?",
	22: "İncecik dilimlenip kızgın yağda pişirilen yaprak tava ciğeri ve kuru kırmızı biberi hangi ilimizindir?",
	59: "Kimyonlu, ince uzun parmak biçimli ızgara köftesi ve acı biber sosuyla ünlü Marmara ilimiz hangisidir?",
	35: "Tahinle kat kat açılan mayasız hamur işi 'Boyoz' hangi ilimizin sabah klasiğidir?",
	45: "41 çeşit baharatla yapılan ve Sultan Camii kubbesinden halka saçılan UNESCO miraslı 'Mesir Macunu' hangi ilimizindir?",
	3: "Dana eti, sarımsak, kırmızı biber ve kimyonla kurutulan coğrafi işaretli kangal sucuğuyla ünlü ilimiz hangisidir?",
	1: "Zırhla kıyılan kuzu eti ve kuyruk yağının geniş şişlerde közde pişirildiği dünyaca ünlü acılı kebap hangi ilimizindir?",
	31: "Tel kadayıf arasında uzayan tuzsuz peyniri ve sıcak şerbetiyle ünlü 'Künefe' hangi ilimizin simgesidir?",
	32: "Nohut, kuzu eti ve tereyağlı pirinçle bakır kazanda pişirilen geleneksel düğün yemeği 'Kabune Pilavı' hangi ilimizindir?",
	38: "'Bir kaşığa kırk tanesi sığmalı' denilen sarımsaklı yoğurtlu küçük mantısıyla ünlü İç Anadolu ilimiz hangisidir?",
	42: "Odun fırınında pişirilen ince uzun 'Etli Ekmek' hangi ilimizin coğrafi işaretli lezzetidir?",
	6: "Kuzu eti ve kavrulmuş arpa şehriyenin fırında domatesle pişirildiği 'Tava' yemeği hangi başkent ilimizindir?",
	25: "Soğan ve karabiberle terbiye edilen kuzu etinin yatay şişte odun ateşinde pişirildiği 'Cağ Kebabı' hangi ilimizindir?",
	65: "İçine 'sirmo' gibi yabani dağ otları katılan ünlü 'Otlu Peynir' hangi göl kıyısı ilimizindir?",
	24: "Koyun sütünün keçi derisi tulumlarda olgunlaştırıldığı ünlü coğrafi işaretli 'Tulum Peyniri' hangi ilimizindir?",
	27: "UNESCO gastronomi şehri olan; sarımsaklı, maydanozlu ince taş fırın lahmacunuyla ünlü ilimiz hangisidir?",
	21: "Kuzu kaburgasının içi bademli ve baharatlı iç pilavla doldurularak pişirilen 'Kaburga Dolması' hangi ilimizindir?",
	56: "Toprağa kazılmış kuyu fırında meşe odunuyla asılarak pişirilen 'Büryan Kebabı' hangi ilimizindir?",
}

var tur: String = ""
var renk: Color
var dogru_sayisi: int = 0
var tur_no: int = 0
var veri: Dictionary = {}
var secilen: Array = []
var sol_secili: Button = null
var eslesmeler: Dictionary = {}
var sorulan_plakalar: Array = []
var bitti_mi: bool = false
var harita_bekliyor: bool = false
var harita: Node3D = null   # v0.8: harita ekranı bu değişkeni doldurur (kırılgan get_parent zinciri kaldırıldı)

var kutu: VBoxContainer
var ust_satir: HBoxContainer
var baslik: Label
var puan_etiketi: Label
var soru_etiketi: Label
var alan: VBoxContainer
var durum: Label
var alt_satir: HBoxContainer
var sifirla_dugmesi: Button
var onayla_dugmesi: Button


func _ready() -> void:
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color(0.99, 0.96, 0.90, 0.97)
	stil.set_border_width_all(4)
	stil.set_corner_radius_all(16)
	stil.set_content_margin_all(16)
	stil.shadow_color = Color(0, 0, 0, 0.42)
	stil.shadow_size = 12
	add_theme_stylebox_override("panel", stil)

	kutu = VBoxContainer.new()
	kutu.add_theme_constant_override("separation", 8)
	add_child(kutu)

	ust_satir = HBoxContainer.new()
	ust_satir.add_theme_constant_override("separation", 12)
	kutu.add_child(ust_satir)

	baslik = etiket("", 16, Color.WHITE)
	baslik.autowrap_mode = TextServer.AUTOWRAP_OFF
	ust_satir.add_child(baslik)

	var bosluk := Control.new()
	bosluk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ust_satir.add_child(bosluk)

	puan_etiketi = etiket("", 16, Color(0.28, 0.18, 0.08))
	puan_etiketi.autowrap_mode = TextServer.AUTOWRAP_OFF
	ust_satir.add_child(puan_etiketi)

	soru_etiketi = etiket("", 21, Color(0.12, 0.12, 0.28))
	kutu.add_child(soru_etiketi)

	alan = VBoxContainer.new()
	alan.add_theme_constant_override("separation", 8)
	kutu.add_child(alan)

	durum = etiket("", 17, Color(0.32, 0.18, 0.08))
	kutu.add_child(durum)

	alt_satir = HBoxContainer.new()
	alt_satir.add_theme_constant_override("separation", 12)
	kutu.add_child(alt_satir)

	sifirla_dugmesi = Button.new()
	sifirla_dugmesi.text = "Sıfırla"
	sifirla_dugmesi.custom_minimum_size = Vector2(150, 44)
	sifirla_dugmesi.pressed.connect(_on_sifirla)
	alt_satir.add_child(sifirla_dugmesi)

	onayla_dugmesi = Button.new()
	onayla_dugmesi.text = "Onayla"
	onayla_dugmesi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	onayla_dugmesi.custom_minimum_size = Vector2(0, 44)
	onayla_dugmesi.pressed.connect(_on_onayla)
	alt_satir.add_child(onayla_dugmesi)


func etiket(metin: String, boy: int, r: Color) -> Label:
	var e := Label.new()
	e.text = metin
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.add_theme_font_size_override("font_size", boy)
	e.add_theme_color_override("font_color", r)
	return e


static func boya(d: Button, r: Color) -> void:
	for durum_adi in ["normal", "hover", "pressed", "disabled", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = r.lightened(0.14) if durum_adi == "hover" else r
		if durum_adi == "disabled":
			s.bg_color = r.lerp(Color(0.58, 0.58, 0.58), 0.22)
		if durum_adi == "focus":
			s.draw_center = false
		s.border_width_bottom = 4
		s.border_color = r.darkened(0.42)
		s.set_corner_radius_all(10)
		s.content_margin_left = 12
		s.content_margin_right = 12
		s.content_margin_top = 6
		s.content_margin_bottom = 6
		d.add_theme_stylebox_override(durum_adi, s)


func dugme(metin: String, r: Color, boy := 19) -> Button:
	var d := Button.new()
	d.text = metin
	d.add_theme_font_size_override("font_size", boy)
	d.custom_minimum_size = Vector2(0, 50)
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	boya(d, r)
	return d


# ---------------------------------------------------------------------
# BAŞLAT
# ---------------------------------------------------------------------
func baslat(istenen: String = "", son_tur: String = "") -> void:
	tur = istenen
	if tur == "":
		var secenekler: Array = TURLER.keys().filter(func(t): return t != son_tur)
		tur = secenekler.pick_random()
	if tur == "rota" and Veri.rota(Oyun.aktif()["konum"], Oyun.hedef).size() < 4:
		tur = "eslestir"
	renk = TURLER[tur][1]
	var stil: StyleBoxFlat = get_theme_stylebox("panel")
	stil.border_color = renk
	# "Haritada Bul" modunda haritayı kapatmamak için ince ve kompakt şerit düzeni
	if tur == "harita":
		stil.set_content_margin_all(10)
		stil.bg_color = Color(0.99, 0.97, 0.91, 0.93)
		kutu.add_theme_constant_override("separation", 4)
		soru_etiketi.add_theme_font_size_override("font_size", 18)
		durum.add_theme_font_size_override("font_size", 15)
	else:
		stil.set_content_margin_all(16)
		stil.bg_color = Color(0.99, 0.96, 0.90, 0.97)
		kutu.add_theme_constant_override("separation", 8)
		soru_etiketi.add_theme_font_size_override("font_size", 21)
		durum.add_theme_font_size_override("font_size", 17)

	var rozet := StyleBoxFlat.new()
	rozet.bg_color = renk
	rozet.set_corner_radius_all(8)
	rozet.content_margin_left = 10
	rozet.content_margin_right = 10
	rozet.content_margin_top = 2
	rozet.content_margin_bottom = 2
	baslik.add_theme_stylebox_override("normal", rozet)
	baslik.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	baslik.text = "YOL SINAVI · " + TURLER[tur][0]
	boya(onayla_dugmesi, renk)
	boya(sifirla_dugmesi, Color(0.52, 0.48, 0.44))
	dogru_sayisi = 0
	tur_no = 0
	bitti_mi = false
	sorulan_plakalar.clear()
	puan_etiketi.text = "🧠 Bilgi molası"
	durum.text = ""
	call("kur_" + tur)


func temizle() -> void:
	for c in alan.get_children():
		c.queue_free()


# --- SIRALAMA ve ROTA ----------------------------------------------------
func kur_sirala() -> void:
	veri = Veri.siralama_sorusu_sec()
	sirala_ortak("(4 öğeyi doğru sırayla tıklayın)")


func kur_rota() -> void:
	var yol: Array = Veri.rota(Oyun.aktif()["konum"], Oyun.hedef)
	var n := yol.size()
	var sira: Array = [0, n / 3, (2 * n) / 3, n - 1]
	if sira[1] == sira[0]: sira[1] = 1
	if sira[2] <= sira[1]: sira[2] = sira[1] + 1
	var ogeler: Array = sira.map(func(i): return Veri.iller[yol[i]]["ad"])
	veri = {
		"soru": "%s ilinden %s iline EN KISA yoldan giderken bu illerden hangi sırayla geçersiniz?" % [ogeler[0], ogeler[3]],
		"ogeler": ogeler,
		"degerler": ["başlangıç", "", "", "hedef"],
		"tam_yol": " → ".join(yol.map(func(p): return Veri.iller[p]["ad"])),
	}
	sirala_ortak("(Haritaya bakabilirsiniz. Geçiş sırasıyla tıklayın)")


func sirala_ortak(ipucu: String) -> void:
	temizle()
	alan.visible = true
	alt_satir.visible = true
	soru_etiketi.text = veri["soru"]
	durum.text = ipucu
	secilen.clear()
	var izgara := GridContainer.new()
	izgara.columns = 2
	izgara.add_theme_constant_override("h_separation", 10)
	izgara.add_theme_constant_override("v_separation", 10)
	alan.add_child(izgara)
	var karisik: Array = veri["ogeler"].duplicate()
	karisik.shuffle()
	for oge in karisik:
		var d := dugme(oge, renk.lightened(0.08))
		d.custom_minimum_size.x = 340
		d.pressed.connect(func():
			secilen.append(oge)
			d.disabled = true
			d.text = "%d.  %s" % [secilen.size(), oge]
			durum.text = "Sıranız: " + "  →  ".join(secilen))
		izgara.add_child(d)
	sifirla_dugmesi.visible = true
	onayla_dugmesi.visible = true
	onayla_dugmesi.text = "Onayla"


# --- EŞLEŞTİRME ------------------------------------------------------------
func kur_eslestir() -> void:
	temizle()
	alan.visible = true
	alt_satir.visible = true
	var ciftler: Array = []
	var soru := ""
	var kaynak := randi() % 3
	if kaynak == 0:   # yemek - malzeme ("Tokat Kebabı - Tokat" cevabı söylerdi)
		ciftler = yemek_malzeme_ciftleri()
		soru = "Coğrafi işaretli yemeği, içine giren malzemeyle eşleştirin."
		if ciftler.is_empty():
			kaynak = 1
	if kaynak == 1:
		var alanlar_havuz: Array = Veri.miras_alanlari.duplicate()
		alanlar_havuz.shuffle()
		var kullanilan: Array = []
		for a in alanlar_havuz:
			var il_adi: String = Veri.oyun_illeri[int(a["plaka"])]["il"]
			if il_adi in kullanilan or Veri.ili_ele_veriyor(a["alan"], int(a["plaka"])):
				continue
			kullanilan.append(il_adi)
			ciftler.append([a["alan"], il_adi])
			if ciftler.size() == 4:
				break
		soru = "Miras alanını bulunduğu ille eşleştirin."
	elif kaynak == 2:
		var konular: Array = []
		for s in Veri.eslestirme:
			if not s["konu"] in konular:
				konular.append(s["konu"])
		var konu: String = konular.pick_random()
		var satirlar: Array = Veri.eslestirme.filter(func(s): return s["konu"] == konu)
		satirlar.shuffle()
		var saglar_kontrol: Array = []
		for s in satirlar:
			if s["sag"] in saglar_kontrol or Veri.adi_ele_veriyor(s["sol"], s["sag"]):
				continue
			saglar_kontrol.append(s["sag"])
			ciftler.append([s["sol"], s["sag"]])
			soru = s["soru"]
			if ciftler.size() == 4:
				break
	veri = {"ciftler": ciftler}
	soru_etiketi.text = soru
	durum.text = "Önce soldan bir öğeyi, sonra sağdan eşini seçin."
	eslesmeler.clear()
	sol_secili = null
	var satir := HBoxContainer.new()
	satir.add_theme_constant_override("separation", 32)
	alan.add_child(satir)
	var sol_sutun := VBoxContainer.new()
	var sag_sutun := VBoxContainer.new()
	for s in [sol_sutun, sag_sutun]:
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.add_theme_constant_override("separation", 8)
		satir.add_child(s)
	var sollar: Array = ciftler.map(func(c): return c[0])
	var saglar: Array = ciftler.map(func(c): return c[1])
	sollar.shuffle()
	saglar.shuffle()
	for m in sollar:
		var d := dugme(m, Color(0.42, 0.38, 0.48), 18)
		d.set_meta("metin", m)
		d.pressed.connect(func():
			if sol_secili:
				boya(sol_secili, Color(0.42, 0.38, 0.48))
			sol_secili = d
			boya(d, renk))
		sol_sutun.add_child(d)
	for m in saglar:
		var d := dugme(m, Color(0.42, 0.38, 0.48), 18)
		d.set_meta("metin", m)
		d.pressed.connect(func():
			if sol_secili == null:
				durum.text = "Önce SOLDAN bir öğe seçin."
				return
			var r: Color = ESLESME_RENKLERI[eslesmeler.size() % 4]
			eslesmeler[sol_secili.get_meta("metin")] = m
			boya(sol_secili, r)
			boya(d, r)
			sol_secili.disabled = true
			d.disabled = true
			sol_secili = null
			durum.text = "%d / 4 eşleştirildi." % eslesmeler.size())
		sag_sutun.add_child(d)
	sifirla_dugmesi.visible = true
	onayla_dugmesi.visible = true
	onayla_dugmesi.text = "Onayla"


# --- HANGİSİ DAHA...? (4 tur) ---------------------------------------------
# 4 yemek ve her birine YALNIZ ONDA bulunan bir malzeme (eşleştirme tek çözümlü olsun).
# Yemek adı il adını taşısa da sorun olmaz: sağ sütunda il değil malzeme vardır.
func yemek_malzeme_ciftleri() -> Array:
	var plakalar: Array = Veri.oyun_illeri.keys()
	for deneme in 30:
		plakalar.shuffle()
		var secilen: Array = plakalar.slice(0, 4)
		var ciftler: Array = []
		for p in secilen:
			var digerleri: Array = []
			for q in secilen:
				if q != p:
					digerleri += Veri.oyun_illeri[q]["malzemeler"].map(func(x): return Veri.kucuk_harf(x))
			var adaylar: Array = Veri.oyun_illeri[p]["malzemeler"].filter(
				func(m): return Veri.ayirt_edici_mi(m) and not Veri.kucuk_harf(m) in digerleri)
			if adaylar.is_empty():
				break
			ciftler.append([Veri.oyun_illeri[p]["yemek"], adaylar.pick_random()])
		if ciftler.size() == 4:
			return ciftler
	return []


func kur_ikili() -> void:
	alan.visible = true
	alt_satir.visible = false
	sifirla_dugmesi.visible = false
	onayla_dugmesi.visible = false
	ikili_tur()


func ikili_tur() -> void:
	temizle()
	var gruplar: Array = []
	for s in Veri.karsilastirma:
		if not s["grup"] in gruplar:
			gruplar.append(s["grup"])
	var grup: String = gruplar[tur_no % gruplar.size()] if tur_no < gruplar.size() else gruplar.pick_random()
	var adaylar: Array = Veri.karsilastirma.filter(func(s): return s["grup"] == grup)
	adaylar.shuffle()
	var a: Dictionary = adaylar[0]
	var b: Dictionary = adaylar[1]
	veri = {"a": a, "b": b}
	puan_etiketi.text = "Soru %d/4  ·  Doğru: %d" % [tur_no + 1, dogru_sayisi]
	soru_etiketi.text = "%d/4  ·  %s" % [tur_no + 1, a["soru"]]
	durum.text = "Doğru olduğunu düşündüğünüz seçeneğe tıklayın."
	var satir := HBoxContainer.new()
	satir.add_theme_constant_override("separation", 18)
	alan.add_child(satir)
	for s in [a, b]:
		var d := dugme(s["ad"], renk, 23)
		d.custom_minimum_size.y = 84
		d.pressed.connect(ikili_cevap.bind(s, d))
		satir.add_child(d)


func deger_yazi(s: Dictionary) -> String:
	var dgr := int(s["deger"])
	if s["grup"] == "tarih":
		return str(-dgr)
	return "%d %s" % [dgr, s["birim"]]


func ikili_cevap(secilen_oge: Dictionary, d: Button) -> void:
	var a: Dictionary = veri["a"]
	var b: Dictionary = veri["b"]
	var buyuk: Dictionary = a if float(a["deger"]) > float(b["deger"]) else b
	var dogru := secilen_oge == buyuk
	if dogru:
		dogru_sayisi += 1
	Ses.cal("dogru" if dogru else "yanlis")
	for c in d.get_parent().get_children():
		c.disabled = true
	boya(d, Color(0.18, 0.64, 0.30) if dogru else Color(0.80, 0.20, 0.16))
	puan_etiketi.text = "Soru %d/4  ·  Doğru: %d" % [tur_no + 1, dogru_sayisi]
	durum.text = "%s  %s: %s  ·  %s: %s" % ["✔ Doğru!" if dogru else "✘ Yanlış.", a["ad"], deger_yazi(a), b["ad"], deger_yazi(b)]
	tur_no += 1
	await get_tree().create_timer(1.5).timeout
	if not is_inside_tree():
		return
	if tur_no < 4:
		ikili_tur()
	else:
		sonuc_goster("")


# --- HARİTADA BUL (4 tur, cevabı ele vermeyen ipuçları + açık harita) ------
func kur_harita() -> void:
	alan.visible = false
	alt_satir.visible = false
	sifirla_dugmesi.visible = false
	onayla_dugmesi.visible = false
	harita_tur()


func harita_ipuclu_soru(il: Dictionary) -> String:
	var plaka: int = il["plaka"]
	var il_adi_kucuk: String = il["il"].to_lower()
	# Önce içinde il adı geçmeyen miras alanlarını bul
	var temiz_alanlar: Array = []
	for a in Veri.ilin_alanlari(plaka):
		if not a["alan"].to_lower().contains(il_adi_kucuk) and not a["alan"].to_lower().contains("afyon"):
			temiz_alanlar.append(a["alan"])
	if not temiz_alanlar.is_empty() and randi() % 2 == 0:
		return "'%s' miras alanı hangi ilimizdedir?" % temiz_alanlar.pick_random()
	if LEZZET_IPUCLARI.has(plaka):
		return LEZZET_IPUCLARI[plaka]
	if not temiz_alanlar.is_empty():
		return "'%s' hangi ilimizdedir?" % temiz_alanlar.pick_random()
	return "%s bölgesindeki bu coğrafi işaretli lezzet merkezimiz hangisidir?" % il["bolge"]


func harita_tur() -> void:
	temizle()
	var adaylar: Array = Veri.oyun_illeri.values().filter(func(x): return not x["plaka"] in sorulan_plakalar)
	if adaylar.is_empty():
		adaylar = Veri.oyun_illeri.values()
	var il: Dictionary = adaylar.pick_random()
	sorulan_plakalar.append(il["plaka"])
	var ipucu := harita_ipuclu_soru(il)
	veri = {"plaka": il["plaka"]}
	puan_etiketi.text = "Tur %d/4  ·  Doğru: %d" % [tur_no + 1, dogru_sayisi]
	soru_etiketi.text = "%d/4  ·  %s" % [tur_no + 1, ipucu]
	durum.text = "🖱 3B Türkiye tahtasında doğru ilin üstüne TIKLAYIN."
	harita_bekliyor = true


func il_tiklandi(plaka: int) -> void:
	if tur != "harita" or not harita_bekliyor:
		return
	harita_bekliyor = false
	var dogru: bool = plaka == veri["plaka"]
	if dogru:
		dogru_sayisi += 1
	Ses.cal("dogru" if dogru else "yanlis")
	puan_etiketi.text = "Tur %d/4  ·  Doğru: %d" % [tur_no + 1, dogru_sayisi]
	durum.text = ("✔ Doğru! %s hanesini buldunuz." if dogru else "✘ Tıklanan: %s · Doğru il: %s") % (
		[Veri.iller[veri["plaka"]]["ad"]] if dogru else [Veri.iller[plaka]["ad"], Veri.iller[veri["plaka"]]["ad"]]
	)
	harita.ibare = veri["plaka"]
	harita.yenile()
	tur_no += 1
	await get_tree().create_timer(1.5).timeout
	if not is_inside_tree():
		return
	harita.ibare = 0
	harita.yenile()
	if tur_no < 4:
		harita_tur()
	else:
		sonuc_goster("")


# ---------------------------------------------------------------------
# DÜĞMELER VE SONUÇ
# ---------------------------------------------------------------------
func _on_sifirla() -> void:
	if bitti_mi:
		return
	if tur == "eslestir":
		kur_eslestir()
	else:
		sirala_ortak("(4 öğeyi doğru sırayla tıklayın)")


func _on_onayla() -> void:
	if bitti_mi:
		bitti.emit(dogru_sayisi)
		return
	var dogru := 0
	var cozum := ""
	if tur in ["sirala", "rota"]:
		if secilen.size() < 4:
			durum.text = "Lütfen dört öğenin tamamını sırayla seçin."
			return
		for i in 4:
			if secilen[i] == veri["ogeler"][i]:
				dogru += 1
		var parcalar: Array = []
		for i in 4:
			var d: String = veri["degerler"][i] if veri.has("degerler") else ""
			parcalar.append(veri["ogeler"][i] + (" (%s)" % d if d != "" else ""))
		cozum = "Doğru sıra: " + "  →  ".join(parcalar)
		if veri.has("tam_yol"):
			cozum += "\nEn kısa rota: " + veri["tam_yol"]
	elif tur == "eslestir":
		if eslesmeler.size() < 4:
			durum.text = "Lütfen dört çiftin tamamını eşleştirin."
			return
		var parcalar: Array = []
		for c in veri["ciftler"]:
			if eslesmeler.get(c[0], "") == c[1]:
				dogru += 1
			parcalar.append("%s = %s" % [c[0], c[1]])
		cozum = "Doğru eşleşmeler: " + " · ".join(parcalar)
	dogru_sayisi = dogru
	sonuc_goster(cozum)


func sonuc_goster(cozum: String) -> void:
	bitti_mi = true
	harita_bekliyor = false
	temizle()
	alan.visible = false
	alt_satir.visible = true
	puan_etiketi.text = "Sonuç: %d/4" % dogru_sayisi
	soru_etiketi.text = "✔ %d / 4 Doğru!" % dogru_sayisi
	Ses.cal("seri" if dogru_sayisi >= 3 else ("dogru" if dogru_sayisi >= 2 else "adim_bitti"))
	durum.text = cozum if cozum != "" else "Bilgi molası bitti."
	sifirla_dugmesi.visible = false
	onayla_dugmesi.visible = true
	onayla_dugmesi.text = "Tamam ▶"


func otomatik_coz() -> void:
	match tur:
		"sirala", "rota":
			secilen = veri["ogeler"].duplicate()
			_on_onayla()
		"eslestir":
			for c in veri["ciftler"]:
				eslesmeler[c[0]] = c[1]
			_on_onayla()
		_:
			dogru_sayisi = 3
			sonuc_goster("")
