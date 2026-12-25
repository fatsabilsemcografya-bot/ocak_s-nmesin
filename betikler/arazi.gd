# =====================================================================
# arazi.gd  -  DOĞAL ŞEKİLLER: kanyon, dağ, kayalık, höyük, göl çanağı
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Kutu ve koni yerine, gerçek arazi gibi inişli çıkışlı tek bir yüzey çizer.
# Yüzey bir ızgaradır; her köşenin yüksekliğini küçük bir işlev söyler:
#   Arazi.yuzey(en, derinlik, func(x, z): return yükseklik, func(...): return renk)
# Rengi de yükseklik belirler: kanyonda kaya katmanları, dağda kar ve çayır.
# =====================================================================
class_name Arazi

const KAYA := preload("res://dokular/gray_rocks.jpg")

static var _gurultu: FastNoiseLite


# Kayaların girinti çıkıntısı (-1 ile 1 arası, hep aynı yerde aynı değer)
static func puruz(x: float, z: float, siklik := 0.18) -> float:
	if _gurultu == null:
		_gurultu = FastNoiseLite.new()
		_gurultu.seed = 2204
		_gurultu.frequency = 1.0
		_gurultu.fractal_octaves = 3
	return _gurultu.get_noise_2d(x * siklik, z * siklik)


static func malzeme(dokulu: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	if dokulu:
		m.albedo_texture = KAYA
		m.albedo_color = Color(1.75, 1.75, 1.75)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.22
	return m


# boy: x ve z yönünde genişlik. yukseklik(x, z) -> metre, renk(x, y, z, diklik) -> Color
static func yuzey(boy: Vector2, adim: float, yukseklik: Callable, renk: Callable, dokulu := true) -> MeshInstance3D:
	var nx := int(boy.x / adim)
	var nz := int(boy.y / adim)
	var noktalar := PackedVector3Array()
	var renkler := PackedColorArray()
	var yonler := PackedVector3Array()
	var sira := PackedInt32Array()
	var satirlar: Array = []
	for j in nz + 1:
		var satir := PackedFloat32Array()
		for i in nx + 1:
			satir.append(yukseklik.call(-boy.x / 2 + i * adim, -boy.y / 2 + j * adim))
		satirlar.append(satir)
	for j in nz + 1:
		for i in nx + 1:
			var x := -boy.x / 2 + i * adim
			var z := -boy.y / 2 + j * adim
			var y: float = satirlar[j][i]
			var yon := Vector3(satirlar[j][maxi(i - 1, 0)] - satirlar[j][mini(i + 1, nx)], 2.0 * adim,
				satirlar[maxi(j - 1, 0)][i] - satirlar[mini(j + 1, nz)][i]).normalized()
			noktalar.append(Vector3(x, y, z))
			yonler.append(yon)
			renkler.append(renk.call(x, y, z, 1.0 - yon.y))
			if i < nx and j < nz:
				var a := j * (nx + 1) + i
				sira.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
	var dizi := []
	dizi.resize(Mesh.ARRAY_MAX)
	dizi[Mesh.ARRAY_VERTEX] = noktalar
	dizi[Mesh.ARRAY_NORMAL] = yonler
	dizi[Mesh.ARRAY_COLOR] = renkler
	dizi[Mesh.ARRAY_INDEX] = sira
	var sekil := ArrayMesh.new()
	sekil.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dizi)
	sekil.surface_set_material(0, malzeme(dokulu))
	var m := MeshInstance3D.new()
	m.mesh = sekil
	return m


# Kenarlarda sıfıra inen yumuşak geçiş (arazi zemine gömülerek biter)
static func etek(x: float, z: float, boy: Vector2) -> float:
	var kx := smoothstep(1.0, 0.72, absf(x) / (boy.x / 2))
	var kz := smoothstep(1.0, 0.72, absf(z) / (boy.y / 2))
	return kx * kz


# Basamak basamak yükselen kaya: düz teras, dik duvar, düz teras...
static func teras(h: float, kat: float) -> float:
	var n := floorf(h / kat)
	return (n + smoothstep(0.45, 0.85, h / kat - n)) * kat


