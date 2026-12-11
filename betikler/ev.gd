# =====================================================================
# ev.gd  -  BÖLGESEL GELENEKSEL EVLER (kodla yapılan 3D evler)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Türkiye'de evler iklime ve yörede bulunan malzemeye göre değişir:
#   karadeniz   : taş zemin kat + AHŞAP üst kat, dik kırma çatı (bol yağmur)
#   osmanli     : taş zemin kat, renkli sıvalı ÇIKMALI (cumbalı) üst kat, kiremit çatı
#   ege         : beyaz BADANALI duvar, mavi pencere, alçak kiremit çatı
#   akdeniz_tas : açık renk taş, kemerli pencere, düz dam ya da kiremit
#   anadolu_tas : koyu volkanik kesme taş (Kayseri), düz dam, ahşap cumba
#   kerpic      : toprak renkli kerpiç, düz toprak dam, çıkıntılı ahşap kirişler
#   dogu_tas    : kalın gri taş duvar, küçük pencere, toprak dam (soğuk kış)
#   bazalt      : siyah bazalt + beyaz taş şeritler (Diyarbakır), avlu duvarı
#   antep       : krem renkli kesme taş, kemerli pencere ve kapı (Gaziantep)
# Kullanım:  var ev := Ev.yap("karadeniz", 3)   (3 = çeşit numarası)
# Ölçüler metredir; bir ev yaklaşık 5 m x 5 m.
# =====================================================================
class_name Ev

const KIREMIT := Color(0.72, 0.3, 0.18)
const AHSAP := Color(0.45, 0.28, 0.15)
const KOYU_AHSAP := Color(0.3, 0.18, 0.1)
# Pencere kanatları ve saksı çiçekleri için canlı renkler (her ev farklı)
const VURGULAR := [Color(0.1, 0.45, 0.75), Color(0.15, 0.55, 0.35), Color(0.75, 0.2, 0.2), Color(0.9, 0.6, 0.1), Color(0.5, 0.25, 0.6), Color(0.1, 0.55, 0.6)]
const CICEKLER := [Color(0.95, 0.2, 0.35), Color(1.0, 0.6, 0.1), Color(0.9, 0.3, 0.7), Color(1, 1, 1), Color(0.95, 0.85, 0.2)]
static var vurgu := Color(0.1, 0.45, 0.75)
static var cicek := Color(0.95, 0.2, 0.35)


static func yap(stil: String, cesit: int, karli: bool = false) -> Node3D:
	var e := Node3D.new()
	var r := RandomNumberGenerator.new()
	r.seed = cesit * 7919 + stil.hash()
	vurgu = VURGULAR[r.randi() % VURGULAR.size()]
	cicek = CICEKLER[r.randi() % CICEKLER.size()]
	match stil:
		"karadeniz": karadeniz(e, r)
		"osmanli": osmanli(e, r)
		"ege": ege(e, r)
		"akdeniz_tas": akdeniz_tas(e, r)
		"anadolu_tas": anadolu_tas(e, r)
		"kerpic": kerpic(e, r)
		"dogu_tas": dogu_tas(e, r)
		"bazalt": bazalt(e, r)
		"antep": antep(e, r)
		_: osmanli(e, r)
	# Zemin kat, üst kat ve dam malzemeleri evin yöresine göre değişir.
	for parca in e.get_children():
		if not parca is MeshInstance3D or not parca.mesh is BoxMesh:
			continue
		var boy: Vector3 = parca.mesh.size
		if boy.z < 1.0 or boy.x < 1.0:
			continue
		var no := Atolye.TAS
		var boya: Color = parca.material_override.albedo_color
		match stil:
			"karadeniz":
				if parca.position.y > 2.0: no = Atolye.AHSAP
			"ege", "kerpic": no = Atolye.SIVA
			"osmanli":
				if parca.position.y > 2.0: no = Atolye.SIVA
			"bazalt", "dogu_tas": no = Atolye.BAZALT
		if parca.has_meta("dam"): no = Atolye.SIVA
		if no == Atolye.BAZALT or no == Atolye.AHSAP:
			boya = boya.lerp(Color.WHITE, 0.66)
		elif no == Atolye.TAS:
			boya = boya.lerp(Color.WHITE, 0.26)
		parca.material_override = Atolye.yuzey(no, boya, 0.38)
	if karli:   # karlı şehirde damların üstünde kar
		for c in e.get_children():
			if c.has_meta("dam"):
				var kar := kutu(Vector3(c.mesh.size.x + 0.1, 0.25, c.mesh.size.z + 0.1), Color(0.97, 0.98, 1.0), c.position + Vector3(0, c.mesh.size.y / 2, 0))
				e.add_child(kar)
	return e


