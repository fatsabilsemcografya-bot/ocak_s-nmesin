# =====================================================================
# karakter.gd  -  YÜRÜYEN OYUNCU KARAKTERİ
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Model: Kenney "Starter Kit 3D Platformer" karakteri (CC0).
# Modelin içinde hazır animasyonlar var: "idle" (dur), "walk" (yürü), "jump".
# Kullanım:
#   karakter.yuru(yer)     -> karakter o yere yürür, varınca "yurume_bitti" sinyali gelir
#   karakter.yol_izle([a, b]) -> önce a'ya, sonra b'ye yürür
#   karakter.renk_ver(c)   -> ayağının altındaki halkanın rengi (oyuncu rengi)
#   karakter.numara_ver(n) -> başının üstündeki oyuncu numarası
# Harita da şehir de bu aynı karakteri kullanır; yalnızca boyu (scale) farklıdır.
# =====================================================================
extends Node3D

signal yurume_bitti

@export var hiz: float = 3.0         # saniyede kaç "boy" yürür (boyuna göre ölçeklenir)

var hedef_yer: Vector3
var yol: Array = []                  # sırayla gidilecek noktalar (şehirde yollar için)
var yuruyor: bool = false
var animasyon: AnimationPlayer


func _ready() -> void:
	hedef_yer = position
	animasyon = $Model.find_child("AnimationPlayer") as AnimationPlayer
	# Yürüme ve durma animasyonları bitince baştan başlasın (döngü)
	for ad in ["idle", "walk"]:
		animasyon.get_animation(ad).loop_mode = Animation.LOOP_LINEAR
	animasyon.play("idle")


func yuru(yer: Vector3) -> void:
	yol.clear()
	hedef_yer = yer
	if not yuruyor:
		yuruyor = true
		animasyon.play("walk")


# Birkaç noktadan geçerek yürür (ör. önce meydana, sonra kaleye).
func yol_izle(noktalar: Array) -> void:
	if noktalar.is_empty():
		return
	yol = noktalar.duplicate()
	hedef_yer = yol.pop_front()
	if not yuruyor:
		yuruyor = true
		animasyon.play("walk")


# Yürümeden hemen bir yere koyar (oyun başında).
func isinla(yer: Vector3) -> void:
	position = yer
	hedef_yer = yer


func renk_ver(renk: Color) -> void:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	$Halka.material_override = malzeme


# Şehirdeki yardımcı karakterlerin kıyafeti:
#   "rehber": yeşil yelek + kasket (miras alanlarını anlatır)
#   "asci"  : beyaz aşçı şapkası + önlük (lokantada yemeği tanıtır)
func kiyafet(tur: String) -> void:
	$Halka.visible = false
	var parcalar: Array = []
	if tur == "asci":
		parcalar = [[CylinderMesh, Vector3(0.2, 0.32, 0.2), Vector3(0, 1.28, 0), Color(1, 1, 1)],
			[SphereMesh, Vector3(0.28, 0.16, 0.28), Vector3(0, 1.44, 0), Color(1, 1, 1)],
			[BoxMesh, Vector3(0.36, 0.42, 0.04), Vector3(0, 0.5, 0.2), Color(0.98, 0.98, 0.98)]]
	else:
		parcalar = [[CylinderMesh, Vector3(0.24, 0.1, 0.24), Vector3(0, 1.2, 0), Color(0.15, 0.45, 0.25)],
			[BoxMesh, Vector3(0.3, 0.05, 0.16), Vector3(0, 1.17, 0.14), Color(0.15, 0.45, 0.25)],
			[BoxMesh, Vector3(0.44, 0.34, 0.36), Vector3(0, 0.62, 0), Color(0.2, 0.6, 0.3)]]
	for p in parcalar:
		var m := MeshInstance3D.new()
		m.mesh = p[0].new()
		if m.mesh is CylinderMesh:
			m.mesh.top_radius = 0.5
			m.mesh.bottom_radius = 0.5
			m.mesh.height = 1.0
		elif m.mesh is SphereMesh:
			m.mesh.radius = 0.5
			m.mesh.height = 1.0
		m.scale = p[1]
		m.position = p[2]
		var mt := StandardMaterial3D.new()
		mt.albedo_color = p[3]
		m.material_override = mt
		add_child(m)


func numara_ver(numara: int) -> void:
	$Numara.text = str(numara)
	$Numara.visible = true


# Klavye ile (W A S D / oklar) serbest yürüme: yon = gidilecek yön
func elle_yuru(yon: Vector3, delta: float) -> void:
	yol.clear()
	yuruyor = false
	if yon.length() < 0.1:
		if animasyon.current_animation != "idle":
			animasyon.play("idle")
		return
	if animasyon.current_animation != "walk":
		animasyon.play("walk")
	rotation.y = lerp_angle(rotation.y, atan2(yon.x, yon.z), clampf(10.0 * delta, 0, 1))
	position += yon.normalized() * hiz * scale.x * delta
	hedef_yer = position


func _process(delta: float) -> void:
	if not yuruyor:
		return
	var fark := hedef_yer - position
	var duz := Vector3(fark.x, 0, fark.z)          # yalnız yatay yön (dönmek için)
	if duz.length() > 0.001:
		var aci := atan2(duz.x, duz.z)               # model +Z yönüne bakar
		rotation.y = lerp_angle(rotation.y, aci, clampf(10.0 * delta, 0, 1))
	var adim := hiz * scale.x * delta
	if fark.length() <= adim:
		position = hedef_yer
		if not yol.is_empty():       # sıradaki noktaya devam
			hedef_yer = yol.pop_front()
			return
		yuruyor = false
		animasyon.play("idle")
		yurume_bitti.emit()
	else:
		position += fark.normalized() * adim
