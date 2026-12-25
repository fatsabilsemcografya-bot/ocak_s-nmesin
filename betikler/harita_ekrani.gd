# =====================================================================
# harita_ekrani.gd  -  LEZZET HARİTASI (v0.9: sipariş kartı + ili bul + rota)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Ekran şu AŞAMALARDAN geçer (asama değişkeni):
#   "siparis" : "🔔 SİPARİŞ AL" -> kırmızı ışık illerde koşar, 3 sipariş kartı
#               açılır. Kartta yemeğin fotoğrafı var, il adı GİZLİ.
#   "bul"     : Oyuncu yemeğin ilini haritada bulur (2 hak, sıcak-soğuk ipucu).
#   "kapma"   : Bulamazsa öteki oyuncular sırayla birer kez dener.
#   "goster"  : Kimse bulamazsa doğru il kırmızı yanıp söner.
#   "rota"    : Komşu illere tıklayarak hedefe rota çizilir (piyon zıplar).
#   "vardi"   : Şehir açılır.
# Arayüz kodla kurulur (arayuzu_kur); sahnede yalnızca harita ve kamera var.
# =====================================================================
extends Node3D

const RENK_TURUNCU := Cini.ATES
const RENK_KOYU := Cini.LACIVERT
const RENK_KREM := Cini.KAGIT

@onready var harita = %Harita

var asama: String = ""
var donuyor: bool = false
var ibare_sayaci: float = 0.0
var ibare_bekleme: float = 0.1
var kartlar: Array = []
var kapma_listesi: Array = []
var kapan: int = -1                 # şu an kapma hakkı olan oyuncu
var en_kisa: int = 0
var atilan_adim: int = 0
var pusula_kullanildi: bool = false
var bolge_ipucu_alindi: bool = false

# Kodla kurulan arayüz parçaları
var oyuncu_seridi: GridContainer
var gorev_kutusu: PanelContainer
var gorev_resmi: TextureRect
var gorev_ust: Label
var gorev_yazi: Label
var gorev_alt: Label   # görev kartında küçük ipucu satırı (malzemeler)
var hak_etiketi: Label
var olay_cipi: Label
var mesaj_kutusu: PanelContainer
var mesaj: Label
var asama_rozeti: Label
var ana_dugme: Button
var ipucu_dugmesi: Button
var kart_paneli: BoxContainer = null
var harita_adi: Label
var sol_ust: HBoxContainer
var ust_orta: CenterContainer
var alt_orta: CenterContainer


func _ready() -> void:
	arayuzu_kur()
	harita.il_tiklandi.connect(_on_il_tiklandi)
	harita.secim_acik = func(): return asama in ["bul", "kapma", "rota"]
	harita.yakinlasti.connect(func(): mesaj.text = "🔍 Burada iller küçük, haritayı büyüttüm. Şimdi ilin üstüne dokun.")
	harita.yakinlik_dugmelerini_kur(%Arayuz, false)
	oyuncu_seridini_guncelle()
	Ekran.izle(self, yerlestir)
	Ses.ortam("")
	await acilis_afisleri()
	siparis_asamasi()


# ---------------------------------------------------------------------
# ARAYÜZ (atlas, etiketler ve posta pulları)
# ---------------------------------------------------------------------
func hap_stili(zemin: Color, kenar: Color, kalinlik: int = 3) -> StyleBoxFlat:
	var s := Afis.stil(zemin, kenar, mini(2, kalinlik), 3)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	s.shadow_size = 6
	s.shadow_color = Color(0, 0, 0, 0.18)
	return s


func pul_dugmesi(metin: String, renk: Color) -> Button:
	var d := Button.new()
	d.text = metin
	d.custom_minimum_size = Vector2(92, 92)
	d.add_theme_font_size_override("font_size", 16)
	Cini.dugme(d, renk, false, Cini.Bicim.PUL)
	d.add_theme_font_override("font", Cini.BASLIK)
	return d


