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
@export var donus_hizi: float = 9.0  # dönüş yumuşaklığı (büyük = daha çabuk döner)

# Adım temposunun "doğal" sayıldığı hız. Ayak kaymasın diye gezgin.gd'deki
# adımlar gerçek hıza göre hızlandırılır / yavaşlatılır.
const ANIM_YURUME_HIZI := 5.0

# Dışarıdan verilebilen kurallar (harita ve şehir kendine göre verir):
#   zemin(yer: Vector3) -> float      : o noktadaki zeminin yüksekliği
#   yurunur_mu(yer: Vector3) -> bool  : o noktaya basılabilir mi (ev, çeşme yok mu?)
var zemin: Callable
var yurunur_mu: Callable

var hedef_yer: Vector3
var yol: Array = []                  # sırayla gidilecek noktalar
var yuruyor: bool = false
var elle_yuruyor := false
var kosuyor := false                 # aynı durağa ikinci kez basılınca koşar


func _ready() -> void:
	hedef_yer = position


func adimla(acik: bool, tempo := 1.0) -> void:
	$Model.yuruyor = acik
	$Model.tempo = tempo


func yuru(yer: Vector3) -> void:
	yol_izle([yer])


# Birkaç noktadan geçerek yürür (ör. önce meydana, sonra kaleye).
func yol_izle(noktalar: Array) -> void:
	if noktalar.is_empty():
		return
	kosuyor = false
	yol = noktalar.duplicate()
	hedef_yer = yol.pop_front()
	yuruyor = true
	adimla(true)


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
	adimla(false)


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


# Klavye ile (W A S D / oklar) serbest yürüme: yon = gidilecek yön (dünyada)
# Ev, çeşme gibi yerlere girmez: önüne engel çıkınca duvar boyunca KAYAR.
func elle_yuru(yon: Vector3, delta: float) -> void:
	if yuruyor:
		dur()
	yon.y = 0
	elle_yuruyor = false
	if yon.length() < 0.1:
		adimla(false)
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
		adimla(false)
		zemine_otur(delta)
		return
	adimla(true, hiz / ANIM_YURUME_HIZI)
	elle_yuruyor = true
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
	var kosma := 2.2 if kosuyor else 1.0
	var hiz_carpani := kosma
	if duz.length() > 0.001:
		# Arkasındaki bir yere giderken önce döner, sonra hızlanır: yan yan kaymaz
		var aci_farki := don(duz, delta)
		hiz_carpani = clampf(cos(aci_farki), 0.15, 1.0) * kosma
	var adim := hiz * scale.x * delta * hiz_carpani
	adimla(true, maxf(hiz * hiz_carpani / ANIM_YURUME_HIZI, 0.4))
	if duz.length() <= adim:
		position = Vector3(hedef_yer.x, position.y, hedef_yer.z)
		if not yol.is_empty():       # sıradaki noktaya devam
			hedef_yer = yol.pop_front()
			return
		yuruyor = false
		kosuyor = false
		if not zemin.is_valid():
			position.y = hedef_yer.y
		adimla(false)
		yurume_bitti.emit()
	else:
		position += duz.normalized() * adim
		if not zemin.is_valid():   # zemin bilgisi yoksa yükseklik de hedefe doğru gider
			position.y = move_toward(position.y, hedef_yer.y, absf(fark.y) * adim / maxf(duz.length(), 0.001))
	zemine_otur(delta)
