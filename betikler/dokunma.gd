# =====================================================================
# dokunma.gd  -  DOKUNMATİK EKRAN DESTEĞİ (akıllı tahta, tablet, telefon)
# YZ beyanı: Bu dosya yapay zekâ desteğiyle hazırlandı.
#
# Dokunmatik ekran varsa ya da ekrana ilk kez parmakla dokunulunca "acik" olur:
#   - Bütün düğmeler parmakla basılacak kadar yükselir (EN_AZ_DUGME).
#   - Haritada iki parmakla yakınlaştırma ipucu yazılır.
# Fareyle oynarken hiçbir şey değişmez.
# =====================================================================
extends Node

signal acildi

const EN_AZ_DUGME := 54.0        # düğmenin en az yüksekliği (oyun ekranı 720 birim yüksek)
const PARMAK_YARICAPI := 25.0    # parmak ucunun yarıçapı (96 dpi ekranda piksel, yaklaşık 6,5 mm)

var acik: bool = false
var son_dokunma_ms: int = 0
var basili: bool = false
var parmakla: bool = false       # son hareket parmakla mı yapıldı? (fare oynayınca false olur)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_dugum_eklendi)
	if DisplayServer.is_touchscreen_available():
		ac()


func _input(olay: InputEvent) -> void:
	if olay is InputEventScreenTouch or olay is InputEventScreenDrag:
		parmakla = true
		son_dokunma_ms = Time.get_ticks_msec()
		basili = olay is InputEventScreenDrag or olay.pressed
		ac()
	elif olay is InputEventMouseMotion and olay.device != InputEvent.DEVICE_ID_EMULATION \
			and parmakla and (basili or Time.get_ticks_msec() - son_dokunma_ms < 700):
		# Tarayıcı, parmak kayarken bir de "gerçek" fare hareketi gönderir; ikinci kez sayılmasın
		get_viewport().set_input_as_handled()
	elif olay is InputEventMouse and olay.device != InputEvent.DEVICE_ID_EMULATION:
		parmakla = false


func ac() -> void:
	if acik:
		return
	acik = true
	for d in get_tree().root.find_children("*", "Button", true, false):
		buyut(d)
	acildi.emit()


func _on_dugum_eklendi(d: Node) -> void:
	if acik and d is Button:
		# Düğmenin kendi boyutu eklendikten sonra yazılabiliyor; kare sonunda bak
		buyut.call_deferred(d)


func buyut(d) -> void:
	# "boyu_sabit": yeri dar olan düğmeler (test ekranı) büyütülmez
	if is_instance_valid(d) and not d.has_meta("boyu_sabit") and d.custom_minimum_size.y < EN_AZ_DUGME:
		d.custom_minimum_size.y = EN_AZ_DUGME


# Parmak ucu oyun ekranında kaç birim? Telefonda büyük, tahtada küçük çıkar.
func parmak_birimi() -> float:
	var ekran_orani := maxf(get_viewport().get_screen_transform().get_scale().x, 0.01)
	var dpi := maxf(DisplayServer.screen_get_dpi(), 96.0)
	return clampf(PARMAK_YARICAPI * dpi / 96.0 / ekran_orani, 14.0, 60.0)
