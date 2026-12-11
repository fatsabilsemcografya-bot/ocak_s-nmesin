# =====================================================================
# urun.gd  -  COĞRAFİ İŞARETLİ YEMEĞİN ÜRÜNLERİ (3D, kodla şekillendirildi)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Her ürün, adına göre gerçeğe benzeyen bir şekil alır:
#   un -> çuval, domates -> kırmızı top + yeşil sap, biber -> uzun koni,
#   et -> pembe-kırmızı parça + yağ şeridi, peynir -> tekerlek, yoğurt -> kâse ...
# Ürün yaklaşık 30 cm boyundadır (karakter 1,1 m). Dolapta küçültülür.
# Kullanım:  var u := Urun.yap("Domates")
# Yeni bir ürün eklemek için: yap() içindeki listeye bir satır ekleyin.
# =====================================================================
class_name Urun


# Çizimi bulunmayan yöresel ürünler için 3B modelleri koru.
const TEZGAH := {"un": 0, "domates": 1, "sarımsak": 2, "soğan": 3,
	"kıyma": 4, "dana kıyma": 4, "dana eti": 5, "kuzu eti": 5, "yoğurt": 6,
	"tereyağı": 7, "tuz": 8, "kırmızı biber": 9, "pul biber": 9, "karabiber": 10,
	"pide": 11, "bayat ekmek": 11, "pirinç": 12, "nohut": 13, "süt": 14,
	"koyun sütü": 14, "sirmo otu": 15}


static func yap(ad: String) -> Node3D:
	var k := ad.to_lower()
	var u := Node3D.new()
	u.name = "Urun"
	if TEZGAH.has(k):
		u.add_child(Atolye.maket(Atolye.PAZAR, TEZGAH[k], 4, 4, 0.36))
		return u
	if has(k, ["un"]) and not has(k, ["kimyon", "tuz"]) and k.length() <= 3:
		cuval(u, Color(0.93, 0.88, 0.75), Color(1, 1, 0.97))
	elif has(k, ["döner"]):
		doner(u)
	elif has(k, ["kıyma"]):
		kase(u, Color(0.95, 0.95, 0.93), Color(0.75, 0.25, 0.25), true)
	elif has(k, ["ciğer"]):
		et(u, Color(0.45, 0.1, 0.12), false)
	elif has(k, ["kaburga"]):
		kaburga(u)
	elif has(k, ["kuyruk yağı"]):
		et(u, Color(0.98, 0.95, 0.85), false)
	elif has(k, ["eti", " et"]) or k == "et":
		et(u, Color(0.8, 0.25, 0.28), true)
	elif has(k, ["yoğurt"]):
		kase(u, Color(0.25, 0.45, 0.75), Color(0.98, 0.98, 0.95), false)
	elif has(k, ["sarımsak"]):
		sarimsak(u)
	elif has(k, ["soğan"]):
		sogan(u)
	elif has(k, ["domates"]):
		domates(u)
	elif has(k, ["patlıcan"]):
		patlican(u)
	elif has(k, ["pul biber", "kırmızı biber", "karabiber", "kimyon", "tarçın", "zencefil", "karanfil", "tuz"]):
		baharat(u, k)
	elif has(k, ["biber"]):
		biber(u, Color(0.85, 0.1, 0.08) if has(k, ["kuru"]) else Color(0.2, 0.65, 0.15))
	elif has(k, ["tereyağı"]):
		tereyagi(u)
	elif has(k, ["peynir mayası", "maya"]):
		sise(u, Color(0.9, 0.85, 0.7, 0.8), 0.18)
	elif has(k, ["peynir"]):
		peynir(u)
	elif has(k, ["süt"]):
		guguk(u)
	elif has(k, ["pirinç", "nohut", "badem", "şehriye"]):
		var renk := Color(0.97, 0.96, 0.9)
		if has(k, ["nohut"]): renk = Color(0.9, 0.78, 0.5)
		if has(k, ["badem"]): renk = Color(0.75, 0.55, 0.35)
		if has(k, ["şehriye"]): renk = Color(0.95, 0.85, 0.55)
		kase(u, Color(0.65, 0.35, 0.2), renk, true, has(k, ["nohut", "badem"]))
	elif has(k, ["ekmek", "pide"]):
		ekmek(u, has(k, ["pide"]))
	elif has(k, ["şeker"]):
		seker(u)
	elif has(k, ["tahin"]):
		kavanoz(u, Color(0.8, 0.65, 0.4))
	elif has(k, ["yağ"]):
		sise(u, Color(1.0, 0.85, 0.2, 0.75), 0.32)
	elif has(k, ["kadayıf"]):
		kadayif(u)
	elif has(k, ["şerbet"]):
		kavanoz(u, Color(0.95, 0.7, 0.2, 0.8))
	elif has(k, ["sirmo", "ot"]):
		ot_demeti(u)
	elif has(k, ["tulum"]):
		cuval(u, Color(0.55, 0.38, 0.22), Color(0.95, 0.93, 0.85))
	elif has(k, ["odun"]):
		odun(u)
	else:
		kavanoz(u, Color.from_hsv(float(ad.hash() % 1000) / 1000.0, 0.7, 0.85))
	return u


