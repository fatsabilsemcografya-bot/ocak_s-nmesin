shader_type canvas_item;
uniform sampler2D foto_doku : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D cerceve : source_color, filter_linear_mipmap, repeat_disable;
#include "res://veri/cerceve.gdshaderinc"

void fragment() {
	// Pencerenin iç boşluğu, bakır çıtaların ortasına kadar fotoğrafla kaplanır.
	vec2 kenar = vec2(0.043, 0.106);
	vec2 ic = vec2(1.0) - 2.0 * kenar;
	vec2 uv = (UV - kenar) / ic;
	vec2 ornek = fotograf_uv(uv, vec2(textureSize(foto_doku, 0)), kutu_oran * ic.x / ic.y);
	vec3 resim = texture(foto_doku, ornek).rgb;
	vec4 oyma = texture(cerceve, UV);
	vec2 pay = min(uv, 1.0 - uv);
	float ortada = step(0.0, min(pay.x, pay.y));
	// Geçişte yalnız fotoğraf belirsin, ahşap çerçeve yerinde kalsın.
	float pay_foto = (1.0 - oyma.a) * ortada * COLOR.a;
	float alfa = oyma.a + pay_foto;
	vec3 renk = (oyma.rgb * oyma.a + resim * pay_foto) / max(0.001, alfa);
	COLOR = vec4(renk, alfa);
}
