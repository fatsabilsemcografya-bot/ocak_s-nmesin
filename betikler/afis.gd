# =====================================================================
# afis.gd  -  EKRANA GELEN AFİŞLER, OLAY KARTI VE KONFETİ
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Afis.goster(katman, "BAŞLIK", "alt yazı", renk)   -> 1,6 sn görünüp kaybolan afiş
# await Afis.olay_karti(katman)                     -> turun olay kartını gösterir, tıklayınca kapanır
# Afis.konfeti(katman)                              -> ekrana renkli kâğıt yağdırır
# Afis.ucan_yazi(katman, "+2", konum, renk)          -> yukarı uçup kaybolan puan yazısı
# =====================================================================
class_name Afis
extends RefCounted

const KREM := Color(0.99, 0.96, 0.89)
const KAHVE := Color(0.30, 0.13, 0.04)


static func stil(zemin: Color, kenar: Color, kalinlik: int = 4, kose: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = zemin
	s.border_color = kenar
	s.set_border_width_all(kalinlik)
	s.set_corner_radius_all(kose)
	s.set_content_margin_all(18)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 14
	return s


static func etiket(metin: String, boy: int, renk: Color) -> Label:
	var e := Label.new()
	e.text = metin
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.add_theme_font_size_override("font_size", boy)
	e.add_theme_color_override("font_color", renk)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e


# Tek satırlık etiket (çip, rozet): kutuya sığmak için harf harf kırılmasın
static func cip(metin: String, boy: int, renk: Color) -> Label:
	var e := etiket(metin, boy, renk)
	e.autowrap_mode = TextServer.AUTOWRAP_OFF
	return e


# Kısa süre görünen büyük afiş (ör. "SIRA: OYUNCU 2")
static func goster(katman: Node, baslik: String, alt: String, renk: Color, sure: float = 1.6) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Cini.pano(false, 44, 34))
	kapsa(panel, 620)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kutu := VBoxContainer.new()
	kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(kutu)
	var ad := etiket(baslik, 34, Cini.LACIVERT)
	ad.add_theme_font_override("font", Cini.BASLIK)
	kutu.add_child(ad)
	var serit := ColorRect.new()
	serit.color = renk.lightened(0.23)
	serit.custom_minimum_size = Vector2(104, 3)
	serit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	serit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kutu.add_child(serit)
	if alt != "":
		kutu.add_child(etiket(alt, 22, Cini.DENIZ))
	var orta := ortala(katman)
	orta.add_child(panel)
	merkez_pivot(panel)
	panel.scale = Vector2(0.4, 0.4)
	panel.modulate.a = 0.0
	var t := panel.create_tween()
	t.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(panel, "modulate:a", 1.0, 0.2)
	t.tween_interval(sure)
	t.tween_property(panel, "modulate:a", 0.0, 0.3)
	t.tween_callback(orta.queue_free)


# Kutunun genişliği: istenen kadar, ama ekrandan taşmadan
static func kapsa(c: Control, genislik: float) -> void:
	c.custom_minimum_size.x = Ekran.en(genislik, 56)


# Ekranı kaplayan, içindekini ortalayan kap (fareyi engellemez)
static func ortala(katman: Node) -> CenterContainer:
	var orta := CenterContainer.new()
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	orta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	katman.add_child(orta)
	return orta


static func merkez_pivot(c: Control) -> void:
	c.resized.connect(func(): c.pivot_offset = c.size / 2)


# Turun olay kartı: oyuncu "Tamam"a basana kadar bekler
static func olay_karti(katman: Node) -> void:
	var o: Dictionary = Oyun.olay
	if o.is_empty():
		return
	Oyun.olay_gosterilecek = false
	Ses.cal("olay")
	var perde := ColorRect.new()
	perde.color = Color("071d29aa")
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	katman.add_child(perde)
	var orta := CenterContainer.new()
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	perde.add_child(orta)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Cini.pano(false, 42, 34))
	kapsa(panel, 560)
	var kutu := VBoxContainer.new()
	kutu.add_theme_constant_override("separation", 12)
	panel.add_child(kutu)
	kutu.add_child(etiket("TUR %d · OLAY KARTI" % Oyun.tur, 18, Color(0.6, 0.35, 0.1)))
	var baslik := etiket(o["baslik"], 36, Cini.LACIVERT)
	baslik.add_theme_font_override("font", Cini.BASLIK)
	kutu.add_child(baslik)
	kutu.add_child(etiket(o["metin"], 22, Cini.LACIVERT))
	var tamam := Button.new()
	tamam.text = "Yola devam   ›"
	Cini.dugme(tamam, Cini.ATES)
	tamam.custom_minimum_size = Vector2(0, 54)
	tamam.add_theme_font_size_override("font_size", 22)
	kutu.add_child(tamam)
	orta.add_child(panel)
	merkez_pivot(panel)
	panel.rotation_degrees = -6
	var t := panel.create_tween()
	t.tween_property(panel, "rotation_degrees", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tamam.grab_focus()
	await tamam.pressed
	perde.queue_free()


# Ekran boyunca renkli kâğıt yağmuru (yemek pişince, oyun bitince)
static func konfeti(katman: Node, adet: int = 90) -> void:
	var boyut: Vector2 = katman.get_viewport().get_visible_rect().size
	var renkler := [Cini.ATES, Cini.ALTIN, Cini.DENIZ, Cini.KAGIT, Cini.YESIL]
	for i in adet:
		var k := ColorRect.new()
		k.color = renkler.pick_random()
		k.size = Vector2(randf_range(8, 14), randf_range(12, 20))
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		k.position = Vector2(randf_range(0, boyut.x), randf_range(-180, -20))
		k.rotation = randf_range(0, TAU)
		katman.add_child(k)
		var sure := randf_range(1.6, 2.8)
		var t := k.create_tween().set_parallel()
		t.tween_property(k, "position", k.position + Vector2(randf_range(-160, 160), boyut.y + 220), sure).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.tween_property(k, "rotation", k.rotation + randf_range(-9, 9), sure)
		t.chain().tween_callback(k.queue_free)


# Yukarı uçan küçük yazı (ör. "+2 puan")
static func ucan_yazi(katman: Node, metin: String, konum: Vector2, renk: Color) -> void:
	var e := cip(metin, 30, renk)
	e.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02))
	e.add_theme_constant_override("outline_size", 10)
	e.position = konum
	katman.add_child(e)
	var t := e.create_tween().set_parallel()
	t.tween_property(e, "position:y", konum.y - 90, 1.2).set_ease(Tween.EASE_OUT)
	t.tween_property(e, "modulate:a", 0.0, 1.2).set_delay(0.4)
	t.chain().tween_callback(e.queue_free)
