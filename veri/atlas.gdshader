shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D kabartma : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 boya : source_color = vec4(1.);
uniform bool secili = false;

void fragment() {
	vec3 topo = texture(kabartma, UV).rgb;
	// Vurgulanan illerde ipucu rengi baskın kalsın.
	float ton = dot(topo, vec3(0.25, 0.65, 0.10));
	vec3 kagit = mix(vec3(0.95,0.84,0.64), topo, 0.68);
	ALBEDO = secili ? boya.rgb * (0.64 + ton * 0.12) : kagit * 0.79;
	ROUGHNESS = 1.0;
}
