shader_type canvas_item;
// v0.8: Fotoğraf, yerleşik TEXTURE yerine "foto" parametresiyle verilir.
// (TEXTURE bir fonksiyona parametre olarak geçirilince Godot hata veriyordu.)
uniform sampler2D foto_doku : source_color, filter_linear_mipmap;
#include "res://veri/cerceve.gdshaderinc"
void fragment() {
	COLOR = cerceveli_foto(foto_doku, UV) * vec4(1.0, 1.0, 1.0, COLOR.a);
}
