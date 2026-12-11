# =====================================================================
# karakter.gd  -  YÜRÜYEN OYUNCU KARAKTERİ
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Gövde ve yürüyüş animasyonu gezgin.gd içinde oluşturulur.
# Kullanım:
#   karakter.yuru(yer)     -> karakter o yere yürür, varınca "yurume_bitti" sinyali gelir
#   karakter.yol_izle([a, b]) -> önce a'ya, sonra b'ye yürür
#   karakter.renk_ver(c)   -> ayağının altındaki halkanın rengi (oyuncu rengi)
#   karakter.numara_ver(n) -> başının üstündeki oyuncu numarası
# Haritada piyon.gd, şehirde bu karakter kullanılır.
# =====================================================================
extends Node3D

signal yurume_bitti

@export var hiz: float = 3.0         # saniyede kaç "boy" yürür (boyuna göre ölçeklenir)

var hedef_yer: Vector3
var yol: Array = []                  # sırayla gidilecek noktalar (şehirde yollar için)
var yuruyor: bool = false
var elle_yuruyor := false


func _ready() -> void:
	hedef_yer = position


func yuru(yer: Vector3) -> void:
	yol.clear()
	hedef_yer = yer
	if not yuruyor:
		yuruyor = true
		$Model.yuruyor = true
		elle_yuruyor = false


# Birkaç noktadan geçerek yürür (ör. önce meydana, sonra kaleye).
func yol_izle(noktalar: Array) -> void:
	if noktalar.is_empty():
		return
	yol = noktalar.duplicate()
	hedef_yer = yol.pop_front()
	if not yuruyor:
		yuruyor = true
		$Model.yuruyor = true
		elle_yuruyor = false


# Yürümeden hemen bir yere koyar (oyun başında).
func isinla(yer: Vector3) -> void:
	position = yer
	hedef_yer = yer


func renk_ver(renk: Color) -> void:
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	$Halka.material_override = malzeme
	$Model.kumas.albedo_color = renk


func numara_ver(numara: int) -> void:
	$Numara.text = str(numara)
	$Numara.visible = true


# Klavye ile (W A S D / oklar) serbest yürüme: yon = gidilecek yön
func elle_yuru(yon: Vector3, delta: float) -> void:
	yol.clear()
	yuruyor = false
	elle_yuruyor = yon.length() >= 0.1
	$Model.yuruyor = elle_yuruyor
	if not elle_yuruyor:
		return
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
		$Model.yuruyor = false
		yurume_bitti.emit()
	else:
		position += fark.normalized() * adim
