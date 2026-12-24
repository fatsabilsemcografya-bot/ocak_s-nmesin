shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform sampler2D resim : source_color, filter_linear_mipmap_anisotropic;
#include "res://veri/cerceve.gdshaderinc"
void fragment() {
	vec4 c = cerceveli_foto(resim, UV);
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