func arayuzu_kur() -> void:
	var katman: CanvasLayer = %Arayuz
	harita_adi = Afis.cip("Lezzet Haritası", 26, Cini.KAGIT)
	var ad := harita_adi
	ad.add_theme_font_override("font", Cini.BASLIK)
	ad.add_theme_stylebox_override("normal", Cini.pano(true, 28, 10, false))
	ad.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	ad.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ad.offset_top = 12
	katman.add_child(ad)

	# Sol üst: ev düğmesi + oyuncu çipleri
	sol_ust = HBoxContainer.new()
	sol_ust.position = Vector2(20, 16)
	sol_ust.add_theme_constant_override("separation", 8)
	katman.add_child(sol_ust)
	var ev := Button.new()
	ev.text = "Mutfak"
	Cini.dugme(ev, Cini.LACIVERT)
	ev.tooltip_text = "Mutfağa dön"
	ev.custom_minimum_size = Vector2(52, 52)
	ev.add_theme_font_size_override("font_size", 18)
	ev.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ev.pressed.connect(func(): get_tree().change_scene_to_file("res://sahneler/mutfak.tscn"))
	sol_ust.add_child(ev)
	sol_ust.add_child(Ses.dugme())
	oyuncu_seridi = GridContainer.new()
	oyuncu_seridi.columns = 2
	oyuncu_seridi.add_theme_constant_override("h_separation", 6)
	oyuncu_seridi.add_theme_constant_override("v_separation", 5)
	sol_ust.add_child(oyuncu_seridi)

	# Sağ üst: tur ve olay çipi
	olay_cipi = Afis.cip("", 17, RENK_KOYU)
	olay_cipi.add_theme_stylebox_override("normal", Cini.pano(false, 16, 10, false))
	olay_cipi.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	olay_cipi.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	olay_cipi.offset_right = -20
	olay_cipi.offset_top = 14
	katman.add_child(olay_cipi)

	# Üst orta: GÖREV HAPI (sipariş edilen yemek)
	ust_orta = CenterContainer.new()
	ust_orta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ust_orta.anchor_left = 0.0
	ust_orta.anchor_right = 1.0
	ust_orta.offset_top = 10
	ust_orta.offset_bottom = 110
	katman.add_child(ust_orta)
	gorev_kutusu = PanelContainer.new()
	gorev_kutusu.add_theme_stylebox_override("panel", hap_stili(RENK_KREM, RENK_TURUNCU, 4))
	gorev_kutusu.visible = false
	gorev_kutusu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ust_orta.add_child(gorev_kutusu)
	gorev_kutusu.visibility_changed.connect(func(): ad.visible = not gorev_kutusu.visible)
	var gsatir := HBoxContainer.new()
	gsatir.add_theme_constant_override("separation", 12)
	gorev_kutusu.add_child(gsatir)
	gorev_resmi = TextureRect.new()
	gorev_resmi.custom_minimum_size = Vector2(76, 76)
	gorev_resmi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gorev_resmi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gsatir.add_child(gorev_resmi)
	var gsutun := VBoxContainer.new()
	gsutun.alignment = BoxContainer.ALIGNMENT_CENTER
	gsutun.add_theme_constant_override("separation", 0)
	gsatir.add_child(gsutun)
	gorev_ust = Afis.cip("", 16, Cini.DENIZ)
	gorev_ust.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	gsutun.add_child(gorev_ust)
	gorev_yazi = Afis.cip("", 25, Cini.LACIVERT)
	gorev_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	gsutun.add_child(gorev_yazi)
	gorev_alt = Afis.cip("", 16, Cini.BAKIR.darkened(0.35))
	gorev_alt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	gorev_alt.visible = false
	gsutun.add_child(gorev_alt)
	hak_etiketi = Afis.cip("", 21, RENK_TURUNCU)
	gsatir.add_child(hak_etiketi)

	# Alt orta: tek satır mesaj
	alt_orta = CenterContainer.new()
	var alt := alt_orta
	alt.anchor_left = 0.0
	alt.anchor_right = 1.0
	alt.anchor_top = 1.0
	alt.anchor_bottom = 1.0
	alt.offset_left = 130
	alt.offset_right = -160
	alt.offset_top = -98
	alt.offset_bottom = -20
	alt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	katman.add_child(alt)
	mesaj_kutusu = PanelContainer.new()
	mesaj_kutusu.add_theme_stylebox_override("panel", Cini.pano(false, 16, 8, false))
	alt.add_child(mesaj_kutusu)
	var msatir := HBoxContainer.new()
	msatir.add_theme_constant_override("separation", 12)
	mesaj_kutusu.add_child(msatir)
	asama_rozeti = Afis.cip("", 15, Color.WHITE)
	msatir.add_child(asama_rozeti)
	mesaj = Afis.etiket("", 19, RENK_KOYU)
	mesaj.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mesaj.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	mesaj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msatir.add_child(mesaj)

	# Sağ alt: sipariş pulu; sol alt: ipucu
	ana_dugme = pul_dugmesi("Sipariş\nal", RENK_TURUNCU)
	ana_dugme.custom_minimum_size = Vector2(124, 124)
	ana_dugme.add_theme_font_size_override("font_size", 23)
	ana_dugme.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ana_dugme.offset_left = -146
	ana_dugme.offset_top = -146
	ana_dugme.offset_right = -22
	ana_dugme.offset_bottom = -22
	ana_dugme.pressed.connect(_on_ana_dugme)
	katman.add_child(ana_dugme)

	ipucu_dugmesi = pul_dugmesi("💡\nİpucu", Cini.DENIZ)
	ipucu_dugmesi.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	ipucu_dugmesi.offset_left = 22
	ipucu_dugmesi.offset_top = -114
	ipucu_dugmesi.offset_right = 114
	ipucu_dugmesi.offset_bottom = -22
	ipucu_dugmesi.visible = false
	ipucu_dugmesi.pressed.connect(_on_ipucu)
	katman.add_child(ipucu_dugmesi)


