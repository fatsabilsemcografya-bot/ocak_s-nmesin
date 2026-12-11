// Fotoğrafı düz dikdörtgen yerine şekilli, yaldız çerçeveli gösterir.
// sekil: 0 = yuvarlak köşe, 1 = oval, 2 = kemer (Osmanlı pencere kemeri), 3 = dalgalı kenar
uniform int sekil = 0;
uniform float kutu_oran = 1.4;      // kutunun en/boy oranı (çerçeve dahil)
uniform float egim = 0.0;           // radyan, hafif yamukluk
uniform vec4 altin_acik : source_color = vec4(1.0, 0.86, 0.45, 1.0);
uniform vec4 altin_koyu : source_color = vec4(0.62, 0.42, 0.12, 1.0);
uniform vec4 inci : source_color = vec4(1.0, 0.97, 0.88, 1.0);

float sd_kutu(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float sd_elips(vec2 p, vec2 ab) {
	// birinci dereceden yaklaşık uzaklık: kenar kalınlığı her yönde eşit kalır
	float k0 = length(p / ab);
	float k1 = length(p / (ab * ab));
	return k0 * (k0 - 1.0) / max(k1, 1e-4);
}
float sekil_mesafe(vec2 p, float A) {
	if (sekil == 1) return sd_elips(p, vec2(A, 1.0));
	if (sekil == 2) {
		float yb = 1.0 - min(A, 1.15) * 0.75;          // kemerin başladığı yükseklik
		// gövde kutusu kemerin içine uzatılır; böylece birleşim yerinde iç çizgi oluşmaz
		float govde = sd_kutu(p - vec2(0.0, yb * 0.5), vec2(A, (yb + 2.0) * 0.5), 0.06);
		float h = 1.0 - yb;
		vec2 q = p - vec2(0.0, yb);
		float ust = sd_elips(q, vec2(A, h));
		return q.y < 0.0 ? govde : ust;
	}
	if (sekil == 3) {
		float d = sd_kutu(p, vec2(A, 1.0), 0.12);
		float aci = atan(p.y, p.x);
		return d + 0.025 * sin(aci * 26.0);
	}
	return sd_kutu(p, vec2(A, 1.0), 0.24);
}

// uv: 0..1 kutu içi. Döndürür: rgb + alfa
vec4 cerceveli_foto(sampler2D foto, vec2 uv) {
	float pay = 1.07;                                     // gölge payı
	vec2 p = (uv - 0.5) * 2.0 * vec2(kutu_oran, 1.0) * pay;
	p.y = -p.y;
	float c = cos(egim), s = sin(egim);
	p = mat2(vec2(c, s), vec2(-s, c)) * p;
	float A = kutu_oran;
	float d = sekil_mesafe(p, A);
	float kalin = 0.085;
	if (d > 0.0) {                                        // dış gölge
		float g = 1.0 - smoothstep(0.0, 0.07, d);
		return vec4(0.0, 0.0, 0.0, 0.45 * g * g);
	}
	if (d > -kalin) {                                     // yaldız çerçeve
		float t = (d + kalin) / kalin;                    // 0 iç kenar, 1 dış kenar
		float kabarti = 1.0 - abs(t - 0.5) * 1.8;
		float isik = clamp(0.5 + 0.5 * (p.y * 0.5 - p.x * 0.25) / max(A, 1.0), 0.0, 1.0);
		vec3 renk = mix(altin_koyu.rgb, altin_acik.rgb, clamp(kabarti * 0.8 + isik * 0.4, 0.0, 1.0));
		renk *= 0.85 + 0.15 * sin(t * 18.0);              // oyma çizgileri
		if (t < 0.16) renk = mix(renk, inci.rgb, 0.8);   // iç inci şerit
		float kenar = smoothstep(0.0, 0.012, -d);
		return vec4(renk, kenar);
	}
	// fotoğraf: kutuyu kırparak doldur
	vec2 ts = vec2(textureSize(foto, 0));
	float po = ts.x / max(ts.y, 1.0);
	float iA = A - kalin, iB = 1.0 - kalin;
	vec2 sn = p / vec2(iA, iB);
	float kutu = iA / iB;
	vec2 olc = vec2(min(1.0, kutu / po), min(1.0, po / kutu));
	vec2 fuv = vec2(0.5 + 0.5 * sn.x * olc.x, 0.5 - 0.5 * sn.y * olc.y);
	vec3 r = texture(foto, fuv).rgb;
	float ic = smoothstep(-kalin - 0.06, -kalin, d);     // çerçeve dibinde hafif iç gölge
	r *= 1.0 - 0.35 * ic;
	return vec4(r, 1.0);
}
