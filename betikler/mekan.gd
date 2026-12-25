# =====================================================================
# mekan.gd  -  MİRAS ALANLARININ 3D TASARIMLARI (kodla yapılan modeller)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Şehir sahnesindeki her miras alanı, türüne göre Godot'nun hazır
# şekilleriyle (kutu, silindir, koni, küre) kurulur. Tür, veri/miras_alanlari.csv
# dosyasındaki "mekan" sütunundan gelir:
#   kale, cami, antik, kopru, muze, medrese, turbe, anit, manastir, hoyuk,
#   dag, gol, selale, kanyon, magara, delta, bahce, orman
# Kullanım:  var yapi := Mekan.yap("kale")
# Yeni bir tür eklemek için: aşağıya "func xxx_yap()" yazın ve yap() içine ekleyin.
# Bütün ölçüler metredir (karakter 1,1 m boyunda).
# =====================================================================
class_name Mekan

const TAS := preload("res://dokular/castle_brick_02_white.jpg")
const KUMTASI := preload("res://dokular/large_sandstone_blocks.jpg")
const KAYA := preload("res://dokular/gray_rocks.jpg")

const SU_RENGI := Color(0.25, 0.55, 0.85, 0.85)
const AGAC_RENGI := Color(0.2, 0.5, 0.2)


static func yap(tur: String, alan: String = "") -> Node3D:
	# Üç simge için resimli sahne, diğer duraklarda özgün 3B maket.
	var anitlar := {"Sümela Manastırı": 0, "Selimiye Camii": 1,
		"Efes Antik Kenti": 2}
	if anitlar.has(alan):
		var anit := Node3D.new()
		var no: int = anitlar[alan]
		var boy: float = [12.0, 12.5, 9.8][no]
		var resim := Atolye.maket(Atolye.MIRAS, no, 2, 2, boy)
		resim.scale.x = 1.1
		anit.add_child(resim)
		for yon in [-1, 1]:
			var ag := Atolye.maket(Atolye.BAHCE, 0 if no != 2 else 1, 3, 2, 3.8)
			ag.position.x = boy * 0.46 * yon
			ag.position.z = 1.6
			anit.add_child(ag)
		return anit
	# Bazı ünlü yerlerin kendine özgü görünüşü var (ör. Selimiye'nin 4 minaresi)
	match alan:
		"Erciyes Dağı": return volkan_yap()
		"Bursa Ulu Camii": return ulu_cami_yap()
		"Habib-i Neccar Camii": return cami_yap(1, 1, Color(0.82, 0.76, 0.66), 0.8)
		"Siirt Ulu Camii": return cami_yap(1, 1, Color(0.8, 0.62, 0.48), 0.8, Color(0.7, 0.35, 0.22))
		"Diyarbakır Surları": return kale_yap(Color(0.2, 0.2, 0.21), true)
		"Kayseri Kalesi": return kale_yap(Color(0.38, 0.35, 0.34), false)
		"Van Kalesi": return kayalik_kale_yap(Color(0.78, 0.68, 0.55))
		"Afyon Kalesi": return kayalik_kale_yap(Color(0.3, 0.27, 0.28))
		"Gök Medrese": return medrese_yap(false, Color(0.2, 0.6, 0.75))
		"Çifte Minareli Medrese": return medrese_yap(true, Color(0.2, 0.55, 0.6))
		"Zeugma Mozaik Müzesi": return modern_muze_yap()
		"Meke Gölü": return krater_golu_yap()
		"Tuz Gölü": return gol_yap(Color(0.95, 0.95, 0.97), false)
		"Van Gölü": return gol_yap(Color(0.15, 0.5, 0.75), true)
		"Eğirdir Gölü": return gol_yap(Color(0.2, 0.6, 0.75), true)
		"Uzungöl": return gol_yap(Color(0.15, 0.45, 0.4), false, true)
	match tur:
		"kale": return kale_yap()
		"cami": return cami_yap()
		"nehir": return nehir_yap()
		"antik": return antik_yap()
		"kopru": return kopru_yap()
		"muze", "medrese": return medrese_yap(tur == "medrese")
		"turbe": return turbe_yap()
		"anit": return anit_yap()
		"manastir": return manastir_yap()
		"hoyuk": return hoyuk_yap()
		"dag": return dag_yap()
		"gol": return gol_yap(SU_RENGI, false)
		"selale": return selale_yap()
		"kanyon", "magara": return kanyon_yap(tur == "magara")
		"delta": return delta_yap()
		"bahce", "orman": return orman_yap(tur == "bahce")
	return orman_yap(false)


