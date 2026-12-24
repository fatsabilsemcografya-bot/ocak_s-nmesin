# =====================================================================
# katilim.gd  -  "QR KODLA KATIL" EKRANI (tahtaya yansıtılır)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Solda QR ve adres, sağda gruptaki kodların durumu. Öğrenciler katılır,
# öğretmen "Testi başlat" deyince soru sayfası bütün telefonlarda açılır.
# Bağlantı işlerini sunucu.gd yapar. Puanlar bu ekranda GÖSTERİLMEZ.
# =====================================================================
extends Control

var sunucu: Node
var adresler: Array = []
var adres_no: int = 0
var qr_resmi: TextureRect
var adres_yazisi: Label
var ozet_yazisi: Label
var baslat_dugmesi: Button
var kod_dugmeleri: Dictionary = {}
var sayac: float = 0.0


func _ready() -> void:
	Ses.ortam("")
	Form.zemin_yap(self)
	sunucu = preload("res://betikler/sunucu.gd").new()
	add_child(sunucu)
	adresler = sunucu.adresler()
	if adresler.is_empty() or sunucu.kapi == 0:
		baglanti_yok()
		return
	ekrani_kur()
	adresi_goster()
	durumu_goster()


func baglanti_yok() -> void:
	var kutu := Form.kart(self, 700)
	kutu.add_child(Form.yazi("Yerel ağ bulunamadı", 32))
	kutu.add_child(Form.yazi("Bu bilgisayarı Wi-Fi'ya bağlayın. İnternet gerekmez; bir telefonun paylaştığı bağlantı da olur. Sonra yeniden deneyin.", 20))
	kutu.add_child(Form.dugme("Yeniden dene", Form.YESIL, func(): get_tree().reload_current_scene()))
	kutu.add_child(Form.dugme("Panele dön", Form.GRI, paneli_ac))


func paneli_ac() -> void:
	get_tree().change_scene_to_file("res://sahneler/ogretmen.tscn")


func ekrani_kur() -> void:
	var kenar := MarginContainer.new()
	kenar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for yon in ["left", "right", "top", "bottom"]:
		kenar.add_theme_constant_override("margin_" + yon, 14)
	add_child(kenar)
	var satir := HBoxContainer.new()
	satir.add_theme_constant_override("separation", 14)
	kenar.add_child(satir)

	var sol := panel_yap(satir, 470)
	sol.add_child(Form.yazi("%s Grubu  ·  %s" % [Olcme.sube, Olcme.ASAMALAR[Olcme.asama]], 28, Form.TURUNCU))
	sol.add_child(Form.yazi("1. Okulun Wi-Fi'sına bağlan.\n2. Kameranla QR kodu okut.\n3. Kendi kodunu seç.", 20, Form.KOYU, true))
	qr_resmi = TextureRect.new()
	qr_resmi.custom_minimum_size = Vector2(0, 370)
	qr_resmi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	qr_resmi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	qr_resmi.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sol.add_child(qr_resmi)
	adres_yazisi = Form.yazi("", 22, Form.MAVI)
	sol.add_child(adres_yazisi)
	if adresler.size() > 1:
		sol.add_child(Form.dugme("Telefonlar açamıyor mu? Öteki adresi dene", Form.GRI, func():
			adres_no = (adres_no + 1) % adresler.size()
			adresi_goster(), 15))

	var sag := panel_yap(satir, 0)
	ozet_yazisi = Form.yazi("", 22)
	sag.add_child(ozet_yazisi)
	var izgara := GridContainer.new()
	izgara.columns = 5
	izgara.size_flags_vertical = Control.SIZE_EXPAND_FILL
	izgara.add_theme_constant_override("h_separation", 6)
	izgara.add_theme_constant_override("v_separation", 6)
	sag.add_child(izgara)
	for kod in Olcme.grup_kodlari():
		var d := Form.dugme(kod, Color.WHITE, kod_tiklandi.bind(kod), 17)
		d.custom_minimum_size = Vector2(0, 46)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		izgara.add_child(d)
		kod_dugmeleri[kod] = d
	baslat_dugmesi = Form.dugme("Testi başlat ▶", Form.YESIL, baslat, 24)
	baslat_dugmesi.custom_minimum_size = Vector2(0, 58)
	sag.add_child(baslat_dugmesi)
	sag.add_child(Form.dugme("Katılımı kapat, panele dön", Form.GRI, kapat, 16))