# Arayüzü ekrana göre dizer ve haritayı kalan boşluğa sığdırır (telefon çevrilince yeniden)
func yerlestir() -> void:
	var e := Ekran.boy()
	var dik := Ekran.dik
	sol_ust.position = Vector2(12, 12) if dik else Vector2(20, 16)
	olay_cipi.offset_right = -12 if dik else -20
	olay_cipi.offset_top = 14
	olay_cipi.add_theme_font_size_override("font_size", 16 if dik else 17)
	harita_adi.offset_top = 92 if dik else 12
	ust_orta.offset_top = 88 if dik else 10
	ust_orta.offset_bottom = ust_orta.offset_top + 100
	gorev_yazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if dik else TextServer.AUTOWRAP_OFF
	gorev_ust.autowrap_mode = gorev_yazi.autowrap_mode
	gorev_alt.autowrap_mode = gorev_yazi.autowrap_mode
	gorev_yazi.custom_minimum_size.x = e.x - 230 if dik else 0.0
	alt_orta.offset_left = 10 if dik else 130
	alt_orta.offset_right = -10 if dik else -160
	alt_orta.offset_top = -100 if dik else -98
	alt_orta.offset_bottom = -12 if dik else -20
	mesaj_kutusu.custom_minimum_size.x = e.x - 20 if dik else minf(820, e.x - 300)
	mesaj.add_theme_font_size_override("font_size", 18 if dik else 19)
	# Dik ekranda bütün düğmeler başparmağın altında, tek sırada
	if dik:
		Ekran.yerles(ana_dugme, Rect2(0.5, 1, 0, 0), -110, -216, 110, -114)
		Ekran.yerles(ipucu_dugmesi, Rect2(0, 1, 0, 0), 12, -210, 116, -114)
		Ekran.yerles(harita.yakinlik_kutusu, Rect2(1, 1, 0, 0), -72, -424, -12, -232)
	else:
		Ekran.yerles(ana_dugme, Rect2(1, 1, 0, 0), -146, -146, -22, -22)
		Ekran.yerles(ipucu_dugmesi, Rect2(0, 1, 0, 0), 22, -114, 114, -22)
		Ekran.yerles(harita.yakinlik_kutusu, Rect2(1, 0.5, 0, 0), -76, -120, -18, 70)
	harita.pay_ust = 205.0 if dik else 105.0
	harita.pay_alt = 225.0 if dik else 118.0
	harita.pay_yan = 6.0 if dik else 40.0
	harita.kamerayi_yenile()
	if kart_paneli and not kart_paneli.is_queued_for_deletion():
		kart_paneli.queue_free()
		kart_paneli = null
		kartlari_goster()


func asama_yaz(metin: String, renk: Color) -> void:
	asama_rozeti.text = metin
	var s := hap_stili(renk, renk.darkened(0.2), 0)
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	asama_rozeti.add_theme_stylebox_override("normal", s)


func olay_cipini_yaz() -> void:
	var olay_metin: String = (" · " + Oyun.olay["baslik"]) if not Oyun.olay.is_empty() else ""
	olay_cipi.text = "Tur %d/%d%s" % [mini(Oyun.tur, Oyun.tur_sayisi()), Oyun.tur_sayisi(), olay_metin]


func oyuncu_seridini_guncelle(vurgu: int = -1) -> void:
	for c in oyuncu_seridi.get_children():
		c.queue_free()
	if vurgu < 0:
		vurgu = Oyun.sira
	for i in Oyun.oyuncular.size():
		var o: Dictionary = Oyun.oyuncular[i]
		var renk: Color = Oyun.OYUNCU_RENKLERI[i % 4]
		var etkin := i == vurgu
		var cip := Afis.cip("%s P%d  ⭐ %d" % ["♟" if etkin else "", o["no"], Oyun.puan(o)], 18 if etkin else 15,
			Color.WHITE if etkin else renk.darkened(0.35))
		var s := hap_stili(renk.darkened(0.20) if etkin else RENK_KREM, Cini.ALTIN if etkin else renk, 2)
		s.content_margin_top = 4
		s.content_margin_bottom = 4
		s.content_margin_left = 10
		s.content_margin_right = 10
		cip.add_theme_stylebox_override("normal", s)
		oyuncu_seridi.add_child(cip)
	olay_cipini_yaz()


