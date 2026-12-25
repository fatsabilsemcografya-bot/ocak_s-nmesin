shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;

// Kâğıt deniz ekrana yapışıktır. Dik ekranda ezilmesin diye resmin ortası,
// oranı bozulmadan kırpılarak kullanılır.
void fragment() {
	float ekran = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float resim = 1672.0 / 941.0;
	vec2 uv = SCREEN_UV;
	if (ekran < 1.2) {
		uv = (uv - 0.5) * vec2(ekran / resim, 1.0) * 0.86 + 0.5;
	}
	ALBEDO = texture(atlas, uv).rgb;
}
