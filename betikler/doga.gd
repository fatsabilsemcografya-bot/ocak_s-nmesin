# =====================================================================
# doga.gd  -  ŞEHRİN DOĞASI: zemin, ağaçlar, tarlalar, ufuk (dağ, deniz, göl)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Her şehir veri/sehir_profilleri.csv'deki coğrafyasına göre kurulur:
#   zemin : cimen (yeşil), ova (sarımsı yeşil), bozkir (sarı-kahve),
#           kar (beyaz), kurak (kırmızımsı toprak)
#   agac  : ladin, cam, findik, zeytin, kavak, narenciye, palmiye, fistik,
#           elma, meyve, cinar, kestane
#   ozel  : tarlalar ve su: gul, bag, pamuk, aycicek, hashas, bugday,
#           karpuz, findik, zeytin, fistik, nehir, deniz, gol, kar
#   ufuk  : deniz, gol, yesil_dag, karli_dag, volkan, tepe, kaya, duz
# =====================================================================
class_name Doga


# ---------------------------------------------------------------------
# ZEMİN RENKLERİ (aynı çimen dokusu farklı renklere boyanır)
# ---------------------------------------------------------------------
static func zemin_rengi(zemin: String) -> Color:
	match zemin:
		"cimen": return Color(0.55, 0.85, 0.4)
		"ova": return Color(0.78, 0.88, 0.45)
		"bozkir": return Color(1.0, 0.85, 0.5)
		"kar": return Color(1.6, 1.65, 1.75)
		"kurak": return Color(1.05, 0.7, 0.45)
	return Color(0.7, 0.85, 0.5)


# Gökyüzü ve ışık: [gök üstü, ufuk, güneş enerjisi, sis yoğunluğu]
static func hava(tur: String) -> Array:
	match tur:
		"nemli": return [Color(0.4, 0.58, 0.8), Color(0.78, 0.84, 0.9), 0.85, 0.007]
		"sicak": return [Color(0.2, 0.5, 0.92), Color(0.95, 0.88, 0.75), 1.15, 0.0012]
		"kuru": return [Color(0.3, 0.55, 0.9), Color(0.92, 0.88, 0.8), 1.05, 0.0015]
		"soguk": return [Color(0.4, 0.6, 0.85), Color(0.88, 0.92, 0.98), 0.9, 0.0025]
	return [Color(0.25, 0.55, 0.92), Color(0.8, 0.9, 1.0), 1.0, 0.0015]


# ---------------------------------------------------------------------
# Yardımcılar
# ---------------------------------------------------------------------
# v0.8: aynı renkteki parçalar AYNI malzemeyi paylaşır (ekran kartı daha az iş yapar)
static var _onbellek: Dictionary = {}
static func mat(renk: Color, puruz := 0.9) -> StandardMaterial3D:
	var anahtar := "%s|%s" % [renk, puruz]
	if _onbellek.has(anahtar):
		return _onbellek[anahtar]
	var m := StandardMaterial3D.new()
	_onbellek[anahtar] = m
	m.albedo_color = renk
	m.roughness = puruz
	if renk.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func parca(sekil: Mesh, renk: Color, yer: Vector3, olcek := Vector3.ONE) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = sekil
	p.material_override = mat(renk)
	p.position = yer
	p.scale = olcek
	return p


static func koni(alt: float, ust: float, boy: float, kenar := 10) -> CylinderMesh:
	var s := CylinderMesh.new()
	s.bottom_radius = alt
	s.top_radius = ust
	s.height = boy
	s.radial_segments = kenar
	s.rings = 1
	return s


static func top(r: float, kenar := 12) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = kenar
	s.rings = 6
	return s


# ---------------------------------------------------------------------
# AĞAÇLAR (her türün kendi şekli ve rengi var)
# ---------------------------------------------------------------------
static func agac(tur: String, yer: Vector3, boy: float, r: RandomNumberGenerator) -> Node3D:
	var a := Node3D.new()
	a.position = yer
	a.rotation.y = r.randf() * TAU
	var turler := {"cam": 0, "ladin": 0, "zeytin": 1, "narenciye": 2,
		"palmiye": 3, "cinar": 4, "kestane": 4, "elma": 5, "meyve": 5,
		"findik": 6, "fistik": 7, "kavak": 8}
	var no: int = turler.get(tur, 4)
	var yukseklik: float = [5.0, 3.1, 3.0, 5.8, 5.0, 3.2, 2.2, 2.8, 6.0][no]
	var atlas := Atolye.BAHCE if no < 6 else Atolye.TARLA
	var kart := Atolye.maket(atlas, no % 6, 3, 2, boy * yukseklik)
	kart.flip_h = r.randf() < 0.5
	kart.modulate = Color.WHITE.darkened(r.randf_range(0.0, 0.14))
	a.add_child(kart)
	# Alçak gölge, kameraya dönen kartın zeminden kopmasını önler.
	var golge := parca(top(1.0), Color(0.06, 0.15, 0.12, 0.32),
		Vector3(0, 0.01, 0), Vector3(0.9 * boy, 0.025, 0.65 * boy))
	golge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.add_child(golge)
	return a


