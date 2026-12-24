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
@export var donus_hizi: float = 9.0  # dönüş yumuşaklığı (büyük = daha çabuk döner)

# Animasyonun "doğal" yürüme hızı (model boyunda, saniyede). Ayak kaymasın diye
# animasyon gerçek hıza göre hızlandırılır / yavaşlatılır.
const ANIM_YURUME_HIZI := 2.4
const GECIS := 0.18                  # idle <-> walk geçişi (saniye), kesik kesik olmasın

# Dışarıdan verilebilen kurallar (harita ve şehir kendine göre verir):
#   zemin(yer: Vector3) -> float      : o noktadaki zeminin yüksekliği
#   yurunur_mu(yer: Vector3) -> bool  : o noktaya basılabilir mi (ev, çeşme yok mu?)
var zemin: Callable
var yurunur_mu: Callable

var hedef_yer: Vector3
var yol: Array = []                  # sırayla gidilecek noktalar
var yuruyor: bool = false
var animasyon: AnimationPlayer


func _ready() -> void:
	hedef_yer = position
	animasyon = $Model.find_child("AnimationPlayer") as AnimationPlayer
	# Yürüme ve durma animasyonları bitince baştan başlasın (döngü)
	for ad in ["idle", "walk"]:
		animasyon.get_animation(ad).loop_mode = Animation.LOOP_LINEAR
	animasyon.play("idle")


func anim(ad: String) -> void:
	if animasyon.current_animation != ad:
		animasyon.play(ad, GECIS)
	if ad == "idle":
		animasyon.speed_scale = 1.0


func yuru(yer: Vector3) -> void:
	yol_izle([yer])


# Birkaç noktadan geçerek yürür (ör. önce meydana, sonra kaleye).
func yol_izle(noktalar: Array) -> void:
	if noktalar.is_empty():
		return
	yol = noktalar.duplicate()
	hedef_yer = yol.pop_front()
	yuruyor = true
	anim("walk")


# Yürürken yeni bir hedef gelirse sıraya ekler (haritada art arda il tıklanınca
# karakter köşeleri kesmeden önce bir ile, sonra ötekine yürür).
func yola_ekle(yer: Vector3) -> void:
	if yuruyor:
		yol.append(yer)
	else:
		yuru(yer)


# Yürümeyi keser (ör. oyuncu klavyeyi kullanmaya başlayınca).
func dur() -> void:
	yol.clear()
	yuruyor = false
	hedef_yer = position
	anim("idle")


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


# Klavye ile (W A S D / oklar) serbest yürüme: yon = gidilecek yön (dünyada)
# Ev, çeşme gibi yerlere girmez: önüne engel çıkınca duvar boyunca KAYAR.
func elle_yuru(yon: Vector3, delta: float) -> void:
	if yuruyor:
		dur()
	yon.y = 0
	if yon.length() < 0.1:
		anim("idle")
		return
	yon = yon.normalized()
	don(yon, delta)
	var adim := yon * hiz * scale.x * delta
	var yeni := position + adim
	if not yurunur_mu.is_valid() or yurunur_mu.call(yeni):
		position = yeni
	elif yurunur_mu.call(position + Vector3(adim.x, 0, 0)):
		position += Vector3(adim.x, 0, 0)        # duvar boyunca kay
	elif yurunur_mu.call(position + Vector3(0, 0, adim.z)):
		position += Vector3(0, 0, adim.z)
	else:
		anim("idle")
		zemine_otur(delta)
		return
	anim("walk")
	animasyon.speed_scale = hiz / ANIM_YURUME_HIZI
	zemine_otur(delta)
	hedef_yer = position


# Yüzünü yavaşça bir yöne çevirir. Model +Z yönüne bakar.
func don(yon: Vector3, delta: float) -> float:
	var aci := atan2(yon.x, yon.z)
	rotation.y = lerp_angle(rotation.y, aci, clampf(donus_hizi * delta, 0, 1))
	return absf(angle_difference(rotation.y, aci))


# Karakter zemine (haritada ilin yüksekliğine) otursun; havada / içinde kalmasın
func zemine_otur(delta: float) -> void:
	if zemin.is_valid():
		position.y = lerpf(position.y, zemin.call(position), clampf(18.0 * delta, 0, 1))


func _process(delta: float) -> void:
	if not yuruyor:
		return
	var fark := hedef_yer - position
	var duz := Vector3(fark.x, 0, fark.z)          # yalnız yatay
	var hiz_carpani := 1.0
	if duz.length() > 0.001:
		# Arkasındaki bir yere giderken önce döner, sonra hızlanır: yan yan kaymaz
		var aci_farki := don(duz, delta)
		hiz_carpani = clampf(cos(aci_farki), 0.15, 1.0)
	var adim := hiz * scale.x * delta * hiz_carpani
	animasyon.speed_scale = maxf(hiz * hiz_carpani / ANIM_YURUME_HIZI, 0.4)
	if duz.length() <= adim:
		position = Vector3(hedef_yer.x, position.y, hedef_yer.z)
		if not yol.is_empty():       # sıradaki noktaya devam
			hedef_yer = yol.pop_front()
			return
		yuruyor = false
		if not zemin.is_valid():
			position.y = hedef_yer.y
		anim("idle")
		yurume_bitti.emit()
	else:
		position += duz.normalized() * adim
		if not zemin.is_valid():   # zemin bilgisi yoksa yükseklik de hedefe doğru gider
			position.y = move_toward(position.y, hedef_yer.y, absf(fark.y) * adim / maxf(duz.length(), 0.001))
	zemine_otur(delta)