# ---------------------------------------------------------------------
# Yardımcılar: renkli ya da dokulu basit şekiller
# ---------------------------------------------------------------------
# v0.8: aynı renk/dokudaki parçalar AYNI malzemeyi paylaşır (ekran kartı daha az iş yapar).
# Malzemeyi sonradan değiştirecekseniz önce .duplicate() alın!
static var _onbellek: Dictionary = {}
static func malzeme(renk: Color, doku: Texture2D = null, tekrar: float = 1.0) -> StandardMaterial3D:
	var anahtar := "%s|%s|%s" % [renk, doku.resource_path if doku else "", tekrar]
	if _onbellek.has(anahtar):
		return _onbellek[anahtar]
	var m := StandardMaterial3D.new()
	_onbellek[anahtar] = m
	m.albedo_color = renk
	if doku:
		m.albedo_texture = doku
		m.uv1_triplanar = true                 # doku her yüzeye düzgün sarılsın
		m.uv1_scale = Vector3.ONE * tekrar
	if renk.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func parca(sekil: Mesh, renk: Color, yer: Vector3, doku: Texture2D = null, tekrar: float = 0.3) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = sekil
	p.material_override = malzeme(renk, doku, tekrar)
	p.position = yer
	return p


static func kutu(boy: Vector3, renk: Color, yer: Vector3, doku: Texture2D = null) -> MeshInstance3D:
	if doku == null and boy.x >= 2.0 and boy.y > 1.4 and boy.z > 1.0 and renk.a == 1.0:
		doku = Atolye.doku(Atolye.SIVA)
	var s := BoxMesh.new()
	s.size = boy
	return parca(s, renk, yer + Vector3(0, boy.y / 2, 0), doku)


static func silindir(yaricap: float, boy: float, renk: Color, yer: Vector3, ust_yaricap: float = -1.0, doku: Texture2D = null) -> MeshInstance3D:
	var s := CylinderMesh.new()
	s.bottom_radius = yaricap
	s.top_radius = yaricap if ust_yaricap < 0 else ust_yaricap
	s.height = boy
	s.radial_segments = 24
	return parca(s, renk, yer + Vector3(0, boy / 2, 0), doku)


static func kubbe(yaricap: float, renk: Color, yer: Vector3) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = yaricap
	s.height = yaricap
	s.is_hemisphere = true
	return parca(s, renk, yer)


static func agac(yer: Vector3, boy: float = 1.0) -> Node3D:
	var a := Node3D.new()
	a.position = yer
	a.add_child(Atolye.maket(Atolye.BAHCE, 0, 3, 2, 3.4 * boy))
	return a


static func su(yaricap: float, yer: Vector3) -> MeshInstance3D:
	return silindir(yaricap, 0.06, SU_RENGI, yer)