# ---------------------------------------------------------------------
# Yardımcılar
# ---------------------------------------------------------------------
# v0.8: aynı renkteki parçalar AYNI malzemeyi paylaşır (ekran kartı daha az iş yapar)
static var _onbellek: Dictionary = {}
static func mat(renk: Color, puruz: float = 0.9) -> StandardMaterial3D:
	var anahtar := "%s|%s" % [renk, puruz]
	if _onbellek.has(anahtar):
		return _onbellek[anahtar]
	var m := StandardMaterial3D.new()
	m.albedo_color = renk
	m.roughness = puruz
	_onbellek[anahtar] = m
	return m


# yer = kutunun TABAN ortası
static func kutu(boy: Vector3, renk: Color, yer: Vector3) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = BoxMesh.new()
	p.mesh.size = boy
	p.material_override = mat(renk)
	p.position = yer + Vector3(0, boy.y / 2, 0)
	return p


static func ekle(e: Node3D, boy: Vector3, renk: Color, yer: Vector3) -> MeshInstance3D:
	var p := kutu(boy, renk, yer)
	e.add_child(p)
	return p


# Kırma çatı (dört yana eğimli): 4 kenarlı koni
static func kirma_cati(e: Node3D, en: float, derinlik: float, yukseklik: float, taban: float, renk: Color) -> void:
	var c := MeshInstance3D.new()
	var s := CylinderMesh.new()
	s.radial_segments = 4
	s.rings = 1
	s.bottom_radius = 0.7072
	s.top_radius = 0.08
	s.height = 1.0
	c.mesh = s
	var kiremit := StandardMaterial3D.new()
	kiremit.albedo_color = renk.lerp(Color.WHITE, 0.64)
	kiremit.albedo_texture = Atolye.doku(Atolye.KIREMIT)
	kiremit.uv1_scale = Vector3(9, 2, 1)
	c.material_override = kiremit
	c.rotation_degrees.y = 45
	c.scale = Vector3(en, yukseklik, derinlik)
	# Döndürülmüş kutuyu ölçeklemek için bir ara düğüm
	var tut := Node3D.new()
	tut.scale = Vector3(en, yukseklik, derinlik)
	tut.position = Vector3(0, taban + yukseklik / 2, 0)
	c.scale = Vector3.ONE
	tut.add_child(c)
	e.add_child(tut)


# Düz dam (üstü toprak/taş) - kar yağınca üstüne kar konur
static func duz_dam(e: Node3D, en: float, derinlik: float, taban: float, renk: Color) -> void:
	var d := ekle(e, Vector3(en + 0.3, 0.3, derinlik + 0.3), renk, Vector3(0, taban, 0))
	d.set_meta("dam", true)


