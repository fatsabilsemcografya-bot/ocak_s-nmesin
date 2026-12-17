shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;

void fragment() {
	ALBEDO = texture(atlas, SCREEN_UV).rgb;
}
