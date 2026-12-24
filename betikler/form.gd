# =====================================================================
# form.gd  -  ÖLÇME EKRANLARININ ORTAK PARÇALARI (zemin, kart, düğme)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Öğretmen paneli, öğrenci girişi ve test ekranı aynı görünsün diye
# tekrar eden parçalar burada durur.
# =====================================================================
class_name Form
extends RefCounted

const ZEMIN := Color(0.80, 0.93, 0.92)
const KREM := Color(1.0, 0.99, 0.96)
const KOYU := Color(0.16, 0.22, 0.26)
const TURUNCU := Color(0.93, 0.47, 0.13)
const YESIL := Color(0.16, 0.55, 0.32)
const MAVI := Color(0.16, 0.42, 0.72)
const GRI := Color(0.45, 0.50, 0.53)
const KIRMIZI := Color(0.80, 0.20, 0.16)


static func zemin_yap(ekran: Control) -> void:
	var z := ColorRect.new()
	z.color = ZEMIN
	z.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ekran.add_child(z)


# Ekranın ortasında kart açar; içine eklenecek kutuyu (VBox) döndürür.
static func kart(ekran: Control, genislik: int) -> VBoxContainer:
	var orta := CenterContainer.new()
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ekran.add_child(orta)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", stil(KREM, TURUNCU, 4))
	panel.custom_minimum_size = Vector2(genislik, 0)
	orta.add_child(panel)
	var kutu := VBoxContainer.new()
	kutu.add_theme_constant_override("separation", 12)
	panel.add_child(kutu)
	return kutu


static func stil(zemin: Color, kenar: Color, kalinlik: int) -> StyleBoxFlat:
	var s := Afis.stil(zemin, kenar, kalinlik, 16)
	s.shadow_size = 6
	s.shadow_color = Color(0, 0, 0, 0.18)
	return s


static func yazi(metin: String, boy: int, renk: Color = KOYU, sola: bool = false) -> Label:
	var e := Afis.etiket(metin, boy, renk)
	if sola:
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return e


static func dugme(metin: String, renk: Color, islem: Callable, boy: int = 20) -> Button:
	var d := Button.new()
	d.text = metin
	d.custom_minimum_size = Vector2(0, 48)
	d.add_theme_font_size_override("font_size", boy)
	boya(d, renk)
	d.pressed.connect(islem)
	return d


# Beyaz yazı kutusu (öğrenci görüşü, şifre, kod)
static func yazi_alani(boy: int, ipucu: String = "") -> LineEdit:
	var a := LineEdit.new()
	a.placeholder_text = ipucu
	a.custom_minimum_size = Vector2(0, 48)
	a.add_theme_font_size_override("font_size", boy)
	a.add_theme_color_override("font_color", KOYU)
	a.add_theme_color_override("caret_color", KOYU)
	a.add_theme_color_override("font_placeholder_color", Color(KOYU, 0.45))
	for durum in ["normal", "focus"]:
		var s := Afis.stil(Color.WHITE, GRI if durum == "normal" else MAVI, 2 if durum == "normal" else 3, 8)
		s.shadow_size = 0
		s.draw_center = durum == "normal"     # odak çerçevesi yazının üstünü örtmesin
		a.add_theme_stylebox_override(durum, s)
	return a


# Düğmenin rengi. Açık zeminde koyu, koyu zeminde beyaz yazı kullanılır.
static func boya(d: Button, renk: Color) -> void:
	for durum in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = renk.lightened(0.12) if durum == "hover" else renk
		if durum == "disabled":
			s.bg_color = Color(0.80, 0.82, 0.82)
		if durum == "focus":
			s.draw_center = false
		s.set_corner_radius_all(10)
		s.set_border_width_all(2)
		s.border_color = renk.darkened(0.25) if durum != "disabled" else Color(0.7, 0.72, 0.72)
		s.content_margin_left = 12
		s.content_margin_right = 12
		s.content_margin_top = 5
		s.content_margin_bottom = 5
		d.add_theme_stylebox_override(durum, s)
	var yazi_rengi := KOYU if renk.get_luminance() > 0.6 else Color.WHITE
	for ad in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		d.add_theme_color_override(ad, yazi_rengi)
	d.add_theme_color_override("font_disabled_color", Color(0.45, 0.48, 0.48))


# Ekranı karartıp ortada bir soru sorar. Düğmeler: [[metin, renk, işlem], ...]
static func sor(ekran: Control, baslik: String, metin: String, dugmeler: Array) -> void:
	var perde := ColorRect.new()
	perde.color = Color(0, 0, 0, 0.55)
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ekran.add_child(perde)
	var kutu := kart(perde, 620)
	kutu.add_child(yazi(baslik, 28))
	kutu.add_child(yazi(metin, 19))
	var satir := HBoxContainer.new()
	satir.add_theme_constant_override("separation", 12)
	kutu.add_child(satir)
	for d in dugmeler:
		var b := dugme(d[0], d[1], func():
			perde.queue_free()
			d[2].call())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		satir.add_child(b)