# Ön yüze (z+) pencereler
static func pencereler(e: Node3D, en: float, kat_y: float, sayi: int, cerceve: Color, cam: Color, z: float, boy := Vector2(0.7, 0.9), kemer := false) -> void:
	for i in sayi:
		var x := -en / 2 + en * (i + 0.5) / sayi
		ekle(e, Vector3(boy.x + 0.16, boy.y + 0.16, 0.06), cerceve, Vector3(x, kat_y - 0.08, z))
		ekle(e, Vector3(boy.x, boy.y, 0.08), cam, Vector3(x, kat_y, z))
		ekle(e, Vector3(0.044, boy.y, 0.045), cerceve, Vector3(x, kat_y, z + 0.05))
		ekle(e, Vector3(boy.x, 0.045, 0.045), cerceve, Vector3(x, kat_y + boy.y * 0.61, z + 0.05))
		if not kemer:   # renkli pencere kanatları
			for s in [-1, 1]:
				ekle(e, Vector3(boy.x * 0.5, boy.y + 0.1, 0.05), vurgu, Vector3(x + s * (boy.x * 0.75 + 0.1), kat_y - 0.05, z + 0.02))
		# Pencere önünde saksıda çiçekler
		ekle(e, Vector3(boy.x + 0.2, 0.22, 0.28), Color(0.7, 0.35, 0.2), Vector3(x, kat_y - 0.32, z + 0.14))
		for k in 3:
			var c := MeshInstance3D.new()
			c.mesh = SphereMesh.new()
			c.mesh.radius = 0.13
			c.mesh.height = 0.22
			c.material_override = mat(cicek if k != 1 else Color(0.25, 0.55, 0.2))
			c.position = Vector3(x - boy.x * 0.35 + k * boy.x * 0.35, kat_y - 0.05, z + 0.16)
			e.add_child(c)
		if kemer:   # kemerli pencere: üstte yarım daire
			var k := MeshInstance3D.new()
			var s := CylinderMesh.new()
			s.top_radius = boy.x / 2 + 0.08
			s.bottom_radius = boy.x / 2 + 0.08
			s.height = 0.07
			k.mesh = s
			k.material_override = mat(cerceve)
			k.rotation_degrees.x = 90
			k.position = Vector3(x, kat_y + boy.y, z)
			e.add_child(k)


static func kapi(e: Node3D, x: float, renk: Color, z: float, boy := Vector2(1.0, 1.9)) -> void:
	if renk.get_luminance() < 0.3:
		renk = vurgu.darkened(0.15)   # koyu kapılar da renklensin
	ekle(e, Vector3(boy.x + 0.2, boy.y + 0.1, 0.06), Color(0.85, 0.82, 0.75), Vector3(x, 0, z))
	var kanat := ekle(e, Vector3(boy.x, boy.y, 0.1), renk, Vector3(x, 0, z))
	kanat.material_override = Atolye.yuzey(Atolye.AHSAP, renk.lightened(0.3), 0.55)
	ekle(e, Vector3(boy.x + 0.32, 0.09, 0.32), KOYU_AHSAP, Vector3(x, boy.y + 0.04, z + 0.09))
	ekle(e, Vector3(0.09, 0.09, 0.10), Color("efb856"), Vector3(x + boy.x * 0.33, boy.y * 0.46, z + 0.08))


static func sec(r: RandomNumberGenerator, liste: Array):
	return liste[r.randi() % liste.size()]


# ---------------------------------------------------------------------
# STİLLER
# ---------------------------------------------------------------------
static func karadeniz(e: Node3D, r: RandomNumberGenerator) -> void:
	var en := r.randf_range(4.5, 5.5)
	var d := r.randf_range(4.0, 5.0)
	var tas := Color(0.55, 0.55, 0.53)
	var ahsap: Color = sec(r, [Color(0.55, 0.35, 0.18), Color(0.62, 0.42, 0.22), Color(0.45, 0.27, 0.13)])
	ekle(e, Vector3(en, 2.0, d), tas, Vector3.ZERO)                     # taş zemin kat
	ekle(e, Vector3(en + 0.4, 2.4, d + 0.4), ahsap, Vector3(0, 2.0, 0))   # ahşap üst kat
	for i in 5:   # ahşap çatkı çizgileri (göz göz duvar)
		ekle(e, Vector3(0.12, 2.4, 0.05), KOYU_AHSAP, Vector3(-en / 2 - 0.2 + i * (en + 0.4) / 4, 2.0, d / 2 + 0.21))
	ekle(e, Vector3(en + 0.4, 0.12, 0.05), KOYU_AHSAP, Vector3(0, 3.2, d / 2 + 0.21))
	pencereler(e, en, 2.6, 3, Color(0.95, 0.95, 0.9), Color(0.25, 0.4, 0.55), d / 2 + 0.22)
	kapi(e, 0, KOYU_AHSAP, d / 2)
	kirma_cati(e, en + 1.4, d + 1.4, 2.4, 4.4, sec(r, [Color(0.35, 0.37, 0.4), Color(0.25, 0.45, 0.5), KIREMIT]))


