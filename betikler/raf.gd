# =====================================================================
# raf.gd  -  DOLAPTAKİ TEK BİR RAF (bir il)  [3B, şeffaf PNG destekli]
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Rafın arkasında ilin arka plansız (şeffaf PNG) yemek görseli durur.
# Toplanan her ürün rafa kendi 3B ŞEKLİYLE konur (urun.gd).
# Fare rafın üstüne gelince (ya da rafa dokununca) bilgi kutusu açılır.
# =====================================================================
extends Node3D

signal uzerine_gelindi(plaka: int)
signal uzerinden_cikildi(plaka: int)

const KAVANOZ_ARALIGI := 0.09
const KISA_ADLAR := {
	"Afyonkarahisar": "Afyon",
}

var plaka: int = 0


func _ready() -> void:
	$FareAlani.mouse_entered.connect(func(): uzerine_gelindi.emit(plaka))
	$FareAlani.mouse_exited.connect(func(): uzerinden_cikildi.emit(plaka))
	$Arka.material_override = $Arka.mesh.material.duplicate()


func goster(yeni_plaka: int, oyuncu: Dictionary) -> void:
	plaka = yeni_plaka
	var il: Dictionary = Veri.oyun_illeri[plaka]
	var toplanan: Array = oyuncu["dolap"].get(plaka, [])
	var pisti: bool = plaka in oyuncu["yemekler"]
	var hazir: bool = Oyun.yemek_hazir_mi(oyuncu, plaka)
	var kisa_ad: String = KISA_ADLAR.get(il["il"], il["il"])

	# 1) Rafın başlığı ve durum rengi (gölgesiz temiz zemin)
	$Yazi.text = "%s %d/%d" % [kisa_ad, toplanan.size(), il["malzemeler"].size()]
	var renk := Color(0.95, 0.90, 0.80)      # eksik malzeme: sıcak krem
	if pisti:
		renk = Color(0.68, 0.90, 0.62)       # yemek pişti: taze yeşil
		$Yazi.text = "%s ✔" % kisa_ad
	elif hazir:
		renk = Color(1.0, 0.82, 0.30)        # pişirmeye hazır: altın sarısı
	$Arka.material_override.albedo_color = renk

	# 2) Arkadaki şeffaf PNG yemek görseli: her durumda net ve belirgin
	$Resim.texture = Veri.gorsel_yukle(il["gorsel"])
	if $Resim.texture:
		var en_uzun := float(maxi($Resim.texture.get_width(), $Resim.texture.get_height()))
		$Resim.pixel_size = 0.29 / maxf(en_uzun, 1.0)
	var saydamlik := 1.0 if pisti else (0.92 if hazir else 0.65)
	$Resim.modulate = Color(1, 1, 1, saydamlik)

	# 3) Toplanan 3B ürünler
	for eski in $Kavanozlar.get_children():
		eski.queue_free()
	for i in toplanan.size():
		var urun := Urun.yap(toplanan[i])
		urun.scale = Vector3.ONE * 0.38
		urun.position = Vector3(i * KAVANOZ_ARALIGI, 0, 0)
		$Kavanozlar.add_child(urun)