# ---------------------------------------------------------------------
# TARLALAR (dikdörtgen alan içinde sıra sıra bitkiler)
# merkez: tarlanın ortası, boy: (en, derinlik)
# ---------------------------------------------------------------------
static func tarla(tur: String, merkez: Vector3, boy: Vector2, r: RandomNumberGenerator) -> Node3D:
	var t := Node3D.new()
	t.position = merkez
	var toprak := Color(0.5, 0.36, 0.22)
	var zemin := parca(BoxMesh.new(), toprak, Vector3(0, 0.02, 0), Vector3(boy.x, 0.04, boy.y))
	t.add_child(zemin)
	var sira_arasi := 1.6
	var sira_sayisi := int(boy.y / sira_arasi)
	var tarla_mat := Atolye.yuzey(Atolye.TOPRAK, Color("b39d7a")).duplicate() as StandardMaterial3D
	tarla_mat.uv1_scale = Vector3(boy.x, 1, boy.y) / 4
	zemin.material_override = tarla_mat
	if tur == "tuz":
		zemin.material_override = mat(Color(1.3, 1.3, 1.32))
		return t
	if tur == "cay":
		zemin.material_override = mat(Color(0.3, 0.5, 0.25))
	for i in sira_sayisi:
		var z := -boy.y / 2 + (i + 0.5) * sira_arasi
		var adim := 1.2
		var x := -boy.x / 2 + 0.6
		while x < boy.x / 2 - 0.4:
			var yer := Vector3(x + r.randf_range(-0.1, 0.1), 0, z)
			match tur:
				"gul", "bag", "bugday":
					var no: int = {"bugday": 3, "gul": 4, "bag": 5}[tur]
					var ekin := Atolye.maket(Atolye.TARLA, no, 3, 2, r.randf_range(1.1, 1.45))
					ekin.position += yer
					ekin.flip_h = r.randf() > 0.5
					if tur == "bugday":
						ekin.scale.x = 1.9
						adim = 1.9
					t.add_child(ekin)
				"pamuk":
					t.add_child(parca(top(0.35, 8), Color(0.3, 0.5, 0.2), yer + Vector3(0, 0.35, 0)))
					for k in 3:
						t.add_child(parca(top(0.13, 6), Color(1, 1, 1), yer + Vector3(cos(k * 2.1) * 0.25, 0.6, sin(k * 2.1) * 0.25)))
				"aycicek":
					t.add_child(parca(koni(0.04, 0.04, 1.5, 6), Color(0.3, 0.55, 0.2), yer + Vector3(0, 0.75, 0)))
					var tabla := parca(koni(0.32, 0.32, 0.08, 12), Color(1.0, 0.8, 0.05), yer + Vector3(0, 1.55, 0.1))
					tabla.rotation_degrees.x = 70
					t.add_child(tabla)
					var orta := parca(koni(0.16, 0.16, 0.1, 10), Color(0.35, 0.2, 0.1), yer + Vector3(0, 1.57, 0.14))
					orta.rotation_degrees.x = 70
					t.add_child(orta)
				"hashas":
					t.add_child(parca(koni(0.03, 0.03, 0.9, 5), Color(0.45, 0.6, 0.45), yer + Vector3(0, 0.45, 0)))
					t.add_child(parca(top(0.16, 6), [Color(1, 1, 1), Color(0.75, 0.45, 0.85), Color(0.95, 0.85, 0.95)][r.randi() % 3], yer + Vector3(0, 0.95, 0)))
				"karpuz":
					t.add_child(parca(top(0.35, 10), Color(0.15, 0.45, 0.15), yer + Vector3(0, 0.25, 0), Vector3(1.3, 0.8, 0.9)))
				"cay":
					t.add_child(parca(BoxMesh.new(), Color(0.2, 0.5, 0.2), yer + Vector3(0, 0.45, 0), Vector3(1.3, 0.9, 1.0)))
				_:   # findik, zeytin, fistik, elma bahçesi
					t.add_child(agac(tur, yer, 0.6, r))
					x += 1.6
			x += adim
	return t


# ---------------------------------------------------------------------
# SU: deniz, göl, nehir (hafif parlak mavi yüzey)
# ---------------------------------------------------------------------
static func su_yuzeyi(boy: Vector2, yer: Vector3, renk := Color(0.15, 0.45, 0.75)) -> MeshInstance3D:
	var s := MeshInstance3D.new()
	var m := PlaneMesh.new()
	m.size = boy
	s.mesh = m
	var mt := StandardMaterial3D.new()
	mt.albedo_color = renk
	mt.metallic = 0.3
	mt.roughness = 0.08
	mt.metallic_specular = 0.9
	s.material_override = mt
	s.position = yer
	return s


static func kum_seridi(boy: Vector2, yer: Vector3) -> MeshInstance3D:
	return parca(BoxMesh.new(), Color(0.95, 0.85, 0.6), yer, Vector3(boy.x, 0.06, boy.y))


# ---------------------------------------------------------------------
# UFUK: şehri çevreleyen uzak manzara
# ---------------------------------------------------------------------
static func dag(yer: Vector3, yaricap: float, boy: float, renk: Color, karli: bool, r: RandomNumberGenerator) -> Node3D:
	var d := Node3D.new()
	d.position = yer
	var siluet := Atolye.maket(Atolye.YORESEL, 1 if karli else 0, 2, 2, boy)
	siluet.position.y = boy * 0.42
	siluet.scale.x = yaricap * 1.35 / boy
	siluet.modulate = Color.WHITE.lerp(renk, 0.22)
	siluet.flip_h = r.randf() > 0.5
	d.add_child(siluet)
	return d


static func tepe(yer: Vector3, yaricap: float, boy: float, renk: Color) -> MeshInstance3D:
	return parca(top(1.0, 16), renk, yer, Vector3(yaricap, boy, yaricap))
