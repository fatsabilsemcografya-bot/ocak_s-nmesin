# Sipariş kartı ve lokanta sunumunun ortak, ölçeklenebilir bakır altlığı.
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
	var c := Color("c18242")
	var mavi := Color("357678")
	draw_circle(orta + Vector2(0, 3), r, Color("71392044"), true, -1, true)
	draw_circle(orta, r, Color("fffaf0"), true, -1, true)
	for f in [1.0, 0.94, 0.82]:
		draw_arc(orta, f * r, 0, TAU, 96, c if f != 0.94 else mavi, 1.6, true)
	for i in 40:
		var v := Vector2.RIGHT.rotated(i * TAU / 40)
		draw_circle(orta + v * r * 0.88, 2.0, mavi if i % 2 else c, true, -1, true)
	for yon in [-1, 1]:
		var kalan := orta.x - r
		if kalan < 38:
			continue
		var konum := orta + Vector2(yon * (r + kalan / 2), 0)
		for i in 8:
			var v := Vector2.RIGHT.rotated(i * PI / 4)
			var sag := v.orthogonal()
			draw_colored_polygon(PackedVector2Array([konum + v * 3, konum + v * 9 + sag * 3,
				konum + v * 16, konum + v * 9 - sag * 3]), c if i % 2 else mavi)
		draw_circle(konum, 3.5, Cini.ATES, true, -1, true)
		if kalan > 88:
			for taraf in [-1, 1]:
				draw_line(konum + Vector2(taraf * 21, 0), konum + Vector2(taraf * (kalan / 2 - 8), 0), c, 1.5, true)
