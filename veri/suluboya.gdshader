shader_type canvas_item;
uniform sampler2D kagit : source_color, filter_linear_mipmap, repeat_disable;
void fragment() {
	vec2 p = TEXTURE_PIXEL_SIZE * 1.25;
	vec3 lif = texture(kagit, UV * 0.58 + 0.21).rgb;
	vec3 ton = COLOR.rgb;
	vec3 h = texture(TEXTURE, UV+p).rgb - texture(TEXTURE, UV-p).rgb;
	vec3 v = texture(TEXTURE, UV+vec2(p.x,-p.y)).rgb - texture(TEXTURE, UV-vec2(p.x,-p.y)).rgb;
	float cizgi = clamp(length(h) + length(v), 0.0, 1.0);
	float gri = dot(ton, vec3(0.25,0.62,0.13));
	ton = mix(vec3(gri), ton, 1.28);
	ton = mix(ton * 1.18 + 0.04, vec3(0.03,0.17,0.26), 0.19*cizgi);
	COLOR.rgb = ton * lif * vec3(1.0,1.06,1.13);
}
