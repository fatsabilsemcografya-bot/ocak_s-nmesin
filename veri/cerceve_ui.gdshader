shader_type canvas_item;
uniform sampler2D foto_doku : source_color, filter_linear_mipmap, repeat_disable;
#include "res://veri/cerceve.gdshaderinc"
void fragment() {
	// Dişli kartpostal kenarı. Fotoğraf değişirken kâğıt sabit.
	vec2 alan = vec2(kutu_oran,1.0);
	vec2 p = min(UV, 1.0 - UV) * alan;
	vec2 delik = vec2(fract(UV * alan * 21.0) - 0.5) / 21.0;
	float uzak = min(length(vec2(delik.x,p.y)), length(vec2(delik.y,p.x)));
	float maske = smoothstep(0.009, 0.015, uzak);
	vec2 ic = alan - 0.106;
	vec2 uv = (UV * alan - 0.053) / ic;
	vec2 ornek = fotograf_uv(uv, vec2(textureSize(foto_doku, 0)), ic.x / ic.y);
	vec3 resim = texture(foto_doku, ornek).rgb;
	vec3 kagit = mix(vec3(0.79,0.64,0.43),vec3(1.0,0.99,0.93),smoothstep(0.012,0.022,uzak));
	float kapla = smoothstep(0.049, 0.054, min(p.x,p.y)) * COLOR.a;
	COLOR = vec4(mix(kagit,resim,kapla), maske);
}
