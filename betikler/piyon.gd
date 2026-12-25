# =====================================================================
# piyon.gd  -  MONOPOLY TARZI 3B KUTU OYUNU PİYONU (HARİTA TAHTASI İÇİN)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Harita ekranında her oyuncuyu parlak lake/metalik bir kutu oyunu piyonu
# temsil eder. Komşu bir ile tıklandığında piyon düz kaymak yerine gerçek
# bir masaüstü kutu oyunu piyonu gibi PARABOLİK ZIPLAMA HAREKETİYLE
# (yay çizerek) yeni il hanesine konar ve "yurume_bitti" sinyali gönderir.
# =====================================================================
class_name Piyon
extends Node3D

signal yurume_bitti

const YAZI_TIPI := preload("res://yazitipi/kalin.tres")
const ALTIN := Color(0.92, 0.74, 0.26)

var oyuncu_no: int = 1
var ana_renk: Color = Color(0.9, 0.15, 0.1)
var yuruyor: bool = false
var aktif_mi: bool = false

var govde_koku: Node3D
var aktif_halka: MeshInstance3D
var rozet_etiketi: Label3D
var yazi_olcegi := 1.0      # harita yakınlaşınca "P1" yazısı aynı boyda kalsın
var zaman_sayaci: float = 0.0
var hareket_tween: Tween = null


func _ready() -> void:
	kur()


func kur() -> void:
	if govde_koku != null:
		return
	govde_koku = Node3D.new()
	govde_koku.name = "GovdeKoku"
	add_child(govde_koku)

	var lake := StandardMaterial3D.new()
	lake.albedo_color = ana_renk
	lake.metallic = 0.22
	lake.roughness = 0.22

	var pirinc := StandardMaterial3D.new()
	pirinc.albedo_color = ALTIN
	pirinc.metallic = 0.72
	pirinc.roughness = 0.24

	# 1) Geniş ağır kutu oyunu tabanı
	parca_ekle(govde_koku, silindir(0.095, 0.082, 0.032), lake, Vector3(0, 0.016, 0))
	parca_ekle(govde_koku, silindir(0.084, 0.076, 0.014), pirinc, Vector3(0, 0.038, 0))

	# 2) Boğumlu klasik piyon gövdesi
	parca_ekle(govde_koku, silindir(0.072, 0.036, 0.145), lake, Vector3(0, 0.115, 0))
	parca_ekle(govde_koku, silindir(0.048, 0.048, 0.016), pirinc, Vector3(0, 0.192, 0))

	# 3) Küre başlık + üstünde minyatür altın aşçı/ocak tacı
	var kafa := SphereMesh.new()
	kafa.radius = 0.052
	kafa.height = 0.104
	kafa.radial_segments = 24
	kafa.rings = 12
	parca_ekle(govde_koku, kafa, lake, Vector3(0, 0.242, 0))

	var tac := SphereMesh.new()
	tac.radius = 0.020
	tac.height = 0.040
	parca_ekle(govde_koku, tac, pirinc, Vector3(0, 0.302, 0))

	# 4) Sırası gelen oyuncunun altında parlayan altın kutu oyunu halkası
	aktif_halka = MeshInstance3D.new()
	var halka_mesh := CylinderMesh.new()
	halka_mesh.top_radius = 0.145
	halka_mesh.bottom_radius = 0.145
	halka_mesh.height = 0.008
	halka_mesh.radial_segments = 28
	aktif_halka.mesh = halka_mesh
	var halka_mat := StandardMaterial3D.new()
	halka_mat.albedo_color = Color(1.0, 0.85, 0.25, 0.88)
	halka_mat.emission_enabled = true
	halka_mat.emission = Color(1.0, 0.78, 0.18)
	halka_mat.emission_energy_multiplier = 1.15
	halka_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aktif_halka.material_override = halka_mat
	aktif_halka.position = Vector3(0, 0.005, 0)
	aktif_halka.visible = aktif_mi
	add_child(aktif_halka)

	# 5) Baş üstü oyuncu numarası rozeti (P1..P4)
	rozet_etiketi = Label3D.new()
	rozet_etiketi.text = "P%d" % oyuncu_no
	rozet_etiketi.font = YAZI_TIPI
	rozet_etiketi.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rozet_etiketi.fixed_size = true
	rozet_etiketi.no_depth_test = true
	rozet_etiketi.pixel_size = 0.00034
	rozet_etiketi.font_size = 54
	rozet_etiketi.outline_size = 18
	rozet_etiketi.modulate = Color(1, 0.98, 0.92)
	rozet_etiketi.outline_modulate = ana_renk.darkened(0.45)
	rozet_etiketi.position = Vector3(0, 0.40, 0)
	add_child(rozet_etiketi)