# ---------------------------------------------------------------------
# KÜLTÜREL MİRAS
# ---------------------------------------------------------------------
static func kale_yap(renk := Color(0.85, 0.8, 0.72), alaca := false) -> Node3D:
	var k := Node3D.new()
	for x in [-4.0, 4.0]:
		for z in [-4.0, 4.0]:
			k.add_child(silindir(1.3, 5.5, renk, Vector3(x, 0, z), -1, TAS))
			k.add_child(silindir(1.5, 0.6, renk, Vector3(x, 5.5, z), -1, TAS))
	k.add_child(kutu(Vector3(8, 4, 0.8), renk, Vector3(0, 0, -4), TAS))
	k.add_child(kutu(Vector3(0.8, 4, 8), renk, Vector3(-4, 0, 0), TAS))
	k.add_child(kutu(Vector3(0.8, 4, 8), renk, Vector3(4, 0, 0), TAS))
	k.add_child(kutu(Vector3(3, 4, 0.8), renk, Vector3(-2.5, 0, 4), TAS))
	k.add_child(kutu(Vector3(3, 4, 0.8), renk, Vector3(2.5, 0, 4), TAS))
	k.add_child(kutu(Vector3(2, 1.2, 0.8), renk, Vector3(0, 2.8, 4), TAS))   # kapının üstü
	for i in 7:   # mazgallar (dişler)
		k.add_child(kutu(Vector3(0.5, 0.6, 0.9), renk, Vector3(-3 + i, 4, -4), TAS))
	k.add_child(kutu(Vector3(3.5, 7, 3.5), renk, Vector3(0, 0, -1), TAS))    # iç kule
	k.add_child(kutu(Vector3(1.8, 2.8, 0.3), Color(0.25, 0.15, 0.08), Vector3(0, 0, 4.3)))   # ahşap kapı
	if alaca:   # Diyarbakır: siyah bazalt surlarda beyaz yazıt ve süs şeritleri
		k.add_child(kutu(Vector3(8.1, 0.3, 0.85), Color(0.92, 0.9, 0.85), Vector3(0, 3.2, -4)))
		k.add_child(kutu(Vector3(3.0, 0.5, 0.85), Color(0.92, 0.9, 0.85), Vector3(0, 3.0, 4.05)))
	# Bayrak
	k.add_child(silindir(0.06, 3, Color(0.8, 0.8, 0.8), Vector3(0, 7, -1)))
	k.add_child(kutu(Vector3(1.2, 0.8, 0.05), Color(0.85, 0.05, 0.1), Vector3(0.6, 9.2, -1)))
	return k


static func kayalik_kale_yap(kaya_rengi: Color) -> Node3D:   # Afyon ve Van: kale bir kaya kütlesinin üstünde
	var k := Node3D.new()
	var kaya := Arazi.kayalik(Vector2(20, 17), 8.1, kaya_rengi, 0.60)
	kaya.position.z = -4
	k.add_child(kaya)
	var duvar := Color(0.8, 0.72, 0.6)
	for x in [-4.0, 0.0, 4.0]:
		k.add_child(silindir(0.9, 3.2, duvar, Vector3(x, 8, -4), -1, TAS))
	k.add_child(kutu(Vector3(8, 2.2, 0.6), duvar, Vector3(0, 8, -4), TAS))
	for i in 9:
		k.add_child(kutu(Vector3(0.4, 0.5, 0.7), duvar, Vector3(-4 + i, 10.2, -4), TAS))
	for i in 11:   # kayaya çıkan basamaklar
		k.add_child(kutu(Vector3(1.6, 1.4, 0.7), Color(0.78, 0.72, 0.62), Vector3(3 + i * 0.12, i * 0.72 - 0.7, 4.6 - i * 0.52), KUMTASI))
	k.add_child(silindir(0.06, 3, Color(0.8, 0.8, 0.8), Vector3(0, 11.2, -4)))
	k.add_child(kutu(Vector3(1.2, 0.8, 0.05), Color(0.85, 0.05, 0.1), Vector3(0.6, 13.4, -4)))
	return k