func panel_yap(satir: HBoxContainer, genislik: int) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Form.stil(Form.KREM, Form.TURUNCU, 3))
	panel.custom_minimum_size = Vector2(genislik, 0)
	if genislik == 0:
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	satir.add_child(panel)
	var kutu := VBoxContainer.new()
	kutu.add_theme_constant_override("separation", 8)
	panel.add_child(kutu)
	return kutu


func adresi_goster() -> void:
	var adres := "%s:%d%s" % [adresler[adres_no], sunucu.kapi, sunucu.adres_yolu()]
	qr_resmi.texture = Qr.resim("http://" + adres)
	adres_yazisi.text = adres


func _process(delta: float) -> void:
	sayac += delta
	if sayac > 0.5 and not kod_dugmeleri.is_empty():
		sayac = 0.0
		durumu_goster()


func durumu_goster() -> void:
	var sayi := {"bekliyor": 0, "cozuyor": 0, "bitti": 0}
	for kod in kod_dugmeleri:
		var d: Button = kod_dugmeleri[kod]
		var k: Dictionary = sunucu.katilanlar.get(kod, {})
		var yazi: String = kod
		var renk := Color.WHITE
		if not k.is_empty():
			sayi[k["durum"]] += 1
			match k["durum"]:
				"bekliyor":
					yazi = kod + " katıldı"
					renk = Form.MAVI
				"cozuyor":
					yazi = "%s  %d/%d" % [kod, k["cevaplar"].size() - k["cevaplar"].count("-"), Olcme.sorular.size()]
					renk = Form.TURUNCU
				"bitti":
					yazi = kod + " ✓"
					renk = Form.YESIL
		if d.text != yazi:
			d.text = yazi
			Form.boya(d, renk)
	ozet_yazisi.text = "Bekleyen: %d   ·   Çözen: %d   ·   Bitiren: %d" % [sayi["bekliyor"], sayi["cozuyor"], sayi["bitti"]]
	baslat_dugmesi.disabled = sunucu.basladi
	baslat_dugmesi.text = "Test başladı. Geç gelen de katılabilir." if sunucu.basladi else "Testi başlat ▶"


func baslat() -> void:
	sunucu.testi_baslat()
	durumu_goster()


func kod_tiklandi(kod: String) -> void:
	if not sunucu.katilanlar.has(kod) or sunucu.katilanlar[kod]["durum"] == "bitti":
		return
	Form.sor(self, "%s kodu boşaltılsın mı?" % kod,
		"Yanlış kod seçen ya da telefonu değişen öğrenci için kullanın. Kod yeniden seçilebilir; işaretlenen cevaplar kaybolmaz.", [
		["Vazgeç", Form.GRI, func(): pass],
		["Boşalt", Form.KIRMIZI, func():
			sunucu.kodu_birak(kod)
			durumu_goster()]])


func kapat() -> void:
	var cozen: int = sunucu.katilanlar.values().filter(func(k): return k["durum"] == "cozuyor").size()
	if cozen == 0:
		paneli_ac()
	else:
		Form.sor(self, "%d öğrenci hâlâ çözüyor" % cozen, "Ekranı kapatırsanız telefonlar cevap gönderemez. Bu ekranı bugün yeniden açarsanız kaldıkları yerden sürerler.", [
			["Vazgeç", Form.GRI, func(): pass],
			["Yine de kapat", Form.KIRMIZI, paneli_ac]])
