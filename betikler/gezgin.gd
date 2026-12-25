# Şehirde yürüyen küçük gezgin. Boyutlar metre, yüz yönü +Z.
# Omuz, kalça ve dizler ayrı eklemler. Çanta ve şapka gövdeyi izler.
extends Node3D

const TEN := Color("e6a276")
const SAC := Color("392323")
const DERI := Color("774126")
const KETEN := Color("f9da98")
const BOT := Color("482c25")
const KOT := Color("1d485a")

var yuruyor := false
var tempo := 1.0          # adım hızı çarpanı (karakter.gd verir)
var adim := 0.0
var agirlik := 0.0
var govde := Node3D.new()
var kollar: Array[Node3D] = []
var bacaklar: Array[Node3D] = []
var dizler: Array[Node3D] = []
var kumas := StandardMaterial3D.new()
var boyalar := {}
var kure := SphereMesh.new()


func eklem(ana: Node3D, yer: Vector3) -> Node3D:
	var e := Node3D.new()
	e.position = yer
	ana.add_child(e)
	return e


func parca(ana: Node3D, yer: Vector3, boy: Vector3, renk: Color) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = kure
	p.scale = boy
	p.position = yer
	if renk == Color.TRANSPARENT:
		p.material_override = kumas
	else:
		if not boyalar.has(renk):
			var m := StandardMaterial3D.new()
			m.albedo_color = renk
			m.roughness = 0.82
			boyalar[renk] = m
		p.material_override = boyalar[renk]
	ana.add_child(p)
	return p


func _ready() -> void:
	kure.radius = 0.5
	kure.height = 1.0
	kure.radial_segments = 20
	kure.rings = 10
	add_child(govde)
	govde.position.y = 0.46
	parca(govde, Vector3(0, 0.16, 0), Vector3(0.47, 0.52, 0.35), Color.TRANSPARENT)
	parca(govde, Vector3(0, 0.34, 0.02), Vector3(0.46, 0.13, 0.4), KETEN)
	# Deri sırt çantası, öndeki kapak, toka ve omuz askıları.
	parca(govde, Vector3(0, 0.14, -0.18), Vector3(0.41, 0.42, 0.23), DERI)
	parca(govde, Vector3(0, 0.21, -0.25), Vector3(0.38, 0.22, 0.12), Color("bc6932"))
	parca(govde, Vector3(0, 0.13, -0.31), Vector3(0.065, 0.08, 0.035), Cini.ALTIN)
	var bas := eklem(govde, Vector3(0, 0.62, 0.02))
	parca(bas, Vector3.ZERO, Vector3(0.61, 0.58, 0.56), TEN)
	parca(bas, Vector3(0, 0.05, -0.09), Vector3(0.68, 0.61, 0.54), SAC)
	parca(bas, Vector3(0, -0.08, 0.272), Vector3(0.072, 0.062, 0.045), Color("c67854"))
	parca(bas, Vector3(0, -0.148, 0.235), Vector3(0.09, 0.025, 0.028), DERI)
	for yon in [-1.0, 1.0]:
		parca(bas, Vector3(0.117 * yon, -0.026, 0.254), Vector3(0.064, 0.097, 0.035), SAC)
		parca(bas, Vector3(0.117 * yon + 0.008, -0.005, 0.272), Vector3.ONE * 0.018, Color.WHITE)
		parca(bas, Vector3(0.19 * yon, -0.09, 0.207), Vector3(0.08, 0.04, 0.03), Color("e58565"))
		parca(bas, Vector3(0.298 * yon, -0.05, 0), Vector3(0.1, 0.13, 0.09), TEN)
		parca(bas, Vector3(0.235 * yon, 0.12, 0.134), Vector3(0.2, 0.21, 0.17), SAC)
		parca(govde, Vector3(0.154 * yon, 0.185, 0), Vector3(0.072, 0.36, 0.31), DERI)
		var kol := eklem(govde, Vector3(0.222 * yon, 0.28, 0))
		kol.rotation.z = 0.17 * yon
		kollar.append(kol)
		parca(kol, Vector3(0, -0.12, 0), Vector3(0.164, 0.35, 0.177), Color.TRANSPARENT)
		parca(kol, Vector3(0, -0.298, 0.032), Vector3(0.14, 0.16, 0.142), TEN)
		var bacak := eklem(govde, Vector3(0.111 * yon, 0.0, 0))
		bacaklar.append(bacak)
		parca(bacak, Vector3(0, -0.09, 0), Vector3(0.19, 0.31, 0.2), KOT)
		var diz := eklem(bacak, Vector3(0, -0.19, 0))
		dizler.append(diz)
		parca(diz, Vector3(0, -0.07, 0), Vector3(0.17, 0.27, 0.18), DERI)
		parca(diz, Vector3(0, -0.175, 0.046), Vector3(0.2, 0.18, 0.30), BOT)
	var sapka := eklem(bas, Vector3(0, 0.225, 0))
	# Çizimlerdeki kasketli gezgin: kasket oyuncunun renginde, siperliği önde
	sapka.rotation.x = -0.10
	parca(sapka, Vector3(0, 0.0, -0.03), Vector3(0.75, 0.50, 0.70), Color.TRANSPARENT)
	parca(sapka, Vector3(0, -0.055, 0.31), Vector3(0.50, 0.07, 0.42), Color.TRANSPARENT)
	parca(sapka, Vector3(0, -0.06, -0.02), Vector3(0.765, 0.10, 0.715), KETEN)
	parca(sapka, Vector3(0, 0.25, -0.03), Vector3(0.09, 0.05, 0.09), KETEN)
	parca(sapka, Vector3(0, 0.09, 0.285), Vector3(0.15, 0.13, 0.05), KETEN)


func _process(delta: float) -> void:
	agirlik = move_toward(agirlik, 1.0 if yuruyor else 0.0, delta * 8.0)
	adim = fmod(adim + delta * 15.0 * tempo, TAU)
	var vurus := sin(adim) * agirlik
	govde.position.y = 0.46 + absf(vurus) * 0.045
	govde.rotation.x = 0.12 * agirlik + 0.02 * sin(Time.get_ticks_msec() * 0.003)
	govde.rotation.y = vurus * 0.10
	for i in 2:
		var yon := 1.0 if i == 0 else -1.0
		kollar[i].rotation.x = vurus * yon * 0.72
		bacaklar[i].rotation.x = -vurus * yon * 0.65
		dizler[i].rotation.x = maxf(0, cos(adim) * yon) * agirlik * 0.80