static func osmanli(e: Node3D, r: RandomNumberGenerator) -> void:
	var en := r.randf_range(4.5, 5.5)
	var d := r.randf_range(4.0, 5.0)
	var siva: Color = sec(r, [Color(0.98, 0.85, 0.45), Color(0.95, 0.6, 0.55), Color(0.65, 0.82, 0.95), Color(0.75, 0.9, 0.65), Color(0.85, 0.7, 0.9), Color(0.98, 0.95, 0.88)])
	ekle(e, Vector3(en, 2.0, d), Color(0.7, 0.66, 0.6), Vector3.ZERO)                 # taş zemin
	ekle(e, Vector3(en, 2.3, d), siva, Vector3(0, 2.0, 0))                             # sıvalı üst kat
	ekle(e, Vector3(en * 0.55, 2.1, 0.9), siva, Vector3(0, 2.1, d / 2 + 0.45))         # ÇIKMA (cumba)
	for x in [-en * 0.275, en * 0.275]:
		ekle(e, Vector3(0.12, 2.1, 0.12), KOYU_AHSAP, Vector3(x, 2.1, d / 2 + 0.9))
	ekle(e, Vector3(en * 0.55 + 0.1, 0.12, 1.0), KOYU_AHSAP, Vector3(0, 2.0, d / 2 + 0.45))
	pencereler(e, en * 0.5, 2.7, 2, Color(0.95, 0.95, 0.92), Color(0.2, 0.32, 0.45), d / 2 + 0.92, Vector2(0.6, 1.0))
	kapi(e, en * 0.3, AHSAP, d / 2)
	kirma_cati(e, en + 1.6, d + 2.2, 1.6, 4.3, KIREMIT)


static func ege(e: Node3D, r: RandomNumberGenerator) -> void:
	var en := r.randf_range(4.0, 5.5)
	var d := r.randf_range(4.0, 5.0)
	var kat := 1 + r.randi() % 2
	var beyaz := Color(0.98, 0.97, 0.94)
	var vurgu: Color = sec(r, [Color(0.1, 0.35, 0.8), Color(0.1, 0.55, 0.6), Color(0.15, 0.25, 0.6)])
	ekle(e, Vector3(en, 2.6 * kat, d), beyaz, Vector3.ZERO)
	for k in kat:
		pencereler(e, en, 1.0 + k * 2.6, 2, vurgu, Color(0.15, 0.2, 0.3), d / 2, Vector2(0.75, 1.0))
	kapi(e, 0, vurgu, d / 2)
	kirma_cati(e, en + 0.6, d + 0.6, 1.1, 2.6 * kat, KIREMIT)
	# Begonvil (pembe çiçekli sarmaşık)
	for i in 6:
		var c := MeshInstance3D.new()
		c.mesh = SphereMesh.new()
		c.mesh.radius = 0.35
		c.mesh.height = 0.6
		c.material_override = mat(Color(0.9, 0.2, 0.55))
		c.position = Vector3(-en / 2 + 0.3 + r.randf() * 0.6, 0.6 + i * 0.35, d / 2 + 0.1)
		e.add_child(c)


