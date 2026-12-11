shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 acik : source_color = vec3(0.33, 0.72, 0.72);
uniform vec3 koyu : source_color = vec3(0.07, 0.37, 0.45);

void fragment() {
	vec2 p = (UV - 0.5) * vec2(28.16,11.88);
	float ton = smoothstep(1.4, 6.5, length(p * vec2(0.73, 1.25)));
	vec3 su = mix(acik, koyu, ton);
	vec2 bolme = abs(fract(p) - 0.5);
	float iz = 1.0 - smoothstep(0.0, 0.014, min(bolme.x, bolme.y));
	vec2 q = p * vec2(1.7, 2.5);
	q.x += floor(q.y) * 0.5;
	vec2 dalga = fract(q) - 0.5;
	float y = dalga.y + 0.046 * cos(33.0 * dalga.x + TIME * 0.65);
	float cizgi = (1.0 - smoothstep(0.01,0.046,abs(y))) * (1.0 - smoothstep(0.14,0.21,abs(dalga.x)));
	ALBEDO = mix(su, vec3(0.94,0.94,0.74), 0.08 * iz + 0.12 * cizgi);
}
