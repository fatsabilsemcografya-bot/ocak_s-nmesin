shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform sampler2D resim : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
#include "res://veri/cerceve.gdshaderinc"

void fragment() {
	// Koyu ahşap, ince altın yaldız ve krem paspartu.
	vec2 boyut = vec2(kutu_oran, 1.0);
	vec2 pay = min(UV, 1.0 - UV) * boyut;
	float kenar = min(pay.x, pay.y);
	float aa = max(fwidth(kenar) * 0.5, 0.001);
	vec3 renk = mix(vec3(0.09, 0.024, 0.012), vec3(0.9, 0.49, 0.11),
		smoothstep(0.017-aa, 0.017+aa, kenar));
	renk = mix(renk, vec3(1.0, 0.89, 0.66), smoothstep(0.032-aa, 0.032+aa, kenar));
	vec2 ic = boyut - 0.118;
	vec2 uv = (UV * boyut - 0.059) / ic;
	vec2 ornek = fotograf_uv(uv, vec2(textureSize(resim, 0)), ic.x / ic.y);
	ALBEDO = mix(renk, texture(resim, ornek).rgb, smoothstep(0.059-aa, 0.059+aa, kenar));
	// Üstte küçük pirinç raptiye.
	float d = length((UV - vec2(0.5, 0.044)) * boyut);
	ALBEDO = mix(ALBEDO, vec3(0.96, 0.57, 0.1), 1.0 - smoothstep(0.03-aa, 0.03+aa, d));
}