static func cami_yap(minare := 2, _kubbe := 1, beyaz := Color(0.93, 0.9, 0.85), olcek := 1.0, minare_rengi := Color(-1, 0, 0)) -> Node3D:
	var c := Node3D.new()
	var kursun := Color(0.55, 0.6, 0.65)
	if minare_rengi.r < 0:
		minare_rengi = beyaz
	c.add_child(kutu(Vector3(9, 4, 9), beyaz, Vector3.ZERO, KUMTASI))
	c.add_child(silindir(3.6, 1.2, beyaz, Vector3(0, 4, 0)))
	c.add_child(kubbe(3.6, kursun, Vector3(0, 5.2, 0)))
	c.add_child(silindir(0.15, 1.2, Color(0.9, 0.75, 0.2), Vector3(0, 8.6, 0)))   # alem
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			c.add_child(kubbe(1.2, kursun, Vector3(x * 3, 4, z * 3)))
	var yerler := [Vector3(5.2, 0, 4.2)]
	if minare == 2: yerler = [Vector3(-5.2, 0, 4.2), Vector3(5.2, 0, 4.2)]
	if minare == 4: yerler = [Vector3(-5.2, 0, 5.2), Vector3(5.2, 0, 5.2), Vector3(-5.2, 0, -5.2), Vector3(5.2, 0, -5.2)]
	for y in yerler:   # minareler: gövde, şerefeler, kurşun külah
		var boy := 13.0 if minare == 4 else 11.0
		c.add_child(silindir(0.45, boy, minare_rengi, y))
		for s in (3 if minare == 4 else 1):
			c.add_child(silindir(0.72, 0.3, beyaz, y + Vector3(0, boy - 3 - s * 2.2, 0)))
		c.add_child(silindir(0.45, 2.2, kursun, y + Vector3(0, boy, 0), 0.0))
	c.add_child(kutu(Vector3(2.4, 3, 0.5), Color(0.4, 0.25, 0.15), Vector3(0, 0, 4.4)))   # kapı
	for x in [-3.0, 3.0]:   # renkli çini pencere alınlıkları
		c.add_child(kutu(Vector3(1.0, 1.4, 0.2), Color(0.15, 0.45, 0.65), Vector3(x, 1.2, 4.55)))
	c.scale = Vector3.ONE * olcek
	return c


static func ulu_cami_yap() -> Node3D:   # Bursa Ulu Camii: 5 x 4 = 20 kubbe, 2 minare
	var c := Node3D.new()
	var tas := Color(0.86, 0.8, 0.7)
	var kursun := Color(0.55, 0.6, 0.65)
	c.add_child(kutu(Vector3(15, 4.5, 12), tas, Vector3.ZERO, KUMTASI))
	for i in 5:
		for j in 4:
			var yer := Vector3(-6 + i * 3, 4.5, -4.5 + j * 3)
			c.add_child(silindir(1.3, 0.5, tas, yer))
			c.add_child(kubbe(1.3, kursun, yer + Vector3(0, 0.5, 0)))
	for x in [-7.8, 7.8]:
		c.add_child(silindir(0.5, 13, tas, Vector3(x, 0, 6)))
		c.add_child(silindir(0.75, 0.3, tas, Vector3(x, 10, 6)))
		c.add_child(silindir(0.5, 2.2, kursun, Vector3(x, 13, 6), 0.0))
	c.add_child(kutu(Vector3(2.6, 3.4, 0.5), Color(0.4, 0.25, 0.15), Vector3(0, 0, 6.1)))
	return c


static func antik_yap() -> Node3D:
	var a := Node3D.new()
	var mermer := Color(0.9, 0.86, 0.78)
	for i in 3:   # basamaklar
		a.add_child(kutu(Vector3(12 - i, 0.4, 7 - i), mermer, Vector3(0, i * 0.4, 0), KUMTASI))
	for x in 6:   # sütunlar
		for z in [-2.2, 2.2]:
			a.add_child(silindir(0.35, 4.5, mermer, Vector3(-4.5 + x * 1.8, 1.2, z)))
	a.add_child(kutu(Vector3(10.5, 0.8, 5.4), mermer, Vector3(0, 5.7, 0), KUMTASI))
	var cati := PrismMesh.new()   # üçgen alınlık
	cati.size = Vector3(10.5, 1.6, 5.4)
	a.add_child(parca(cati, mermer, Vector3(0, 7.3, 0), KUMTASI))
	a.add_child(kutu(Vector3(1, 1.2, 1), mermer, Vector3(5.5, 0, 4.5), KUMTASI))   # yıkık taş
	a.add_child(silindir(0.35, 1.5, mermer, Vector3(-5.5, 0, 4.2)))                  # kırık sütun
	return a


