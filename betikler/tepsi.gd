# Yemeklerin altında, deftere yapıştırılmış yuvarlak tarif etiketi.
class_name Tepsi
extends Control


static func ekle(resim: TextureRect) -> Tepsi:
	var z := Tepsi.new()
	z.mouse_filter = Control.MOUSE_FILTER_IGNORE
	z.show_behind_parent = true
	resim.add_child(z)
	z.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return z


func _draw() -> void:
	var orta := size * 0.5
	var r := minf(orta.x, orta.y) - 3
	if r < 10:
		return
	draw_circle(orta + Vector2(1, 3), r, Color("71392044"), true, -1, true)
	draw_circle(orta, r, Color("fff9e8"), true, -1, true)
	draw_arc(orta, r - 3, 0, TAU, 112, Cini.ATES, 2.0, true)
	for i in 36:
		draw_arc(orta, r - 8, i * TAU / 36, (i + 0.58) * TAU / 36, 6, Cini.ATES, 1.7, true)
	for yon in [-1, 1]:
		if orta.x - r < 36:
			continue
		var uc := orta + Vector2(yon * (r + 5), 10)
		var v := Vector2(yon, -0.65).normalized()
		var uzunluk := minf(orta.x - r - 8, 60)
		draw_line(uc, uc + v * uzunluk, Cini.YESIL, 2.0, true)
		for i in 5:
			var a := uc + v * (0.12 + i * 0.15) * uzunluk
			var dal := v.rotated(0.8 if i % 2 else -0.8) * minf(18, uzunluk * 0.4)
			var en := dal.orthogonal() * 0.21
			draw_colored_polygon(PackedVector2Array([a, a + dal * 0.48 + en, a + dal, a + dal * 0.48 - en]), Cini.YESIL if i % 2 else Color("73934a"))
		draw_circle(uc - v.orthogonal() * 5, 4, Cini.ATES, true, -1, true)