static func akdeniz_tas(e: Node3D, r: RandomNumberGenerator) -> void:
	var en := r.randf_range(4.5, 5.5)
	var d := r.randf_range(4.0, 5.0)
	var tas: Color = sec(r, [Color(0.88, 0.82, 0.7), Color(0.92, 0.88, 0.78), Color(0.82, 0.74, 0.62)])
	var kat := 1 + r.randi() % 2
	ekle(e, Vector3(en, 2.7 * kat, d), tas, Vector3.ZERO)
	for k in kat:
		pencereler(e, en, 0.9 + k * 2.7, 2, Color(0.55, 0.4, 0.25), Color(0.15, 0.35, 0.3), d / 2, Vector2(0.7, 1.1), true)
	kapi(e, 0, Color(0.2, 0.45, 0.4), d / 2)
	if r.randf() < 0.5:
		kirma_cati(e, en + 0.6, d + 0.6, 1.2, 2.7 * kat, KIREMIT)
	else:
		duz_dam(e, en, d, 2.7 * kat, tas.darkened(0.1))
		for x in [-en / 2, en / 2]:   # damda korkuluk
			ekle(e, Vector3(0.2, 0.6, d), tas, Vector3(x, 2.7 * kat + 0.3, 0))
	# Avludaki turunç ağacının dalları duvarın üstünden görünür
	var t := MeshInstance3D.new()
	t.mesh = SphereMesh.new()
	t.mesh.radius = 1.1
	t.mesh.height = 1.8
	t.material_override = mat(Color(0.15, 0.45, 0.15))
	t.position = Vector3(en / 2 + 0.6, 1.9, -0.5)
	e.add_child(t)


static func anadolu_tas(e: Node3D, r: RandomNumberGenerator) -> void:
	var en := r.randf_range(4.5, 5.5)
	var d := r.randf_range(4.0, 5.0)
	var tas: Color = sec(r, [Color(0.45, 0.4, 0.38), Color(0.55, 0.48, 0.42), Color(0.62, 0.56, 0.5)])
	ekle(e, Vector3(en, 4.4, d), tas, Vector3.ZERO)
	for y in [1.4, 2.9]:   # kesme taş sıraları (yatay derz)
		ekle(e, Vector3(en + 0.02, 0.06, d + 0.02), tas.lightened(0.2), Vector3(0, y, 0))
	ekle(e, Vector3(en * 0.5, 1.6, 0.8), Color(0.55, 0.35, 0.2), Vector3(0, 2.4, d / 2 + 0.4))   # ahşap cumba
	pencereler(e, en * 0.45, 2.8, 2, Color(0.35, 0.22, 0.12), Color(0.2, 0.28, 0.35), d / 2 + 0.82, Vector2(0.5, 0.8))
	pencereler(e, en, 0.9, 2, tas.lightened(0.25), Color(0.18, 0.2, 0.25), d / 2, Vector2(0.5, 0.6))
	kapi(e, 0, KOYU_AHSAP, d / 2)
	duz_dam(e, en, d, 4.4, tas.darkened(0.15))


static func kerpic(e: Node3D, r: RandomNumberGenerator) -> void:
	var en := r.randf_range(4.5, 6.0)
	var d := r.randf_range(4.0, 5.0)
	var toprak: Color = sec(r, [Color(0.76, 0.6, 0.42), Color(0.8, 0.66, 0.48), Color(0.7, 0.55, 0.38)])
	ekle(e, Vector3(en, 3.0, d), toprak, Vector3.ZERO)
	for i in 6:   # damın altından çıkan ahşap kirişler
		ekle(e, Vector3(0.14, 0.14, 0.6), KOYU_AHSAP, Vector3(-en / 2 + 0.3 + i * (en - 0.6) / 5, 2.75, d / 2 + 0.2))
	pencereler(e, en, 1.2, 2, Color(0.45, 0.3, 0.18), Color(0.18, 0.2, 0.22), d / 2, Vector2(0.55, 0.65))
	kapi(e, 0, Color(0.15, 0.4, 0.6), d / 2)
	duz_dam(e, en, d, 3.0, toprak.darkened(0.15))
	ekle(e, Vector3(0.5, 0.8, 0.5), toprak.darkened(0.1), Vector3(en / 3, 3.3, -d / 4))   # baca