static func silindir(r_alt: float, r_ust: float, boy: float) -> CylinderMesh:
	var s := CylinderMesh.new()
	s.bottom_radius = r_alt
	s.top_radius = r_ust
	s.height = boy
	s.radial_segments = 24
	return s


static func parca_ekle(ebeveyn: Node3D, sekil: Mesh, malz: Material, yer: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = sekil
	m.material_override = malz
	m.position = yer
	ebeveyn.add_child(m)
	return m


func renk_ver(renk: Color) -> void:
	ana_renk = renk
	if govde_koku != null:
		govde_koku.queue_free()
		govde_koku = null
		if aktif_halka:
			aktif_halka.queue_free()
		if rozet_etiketi:
			rozet_etiketi.queue_free()
		kur()


func numara_ver(no: int) -> void:
	oyuncu_no = no
	if rozet_etiketi:
		rozet_etiketi.text = "P%d" % no


func aktif_yap(durum: bool) -> void:
	aktif_mi = durum
	if aktif_halka:
		aktif_halka.visible = durum
	if rozet_etiketi:
		rozet_etiketi.pixel_size = (0.00040 if durum else 0.00031) * yazi_olcegi


func isinla(yer: Vector3) -> void:
	if hareket_tween and hareket_tween.is_running():
		hareket_tween.kill()
	yuruyor = false
	position = yer
	if govde_koku:
		govde_koku.position = Vector3.ZERO
		govde_koku.rotation = Vector3.ZERO
		govde_koku.scale = Vector3.ONE


# Monopoly / masaüstü kutu oyunu tarzı parabolik zıplayarak ilerleme
func yuru(hedef_yer: Vector3) -> void:
	if hareket_tween and hareket_tween.is_running():
		hareket_tween.kill()
	var baslangic := position
	var mesafe := baslangic.distance_to(hedef_yer)
	if mesafe < 0.01:
		position = hedef_yer
		yuruyor = false
		yurume_bitti.emit()
		return

	yuruyor = true
	Ses.cal("zipla", randf_range(0.95, 1.08))
	var sure := clampf(0.28 + mesafe * 0.14, 0.30, 0.52)
	var sicrama_boyu := clampf(0.24 + mesafe * 0.18, 0.24, 0.50)
	var yon := (hedef_yer - baslangic)
	var yatay := Vector3(yon.x, 0, yon.z)
	if yatay.length() > 0.001 and govde_koku:
		govde_koku.rotation.y = atan2(yatay.x, yatay.z)

	hareket_tween = create_tween()
	hareket_tween.tween_method(func(t: float):
		var yatay_yer := baslangic.lerp(hedef_yer, t)
		var yay := sin(t * PI) * sicrama_boyu
		position = yatay_yer + Vector3(0, yay, 0)
		if govde_koku:
			govde_koku.rotation.x = sin(t * PI * 2.0) * 0.18
	, 0.0, 1.0, sure).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# İnişte hafif esneme (taşın tahtaya oturma hissi)
	if govde_koku:
		hareket_tween.tween_property(govde_koku, "scale", Vector3(1.14, 0.86, 1.14), 0.06)
		hareket_tween.tween_property(govde_koku, "scale", Vector3.ONE, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	hareket_tween.tween_callback(func():
		position = hedef_yer
		if govde_koku:
			govde_koku.rotation.x = 0.0
			govde_koku.scale = Vector3.ONE
		yuruyor = false
		yurume_bitti.emit()
	)


func _process(delta: float) -> void:
	if aktif_mi and aktif_halka:
		zaman_sayaci += delta * 4.2
		var nabiz := 1.0 + 0.13 * sin(zaman_sayaci)
		aktif_halka.scale = Vector3(nabiz, 1.0, nabiz)