static func has(metin: String, parcalar: Array) -> bool:
	for p in parcalar:
		if metin.contains(p):
			return true
	return false


# ---------------------------------------------------------------------
# Basit şekiller
# ---------------------------------------------------------------------
# v0.8: aynı renkteki parçalar AYNI malzemeyi paylaşır (ekran kartı daha az iş yapar)
static var _onbellek: Dictionary = {}
static func mat(renk: Color, parlak: float = 0.0) -> StandardMaterial3D:
	var anahtar := "%s|%s" % [renk, parlak]
	if _onbellek.has(anahtar):
		return _onbellek[anahtar]
	var m := StandardMaterial3D.new()
	_onbellek[anahtar] = m
	m.albedo_color = renk
	m.roughness = 1.0 - parlak
	if renk.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func ekle(u: Node3D, sekil: Mesh, renk: Color, yer: Vector3, olcek := Vector3.ONE, aci := Vector3.ZERO, parlak := 0.0) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = sekil
	p.material_override = mat(renk, parlak)
	p.position = yer
	p.scale = olcek
	p.rotation_degrees = aci
	u.add_child(p)
	return p


static func kure(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 20
	s.rings = 10
	return s


static func silindir(r_alt: float, r_ust: float, boy: float) -> CylinderMesh:
	var s := CylinderMesh.new()
	s.bottom_radius = r_alt
	s.top_radius = r_ust
	s.height = boy
	s.radial_segments = 20
	return s


static func kutu(boy: Vector3) -> BoxMesh:
	var s := BoxMesh.new()
	s.size = boy
	return s


# ---------------------------------------------------------------------
# Ürünler
# ---------------------------------------------------------------------
static func cuval(u: Node3D, renk: Color, ic: Color) -> void:
	ekle(u, kure(0.13), renk, Vector3(0, 0.13, 0), Vector3(1, 1.15, 0.9))
	ekle(u, silindir(0.05, 0.08, 0.08), renk, Vector3(0, 0.3, 0))
	ekle(u, silindir(0.055, 0.055, 0.02), Color(0.5, 0.3, 0.15), Vector3(0, 0.27, 0))   # ip
	ekle(u, silindir(0.08, 0.08, 0.01), ic, Vector3(0, 0.345, 0))                        # içi (un)


static func kase(u: Node3D, kase_rengi: Color, ic: Color, tepeli: bool, taneli := false) -> void:
	ekle(u, silindir(0.08, 0.14, 0.1), kase_rengi, Vector3(0, 0.05, 0), Vector3.ONE, Vector3.ZERO, 0.5)
	if taneli:
		for i in 14:
			var a := i * 2.4
			ekle(u, kure(0.025), ic, Vector3(cos(a) * 0.07 * fmod(i * 0.37, 1.0), 0.11 + (i % 3) * 0.015, sin(a) * 0.07 * fmod(i * 0.37, 1.0)))
	elif tepeli:
		ekle(u, kure(0.12), ic, Vector3(0, 0.09, 0), Vector3(1, 0.45, 1))
	else:
		ekle(u, silindir(0.13, 0.13, 0.01), ic, Vector3(0, 0.095, 0))


static func et(u: Node3D, renk: Color, yagli: bool) -> void:
	ekle(u, silindir(0.17, 0.17, 0.015), Color(0.95, 0.95, 0.95), Vector3(0, 0.008, 0), Vector3(1, 1, 0.7))   # tabak
	ekle(u, kure(0.11), renk, Vector3(0, 0.07, 0), Vector3(1.3, 0.55, 0.9))
	if yagli:
		ekle(u, kure(0.11), Color(0.98, 0.93, 0.85), Vector3(0.02, 0.085, 0.07), Vector3(1.1, 0.25, 0.2))


static func kaburga(u: Node3D) -> void:
	et(u, Color(0.78, 0.3, 0.3), true)
	for i in 4:
		ekle(u, silindir(0.012, 0.012, 0.26), Color(0.97, 0.95, 0.88), Vector3(-0.08 + i * 0.055, 0.12, 0), Vector3.ONE, Vector3(90, 0, 0))


static func doner(u: Node3D) -> void:
	ekle(u, silindir(0.06, 0.12, 0.34), Color(0.6, 0.32, 0.18), Vector3(0, 0.17, 0))
	ekle(u, silindir(0.008, 0.008, 0.45), Color(0.7, 0.7, 0.72), Vector3(0, 0.22, 0), Vector3.ONE, Vector3.ZERO, 0.8)


static func sarimsak(u: Node3D) -> void:
	for i in 6:
		var a := TAU * i / 6.0
		ekle(u, kure(0.05), Color(0.97, 0.95, 0.9), Vector3(cos(a) * 0.04, 0.07, sin(a) * 0.04), Vector3(0.8, 1.3, 0.8))
	ekle(u, kure(0.07), Color(0.98, 0.96, 0.92), Vector3(0, 0.07, 0))
	ekle(u, silindir(0.03, 0.005, 0.09), Color(0.9, 0.88, 0.75), Vector3(0, 0.17, 0))


static func sogan(u: Node3D) -> void:
	ekle(u, kure(0.1), Color(0.85, 0.6, 0.3), Vector3(0, 0.1, 0), Vector3(1, 0.95, 1), Vector3.ZERO, 0.3)
	ekle(u, silindir(0.025, 0.004, 0.1), Color(0.7, 0.5, 0.25), Vector3(0, 0.23, 0))


static func domates(u: Node3D) -> void:
	ekle(u, kure(0.1), Color(0.9, 0.12, 0.08), Vector3(0, 0.09, 0), Vector3(1, 0.85, 1), Vector3.ZERO, 0.6)
	for i in 5:
		ekle(u, kutu(Vector3(0.07, 0.008, 0.02)), Color(0.15, 0.55, 0.1), Vector3(0, 0.175, 0), Vector3.ONE, Vector3(0, i * 72, 0))
	ekle(u, silindir(0.008, 0.008, 0.04), Color(0.15, 0.5, 0.1), Vector3(0, 0.19, 0))


static func patlican(u: Node3D) -> void:
	ekle(u, kure(0.07), Color(0.3, 0.08, 0.35), Vector3(0, 0.08, 0), Vector3(1, 2.2, 1), Vector3(0, 0, 70), 0.7)
	ekle(u, silindir(0.035, 0.02, 0.06), Color(0.25, 0.45, 0.15), Vector3(0.15, 0.13, 0), Vector3.ONE, Vector3(0, 0, 70))


static func biber(u: Node3D, renk: Color) -> void:
	for i in 3:
		ekle(u, silindir(0.03, 0.004, 0.26), renk, Vector3(-0.05 + i * 0.05, 0.03, 0), Vector3.ONE, Vector3(90, i * 12 - 12, 0), 0.6)
		ekle(u, silindir(0.008, 0.008, 0.04), Color(0.2, 0.5, 0.1), Vector3(-0.05 + i * 0.05 - sin(deg_to_rad(i * 12 - 12)) * 0.15, 0.03, -0.15))


static func baharat(u: Node3D, ad: String) -> void:
	var renk := Color(0.8, 0.2, 0.1)
	if has(ad, ["karabiber"]): renk = Color(0.2, 0.17, 0.15)
	if has(ad, ["kimyon"]): renk = Color(0.6, 0.45, 0.25)
	if has(ad, ["tuz"]): renk = Color(0.98, 0.98, 1.0)
	if has(ad, ["zencefil"]): renk = Color(0.85, 0.7, 0.4)
	if has(ad, ["karanfil"]): renk = Color(0.35, 0.18, 0.1)
	if has(ad, ["tarçın"]):
		for i in 3:
			ekle(u, silindir(0.018, 0.018, 0.26), Color(0.55, 0.3, 0.15), Vector3(-0.04 + i * 0.04, 0.02 + (i % 2) * 0.03, 0), Vector3.ONE, Vector3(90, 0, 0))
		return
	# Ahşap baharat kabı + tepeleme baharat
	ekle(u, silindir(0.11, 0.12, 0.07), Color(0.6, 0.38, 0.2), Vector3(0, 0.035, 0))
	ekle(u, kure(0.1), renk, Vector3(0, 0.07, 0), Vector3(1, 0.55, 1))


static func tereyagi(u: Node3D) -> void:
	ekle(u, silindir(0.15, 0.15, 0.015), Color(0.95, 0.95, 0.95), Vector3(0, 0.008, 0))
	ekle(u, kutu(Vector3(0.18, 0.08, 0.1)), Color(1.0, 0.88, 0.4), Vector3(0, 0.055, 0), Vector3.ONE, Vector3.ZERO, 0.4)


static func peynir(u: Node3D) -> void:
	ekle(u, silindir(0.13, 0.13, 0.1), Color(0.98, 0.95, 0.82), Vector3(0, 0.05, 0))
	ekle(u, kutu(Vector3(0.09, 0.1, 0.09)), Color(0.98, 0.96, 0.88), Vector3(0.17, 0.05, 0.03), Vector3.ONE, Vector3(0, 30, 0))
	for i in 4:   # otlu peynir gibi küçük yeşil noktalar
		ekle(u, kure(0.01), Color(0.2, 0.5, 0.15), Vector3(cos(i * 1.7) * 0.09, 0.1, sin(i * 1.7) * 0.09))


static func guguk(u: Node3D) -> void:
	ekle(u, silindir(0.09, 0.07, 0.24), Color(0.75, 0.78, 0.8), Vector3(0, 0.12, 0), Vector3.ONE, Vector3.ZERO, 0.7)
	ekle(u, silindir(0.05, 0.06, 0.06), Color(0.72, 0.75, 0.78), Vector3(0, 0.27, 0), Vector3.ONE, Vector3.ZERO, 0.7)
	var kulp := TorusMesh.new()
	kulp.inner_radius = 0.05
	kulp.outer_radius = 0.065
	ekle(u, kulp, Color(0.5, 0.5, 0.52), Vector3(0, 0.3, 0), Vector3.ONE, Vector3(90, 0, 0), 0.7)


static func ekmek(u: Node3D, pide: bool) -> void:
	if pide:
		ekle(u, kure(0.15), Color(0.85, 0.6, 0.3), Vector3(0, 0.03, 0), Vector3(1.3, 0.25, 0.75))
		for i in 4:
			ekle(u, kure(0.012), Color(0.15, 0.12, 0.1), Vector3(-0.08 + i * 0.05, 0.065, 0))   # çörek otu
	else:
		ekle(u, kure(0.13), Color(0.8, 0.55, 0.28), Vector3(0, 0.07, 0), Vector3(1.3, 0.6, 0.8))
		for i in 3:
			ekle(u, kutu(Vector3(0.012, 0.01, 0.12)), Color(0.95, 0.85, 0.65), Vector3(-0.06 + i * 0.06, 0.145, 0), Vector3.ONE, Vector3(0, 30, 0))


static func seker(u: Node3D) -> void:
	for i in 5:
		ekle(u, kutu(Vector3(0.06, 0.06, 0.06)), Color(1, 1, 1), Vector3((i % 3) * 0.065 - 0.065, 0.03 + (i / 3) * 0.06, (i % 2) * 0.03), Vector3.ONE, Vector3(0, i * 17, 0))


static func kavanoz(u: Node3D, ic: Color) -> void:
	ekle(u, silindir(0.075, 0.075, 0.18), ic, Vector3(0, 0.085, 0))
	ekle(u, silindir(0.085, 0.085, 0.22), Color(0.85, 0.95, 1.0, 0.3), Vector3(0, 0.11, 0), Vector3.ONE, Vector3.ZERO, 0.9)
	ekle(u, silindir(0.09, 0.09, 0.04), Color(0.8, 0.15, 0.1), Vector3(0, 0.24, 0))


static func sise(u: Node3D, renk: Color, boy: float) -> void:
	ekle(u, silindir(0.06, 0.06, boy), renk, Vector3(0, boy / 2, 0), Vector3.ONE, Vector3.ZERO, 0.8)
	ekle(u, silindir(0.025, 0.05, 0.06), renk, Vector3(0, boy + 0.03, 0), Vector3.ONE, Vector3.ZERO, 0.8)
	ekle(u, silindir(0.027, 0.027, 0.03), Color(0.2, 0.45, 0.2), Vector3(0, boy + 0.07, 0))


static func kadayif(u: Node3D) -> void:
	for i in 5:
		var t := TorusMesh.new()
		t.inner_radius = 0.05 + i * 0.012
		t.outer_radius = t.inner_radius + 0.025
		ekle(u, t, Color(0.97, 0.88, 0.6), Vector3(0, 0.02 + i * 0.012, 0))


static func ot_demeti(u: Node3D) -> void:
	for i in 9:
		var a := i * 0.7
		ekle(u, silindir(0.006, 0.003, 0.22), Color(0.25, 0.55, 0.2), Vector3(cos(a) * 0.02, 0.11, sin(a) * 0.02), Vector3.ONE, Vector3(sin(a) * 15, 0, cos(a) * 15))
		ekle(u, kure(0.025), Color(0.3, 0.65, 0.25), Vector3(cos(a) * 0.05, 0.22, sin(a) * 0.05), Vector3(1, 0.5, 1))
	ekle(u, silindir(0.02, 0.02, 0.03), Color(0.75, 0.6, 0.35), Vector3(0, 0.06, 0))


static func odun(u: Node3D) -> void:
	for i in 3:
		ekle(u, silindir(0.04, 0.04, 0.28), Color(0.45, 0.3, 0.17), Vector3(-0.045 + i * 0.045, 0.04 + (1 if i == 1 else 0) * 0.06, 0), Vector3.ONE, Vector3(90, 0, 0))