static func kopru_yap() -> Node3D:
	var k := Node3D.new()
	var tas := Color(0.75, 0.68, 0.58)
	k.add_child(kutu(Vector3(5, 0.06, 18), SU_RENGI, Vector3(0, -0.05, 0)))   # nehir
	k.add_child(kutu(Vector3(14, 0.8, 3), tas, Vector3(0, 2.6, 0), KUMTASI))  # köprü yolu
	for x in [-6.5, -2.2, 2.2, 6.5]:   # ayaklar
		k.add_child(kutu(Vector3(1.4, 2.6, 3), tas, Vector3(x, 0, 0), KUMTASI))
	for x in [-4.35, 0.0, 4.35]:   # kemer (yarım halka)
		var kemer := TorusMesh.new()
		kemer.inner_radius = 1.3
		kemer.outer_radius = 2.1
		var p := parca(kemer, tas, Vector3(x, 1.9, 0), KUMTASI)
		p.rotation.x = PI / 2
		p.scale = Vector3(1, 1.5, 1)
		k.add_child(p)
	for x in [-7.0, 7.0]:
		k.add_child(kutu(Vector3(0.4, 0.8, 3), tas, Vector3(x, 3.4, 0)))
	return k


static func medrese_yap(cifte_minare: bool, cini := Color(0.2, 0.55, 0.6)) -> Node3D:
	var m := Node3D.new()
	var tas := Color(0.82, 0.74, 0.62)
	m.add_child(kutu(Vector3(12, 4.5, 8), tas, Vector3.ZERO, KUMTASI))
	m.add_child(kutu(Vector3(4.5, 7, 1.2), tas, Vector3(0, 0, 4.2), KUMTASI))       # taç kapı
	m.add_child(kutu(Vector3(3.2, 5.0, 0.2), cini, Vector3(0, 0.8, 4.85)))          # çinili taç kapı yüzü
	m.add_child(kutu(Vector3(2, 3.5, 0.3), Color(0.35, 0.22, 0.12), Vector3(0, 0, 4.95)))
	m.add_child(kubbe(2.5, Color(0.6, 0.55, 0.5), Vector3(-3.5, 4.5, -1)))
	if cifte_minare:
		for x in [-1.8, 1.8]:
			m.add_child(silindir(0.55, 10, Color(0.72, 0.4, 0.28), Vector3(x, 0, 4.4)))     # tuğla minare
			for h in [5.0, 7.5]:
				m.add_child(silindir(0.57, 0.5, cini, Vector3(x, h, 4.4)))                    # çini bilezik
			m.add_child(silindir(0.55, 1.5, cini, Vector3(x, 10, 4.4), 0.0))
	else:   # müze: önünde sütunlu giriş
		for x in [-1.6, 1.6]:
			m.add_child(silindir(0.3, 4, Color(0.95, 0.92, 0.85), Vector3(x, 0, 5.3)))
	return m


static func turbe_yap() -> Node3D:   # ör. Mevlana: yeşil külahlı kubbe
	var t := Node3D.new()
	var beyaz := Color(0.92, 0.9, 0.85)
	t.add_child(kutu(Vector3(12, 4, 8), beyaz, Vector3.ZERO, KUMTASI))
	t.add_child(silindir(1.8, 5, beyaz, Vector3(2.5, 4, -1)))
	var yesil := Color(0.15, 0.6, 0.5)
	t.add_child(silindir(2.0, 4.5, yesil, Vector3(2.5, 9, -1), 0.0))   # yeşil külah
	t.add_child(kubbe(2.0, Color(0.55, 0.6, 0.65), Vector3(-3, 4, -1)))
	t.add_child(silindir(0.4, 9, beyaz, Vector3(-5.5, 0, 3.5)))
	return t


