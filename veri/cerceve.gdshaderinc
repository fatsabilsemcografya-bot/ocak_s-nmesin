// Albümde ve panoda fotoğrafın oranını koruyarak açıklığı doldur.
uniform float kutu_oran = 1.0;

vec2 fotograf_uv(vec2 uv, vec2 boyut, float oran) {
	float kaynak = boyut.x / boyut.y;
	vec2 olcek = min(vec2(1.0), vec2(oran / kaynak, kaynak / oran));
	return (uv - 0.5) * olcek + 0.5;
}
