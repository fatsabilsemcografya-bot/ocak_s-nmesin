# Anadolu çinisi, kakma pirinç ve kâğıt. Her boyda keskin kalan ortak pano.
class_name Cini
extends StyleBox

const LACIVERT := Color("11333b")
const KAGIT := Color("fff4d9")
const BAKIR := Color("ad5930")
const ALTIN := Color("f6c470")
const DENIZ := Color("0d6967")
const ATES := Color("b54824")
const BASLIK := preload("res://yazitipi/baslik.tres")

var zemin := StyleBoxFlat.new()
var kakma := StyleBoxFlat.new()
var suslu := true
var koyu := true


static func pano(gece := true, yatay := 22, dikey := 18, motif := true) -> Cini:
	var s := Cini.new()
	s.koyu = gece
	s.suslu = motif
	s.content_margin_left = yatay
	s.content_margin_right = yatay
	s.content_margin_top = dikey
	s.content_margin_bottom = dikey
	s.zemin.bg_color = LACIVERT if gece else KAGIT
	s.zemin.border_color = ALTIN if gece else BAKIR
	s.zemin.set_border_width_all(2)
	s.zemin.set_corner_radius_all(19 if motif else 12)
	s.zemin.shadow_color = Color("25111073")
	s.zemin.shadow_size = 8
	s.zemin.shadow_offset = Vector2(0, 4)
	s.kakma.draw_center = false
	s.kakma.border_color = Color("f4be647c") if gece else Color("be7b40aa")
	s.kakma.set_border_width_all(1)
	s.kakma.set_corner_radius_all(13 if motif else 8)
	return s


func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow(12)


func _draw(tuval: RID, rect: Rect2) -> void:
	zemin.draw(tuval, rect)
	kakma.draw(tuval, rect.grow(-6 if suslu else -4))
	if not suslu:
		return
	for x in [rect.position.x + 13, rect.end.x - 13]:
		for y in [rect.position.y + 13, rect.end.y - 13]:
			var p := Vector2(x, y)
			var dis := ALTIN if koyu else BAKIR
			var ic := DENIZ if koyu else Color("f7b653")
			for a in [0.0, PI / 4.0]:
				var koseler := PackedVector2Array()
				for i in 4:
					koseler.append(p + Vector2.RIGHT.rotated(a + i * PI / 2) * 7)
				RenderingServer.canvas_item_add_polygon(tuval, koseler, PackedColorArray([dis]))
			RenderingServer.canvas_item_add_circle(tuval, p, 3.6, ic, true)
			RenderingServer.canvas_item_add_circle(tuval, p, 1.6, KAGIT, true)


# Renkli düğmelerde odak halkası seçim rengini örtmez.
static func dugme(d: Button, renk: Color, secim := false) -> void:
	for durum in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		var basili: bool = durum in ["pressed", "hover_pressed"]
		s.bg_color = renk
		if secim and basili:
			s.bg_color = DENIZ
		elif durum == "hover":
			s.bg_color = renk.lightened(0.09)
		elif basili:
			s.bg_color = renk.darkened(0.18)
		elif durum == "disabled":
			s.bg_color = renk.lerp(Color("46565a"), 0.64)
		s.set_corner_radius_all(11)
		s.border_color = ALTIN if (secim and basili) or durum == "hover" else renk.lightened(0.22)
		s.set_border_width_all(2 if secim else 1)
		s.shadow_color = renk.darkened(0.56)
		s.shadow_size = 1
		s.shadow_offset = Vector2(0, 1 if basili else 3)
		s.content_margin_left = 10
		s.content_margin_right = 10
		s.content_margin_top = 5
		s.content_margin_bottom = 5
		d.add_theme_stylebox_override(durum, s)