static func anit_yap() -> Node3D:   # ör. Anıtkabir: geniş basamaklar ve sütunlu salon
	var a := Node3D.new()
	var tas := Color(0.88, 0.84, 0.76)
	a.add_child(kutu(Vector3(16, 1.2, 12), tas, Vector3.ZERO, KUMTASI))
	a.add_child(kutu(Vector3(11, 5.5, 6), tas, Vector3(0, 1.2, -1.5), KUMTASI))
	for i in 10:
		a.add_child(kutu(Vector3(0.7, 5.5, 0.7), tas, Vector3(-4.95 + i * 1.1, 1.2, 1.8), KUMTASI))
	a.add_child(kutu(Vector3(11.6, 0.8, 7), tas, Vector3(0, 6.7, -1.3), KUMTASI))
	for x in [-7.0, 7.0]:
		a.add_child(kutu(Vector3(1.5, 3, 1.5), tas, Vector3(x, 1.2, 4.5), KUMTASI))
	return a


static func manastir_yap() -> Node3D:   # ör. Sümela: kayalığa yaslanmış yapı
	var m := Node3D.new()
	var yamac := Arazi.kayalik(Vector2(24, 13), 14, Color(0.62, 0.59, 0.55), 0.62)
	yamac.position.z = -7
	m.add_child(yamac)
	m.add_child(kutu(Vector3(10, 4, 3), Color(0.9, 0.86, 0.78), Vector3(0, 5, -1), KUMTASI))
	for i in 5:
		m.add_child(kutu(Vector3(1, 1.4, 0.2), Color(0.3, 0.25, 0.25), Vector3(-4 + i * 2, 6.2, 0.55)))
	m.add_child(kutu(Vector3(10, 5, 2.5), Color(0.5, 0.48, 0.45), Vector3(0, 0, -1), KAYA))
	for x in [-6.0, -3.0, 3.0, 6.0]:
		m.add_child(agac(Vector3(x, 0, 2.5), 1.3))
	return m


static func hoyuk_yap() -> Node3D:   # tümülüs / höyük: çimenli tepe ve kazı alanı
	var h := Node3D.new()
	h.add_child(Arazi.hoyuk(10.5, 5.6))
	h.add_child(kutu(Vector3(2.8, 2.2, 3.4), Color(0.75, 0.68, 0.58), Vector3(0, 0, 6.8), KUMTASI))
	h.add_child(kutu(Vector3(2.2, 2.4, 0.4), Color(0.75, 0.68, 0.58), Vector3(0, 0, 8.3), KUMTASI))
	h.add_child(kutu(Vector3(1.2, 1.8, 0.2), Color(0.15, 0.1, 0.08), Vector3(0, 0, 8.55)))   # giriş
	return h


# ---------------------------------------------------------------------
# DOĞAL MİRAS
# ---------------------------------------------------------------------
static func dag_yap() -> Node3D:
	var d := Node3D.new()
	var sira := Arazi.dag(Vector2(34, 24), [[1, -1, 12, 13.5], [-9, 1, 8.5, 8], [10, 2, 8, 6.5]],
		Color(0.60, 0.55, 0.50), Color(0.42, 0.55, 0.28), 8.0)
	sira.position.z = -7
	d.add_child(sira)
	for x in [-6.0, -3.5, 4.0, 7.0]:
		d.add_child(agac(Vector3(x, 0, 5), 1.2))
	return d