func gorev_goster(ust: String, yazi: String, resim: Texture2D, kenar: Color, alt_yazi: String = "") -> void:
	gorev_ust.text = ust
	gorev_yazi.text = yazi
	gorev_alt.text = alt_yazi
	gorev_alt.visible = alt_yazi != ""
	gorev_resmi.texture = resim
	gorev_resmi.visible = resim != null
	gorev_kutusu.add_theme_stylebox_override("panel", hap_stili(RENK_KREM, kenar, 4))
	gorev_kutusu.visible = true
	gorev_kutusu.pivot_offset = gorev_kutusu.size / 2
	gorev_kutusu.scale = Vector2(0.85, 0.85)
	gorev_kutusu.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(gorev_kutusu, "scale", Vector2.ONE, 0.25)


func ana_dugme_ayarla(metin: String, gorunur: bool = true) -> void:
	ana_dugme.text = metin
	ana_dugme.visible = gorunur
	ana_dugme.disabled = false


# Uçan "+5" yazısı ilin üstünde çıksın, ekrandan taşmasın
func ekran_konumu(plaka: int) -> Vector2:
	var yer: Vector2 = harita.kamera.unproject_position(harita.il_ustu(plaka)) + Vector2(-60, -46)
	return yer.clamp(Vector2(10, 120), Ekran.boy() - Vector2(190, 160))


# Yeni turun olay kartı ve "Sıra kimde?" afişi
func acilis_afisleri() -> void:
	if Oyun.olay_gosterilecek:
		await Afis.olay_karti(%Arayuz)
	if Oyun.sira_gosterilecek:
		Oyun.sira_gosterilecek = false
		Ses.cal("kart")
		Afis.goster(%Arayuz, "SIRA: %s" % Oyun.oyuncu_adi().to_upper(), "Tur %d/%d · Lokantaya yeni sipariş geliyor!" % [
			Oyun.tur, Oyun.tur_sayisi()], Oyun.OYUNCU_RENKLERI[Oyun.sira % 4], 1.2)
		await get_tree().create_timer(0.6).timeout


func _process(delta: float) -> void:
	if donuyor:
		ibare_sayaci += delta
		if ibare_sayaci >= ibare_bekleme:
			ibare_sayaci = 0.0
			ibare_bekleme = randf_range(Kurallar.IBARE_EN_HIZLI, Kurallar.IBARE_EN_YAVAS)
			harita.ibare = Veri.iller.keys().pick_random()
			harita.yenile()
			Ses.cal("tik", randf_range(0.8, 1.3))


func _on_ana_dugme() -> void:
	match asama:
		"siparis":
			_on_siparis_al()
		"bitti":
			get_tree().change_scene_to_file("res://sahneler/mutfak.tscn")


# ---------------------------------------------------------------------
# 1. SİPARİŞ KARTLARI
# ---------------------------------------------------------------------
func siparis_asamasi() -> void:
	asama = "siparis"
	harita.isim_gizli = true
	harita.yolculuk_modu = false
	harita.hedef = 0
	harita.ibare = 0
	harita.bolge_ipucu = ""
	harita.rota_izini_sifirla(0)
	harita.yenile()
	ipucu_dugmesi.visible = false
	gorev_kutusu.visible = false
	ana_dugme_ayarla("Sipariş\nal")
	asama_yaz("1 · SİPARİŞ", RENK_TURUNCU)
	mesaj.text = "%s, lokantaya müşteri geldi! 'Sipariş al' düğmesine bas, 3 siparişten birini seç." % Oyun.oyuncu_adi()


func _on_siparis_al() -> void:
	if asama != "siparis" or donuyor:
		return
	donuyor = true
	ana_dugme.disabled = true
	Ses.cal("zar")
	mesaj.text = "Siparişler geliyor..."
	await get_tree().create_timer(Kurallar.IBARE_SURESI).timeout
	donuyor = false
	harita.ibare = 0
	harita.yenile()
	ana_dugme.visible = false
	kartlar = Oyun.kart_cek()
	kartlari_goster()