# Kaya katmanları: yüksekliğe göre değişen yatay şeritler
static func katman_rengi(y: float, ana: Color, x: float, z: float) -> Color:
	var s := y + puruz(x, z, 0.08) * 0.7
	var serit := 0.5 + 0.5 * sin(s * 3.1) * cos(s * 1.27)
	return ana.darkened(0.34).lerp(ana.lightened(0.30), serit)


static func irmak(z: float) -> float:
	return sin(z * 0.24) * 1.5


static func kanyon(ana: Color, en_yuksek := 11.0) -> Node3D:
	var k := Node3D.new()
	var boy := Vector2(27, 25)
	var arazi := yuzey(boy, 0.36, func(x: float, z: float) -> float:
			var uzak := absf(x - irmak(z) * smoothstep(9.0, 3.0, z)) - 1.7
			var h := smoothstep(0.0, 6.6, uzak + puruz(x, z, 0.14) * 1.5) * en_yuksek
			h = teras(h * (1.0 + puruz(z, x, 0.06) * 0.35), 2.3)
			return h * etek(x, z, boy) + puruz(x, z, 0.5) * 0.18 - 0.12,
		func(x: float, y: float, z: float, diklik: float) -> Color:
			var c := katman_rengi(y, ana, x, z)
			if diklik < 0.22 and y > 1.0:
				c = c.lerp(Color(0.50, 0.55, 0.30), 0.45)      # terasların üstünde seyrek ot
			return c)
	arazi.position.z = -5
	k.add_child(arazi)
	var su_yolu := yuzey(Vector2(3.6, 24), 0.6, func(_x: float, _z: float) -> float: return 0.0,
		func(_x: float, _y: float, _z: float, _d: float) -> Color: return Color(0.22, 0.60, 0.68), false)
	var kivrim := su_yolu.mesh.surface_get_arrays(0)
	var noktalar: PackedVector3Array = kivrim[Mesh.ARRAY_VERTEX]
	for i in noktalar.size():
		noktalar[i].x += irmak(noktalar[i].z) * smoothstep(9.0, 3.0, noktalar[i].z)
	kivrim[Mesh.ARRAY_VERTEX] = noktalar
	var parlak := malzeme(false)
	parlak.roughness = 0.12
	parlak.metallic = 0.2
	var sekil := ArrayMesh.new()
	sekil.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, kivrim)
	sekil.surface_set_material(0, parlak)
	su_yolu.mesh = sekil
	su_yolu.position = Vector3(0, 0.10, -5)
	k.add_child(su_yolu)
	for yer in [Vector3(-3.1, 0, 5.2), Vector3(3.4, 0, 4.4), Vector3(-6.4, 0, 6.6), Vector3(6.8, 0, 6.3)]:
		k.add_child(Mekan.agac(yer, 0.85))
	return k


# Tek dağ ya da sıradağ. kar: karın başladığı yükseklik (0 ise kar yok)
static func dag(boy: Vector2, tepeler: Array, ana: Color, etek_rengi: Color, kar := 0.0) -> MeshInstance3D:
	return yuzey(boy, 0.55, func(x: float, z: float) -> float:
			var h := 0.0
			for t in tepeler:      # [x, z, yarıçap, yükseklik]
				var uzak: float = Vector2(x - t[0], z - t[1]).length() / t[2]
				if uzak < 1.0:
					var sirt := 1.0 - absf(puruz(x + t[0], z, 0.16)) * 1.5
					h = maxf(h, pow(1.0 - uzak, 1.25) * t[3] * lerpf(1.0, sirt, minf(uzak * 2.6, 1.0) * 0.62))
			return h - 0.08,
		func(x: float, y: float, z: float, diklik: float) -> Color:
			var c := ana.lerp(ana.darkened(0.3), 0.5 + puruz(x, z, 0.4))
			c = etek_rengi.lerp(c, smoothstep(1.2, 4.2, y + puruz(x, z, 0.3) * 1.6))
			if kar > 0.0:
				var sinir := kar + puruz(x, z, 0.35) * 2.4 + diklik * 1.2
				c = c.lerp(Color(0.97, 0.98, 1.0), smoothstep(sinir - 0.4, sinir + 0.5, y))
			return c)