static func gol_yap(renk := SU_RENGI, adali := false, ladinli := false) -> Node3D:
	var g := Node3D.new()
	var gol := su(8, Vector3(0, 0, -2))
	gol.material_override = malzeme(renk).duplicate()
	gol.material_override.roughness = 0.1
	gol.material_override.metallic = 0.25
	g.add_child(gol)
	if adali:   # gölün içinde ada ve üstünde küçük yapı (Akdamar, Yeşilada)
		g.add_child(silindir(2.2, 1.2, Color(0.55, 0.5, 0.4), Vector3(1.5, 0, -4), 1.6, KAYA))
		g.add_child(kutu(Vector3(1.4, 1.4, 1.4), Color(0.85, 0.75, 0.6), Vector3(1.5, 1.2, -4), KUMTASI))
		g.add_child(silindir(0.6, 1, Color(0.6, 0.4, 0.3), Vector3(1.5, 2.6, -4), 0.0))
	g.add_child(silindir(8.9, 0.05, Color(0.80, 0.73, 0.55), Vector3(0, 0, -2)))      # kıyı şeridi
	if ladinli:
		for i in 18:
			var a := TAU * i / 18.0
			var yer := Vector3(cos(a) * 10, 0, -2 + sin(a) * 10)
			if sin(a) > 0.6:
				continue
			var ladin := agac(yer * randf_range(0.98, 1.22), randf_range(1.15, 1.75))
			g.add_child(ladin)
	for i in 10:   # kıyıdaki ağaçlar
		var aci := TAU * i / 10.0
		if ladinli or absf(sin(aci) - 1.0) < 0.5:
			continue   # yolun geldiği taraf açık kalsın
		g.add_child(agac(Vector3(cos(aci) * 9.5, 0, -2 + sin(aci) * 9.5), randf_range(0.9, 1.3)))
	var sirt := Arazi.dag(Vector2(34, 16), [[-8, 0, 8, 6], [2, -1, 8, 8.5], [10, 0, 7, 5]],
		Color(0.55, 0.55, 0.48), Color(0.25, 0.45, 0.24) if ladinli else Color(0.52, 0.58, 0.36))
	sirt.position.z = -18
	g.add_child(sirt)
	return g


static func selale_yap() -> Node3D:
	var s := Node3D.new()
	var yamac := Arazi.kayalik(Vector2(20, 11), 9.4, Color(0.56, 0.53, 0.47), 0.62)
	yamac.position.z = -6.6
	s.add_child(yamac)
	var dokulen := BoxMesh.new()
	dokulen.size = Vector3(2.5, 9, 0.2)
	var akan := parca(dokulen, Color(0.75, 0.88, 1.0, 0.8), Vector3(0, 4.5, -1.9))
	akan.material_override = preload("res://veri/akan_su.tres")   # aşağı akan su (shader)
	s.add_child(akan)
	s.add_child(su(4, Vector3(0, 0, 0.5)))
	for x in [-5.0, 5.0]:
		s.add_child(agac(Vector3(x, 0, 1), 1.2))
	return s


static func kanyon_yap(magara: bool) -> Node3D:
	if not magara:
		return Arazi.kanyon(Color(0.80, 0.62, 0.46))
	var k := Node3D.new()
	var tas := Color(0.72, 0.64, 0.54)
	var tepe := Arazi.kayalik(Vector2(25, 18), 9.5, tas, 0.55)
	tepe.position.z = -7
	k.add_child(tepe)
	# Mağara ağzı: kaya çerçeve, karanlık içerisi ve tavandan sarkan sarkıtlar
	for i in 11:
		var a := PI * i / 10.0
		var kaya := parca(Doga.top(1.0, 8), tas.darkened(0.08 * (i % 3)), Vector3(cos(a) * 3.3, 0.4 + sin(a) * 3.9, 0.9), KAYA)
		kaya.scale = Vector3(1.05 + 0.2 * (i % 2), 1.0, 1.3)
		k.add_child(kaya)
	var ic := parca(Doga.top(1.0, 20), Color(0.09, 0.07, 0.07), Vector3(0, 0.4, 0.6))
	ic.scale = Vector3(3.1, 3.8, 0.7)
	k.add_child(ic)
	for i in 7:
		var x := -2.1 + i * 0.7
		var boyu := 0.7 + 0.5 * ((i * 3) % 4)
		var sarkit := silindir(0.02, boyu, Color(0.90, 0.80, 0.64), Vector3(x, 3.7 - absf(x) * 0.75 - boyu, 1.35), 0.17)
		k.add_child(sarkit)
		if i % 2 == 0:
			k.add_child(silindir(0.24, boyu * 0.6, Color(0.88, 0.77, 0.60), Vector3(x + 0.2, 0, 1.6), 0.03))
	for x in [-6.0, 6.0]:
		k.add_child(agac(Vector3(x, 0, 4), 1.0))
	return k