func kartlari_goster() -> void:
	if kart_paneli:
		kart_paneli.queue_free()
	var dik := Ekran.dik
	var ortalayici := CenterContainer.new()
	ortalayici.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ortalayici.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ortalayici.offset_bottom = -64 if dik else (-50 if Ekran.basik else -52)
	var perde := ColorRect.new()
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	perde.color = Color("051d2ba8")
	%Arayuz.add_child(perde)
	var aciklama := Afis.cip("Bir sipariş seç, sonra yemeğin ilini bul." if dik else "Bir sipariş seç, ardından yemeğin ilini haritada bul.", 20 if dik else 22, Cini.KAGIT)
	aciklama.add_theme_stylebox_override("normal", Cini.pano(true, 26, 10, false))
	aciklama.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	aciklama.grow_horizontal = Control.GROW_DIRECTION_BOTH
	aciklama.grow_vertical = Control.GROW_DIRECTION_BEGIN
	aciklama.offset_bottom = -28 if not Ekran.telefon else -14
	perde.add_child(aciklama)
	perde.add_child(ortalayici)
	kart_paneli = BoxContainer.new()
	kart_paneli.vertical = dik
	kart_paneli.add_theme_constant_override("separation", 30 if dik else 22)
	ortalayici.add_child(kart_paneli)
	kart_paneli.tree_exited.connect(perde.queue_free)
	for i in kartlar.size():
		var kart := siparis_karti(i)
		kart_paneli.add_child(kart)
		kart.modulate.a = 0.0
		Afis.merkez_pivot(kart)
		kart.scale = Vector2(0.8, 0.8)
		var t := kart.create_tween().set_parallel()
		t.tween_property(kart, "modulate:a", 1.0, 0.22).set_delay(0.13 * i)
		t.tween_property(kart, "scale", Vector2.ONE, 0.3).set_delay(0.13 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		get_tree().create_timer(0.13 * i).timeout.connect(func(): Ses.cal("kart", 1.0 + 0.1 * i))
	mesaj_kutusu.hide()
	harita.yakinlik_kutusu.hide()


# Tek sipariş kartı. Yatay ekranda resim üstte, dik ekranda solda durur.
# Kartın her yerine dokunulabilir (yalnız düğmesine değil).
func siparis_karti(i: int) -> PanelContainer:
	var dik := Ekran.dik
	var p: int = kartlar[i]
	var il: Dictionary = Veri.oyun_illeri[p]
	var toplanan: int = Oyun.aktif()["dolap"].get(p, []).size()
	var kart := PanelContainer.new()
	kart.custom_minimum_size = Vector2(Ekran.en(560, 50), 0) if dik else Vector2(316, 0)
	kart.add_theme_stylebox_override("panel", Cini.pano(false, 26, 20) if dik else Cini.pano(false, 28, 26 if Ekran.basik else 36))
	kart.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	kart.gui_input.connect(func(olay: InputEvent):
		if olay is InputEventMouseButton and olay.button_index == MOUSE_BUTTON_LEFT and not olay.pressed:
			siparis_secildi(p))
	var satir := BoxContainer.new()
	satir.vertical = not dik
	satir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	satir.add_theme_constant_override("separation", 16 if dik else 6)
	kart.add_child(satir)
	var fis := Afis.cip("Sipariş 0%d" % (i + 1), 21 if dik else 23, Cini.DENIZ)
	fis.add_theme_font_override("font", Cini.BASLIK)
	var resim := TextureRect.new()
	resim.texture = Veri.gorsel_yukle(il["gorsel"])
	resim.custom_minimum_size = Vector2(180, 180) if dik else Vector2(0, 150 if Ekran.basik else 198)
	resim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	resim.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	resim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Tepsi.ekle(resim)
	if not dik:
		satir.add_child(fis)
	satir.add_child(resim)
	var kutu := VBoxContainer.new()
	kutu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kutu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	kutu.alignment = BoxContainer.ALIGNMENT_CENTER
	kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kutu.add_theme_constant_override("separation", 6)
	satir.add_child(kutu)
	if dik:
		kutu.add_child(fis)
	var ad := Afis.etiket(Oyun.maskeli_ad(p), 24 if dik else 25, Cini.LACIVERT)
	ad.add_theme_font_override("font", Cini.BASLIK)
	ad.custom_minimum_size.y = 0 if dik else 68
	ad.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kutu.add_child(ad)
	kutu.add_child(Afis.etiket(Oyun.malzeme_ipucu(p), 16, Cini.BAKIR.darkened(0.35)))
	var etiketler: Array = ["%d/4 ürün hazır" % toplanan]
	if Oyun.festival_ili_mi(p):
		etiketler.append("Festival")
	if p == Oyun.gunun_lezzeti():
		etiketler.append("Günün lezzeti")
	var bilgi := Afis.etiket(" · ".join(etiketler), 16, Cini.DENIZ)
	bilgi.custom_minimum_size.y = 0 if dik else (24 if Ekran.basik else 40)
	bilgi.size_flags_vertical = Control.SIZE_FILL if dik else Control.SIZE_EXPAND_FILL
	kutu.add_child(bilgi)
	var sec := Button.new()
	sec.text = "Siparişi seç   ›"
	Cini.dugme(sec, Cini.ATES)
	sec.custom_minimum_size = Vector2(0, 54)
	sec.add_theme_font_size_override("font_size", 21)
	sec.pressed.connect(siparis_secildi.bind(p))
	kutu.add_child(sec)
	return kart


func siparis_secildi(plaka: int) -> void:
	if asama != "siparis":
		return
	if kart_paneli:
		kart_paneli.queue_free()
		kart_paneli = null
	Ses.cal("kart", 1.3)
	mesaj_kutusu.show()
	harita.yakinlik_kutusu.show()
	Oyun.siparis_sec(plaka)
	bul_asamasi()


# ---------------------------------------------------------------------
# 2. İLİ BUL
# ---------------------------------------------------------------------
func bul_asamasi() -> void:
	asama = "bul"
	bolge_ipucu_alindi = false
	harita.isim_gizli = true
	harita.fare_vurgusu = true
	var resim := Veri.gorsel_yukle(Veri.oyun_illeri[Oyun.hedef]["gorsel"])
	gorev_goster("🍲 Bu lezzet hangi ilin? Haritada bul!", Oyun.maskeli_ad(Oyun.hedef), resim, RENK_TURUNCU, Oyun.malzeme_ipucu(Oyun.hedef))
	hak_yaz(Kurallar.BUL_HAKKI)
	asama_yaz("2 · İLİ BUL", Cini.DENIZ)
	ana_dugme.visible = false
	ipucu_dugmesi.visible = true
	ipucu_dugmesi.text = "Bölge\nipucu"
	var bolge: String = Veri.oyun_illeri[Oyun.hedef]["bolge"]
	if Oyun.bolge_ipucu_var_mi():
		bolge_ipucunu_ac(false)
		var neden := "🧭 Usta Rehber" if Oyun.olay_mu("pusula") else "🤝 Şef Desteği (geride olana yardım)"
		mesaj.text = "%s: Bu lezzet %s Bölgesi'nden! Boyalı illerden birine tıkla." % [neden, bolge]
	else:
		mesaj.text = "Yemeğin ilini haritada bul ve tıkla. %d hakkın var. Zorlanırsan 'Bölge ipucu'na tıkla (−2 puan)." % Kurallar.BUL_HAKKI
		if Dokunma.parmakla:
			mesaj.text = "Yemeğin ilini bul ve dokun, %d hakkın var. İki parmağınla ya da + ile haritayı büyütebilirsin." % Kurallar.BUL_HAKKI


func hak_yaz(kalan: int) -> void:
	hak_etiketi.text = "❤".repeat(kalan) + "♡".repeat(maxi(0, Kurallar.BUL_HAKKI - kalan))


func bolge_ipucunu_ac(ucretli: bool) -> void:
	if bolge_ipucu_alindi:
		return
	bolge_ipucu_alindi = true
	if ucretli:
		Oyun.aktif()["bonus"] -= 2
		oyuncu_seridini_guncelle()
	harita.bolge_ipucu = Veri.oyun_illeri[Oyun.hedef]["bolge"]
	harita.yenile()
	ipucu_dugmesi.visible = false
	Ses.cal("olay")


func _on_ipucu() -> void:
	if asama == "bul":
		bolge_ipucunu_ac(true)
		mesaj.text = "💡 Bu lezzet %s Bölgesi'nden. Boyalı illerden birine tıkla! (−2 puan)" % Veri.oyun_illeri[Oyun.hedef]["bolge"]
	elif asama == "rota":
		pusula_kullanildi = true
		ipucu_dugmesi.visible = false
		ipucunu_guncelle(true)
		harita.yenile()
		Ses.cal("olay")
		mesaj.text = "🧭 Altın pusula açıldı: altın halkalı iller en kısa yolda. (Kervan Ustası bonusu bu tur yok.)"


func _on_il_tiklandi(plaka: int) -> void:
	match asama:
		"bul":
			bul_tiklandi(plaka)
		"kapma":
			kapma_tiklandi(plaka)
		"rota":
			rota_tiklandi(plaka)


func yanlis_geri_bildirimi(plaka: int, ipucu: String) -> void:
	Ses.cal("yanlis")
	harita.sars(0.07)
	harita.isaretle(plaka, Color(0.62, 0.64, 0.68), 1.2)
	Afis.ucan_yazi(%Arayuz, Oyun.il_adi(plaka) + " değil", ekran_konumu(plaka), Color(0.85, 0.2, 0.15))
	mesaj.text = "✘ Tıkladığın il %s. %s" % [Oyun.il_adi(plaka), ipucu]


func dogru_geri_bildirimi(plaka: int, puan: int, kim: int) -> void:
	Ses.cal("dogru")
	Ses.cal("seri", 1.1)
	harita.isaretle(plaka, Color(0.30, 0.80, 0.38), 1.6)
	Afis.konfeti(%Arayuz, 70)
	Afis.ucan_yazi(%Arayuz, "+%d" % puan, ekran_konumu(plaka), Color(0.22, 0.62, 0.20))
	oyuncu_seridini_guncelle(kim)


func bul_tiklandi(plaka: int) -> void:
	var sonuc: Dictionary = Oyun.bul_dene(plaka)
	if sonuc["dogru"]:
		dogru_geri_bildirimi(plaka, sonuc["puan"], Oyun.sira)
		bulundu(plaka, "✔ Bravo! %d. tıklamada buldun: +%d puan." % [Oyun.bul_deneme, sonuc["puan"]])
		return
	hak_yaz(Kurallar.BUL_HAKKI - Oyun.bul_deneme)
	yanlis_geri_bildirimi(plaka, sonuc["ipucu"])
	if sonuc["bitti"]:
		asama = "bekle"
		await get_tree().create_timer(1.2).timeout
		kapma_baslat()


# ---------------------------------------------------------------------
# 3. KAPMA (bekleyen oyuncular da oyunda!)
# ---------------------------------------------------------------------
func kapma_baslat() -> void:
	kapma_listesi = Oyun.kapma_sirasi()
	sonraki_kapma()


func sonraki_kapma() -> void:
	if kapma_listesi.is_empty():
		dogruyu_goster()
		return
	kapan = kapma_listesi.pop_front()
	asama = "kapma"
	var renk: Color = Oyun.OYUNCU_RENKLERI[kapan % 4]
	oyuncu_seridini_guncelle(kapan)
	Ses.cal("kart")
	Afis.goster(%Arayuz, "⚡ KAPMA: P%d" % (kapan + 1), "%s, bu siparişi sen kap! Tek tıklama hakkın var." % Oyun.oyuncu_adi(kapan), renk, 1.0)
	gorev_ust.text = "⚡ KAPMA SIRASI: %s" % Oyun.oyuncu_adi(kapan)
	gorev_kutusu.add_theme_stylebox_override("panel", hap_stili(RENK_KREM, renk, 5))
	hak_etiketi.text = "⚡"
	asama_yaz("⚡ KAPMA", renk)
	mesaj.text = "%s bulamadı! Şimdi %s tıklasın: doğru bulursa +%d puan." % [Oyun.oyuncu_adi(), Oyun.oyuncu_adi(kapan), Kurallar.PUAN_KAPMA]


func kapma_tiklandi(plaka: int) -> void:
	var sonuc: Dictionary = Oyun.kapma_dene(kapan, plaka)
	if sonuc["dogru"]:
		dogru_geri_bildirimi(plaka, sonuc["puan"], kapan)
		bulundu(plaka, "⚡ %s kaptı: +%d puan! Yolculuğa yine %s çıkıyor." % [Oyun.oyuncu_adi(kapan), sonuc["puan"], Oyun.oyuncu_adi()])
		return
	yanlis_geri_bildirimi(plaka, sonuc["ipucu"])
	asama = "bekle"
	await get_tree().create_timer(1.1).timeout
	sonraki_kapma()


# Kimse bulamazsa: KIRMIZI IŞIK doğru ilin üstünde yanıp söner
func dogruyu_goster() -> void:
	asama = "goster"
	oyuncu_seridini_guncelle()
	mesaj.text = "Kimse bulamadı. Doğru il kırmızı yanıyor..."
	harita.isim_gizli = false
	for i in 4:
		harita.ibare = Oyun.hedef
		harita.yenile()
		Ses.cal("tik", 0.7)
		await get_tree().create_timer(0.28).timeout
		harita.ibare = 0
		harita.yenile()
		await get_tree().create_timer(0.18).timeout
	bulundu(Oyun.hedef, "Doğru cevap: %s. Bir dahaki sefere bulursun!" % Oyun.il_adi(Oyun.hedef))


func bulundu(plaka: int, ilk_mesaj: String) -> void:
	asama = "bekle"
	ipucu_dugmesi.visible = false
	harita.isim_gizli = false
	harita.bolge_ipucu = ""
	harita.hedef = plaka
	harita.yenile()
	harita.kamerayi_tam_haritaya_al(0.6)      # il nerede? Türkiye'nin bütününde görünsün
	var il: Dictionary = Veri.oyun_illeri[plaka]
	gorev_goster("📍 %s · %s Bölgesi" % [Oyun.il_adi(plaka), il["bolge"]], il["yemek"], Veri.gorsel_yukle(il["gorsel"]), harita.bolge_rengi(il["bolge"]))
	hak_etiketi.text = ""
	mesaj.text = ilk_mesaj
	await get_tree().create_timer(1.8).timeout
	rota_asamasi()


# ---------------------------------------------------------------------
# 4. ROTA ÇİZ (komşuluk bilgisi = hamle)
# ---------------------------------------------------------------------
func rota_asamasi() -> void:
	asama = "rota"
	atilan_adim = 0
	pusula_kullanildi = false
	var konum: int = Oyun.aktif()["konum"]
	en_kisa = Oyun.mesafe(konum, Oyun.hedef)
	oyuncu_seridini_guncelle()
	harita.yolculuk_modu = true
	harita.fare_vurgusu = false
	harita.rota_izini_sifirla(konum)
	ipucunu_guncelle(false)
	harita.yenile()
	rotayi_cercevele(1.0)
	asama_yaz("3 · ROTA ÇİZ", Cini.YESIL)
	hak_etiketi.text = "👣 0 / %d" % en_kisa
	ipucu_dugmesi.visible = true
	ipucu_dugmesi.text = "🧭\nPusula"
	mesaj.text = "%s %s rota çiz: yeşil halkalı KOMŞU illere tıkla. En kısa yol %d il → 🐪 Kervan Ustası +%d!" % [
		Veri.ekli(Oyun.il_adi(konum), "den"), Veri.ekli(Oyun.il_adi(Oyun.hedef), "e"), en_kisa, Kurallar.PUAN_ROTA * (2 if Oyun.olay_mu("ruzgar") else 1)]


# Bulunulan il, bütün komşuları ve hedef hep ekranda kalsın
func rotayi_cercevele(sure: float) -> void:
	var konum: int = Oyun.aktif()["konum"]
	harita.kamerayi_illere_al([konum, Oyun.hedef] + Veri.iller[konum]["komsular"], sure)


func ipucunu_guncelle(goster: bool) -> void:
	if goster or pusula_kullanildi:
		harita.ipucu_iller = Oyun.en_kisa_yon(Oyun.aktif()["konum"], Oyun.hedef)
	else:
		harita.ipucu_iller = []


func rota_tiklandi(plaka: int) -> void:
	if harita.aktif_karakter().yuruyor:
		return
	var onceki: int = Oyun.aktif()["konum"]
	var kalan_once := Oyun.mesafe(onceki, Oyun.hedef)
	var sonuc: String = Oyun.ilerle(plaka)
	if sonuc == "komsu_degil":
		Ses.cal("yanlis")
		harita.sars(0.04)
		mesaj.text = "⚠ %s, %s iline komşu değil. Yeşil halkalı illerden birine tıkla." % [Oyun.il_adi(plaka), Oyun.il_adi(onceki)]
		return
	atilan_adim += 1
	harita.aktif_karakteri_yurut(plaka)
	var kalan := Oyun.mesafe(plaka, Oyun.hedef)
	hak_etiketi.text = "👣 %d / %d" % [atilan_adim, en_kisa]
	if sonuc == "ilerledi":
		# Yanlış yöne gidince pusula kendiliğinden açılır (öğretici)
		if kalan >= kalan_once and not pusula_kullanildi:
			pusula_kullanildi = true
			ipucu_dugmesi.visible = false
			mesaj.text = "↩ %s hedeften uzaklaştırdı. 🧭 Pusula açıldı: altın halkalı iller en kısa yolda." % Oyun.il_adi(plaka)
		else:
			mesaj.text = "♟ %s! Hedefe %d il kaldı." % [Oyun.il_adi(plaka), kalan]
		ipucunu_guncelle(false)
		harita.yenile()
		rotayi_cercevele(0.7)
		return
	# Vardı
	asama = "vardi"
	harita.yolculuk_modu = false
	harita.ipucu_iller = []
	harita.yenile()
	ipucu_dugmesi.visible = false
	await harita.aktif_karakter().yurume_bitti
	var bonus: int = 0 if pusula_kullanildi else Oyun.rota_puani(atilan_adim, en_kisa)
	oyuncu_seridini_guncelle()
	if bonus > 0:
		Ses.cal("seri")
		Afis.konfeti(%Arayuz, 50)
		Afis.goster(%Arayuz, "🐪 KERVAN USTASI", "En kısa yoldan geldin: +%d puan!" % bonus, Color(0.75, 0.50, 0.10), 1.2)
	else:
		Ses.cal("dogru")
		Afis.goster(%Arayuz, "🎉 %s" % Tabela.buyuk_harf(Oyun.il_adi(Oyun.hedef)), "Lezzet durağına hoş geldin!", Color(0.84, 0.28, 0.14), 1.0)
	mesaj.text = "%s %d adımda vardın. Şehir açılıyor..." % [Veri.ekli(Oyun.il_adi(Oyun.hedef), "e"), atilan_adim]
	await get_tree().create_timer(1.5).timeout
	get_tree().change_scene_to_file("res://sahneler/sehir.tscn")