# Üstü düz, yanları dik kaya kütlesi (kale kayası, şelale ya da manastır yamacı)
static func kayalik(boy: Vector2, h: float, ana: Color, tepe_orani := 0.58) -> MeshInstance3D:
	return yuzey(boy, 0.42, func(x: float, z: float) -> float:
			var uzak := maxf(absf(x) / (boy.x / 2), absf(z) / (boy.y / 2)) * 0.45 + Vector2(x / (boy.x / 2), z / (boy.y / 2)).length() * 0.55
			uzak += puruz(x, z, 0.3) * 0.10
			var kenar := smoothstep(1.0, tepe_orani, uzak)
			return kenar * h + puruz(x, z, 0.7) * 0.5 * smoothstep(0.0, 0.5, kenar) * smoothstep(1.0, 0.8, kenar) - 0.08,
		func(x: float, y: float, z: float, diklik: float) -> Color:
			var c := katman_rengi(y * 0.6, ana, x, z)
			if diklik < 0.12:
				c = c.lerp(Color(0.52, 0.60, 0.33), 0.55)
			return c)


static func hoyuk(yaricap: float, h: float) -> MeshInstance3D:
	return yuzey(Vector2.ONE * yaricap * 2, 0.5, func(x: float, z: float) -> float:
			var uzak := Vector2(x, z).length() / yaricap
			return smoothstep(1.0, 0.12, uzak) * h + puruz(x, z, 0.3) * 0.25 * smoothstep(1.0, 0.7, uzak) - 0.06,
		func(x: float, _y: float, z: float, _d: float) -> Color:
			return Color(0.44, 0.58, 0.27).lerp(Color(0.66, 0.62, 0.36), 0.5 + puruz(x, z, 0.35)), false)


# Yolların dışındaki çimene ot öbekleri ve küçük taşlar serpiştirir (tek çizimde)
static func ot_serp(renk: Color, sayi: int, bos_mu: Callable, r: RandomNumberGenerator) -> Node3D:
	var kok := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var aci := TAU * i / 6.0 + 0.3
		var yan := Vector3(cos(aci + PI / 2), 0, sin(aci + PI / 2)) * 0.035
		var dip := Vector3(cos(aci), 0, sin(aci)) * 0.05
		var uc := Vector3(cos(aci), 0, sin(aci)) * 0.17 + Vector3(0, 0.26 + 0.07 * (i % 3), 0)
		for n in [[dip - yan, 0.62], [dip + yan, 0.62], [uc, 1.2]]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(n[1], n[1], n[1]))
			st.add_vertex(n[0])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = renk
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	st.set_material(m)
	kok.add_child(_serp(st.commit(), sayi, bos_mu, r, Vector2(0.7, 1.5)))
	var tas := Doga.top(0.13, 7)
	tas.rings = 4
	tas.material = Mekan.malzeme(Color(0.74, 0.70, 0.63))
	kok.add_child(_serp(tas, sayi / 7, bos_mu, r, Vector2(0.5, 1.5)))
	return kok


static func _serp(sekil: Mesh, sayi: int, bos_mu: Callable, r: RandomNumberGenerator, olcek: Vector2) -> MultiMeshInstance3D:
	var yerler: Array = []
	for i in sayi * 2:
		if yerler.size() == sayi:
			break
		var yer := Vector3(r.randf_range(-27, 27), 0, r.randf_range(-13, 44))
		if bos_mu.call(yer):
			yerler.append(yer)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sekil
	mm.instance_count = yerler.size()
	for i in yerler.size():
		var s := r.randf_range(olcek.x, olcek.y)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s, s)), yerler[i]))
	var d := MultiMeshInstance3D.new()
	d.multimesh = mm
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return d