static func delta_yap() -> Node3D:   # nehir / delta: kıvrımlı su ve sazlar
	var d := Node3D.new()
	for i in 6:
		d.add_child(su(2.5, Vector3(sin(i * 1.2) * 3, 0, -i * 3)))
	for i in 30:
		var yer := Vector3(randf_range(-9, 9), 0, randf_range(-16, 2))
		d.add_child(silindir(0.05, randf_range(0.8, 1.6), Color(0.45, 0.55, 0.2), yer))   # saz
	for x in [-9.0, 9.0]:
		d.add_child(agac(Vector3(x, 0, -6), 1.1))
	return d


static func orman_yap(bahce: bool) -> Node3D:   # tabiat parkı / bahçe
	var o := Node3D.new()
	for i in 14:
		var yer := Vector3(randf_range(-9, 9), 0, randf_range(-14, 0))
		if bahce:   # meyve bahçesi: sıra sıra küçük ağaçlar
			yer = Vector3(-8 + (i % 7) * 2.7, 0, -3 - (i / 7) * 5)
		o.add_child(agac(yer, randf_range(0.8, 1.4)))
	if bahce:
		o.add_child(kutu(Vector3(20, 0.06, 2), SU_RENGI, Vector3(0, 0, -13)))   # nehir kenarı
	return o


static func modern_muze_yap() -> Node3D:   # Zeugma: modern müze binası, camlı giriş
	var m := Node3D.new()
	m.add_child(kutu(Vector3(16, 6, 9), Color(0.85, 0.78, 0.65), Vector3(0, 0, -2), KUMTASI))
	m.add_child(kutu(Vector3(6, 5, 0.3), Color(0.55, 0.75, 0.85, 0.7), Vector3(0, 0, 2.6)))   # cam cephe
	m.add_child(kutu(Vector3(17, 0.5, 10), Color(0.4, 0.35, 0.3), Vector3(0, 6, -2)))
	for i in 6:   # cephede mozaik desenli kareler
		var renk: Color = [Color(0.75, 0.3, 0.2), Color(0.2, 0.45, 0.6), Color(0.85, 0.7, 0.3)][i % 3]
		m.add_child(kutu(Vector3(1.2, 1.2, 0.1), renk, Vector3(-7.2 + i * 0.4 + (0 if i < 3 else 10.5), 3 + (i % 2) * 1.3, 2.55)))
	return m


static func nehir_yap() -> Node3D:   # geniş nehir ve üstünde taş köprü (ör. Meriç)
	var n := kopru_yap()
	n.get_child(0).scale = Vector3(1.6, 1, 2.5)   # nehri genişlet
	for i in 20:
		n.add_child(silindir(0.05, randf_range(0.8, 1.6), Color(0.45, 0.55, 0.2), Vector3(randf_range(-9, 9), 0, randf_range(-14, 14) if randf() < 0.5 else 0)))
	for z in [-10.0, 10.0]:
		n.add_child(agac(Vector3(-5, 0, z), 1.3))
		n.add_child(agac(Vector3(5, 0, z), 1.1))
	return n


static func volkan_yap() -> Node3D:   # Erciyes: tek, büyük, karlı volkan konisi
	var d := Node3D.new()
	var koni := Arazi.dag(Vector2(32, 30), [[0, 0, 15, 17], [10, 5, 6, 4]],
		Color(0.55, 0.46, 0.42), Color(0.58, 0.58, 0.34), 9.5)
	koni.position.z = -9
	d.add_child(koni)
	for x in [-6.0, 6.0]:
		d.add_child(agac(Vector3(x, 0, 6), 1.0))
	return d


static func krater_golu_yap() -> Node3D:   # Meke: krater çanağı, içinde göl ve ortada koni
	var g := Node3D.new()
	var halka := TorusMesh.new()
	halka.inner_radius = 6
	halka.outer_radius = 10
	var h := parca(halka, Color(0.62, 0.5, 0.38), Vector3(0, 0.4, -4), KAYA)
	h.scale = Vector3(1, 0.6, 1)
	g.add_child(h)
	g.add_child(su(7, Vector3(0, 0.1, -4)))
	g.add_child(silindir(3, 3.5, Color(0.35, 0.28, 0.25), Vector3(0, 0, -4), 0.8, KAYA))
	return g