static func dogu_tas(e: Node3D, r: RandomNumberGenerator) -> void:
	var en := r.randf_range(5.0, 6.0)
	var d := r.randf_range(4.5, 5.5)
	var tas: Color = sec(r, [Color(0.5, 0.5, 0.5), Color(0.58, 0.55, 0.5), Color(0.45, 0.44, 0.46)])
	ekle(e, Vector3(en, 3.2, d), tas, Vector3.ZERO)
	ekle(e, Vector3(en + 0.1, 0.4, d + 0.1), tas.darkened(0.2), Vector3.ZERO)       # kalın temel
	pencereler(e, en, 1.4, 2, Color(0.4, 0.25, 0.12), Color(0.15, 0.18, 0.22), d / 2, Vector2(0.45, 0.6))
	kapi(e, 0, Color(0.5, 0.15, 0.1), d / 2)
	duz_dam(e, en, d, 3.2, Color(0.45, 0.4, 0.3))
	ekle(e, Vector3(0.5, 1.0, 0.5), tas, Vector3(-en / 3, 3.5, 0))   # soba bacası


static func bazalt(e: Node3D, r: RandomNumberGenerator) -> void:
	var en := r.randf_range(5.0, 6.0)
	var d := r.randf_range(4.5, 5.5)
	var siyah := Color(0.17, 0.17, 0.18)
	var kat := 1 + r.randi() % 2
	ekle(e, Vector3(en, 2.8 * kat, d), siyah, Vector3.ZERO)
	for y in range(1, int(2.8 * kat / 0.7)):   # alaca: siyah bazalt arasında beyaz taş sıraları
		if y % 2 == 0:
			ekle(e, Vector3(en + 0.02, 0.2, d + 0.02), Color(0.9, 0.88, 0.82), Vector3(0, y * 0.7, 0))
	for k in kat:
		pencereler(e, en, 1.0 + k * 2.8, 2, Color(0.9, 0.88, 0.8), Color(0.15, 0.3, 0.45), d / 2, Vector2(0.6, 0.9), true)
	kapi(e, 0, Color(0.35, 0.22, 0.12), d / 2)
	duz_dam(e, en, d, 2.8 * kat, Color(0.25, 0.24, 0.24))
	ekle(e, Vector3(0.3, 2.2, d), siyah, Vector3(en / 2 + 0.15, 0, 0))   # avlu duvarı
	ekle(e, Vector3(2.5, 2.2, 0.3), siyah, Vector3(en / 2 + 1.4, 0, d / 2 - 0.15))


static func antep(e: Node3D, r: RandomNumberGenerator) -> void:
	var en := r.randf_range(5.0, 6.0)
	var d := r.randf_range(4.5, 5.5)
	var krem: Color = sec(r, [Color(0.93, 0.87, 0.74), Color(0.9, 0.82, 0.66), Color(0.96, 0.9, 0.78)])
	var kat := 1 + r.randi() % 2
	ekle(e, Vector3(en, 3.0 * kat, d), krem, Vector3.ZERO)
	for k in kat:
		pencereler(e, en, 1.0 + k * 3.0, 2, krem.darkened(0.2), Color(0.25, 0.4, 0.3), d / 2, Vector2(0.7, 1.1), true)
	kapi(e, 0, Color(0.55, 0.15, 0.12), d / 2)
	duz_dam(e, en, d, 3.0 * kat, krem.darkened(0.1))
	for x in [-en / 2, 0.0, en / 2]:   # dam korkuluğu
		ekle(e, Vector3(0.3, 0.5, 0.3), krem, Vector3(x, 3.0 * kat + 0.3, d / 2))
	ekle(e, Vector3(1.6, 0.1, 0.9), Color(0.2, 0.5, 0.25), Vector3(0, 2.3, d / 2 + 0.45))   # kapı saçağı
