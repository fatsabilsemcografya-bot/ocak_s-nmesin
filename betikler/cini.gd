# Gezginin Defteri. Aynı kâğıt, matbaa renkleri ve posta pulları bütün
# sahnelerde kullanılır. Eski Cini adı mevcut sahne bağlantılarını korur.
class_name Cini
extends StyleBox

const LACIVERT := Color("10354c")
const KAGIT := Color("fff4da")
const BAKIR := Color("966132")
const ALTIN := Color("f6ba4b")
const DENIZ := Color("146965")
const ATES := Color("b73022")
const YESIL := Color("36693e")
const BASLIK := preload("res://yazitipi/baslik.tres")
const METIN := preload("res://yazitipi/kalin.tres")
const SAYFA := preload("res://gorseller/defter/not.webp")
const DURUMLAR := ["normal", "hover", "pressed", "hover_pressed", "disabled"]

enum Bicim { SAYFA, ETIKET, BASKI, PUL, FOTOGRAF }
var bicim := Bicim.BASKI
var renk := LACIVERT
var vurgu := false


static func baski(boya: Color, yatay := 12, dikey := 5, tur := Bicim.BASKI) -> Cini:
	var s := Cini.new()
	s.renk = boya
	s.bicim = tur
	s.content_margin_left = yatay
	s.content_margin_right = yatay
	s.content_margin_top = dikey
	s.content_margin_bottom = dikey
	return s


static func pano(koyu := true, yatay := 22, dikey := 18, motif := true) -> Cini:
	if koyu:
		return baski(LACIVERT, yatay, dikey, Bicim.ETIKET)
	return baski(KAGIT, yatay, dikey, Bicim.SAYFA if motif else Bicim.FOTOGRAF)


static func dugme(d: Button, boya: Color, secim := false, tur := Bicim.BASKI) -> void:
	d.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for durum in DURUMLAR:
		var basili: bool = durum in ["pressed", "hover_pressed"]
		var zemin := boya
		if basili:
			zemin = ATES if secim else boya.darkened(0.20)
		elif durum == "hover":
			zemin = boya.lightened(0.08)
		elif durum == "disabled":
			zemin = Color("637576")
		var s := baski(zemin, 10, 5, tur)
		s.vurgu = (secim and basili) or durum == "hover"
		d.add_theme_stylebox_override(durum, s)
	for ad in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color","font_disabled_color"]:
		d.add_theme_color_override(ad, KAGIT)


# İnce lifli kâğıt ve baskı kenarları. Bu çizimler
# yalnız boyut veya durum değiştiğinde Godot tarafından yenilenir.
func _get_draw_rect(r: Rect2) -> Rect2:
	return r.grow(maxf(16.0, maxf(r.size.x, r.size.y) * 0.05))


func _draw(tuval: RID, r: Rect2) -> void:
	if r.size.x < 4 or r.size.y < 4:
		return
	var g := r
	g.position.y += 3
	var golge := Color("33271843")
	if bicim == Bicim.SAYFA:
		var pay := Vector2(r.size.x * 0.042, r.size.y * 0.037)
		SAYFA.draw_rect(tuval, Rect2(g.position - pay, g.size + pay * 2), false, golge)
		SAYFA.draw_rect(tuval, Rect2(r.position - pay, r.size + pay * 2), false)
		return
	RenderingServer.canvas_item_add_rect(tuval, g.grow(-1), golge)
	var ic := r.grow(-2)
	if bicim == Bicim.PUL:
		RenderingServer.canvas_item_add_rect(tuval, ic, KAGIT)
		for i in 4:
			var a := r.grow(-3)
			var noktalar := [a.position, Vector2(a.end.x, a.position.y), a.end, Vector2(a.position.x, a.end.y)]
			var adet := maxi(1, roundi(noktalar[i].distance_to(noktalar[(i+1)%4]) / 9))
			for k in adet:
				var p: Vector2 = noktalar[i].lerp(noktalar[(i+1)%4], k / float(adet))
				RenderingServer.canvas_item_add_circle(tuval, p, 4.3, KAGIT, true)
		ic = r.grow(-7)
	elif bicim == Bicim.FOTOGRAF:
		RenderingServer.canvas_item_add_rect(tuval, r, Color("d5b78a"))
	elif bicim == Bicim.ETIKET:
		RenderingServer.canvas_item_add_rect(tuval, r, KAGIT)
	else:
		RenderingServer.canvas_item_add_rect(tuval, r.grow(-0.5), Color("fff3d4ee"))
	# Seviyeden bağımsız kâğıt dokusu. Bandı ve bitkileri örneklemeye alma.
	var parca := Rect2(SAYFA.get_size() * 0.19, SAYFA.get_size() * 0.62)
	SAYFA.draw_rect_region(tuval, ic, parca, renk * Color(1.03, 1.06, 1.10))
	if bicim == Bicim.ETIKET or vurgu:
		_cizgi(tuval, ic.grow(-3), ALTIN, 1.6 if vurgu else 1.0)
	if bicim == Bicim.BASKI or bicim == Bicim.PUL:
		for y in [ic.position.y, ic.end.y]:
			var iz := PackedVector2Array()
			for i in range(0, int(ic.size.x), 3):
				iz.append(Vector2(ic.position.x + i, y + 1.15 * sin(i * 21.7 + y) * cos(i * 0.3)))
			if iz.size() >= 2:
				RenderingServer.canvas_item_add_polyline(tuval, iz, PackedColorArray([renk]), 1.65, true)


static func _cizgi(tuval: RID, r: Rect2, boya: Color, kalinlik: float) -> void:
	var p := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
	RenderingServer.canvas_item_add_polyline(tuval, p, PackedColorArray([boya]), kalinlik, true)


# Fotoğrafın üzerine hafifçe taşan posta damgası.
class Damga extends Control:
	var plaka := 0
	var boya := ATES

	func _init(no: int) -> void:
		plaka = no
		size = Vector2(76, 76)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		rotation_degrees = -12

	func _draw() -> void:
		var p := size * 0.5
		var r := p.x - 3
		draw_circle(p, r+2, Color("fff4dace"), true, -1, true)
		for fark in [0, 4, 11]:
			draw_arc(p, r-fark, 0, TAU, 80, boya, 2.2 if fark == 0 else 1.1, true)
		for i in 32:
			draw_circle(p + Vector2.RIGHT.rotated(i * TAU / 32) * (r-7.5), 1.3, boya, true, -1, true)
		draw_string(BASLIK, Vector2(0, p.y + 11), "%02d" % plaka, HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, boya)
		draw_polyline(PackedVector2Array([p + Vector2(-15,-5),p + Vector2(-5,-16),p + Vector2(1,-9),p + Vector2(7,-14),p + Vector2(15,-5)]),boya,2,true)
		for y in [11,16,21]:
			var iz := PackedVector2Array()
			for x in 43:
				iz.append(p + Vector2(8+x, y+3*sin(0.16*x)))
			draw_polyline(iz, boya, 1.7, true)
