# =====================================================================
# sehir.gd  -  HEDEF ŞEHİR (3B, her şehir kendi coğrafyasında)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
# =====================================================================
extends Node3D

const KARAKTER_SAHNESI := preload("res://sahneler/karakter.tscn")
const CIMEN := preload("res://dokular/leafy_grass.jpg")
const ARNAVUT := preload("res://dokular/cobblestone_floor_01.jpg")
const CERCEVE_SHADER := preload("res://veri/cerceve_ui.gdshader")

const MEYDAN := Vector3(0, 0, 0)
const GIRIS := Vector3(0, 0, 40)
const LOKANTA_ONU := Vector3(1.6, 0, 16)
const BATI_ALAN_ONU := Vector3(-20, 0, 0)
const DOGU_ALAN_ONU := Vector3(20, 0, 0)

const RENK_KULTUREL := Color(0.60, 0.15, 0.30)
const RENK_DOGAL := Color(0.15, 0.50, 0.25)
const RENK_LOKANTA := Color(0.80, 0.20, 0.10)

var il: Dictionary
var profil: Dictionary
var karakter: Node3D
var alanlar: Array = []
var duraklar: Dictionary = {}
var bulundugu_durak: String = ""
var secilen_alan: Dictionary = {}
var secilen_sira: int = 0
var soru: Dictionary = {}
var kamera_bakisi := Vector3.ZERO
var kamera_yonu: float = PI      # v0.9.1: kamera karakteri arkasından izler; PI = kuzeye
var rng := RandomNumberGenerator.new()
var galeri_dosyalari: Array = []
var galeri_no: int = 0
var galeri_sayaci: float = 0.0
var panel_modu: String = ""
var portreler: Dictionary = {}
var tezgah_urunleri: Dictionary = {}
var galeri_materyali: ShaderMaterial
var lokanta_cerceve_stili: StyleBoxFlat
var konusma_tween: Tween = null

@onready var kamera: Camera3D = %Kamera
@onready var dunya: Node3D = %Dunya


func _ready() -> void:
	il = Veri.oyun_illeri[Oyun.hedef]
	profil = Veri.sehir_profilleri.get(Oyun.hedef, {"zemin": "cimen", "ufuk": "tepe", "agac": "cinar", "ev": "osmanli", "hava": "parlak", "ozel": ""})
	alanlar = Veri.ilin_alanlari(Oyun.hedef)
	rng.seed = Oyun.hedef * 1000 + 7
	seed(Oyun.hedef)
	havayi_kur()
	zemini_kur()
	ufku_kur()
	yollari_kur()
	evleri_kur()
	lokantayi_kur()
	alanlari_kur()
	tabelalari_kur()
	tarlalari_ve_agaclari_kur()
	portreleri_kur()

	karakter = KARAKTER_SAHNESI.instantiate()
	add_child(karakter)
	karakter.scale = Vector3.ONE * 1.3   # v0.9.1: sokakta daha rahat görünsün
	karakter.hiz = 5.0                    # v0.8 hızlı yürüyüş korunur (1.3 x 5 ≈ 6,5 m/sn)
	karakter.yurunur_mu = yurunur_mu      # v0.9.1: klavyeyle evlerin / çeşmenin içine girilmesin
	yol_agini_kur()
	var o_renk: Color = Oyun.OYUNCU_RENKLERI[Oyun.sira % 4]
	karakter.renk_ver(o_renk)
	oyuncu_yelegi_giydir(karakter, o_renk)
	karakter.isinla(GIRIS + Vector3(0, 0, 5))
	karakter.yuru(GIRIS - Vector3(0, 0, 3))
	kamera.global_position = GIRIS + Vector3(-2, 4.5, 14)
	kamera_bakisi = GIRIS + Vector3(2, 2.5, 0)

	%DevamDugmesi.pressed.connect(_on_devam)
	%GeriDugme.pressed.connect(galeri_kaydir.bind(-1))
	%IleriDugme.pressed.connect(galeri_kaydir.bind(1))
	%Balon.gui_input.connect(_on_balon_tiklandi)

	galeri_materyali = ShaderMaterial.new()
	galeri_materyali.shader = CERCEVE_SHADER
	lokanta_cerceve_stili = (%Galeri.get_theme_stylebox("panel") as StyleBoxFlat).duplicate()
	%Resim.resized.connect(func():
		if %Resim.material == galeri_materyali:
			galeri_materyali.set_shader_parameter("kutu_oran", %Resim.size.x / maxf(%Resim.size.y, 1.0))
	)

	%MutfagaDonDugmesi.pressed.connect(mutfaga_don)
	%MutfagaDonDugmesi.text = "🏠 Mutfağa Dön ve Pişir"
	Ses.ortam("")
	%LokantayaGit.pressed.connect(duraga_git.bind("lokanta"))
	%BatiyaGit.pressed.connect(duraga_git.bind("bati"))
	%DoguyaGit.pressed.connect(duraga_git.bind("dogu"))
	dugme_rengi(%LokantayaGit, RENK_LOKANTA)
	dugme_rengi(%BatiyaGit, tur_rengi(alanlar[0]))
	dugme_rengi(%DoguyaGit, tur_rengi(alanlar[1]) if alanlar.size() > 1 else RENK_DOGAL)
	dugme_rengi(%MutfagaDonDugmesi, Color(0.85, 0.50, 0.10))
	%LokantayaGit.text = "1. Lokanta: " + il["yemek"]
	%DoguyaGit.visible = alanlar.size() > 1
	%SagPanel.visible = false
	%MutfagaDonDugmesi.visible = false
	dugmeleri_guncelle()
	%Mesaj.text = "%s hoş geldiniz! %s ÖNCE LOKANTAYA uğrayın: aşçı size hangi ürünleri arayacağınızı anlatacak.  (Kısayollar: cevaplar için 1-2-3-4, devam için Enter)" % [Veri.ekli(il["il"], "e"), profil.get("aciklama", "")]
	ust_bilgiyi_yaz()


# Oyuncunun kendi rengi karakterin gövdesinde de belirgin görünsün
func oyuncu_yelegi_giydir(k: Node3D, renk: Color) -> void:
	var yelek := MeshInstance3D.new()
	var kutu := BoxMesh.new()
	kutu.size = Vector3(0.43, 0.30, 0.35)
	yelek.mesh = kutu
	yelek.position = Vector3(0, 0.62, 0)
	var mt := StandardMaterial3D.new()
	mt.albedo_color = renk
	mt.roughness = 0.45
	yelek.material_override = mt
	k.add_child(yelek)


func _on_balon_tiklandi(olay: InputEvent) -> void:
	if olay is InputEventMouseButton and olay.pressed:
		if konusma_tween and konusma_tween.is_running():
			konusma_tween.kill()
		%RehberYazi.visible_ratio = 1.0


func tur_rengi(alan: Dictionary) -> Color:
	return RENK_KULTUREL if alan.get("tur", "").begins_with("Kültürel") else RENK_DOGAL


func dugme_rengi(d: Button, renk: Color) -> void:
	for durum in ["normal", "hover", "pressed", "disabled"]:
		var s: StyleBoxFlat = d.get_theme_stylebox(durum).duplicate()
		s.bg_color = renk.lightened(0.15) if durum == "hover" else (renk.darkened(0.2) if durum == "pressed" else renk)
		if durum == "disabled":
			s.bg_color = renk.lerp(Color(0.5, 0.5, 0.5), 0.65)
		s.border_color = renk.darkened(0.45)
		d.add_theme_stylebox_override(durum, s)


# ---------------------------------------------------------------------
# ŞEHRİ KUR (coğrafyaya göre)
# ---------------------------------------------------------------------
func profilde(sutun: String, deger: String) -> bool:
	return deger in String(profil.get(sutun, "")).split("+")


func havayi_kur() -> void:
	var h: Array = Doga.hava(profil["hava"])
	var gok: ProceduralSkyMaterial = %Ortam.environment.sky.sky_material
	gok.sky_top_color = h[0]
	gok.sky_horizon_color = h[1]
	gok.ground_horizon_color = h[1]
	%Ortam.environment.fog_light_color = h[1]
	%Ortam.environment.fog_density = h[3]
	%Gunes.light_energy = h[2]
	if profil["hava"] == "sicak":
		%Gunes.light_color = Color(1.0, 0.95, 0.85)
	elif profil["hava"] in ["soguk", "nemli"]:
		%Gunes.light_color = Color(0.92, 0.96, 1.0)


func zemini_kur() -> void:
	var z := MeshInstance3D.new()
	var m := PlaneMesh.new()
	m.size = Vector2(400, 400)
	z.mesh = m
	var mt := StandardMaterial3D.new()
	if profil["zemin"] == "kar":
		mt.albedo_color = Color(0.95, 0.97, 1.0)
		mt.roughness = 0.6
	else:
		mt.albedo_texture = CIMEN
		mt.albedo_color = Doga.zemin_rengi(profil["zemin"])
		mt.uv1_scale = Vector3(80, 80, 1)
		mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	z.material_override = mt
	z.position.y = -0.02
	dunya.add_child(z)
	if profil["zemin"] == "kar":
		for i in 25:
			var yer := Vector3(rng.randf_range(-70, 70), 0, rng.randf_range(-60, 60))
			if absf(yer.x) < 26 and absf(yer.z) < 45:
				continue
			dunya.add_child(Doga.tepe(yer, rng.randf_range(0.6, 1.6), rng.randf_range(0.3, 0.8), Color(0.45, 0.43, 0.42)))


func ufku_kur() -> void:
	var zemin_rengi: Color = Doga.zemin_rengi(profil["zemin"])
	if profilde("ufuk", "deniz"):
		dunya.add_child(Doga.su_yuzeyi(Vector2(600, 260), Vector3(0, 0.03, -175)))
		dunya.add_child(Doga.kum_seridi(Vector2(600, 8), Vector3(0, 0.0, -46)))
		for i in 3:
			var t := Mekan.kutu(Vector3(3, 0.8, 1.2), [Color.WHITE, Color(0.9, 0.3, 0.2), Color(0.2, 0.4, 0.8)][i], Vector3(-30 + i * 28, 0, -70 - i * 12))
			dunya.add_child(t)
	if profilde("ufuk", "gol") or profilde("ozel", "gol"):
		dunya.add_child(Doga.su_yuzeyi(Vector2(220, 260), Vector3(150, 0.03, -60), Color(0.12, 0.5, 0.7)))
		dunya.add_child(Doga.kum_seridi(Vector2(6, 260), Vector3(37, 0.0, -60)))
	if profilde("ozel", "nehir"):
		dunya.add_child(Doga.su_yuzeyi(Vector2(400, 8), Vector3(0, 0.04, -27), Color(0.25, 0.5, 0.55)))
		for x in range(-60, 61, 12):
			dunya.add_child(Doga.agac("kavak", Vector3(x + rng.randf_range(-3, 3), 0, -22), rng.randf_range(0.9, 1.2), rng))
	var karli: bool = profilde("ufuk", "karli_dag") or profil["zemin"] == "kar"
	var dag_rengi := Color(0.45, 0.42, 0.4)
	if profilde("ufuk", "yesil_dag"):
		dag_rengi = Color(0.2, 0.42, 0.22)
	elif profil["zemin"] in ["bozkir", "kurak"]:
		dag_rengi = Color(0.62, 0.5, 0.38) if profil["zemin"] == "bozkir" else Color(0.6, 0.4, 0.3)
	if profilde("ufuk", "yesil_dag") or profilde("ufuk", "karli_dag"):
		for i in 11:
			var aci := PI + PI * (i + 0.5) / 11.0
			var uzak := rng.randf_range(95, 125)
			if profilde("ufuk", "deniz"):
				aci = PI * 0.95 + rng.randf() * 0.25 if i % 2 == 0 else TAU * 0.98 - rng.randf() * 0.25
				uzak = rng.randf_range(70, 100)
			var yer := Vector3(cos(aci) * uzak, 0, sin(aci) * uzak)
			dunya.add_child(Doga.dag(yer, rng.randf_range(22, 34), rng.randf_range(26, 46), dag_rengi, karli, rng))
	if profilde("ufuk", "volkan"):
		dunya.add_child(Doga.dag(Vector3(-45, 0, -150), 70, 85, Color(0.5, 0.42, 0.38), true, rng))
		dunya.add_child(Doga.dag(Vector3(40, 0, -130), 26, 18, Color(0.58, 0.48, 0.38), false, rng))
	if profilde("ufuk", "tepe") or profilde("ufuk", "volkan") or profilde("ufuk", "kaya"):
		var tepe_rengi: Color = zemin_rengi.darkened(0.25) if profil["zemin"] != "kar" else Color(0.9, 0.92, 0.95)
		if profil["zemin"] in ["cimen", "ova"]:
			tepe_rengi = Color(0.35, 0.55, 0.25)
		for i in 9:
			var aci := PI + PI * (i + 0.5) / 9.0
			var uzak := rng.randf_range(80, 110)
			dunya.add_child(Doga.tepe(Vector3(cos(aci) * uzak, -2, sin(aci) * uzak), rng.randf_range(20, 32), rng.randf_range(7, 14), tepe_rengi))
	if profilde("ufuk", "kaya"):
		var kaya := Mekan.kayalik_kale_yap(Color(0.28, 0.26, 0.27))
		kaya.position = Vector3(-6, 0, -62)
		kaya.scale = Vector3.ONE * 1.8
		dunya.add_child(kaya)
	if profilde("ufuk", "duz"):
		for i in 18:
			var x := -110 + i * 13.0
			dunya.add_child(Doga.agac("kavak", Vector3(x, 0, -70 - (i % 3) * 6), rng.randf_range(1.0, 1.4), rng))


func yollari_kur() -> void:
	var tas := Color(0.82, 0.78, 0.72)
	if profil["ev"] == "bazalt":
		tas = Color(0.5, 0.5, 0.52)
	elif profil["ev"] in ["antep", "akdeniz_tas", "kerpic"]:
		tas = Color(0.95, 0.85, 0.7)
	yol(Vector3(0, 0, 22), Vector2(4.4, 46), tas)
	yol(Vector3(0, 0, 0), Vector2(46, 4.4), tas)
	yol(Vector3(5, 0, 16), Vector2(6, 3.4), tas)
	var meydan := MeshInstance3D.new()
	meydan.mesh = CylinderMesh.new()
	meydan.mesh.top_radius = 7
	meydan.mesh.bottom_radius = 7
	meydan.mesh.height = 0.06
	meydan.mesh.radial_segments = 32
	meydan.material_override = yol_malzemesi(tas.lightened(0.05))
	dunya.add_child(meydan)
	dunya.add_child(Mekan.silindir(2.2, 0.7, Color(0.9, 0.88, 0.85), Vector3.ZERO))
	dunya.add_child(Mekan.silindir(1.9, 0.05, Color(0.3, 0.6, 0.85), Vector3(0, 0.7, 0)))
	dunya.add_child(Mekan.silindir(0.35, 1.8, Color(0.9, 0.88, 0.85), Vector3.ZERO))
	dunya.add_child(Mekan.silindir(0.9, 0.25, Color(0.9, 0.88, 0.85), Vector3(0, 1.8, 0)))
	for x in [-1.0, 1.0]:
		for z in [6, 25]:
			dunya.add_child(Mekan.silindir(0.08, 3.2, Color(0.2, 0.2, 0.22), Vector3(x * 2.6, 0, z)))
			dunya.add_child(Mekan.parca(Doga.top(0.25), Color(1, 0.9, 0.6), Vector3(x * 2.6, 3.3, z)))
			var cicek := Mekan.kutu(Vector3(0.8, 0.4, 0.8), Color(0.55, 0.35, 0.2), Vector3(x * 2.7, 0, z + 3))
			dunya.add_child(cicek)
			dunya.add_child(Mekan.parca(Doga.top(0.45), [Color(0.95, 0.2, 0.4), Color(1, 0.75, 0.1), Color(0.6, 0.3, 0.9)][(z / 12) % 3], Vector3(x * 2.7, 0.55, z + 3)))


func yol_malzemesi(renk: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = ARNAVUT
	m.albedo_color = renk
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.35
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func yol(merkez: Vector3, boy: Vector2, renk: Color) -> void:
	var y := MeshInstance3D.new()
	y.mesh = BoxMesh.new()
	y.mesh.size = Vector3(boy.x, 0.06, boy.y)
	y.material_override = yol_malzemesi(renk)
	y.position = merkez + Vector3(0, 0.03, 0)
	dunya.add_child(y)


func ev_koy(yer: Vector3, aci: float, cesit: int, olcek := 1.0) -> Node3D:
	var e := Ev.yap(profil["ev"], cesit, profil["zemin"] == "kar")
	e.position = yer
	e.rotation_degrees.y = aci
	e.scale = Vector3.ONE * olcek
	dunya.add_child(e)
	return e


func evleri_kur() -> void:
	var n := 0
	for z in [10.0, 17.0, 24.0, 31.0]:
		ev_koy(Vector3(-9, 0, z), 90, n)
		n += 1
	for z in [27.0, 34.0]:
		ev_koy(Vector3(9.5, 0, z), -90, n)
		n += 1
	ev_koy(Vector3(9.5, 0, 6), -90, n)
	n += 1
	for x in [-7.5, 7.5]:
		ev_koy(Vector3(x, 0, -9), 0, n)
		n += 1
	for x in [-18.0, -10.0, -3.0, 4.0, 11.0, 18.0]:
		ev_koy(Vector3(x + rng.randf_range(-1, 1), 0, -17), rng.randf_range(-10, 10), n, rng.randf_range(0.9, 1.15))
		n += 1


func lokantayi_kur() -> void:
	var lokanta := ev_koy(Vector3(10.5, 0, 16), -90, 99, 1.45)
	lokanta.name = "Lokanta"
	for i in 6:
		var renk := RENK_LOKANTA if i % 2 == 0 else Color(1, 0.97, 0.9)
		var serit := Mekan.kutu(Vector3(1.6, 0.12, 0.85), renk, Vector3(6.4, 3.2, 12.2 + i * 0.85))
		serit.rotation_degrees.z = -18
		dunya.add_child(serit)
	var tabela := Tabela.lokanta(il["yemek"])
	tabela.position = Vector3(6.0, 4.6, 16)
	tabela.rotation_degrees.y = -90
	tabela.scale = Vector3.ONE * 0.95
	dunya.add_child(tabela)
	dunya.add_child(Mekan.kutu(Vector3(1.0, 0.9, 4.2), Color(0.55, 0.32, 0.15), Vector3(4.2, 0, 16)))
	dunya.add_child(Mekan.kutu(Vector3(1.1, 0.06, 4.3), Color(0.95, 0.92, 0.85), Vector3(4.2, 0.9, 16)))
	var malzemeler: Array = il["malzemeler"]
	for i in malzemeler.size():
		var u := Urun.yap(malzemeler[i])
		u.position = Vector3(4.2, 0.96, 14.5 + i * 1.0)
		u.scale = Vector3.ONE * 1.6
		u.rotation_degrees.y = -60
		dunya.add_child(u)
		tezgah_urunleri[malzemeler[i]] = u
		var ad := Tabela.yazi(malzemeler[i], 0.14, Color.WHITE, Color(0.1, 0.1, 0.1))
		ad.position = Vector3(3.62, 0.62, 14.5 + i * 1.0)
		ad.rotation_degrees.y = -90
		dunya.add_child(ad)
	var asci := KARAKTER_SAHNESI.instantiate()
	dunya.add_child(asci)
	asci.kiyafet("asci")
	asci.isinla(Vector3(4.4, 0, 13.0))
	asci.rotation_degrees.y = -100
	duraklar["lokanta"] = {"yer": LOKANTA_ONU, "alan": {}, "sira": -1}
	tezgahi_guncelle()


func tezgahi_guncelle() -> void:
	var toplanan: Array = Oyun.aktif()["dolap"].get(Oyun.hedef, [])
	for ad in tezgah_urunleri:
		var u: Node3D = tezgah_urunleri[ad]
		if ad in toplanan and not u.has_node("Isik"):
			var isik := OmniLight3D.new()
			isik.name = "Isik"
			isik.light_color = Color(1, 0.85, 0.3)
			isik.light_energy = 2.0
			isik.omni_range = 0.8
			isik.position = Vector3(0, 0.4, 0)
			u.add_child(isik)


func alanlari_kur() -> void:
	var taraflar := [["bati", BATI_ALAN_ONU, -1.0], ["dogu", DOGU_ALAN_ONU, 1.0]]
	for i in mini(alanlar.size(), 2):
		var alan: Dictionary = alanlar[i]
		var taraf: String = taraflar[i][0]
		var onu: Vector3 = taraflar[i][1]
		var yon: float = taraflar[i][2]
		var yapi := Mekan.yap(alan.get("mekan", ""), alan["alan"])
		yapi.position = onu + Vector3(yon * 14, 0, -2)
		yapi.rotation_degrees.y = -90 * yon
		dunya.add_child(yapi)
		var resimler: Array = []
		for dosya in Veri.galeri(Oyun.hedef, i):
			resimler.append(Veri.gorsel_yukle(dosya))
		var pano := Tabela.galeri_panosu(resimler, alan["alan"], tur_rengi(alan))
		pano.position = onu + Vector3(yon * 3.8, 0, 3.4)
		pano.rotation_degrees.y = -50 * yon
		pano.scale = Vector3.ONE * 0.85
		dunya.add_child(pano)
		var rehber := KARAKTER_SAHNESI.instantiate()
		dunya.add_child(rehber)
		rehber.kiyafet("rehber")
		rehber.isinla(onu + Vector3(yon * 0.6, 0, 3.0))
		rehber.rotation_degrees.y = -35 * yon
		var sehpa_yeri := onu + Vector3(yon * 1.2, 0, -3.0)
		dunya.add_child(Mekan.silindir(0.5, 0.8, Color(0.55, 0.32, 0.15), sehpa_yeri))
		var urunler: Array = Veri.alanin_urunleri(Oyun.hedef, i)
		for k in urunler.size():
			var u := Urun.yap(urunler[k])
			u.position = sehpa_yeri + Vector3(-0.2 + k * 0.4, 0.8, 0)
			u.scale = Vector3.ONE * 1.3
			dunya.add_child(u)
		duraklar[taraf] = {"yer": onu, "alan": alan, "sira": i}


func tabelalari_kur() -> void:
	var giris := Tabela.giris(il["il"], Oyun.hedef)
	giris.position = GIRIS + Vector3(4.0, 0, -2)
	giris.rotation_degrees.y = -12
	giris.scale = Vector3.ONE * 1.15
	dunya.add_child(giris)
	var satirlar: Array = [["↑", "Lokanta (sağda)", RENK_LOKANTA]]
	if alanlar.size() > 0:
		satirlar.append(["←", alanlar[0]["alan"], tur_rengi(alanlar[0])])
	if alanlar.size() > 1:
		satirlar.append(["→", alanlar[1]["alan"], tur_rengi(alanlar[1])])
	var yon := Tabela.yon_levhasi(satirlar)
	yon.position = GIRIS + Vector3(-4.0, 0, -6)
	yon.rotation_degrees.y = 12
	dunya.add_child(yon)
	for i in mini(alanlar.size(), 2):
		var s := -1.0 if i == 0 else 1.0
		var t := Tabela.turistik(("← " if s < 0 else "") + alanlar[i]["alan"] + (" →" if s > 0 else ""), alanlar[i]["tur"])
		t.position = Vector3(s * 8.5, 0, 3.0)
		dunya.add_child(t)


func tarlalari_ve_agaclari_kur() -> void:
	var agaclar: PackedStringArray = String(profil.get("agac", "cinar")).split("+")
	var yerler: Array = [Vector3(-7, 0, 44), Vector3(8, 0, 46), Vector3(-15, 0, 20), Vector3(-16, 0, 30), Vector3(15, 0, 40),
		Vector3(-24, 0, -10), Vector3(24, 0, -10), Vector3(-26, 0, 9), Vector3(26, 0, 9), Vector3(-6, 0, -26), Vector3(6, 0, -27),
		Vector3(16, 0, 22), Vector3(-30, 0, 28), Vector3(30, 0, 30)]
	for i in yerler.size():
		dunya.add_child(Doga.agac(agaclar[i % agaclar.size()], yerler[i], rng.randf_range(0.9, 1.3), rng))
	var tarla_turleri: Array = []
	for o in String(profil.get("ozel", "")).split("+"):
		if o in ["gul", "bag", "pamuk", "aycicek", "hashas", "bugday", "karpuz", "findik", "zeytin", "fistik", "cay", "tuz"]:
			tarla_turleri.append(o)
	if tarla_turleri.is_empty():
		tarla_turleri.append(agaclar[0] if agaclar[0] in ["findik", "zeytin", "fistik", "elma", "narenciye", "meyve"] else "bugday")
	var tarla_yerleri := [[Vector3(-30, 0, 44), Vector2(26, 16)], [Vector3(34, 0, 46), Vector2(28, 14)],
		[Vector3(-46, 0, 14), Vector2(18, 22)], [Vector3(48, 0, 22), Vector2(18, 20)]]
	for i in tarla_yerleri.size():
		dunya.add_child(Doga.tarla(tarla_turleri[i % tarla_turleri.size()], tarla_yerleri[i][0], tarla_yerleri[i][1], rng))


# Rehber ve aşçının dengeli ışıklandırılmış ve şapkası kesilmeyen 3B portresi
func portreleri_kur() -> void:
	for tur in ["rehber", "asci"]:
		var vp := SubViewport.new()
		vp.size = Vector2i(256, 256)
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.msaa_3d = Viewport.MSAA_4X
		add_child(vp)
		var k := KARAKTER_SAHNESI.instantiate()
		vp.add_child(k)
		k.kiyafet(tur)
		var kam := Camera3D.new()
		kam.position = Vector3(0.18, 1.12, 1.62)
		kam.fov = 36
		vp.add_child(kam)
		kam.look_at(Vector3(0, 0.98, 0))
		var isik := DirectionalLight3D.new()
		isik.rotation = Vector3(-0.55, 0.45, 0)
		isik.light_energy = 0.62
		isik.light_color = Color(1.0, 0.96, 0.90)
		vp.add_child(isik)
		var ortam := WorldEnvironment.new()
		ortam.environment = Environment.new()
		ortam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		ortam.environment.ambient_light_color = Color(0.94, 0.95, 1.0)
		ortam.environment.ambient_light_energy = 0.42
		vp.add_child(ortam)
		portreler[tur] = vp.get_texture()


# ---------------------------------------------------------------------
# YÜRÜME VE KAMERA
# ---------------------------------------------------------------------
# ---------------------------------------------------------------------
# YÜRÜME: tıklanan yere yollardan git (v0.9.1: çeşmenin içinden geçmez)
# ---------------------------------------------------------------------
# Yürünebilir alan: yollar + meydan, ortadaki çeşme hariç. Dikdörtgenler, karakterin
# MERKEZİNİN gidebileceği yerdir (kenarlardan karakter yarıçapı kadar içeride).
#   [x_en_az, x_en_cok, z_en_az, z_en_cok]
const YURUNUR_YOLLAR := [
	[-1.85, 1.85, -1.0, 45.5],       # giriş yolu (güney-kuzey)
	[-22.6, 22.6, -1.85, 1.85],      # doğu-batı yolu (miras alanlarına)
	[1.0, 3.2, 14.6, 17.4],          # lokanta önü (tezgaha kadar)
]
const MEYDAN_ICI := 6.65             # meydan diski (yarıçap)
const CESME_DISI := 2.6              # çeşmenin çevresine bu kadar yaklaşılamaz
const HALKA := 3.6                   # çeşmenin çevresinden dolaşılan halka

var yol_agi := AStar3D.new()          # meydandaki halka + yolların uçları


func yurunur_mu(yer: Vector3) -> bool:
	var uzaklik := Vector2(yer.x, yer.z).length()
	if uzaklik < CESME_DISI:
		return false
	if uzaklik <= MEYDAN_ICI:
		return true
	for d in YURUNUR_YOLLAR:
		if yer.x >= d[0] and yer.x <= d[1] and yer.z >= d[2] and yer.z <= d[3]:
			return true
	return false


# İki nokta arası düz çizgide yürünebilir mi? (30 cm'de bir bakılır)
func dogrudan_gidilir(a: Vector3, b: Vector3) -> bool:
	var adim := maxi(2, ceili(a.distance_to(b) / 0.3))
	for i in adim + 1:
		if not yurunur_mu(a.lerp(b, float(i) / adim)):
			return false
	return true


# Tıklanan yer yürünebilir değilse (ev, çimen, çeşme) ona en yakın yürünebilir nokta
func en_yakin_yurunur(yer: Vector3) -> Vector3:
	yer.y = 0
	if yurunur_mu(yer):
		return yer
	var adaylar: Array = []
	for d in YURUNUR_YOLLAR:
		adaylar.append(Vector3(clampf(yer.x, d[0], d[1]), 0, clampf(yer.z, d[2], d[3])))
	var duz := Vector2(yer.x, yer.z)
	var yon := duz.normalized() if duz.length() > 0.01 else Vector2(0, 1)
	adaylar.append(Vector3(yon.x, 0, yon.y) * clampf(duz.length(), CESME_DISI + 0.05, MEYDAN_ICI - 0.05))
	var en_iyi: Vector3 = adaylar[0]
	for aday in adaylar:
		if yurunur_mu(aday) and (not yurunur_mu(en_iyi) or aday.distance_to(yer) < en_iyi.distance_to(yer)):
			en_iyi = aday
	return en_iyi


# Yol ağı: çeşmenin çevresinde 12 noktalı halka; giriş, lokanta ve iki miras alanı
# bu halkaya bağlanır. Karakter çeşmenin İÇİNDEN değil ÇEVRESİNDEN dolaşır.
func yol_agini_kur() -> void:
	yol_agi.clear()
	var n := 12
	for i in n:
		var aci := TAU * i / n
		yol_agi.add_point(i, Vector3(sin(aci), 0, cos(aci)) * HALKA)
		if i > 0:
			yol_agi.connect_points(i, i - 1)
	yol_agi.connect_points(0, n - 1)
	var uclar := {"giris": GIRIS + Vector3(0, 0, 5), "kavsak": Vector3(0, 0, 16), "lokanta": LOKANTA_ONU,
		"bati": BATI_ALAN_ONU, "dogu": DOGU_ALAN_ONU}
	var no := n
	var kimlik := {}
	for ad in uclar:
		yol_agi.add_point(no, uclar[ad])
		kimlik[ad] = no
		no += 1
	yol_agi.connect_points(kimlik["giris"], kimlik["kavsak"])
	yol_agi.connect_points(kimlik["kavsak"], kimlik["lokanta"])
	yol_agi.connect_points(kimlik["kavsak"], 0)              # halkanın güney noktası (+z)
	yol_agi.connect_points(kimlik["bati"], n * 3 / 4)        # batı noktası (-x)
	yol_agi.connect_points(kimlik["dogu"], n / 4)            # doğu noktası (+x)


# Bir noktadan düz çizgiyle ulaşılabilen en yakın ağ noktası
func gorunen_dugum(yer: Vector3) -> int:
	var liste: Array = Array(yol_agi.get_point_ids())
	liste.sort_custom(func(a, b): return yol_agi.get_point_position(a).distance_to(yer) < yol_agi.get_point_position(b).distance_to(yer))
	for id in liste:
		if dogrudan_gidilir(yer, yol_agi.get_point_position(id)):
			return id
	return liste[0]


# Başlangıçtan hedefe yürünecek noktalar (A* + gereksiz köşeleri atma)
func yol_bul(bas: Vector3, son: Vector3) -> Array:
	bas = en_yakin_yurunur(bas)
	son = en_yakin_yurunur(son)
	if dogrudan_gidilir(bas, son):
		return [son]
	var ara: Array = Array(yol_agi.get_point_path(gorunen_dugum(bas), gorunen_dugum(son)))
	var noktalar: Array = [bas] + ara + [son]
	# İp germe: bir noktadan, düz gidilebilen EN UZAK noktaya atla (zikzak olmasın)
	var sade: Array = []
	var i := 0
	while i < noktalar.size() - 1:
		var j := noktalar.size() - 1
		while j > i + 1 and not dogrudan_gidilir(noktalar[i], noktalar[j]):
			j -= 1
		sade.append(noktalar[j])
		i = j
	return sade


func yerine_yuru(hedef_nokta: Vector3) -> void:
	karakter.yol_izle(yol_bul(karakter.position, hedef_nokta))


func duraga_git(ad: String) -> void:
	if duraklar.has(ad):
		yerine_yuru(duraklar[ad]["yer"])


func _unhandled_input(olay: InputEvent) -> void:
	# v0.9 soru kartı açıkken: 1-4 cevap, Enter/Boşluk devam
	if soru_katmani and soru_katmani.visible:
		if olay is InputEventKey and olay.pressed and not olay.echo:
			var t2: int = olay.keycode
			var no: int = [KEY_1, KEY_2, KEY_3, KEY_4].find(t2)
			if no < 0:
				no = [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4].find(t2)
			if no >= 0 and not sk_dugmeler[no].disabled:
				_on_secenek(no)
			elif t2 in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and sk_devam.visible:
				_on_soru_devam()
			get_viewport().set_input_as_handled()
		return
	# v0.8 klavye kısayolları: 1-4 cevap, Enter/Boşluk devam
	if olay is InputEventKey and olay.pressed and not olay.echo and %SagPanel.visible:
		var tus: int = olay.keycode
		if tus in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4] and %Secenekler.visible:
			var i: int = [KEY_1, KEY_2, KEY_3, KEY_4].find(tus)
			if i < 0:
				i = [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4].find(tus)
			var d: Button = %Secenekler.get_child(i)
			if not d.disabled:
				d.pressed.emit()
			get_viewport().set_input_as_handled()
			return
		if tus in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and %DevamDugmesi.visible and not %DevamDugmesi.disabled:
			%DevamDugmesi.pressed.emit()
			get_viewport().set_input_as_handled()
			return
	if olay is InputEventMouseButton and olay.pressed and olay.button_index == MOUSE_BUTTON_LEFT:
		var baslangic := kamera.project_ray_origin(olay.position)
		var yon := kamera.project_ray_normal(olay.position)
		var yer = Plane(Vector3.UP, 0).intersects_ray(baslangic, yon)
		if yer == null:
			return
		if yer.x < -14:
			duraga_git("bati")
		elif yer.x > 14:
			duraga_git("dogu")
		elif yer.x > 3 and yer.z > 10 and yer.z < 22:
			duraga_git("lokanta")
		else:
			yerine_yuru(yer)


func _process(delta: float) -> void:
	# Klavye: yönler KAMERAYA göre (W = ekranın içine doğru)
	var tuslar := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	for tus in [[KEY_A, Vector2.LEFT], [KEY_D, Vector2.RIGHT], [KEY_W, Vector2.UP], [KEY_S, Vector2.DOWN]]:
		if Input.is_physical_key_pressed(tus[0]):
			tuslar += tus[1]
	var bakis_yonu := -kamera.global_basis.z
	bakis_yonu.y = 0
	bakis_yonu = bakis_yonu.normalized() if bakis_yonu.length() > 0.01 else Vector3.FORWARD
	var sag := Vector3(-bakis_yonu.z, 0, bakis_yonu.x)
	var yon := sag * tuslar.x - bakis_yonu * tuslar.y
	if yon.length() > 0.1 or (not karakter.yuruyor and karakter.animasyon.current_animation == "walk"):
		karakter.elle_yuru(yon, delta)
	# Kamera: karakteri ARKASINDAN izler. Tıklayıp yürürken karakterin baktığı yöne
	# yavaşça döner (klavyeyle yürürken dönmez, yoksa tuşların yönü değişirdi).
	if karakter.yuruyor:
		kamera_yonu = lerp_angle(kamera_yonu, karakter.rotation.y, clampf(1.6 * delta, 0, 1))
	var ileri := Vector3(sin(kamera_yonu), 0, cos(kamera_yonu))
	var uzaklik := kamera_uzakligi(karakter.position, -ileri)
	var kamera_yeri := karakter.position - ileri * uzaklik + Vector3(0, 3.2 + uzaklik * 0.25 + (KAMERA_UZAKLIK - uzaklik) * 0.4, 0)
	var bakis := karakter.position + ileri * 2.0 + Vector3(0, 1.0, 0)
	if karakter.position.z > 30:   # girişte tabelalar okunsun diye biraz geride ve alçakta
		kamera_yeri = karakter.position + Vector3(-1.0, 3.8, 10.0)
		bakis = karakter.position + Vector3(0.5, 2.2, -4.0)
	if bulundugu_durak == "bati":
		kamera_yeri = BATI_ALAN_ONU + Vector3(5.0, 4.2, 10.0)
		bakis = BATI_ALAN_ONU + Vector3(-6.0, 3.0, -2.5)
	elif bulundugu_durak == "dogu":
		kamera_yeri = DOGU_ALAN_ONU + Vector3(-5.0, 4.2, 10.0)
		bakis = DOGU_ALAN_ONU + Vector3(6.0, 3.0, -2.5)
	elif bulundugu_durak == "lokanta":
		kamera_yeri = LOKANTA_ONU + Vector3(-5.0, 3.4, 4.5)
		bakis = LOKANTA_ONU + Vector3(3.0, 1.6, 2.6)
	var hiz := clampf(3.0 * delta, 0, 1)
	kamera.global_position = kamera.global_position.lerp(kamera_yeri, hiz)
	kamera_bakisi = kamera_bakisi.lerp(bakis, hiz)
	kamera.look_at(kamera_bakisi)
	durak_kontrol()
	if %SagPanel.visible and galeri_dosyalari.size() > 1 and panel_modu == "tanitim":
		galeri_sayaci += delta
		if galeri_sayaci > 4.5:
			galeri_kaydir(1)


# Kamera evlerin / çatıların içine girmesin: karakterin arkasında, açık alanda
# (yollar ve meydan, iki yana 2 m pay) kalabildiği en uzak mesafe.
const KAMERA_UZAKLIK := 7.0
func kamera_uzakligi(merkez: Vector3, geri: Vector3) -> float:
	var d := KAMERA_UZAKLIK
	while d > 2.5:
		if acik_alan(merkez + geri * d):
			return d
		d -= 0.25
	return d


func acik_alan(yer: Vector3) -> bool:
	if Vector2(yer.x, yer.z).length() < MEYDAN_ICI + 2.0:
		return true
	for d in YURUNUR_YOLLAR:
		if yer.x >= d[0] - 2.0 and yer.x <= d[1] + 2.0 and yer.z >= d[2] - 2.0 and yer.z <= d[3] + 4.0:
			return true
	return false


func durak_kontrol() -> void:
	var yakindaki := ""
	for ad in duraklar:
		if karakter.position.distance_to(duraklar[ad]["yer"]) < 2.0:
			yakindaki = ad
	if yakindaki == bulundugu_durak:
		return
	bulundugu_durak = yakindaki
	if yakindaki == "":
		%SagPanel.visible = false
	elif yakindaki == "lokanta":
		lokanta_goster()
	else:
		alana_vardi(duraklar[yakindaki])


# ---------------------------------------------------------------------
# PANELLER (Çapa tabanlı yerleşim, alt çubukla asla çakışmaz)
# ---------------------------------------------------------------------
func paneli_yerlestir(solda: bool) -> void:
	if solda:
		%SagPanel.anchor_left = 0.0
		%SagPanel.anchor_right = 0.0
		%SagPanel.offset_left = 10.0
		%SagPanel.offset_right = 562.0
	else:
		%SagPanel.anchor_left = 1.0
		%SagPanel.anchor_right = 1.0
		%SagPanel.offset_left = -562.0
		%SagPanel.offset_right = -10.0
	%SagPanel.offset_top = 54.0


func rozet(metin: String, renk: Color, simge_dosya: String = "") -> void:
	%Rozet.text = metin
	var s: StyleBoxFlat = %Rozet.get_theme_stylebox("normal").duplicate()
	s.bg_color = renk
	%Rozet.add_theme_stylebox_override("normal", s)
	var p: StyleBoxFlat = %SagPanel.get_theme_stylebox("panel").duplicate()
	p.border_color = renk
	%SagPanel.add_theme_stylebox_override("panel", p)
	%PanelBaslik.add_theme_color_override("font_color", renk.darkened(0.28))

	var simge := Veri.gorsel_yukle(simge_dosya)
	%RozetSimge.visible = simge != null
	if simge:
		%RozetSimge.texture = simge


func konusan(tur: String, ad: String, metin: String, renk: Color) -> void:
	%Portre.texture = portreler[tur]
	%RehberAdi.text = ad
	%RehberAdi.add_theme_color_override("font_color", renk)
	var b: StyleBoxFlat = %Balon.get_theme_stylebox("panel").duplicate()
	b.border_color = renk
	%Balon.add_theme_stylebox_override("panel", b)
	var c: StyleBoxFlat = %PortreCerceve.get_theme_stylebox("panel").duplicate()
	c.border_color = renk
	c.bg_color = Color(0.32, 0.16, 0.16) if tur == "asci" else Color(0.16, 0.28, 0.36)
	%PortreCerceve.add_theme_stylebox_override("panel", c)
	%RehberYazi.text = metin
	if konusma_tween and konusma_tween.is_running():
		konusma_tween.kill()
	%RehberYazi.visible_ratio = 0.0
	konusma_tween = create_tween()
	konusma_tween.tween_property(%RehberYazi, "visible_ratio", 1.0, clampf(metin.length() * 0.012, 0.4, 1.3))


func galeri_ac(dosyalar: Array, buyuk: bool, seffaf_yemek_modu: bool = false) -> void:
	galeri_dosyalari = dosyalar
	%ResimAltyazi.visible = true
	galeri_no = 0
	galeri_sayaci = 0.0
	%Galeri.visible = not dosyalar.is_empty()
	if seffaf_yemek_modu:
		%Galeri.add_theme_stylebox_override("panel", lokanta_cerceve_stili)
		%Resim.material = null
		%Resim.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		%Resim.custom_minimum_size.y = 182 if buyuk else 110
	else:
		%Galeri.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		%Resim.material = galeri_materyali
		%Resim.stretch_mode = TextureRect.STRETCH_SCALE
		%Resim.custom_minimum_size.y = 182 if buyuk else 108
	galeri_goster()


func galeri_kaydir(adim: int) -> void:
	if galeri_dosyalari.is_empty():
		return
	galeri_no = posmod(galeri_no + adim, galeri_dosyalari.size())
	galeri_sayaci = 0.0
	galeri_goster()


func galeri_goster() -> void:
	var cok := galeri_dosyalari.size() > 1
	%GeriDugme.visible = cok
	%IleriDugme.visible = cok
	%GaleriSayac.visible = cok
	if galeri_dosyalari.is_empty():
		%ResimAltyazi.text = ""
		return
	var dosya: String = galeri_dosyalari[galeri_no]
	%Resim.texture = Veri.gorsel_yukle(dosya)
	if %Resim.material == galeri_materyali:
		galeri_materyali.set_shader_parameter("sekil", [2, 0, 1, 3][galeri_no % 4])
		galeri_materyali.set_shader_parameter("egim", [-0.02, 0.015, -0.015, 0.02][galeri_no % 4])
		galeri_materyali.set_shader_parameter("kutu_oran", %Resim.size.x / maxf(%Resim.size.y, 1.0))
	if %Resim.material == galeri_materyali:
		galeri_materyali.set_shader_parameter("foto_doku", %Resim.texture)
	%GaleriSayac.text = "%d / %d" % [galeri_no + 1, galeri_dosyalari.size()]
	%ResimAltyazi.text = Veri.gorsel_kaynagi(dosya)
	%Resim.modulate.a = 0.0
	create_tween().tween_property(%Resim, "modulate:a", 1.0, 0.30)


func urun_cipleri(alan_sirasi: int) -> void:
	for c in %Urunler.get_children():
		c.queue_free()
	var toplanan: Array = Oyun.aktif()["dolap"].get(Oyun.hedef, [])
	var malzemeler: Array = il["malzemeler"]
	for i in malzemeler.size():
		var sira := i / Kurallar.ALAN_URUN
		if alan_sirasi >= 0 and sira != alan_sirasi:
			continue
		var var_mi: bool = malzemeler[i] in toplanan
		var yer: String = alanlar[sira]["alan"] if sira < alanlar.size() else ""
		var cip := Label.new()
		cip.text = ("✔ " if var_mi else "") + malzemeler[i] + ("" if alan_sirasi >= 0 else " → " + yer)
		cip.add_theme_font_size_override("font_size", 13)
		cip.add_theme_color_override("font_color", Color.WHITE)
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.18, 0.60, 0.26) if var_mi else tur_rengi(alanlar[sira]) if sira < alanlar.size() else Color.GRAY
		s.set_corner_radius_all(7)
		s.content_margin_left = 7
		s.content_margin_right = 7
		s.content_margin_top = 2
		s.content_margin_bottom = 2
		cip.add_theme_stylebox_override("normal", s)
		%Urunler.add_child(cip)
	%Urunler.visible = true


func lokanta_goster() -> void:
	panel_modu = "lokanta"
	Oyun.lokanta_goruldu = true
	dugmeleri_guncelle()
	rozet("Coğrafi işaretli lezzet", RENK_LOKANTA, "ui_muhur_ci.png")
	%PanelBaslik.text = il["yemek"]
	galeri_ac([il["gorsel"]] if Veri.gorsel_yukle(il["gorsel"]) else [], true, true)
	%RehberSatiri.visible = true
	konusan("asci", "Aşçı", il.get("bilgi", "") + " Bu 4 ürünü bulmak için miras alanlarındaki rehberleri ziyaret edin: her doğru cevaba yöre pazarından bir ürün hediye ederler.", RENK_LOKANTA)
	urun_cipleri(-1)
	%SoruMetni.visible = false
	%SoruSonuc.visible = false
	%Secenekler.visible = false
	%DevamDugmesi.visible = true
	%DevamDugmesi.disabled = false
	%DevamDugmesi.text = "Ürünleri aramaya çık: %s ▶" % alanlar[0]["alan"]
	paneli_yerlestir(false)
	%SagPanel.visible = true
	%Mesaj.text = "Aşçı %s yemeğini tanıttı. Şimdi ürünleri toplamak için iki miras alanını ziyaret edin." % il["yemek"]


func alana_vardi(durak: Dictionary) -> void:
	secilen_alan = durak["alan"]
	secilen_sira = durak["sira"]
	paneli_yerlestir(bulundugu_durak == "dogu")
	var simge_adi := "ui_ikon_kulturel.png" if secilen_alan.get("tur", "").begins_with("Kültürel") else "ui_ikon_dogal.png"
	rozet(secilen_alan["tur"], tur_rengi(secilen_alan), simge_adi)
	%PanelBaslik.text = secilen_alan["alan"]
	%SagPanel.visible = true
	if not Oyun.lokanta_goruldu:
		panel_modu = "kilitli"
		galeri_ac([], false, false)
		%RehberSatiri.visible = true
		konusan("rehber", "Rehber", "Hoş geldiniz! Önce LOKANTAYA uğrayın: aşçı size hangi ürünleri arayacağınızı anlatacak.", RENK_DOGAL)
		%Urunler.visible = false
		%SoruMetni.visible = false
		%SoruSonuc.visible = false
		%Secenekler.visible = false
		%DevamDugmesi.visible = true
		%DevamDugmesi.disabled = false
		%DevamDugmesi.text = "Önce Lokantaya Git ▶"
		return
	panel_modu = "tanitim"
	galeri_ac(Veri.galeri(Oyun.hedef, secilen_sira), true, false)
	%RehberSatiri.visible = true
	konusan("rehber", "Rehber", secilen_alan.get("rehber", ""), tur_rengi(secilen_alan))
	urun_cipleri(secilen_sira)
	%SoruMetni.visible = false
	%SoruSonuc.visible = false
	%Secenekler.visible = false
	%DevamDugmesi.visible = true
	if Oyun.alanin_eksik_urunu(Oyun.aktif(), Oyun.hedef, secilen_sira) == "" or Oyun.kalan_soru(secilen_alan["alan"]) <= 0:
		devam_dugmesini_alan_sonuna_ayarla()
	else:
		%DevamDugmesi.text = "Sorulara geç (%d soru hakkı) ▶" % Oyun.kalan_soru(secilen_alan["alan"])
		%DevamDugmesi.disabled = false


func _on_devam() -> void:
	match panel_modu:
		"lokanta":
			%SagPanel.visible = false
			duraga_git("bati")
		"kilitli":
			%SagPanel.visible = false
			duraga_git("lokanta")
		"tanitim", "soru":
			soru_sor()
		"oteki_alan":
			%SagPanel.visible = false
			duraga_git("dogu" if bulundugu_durak == "bati" else "bati")
		"sehir_bitti":
			mutfaga_don()


# ---------------------------------------------------------------------
# v0.9 SORU EKRANI: ekranın ortasında yarışma kartı + kartpostal + pasaport damgası
#   - Arka plan karartılır, üst/alt çubuklar gizlenir (tek şeye odaklan)
#   - Solda miras alanının gerçek fotoğrafı kartpostal olarak durur
#   - 4 cevap: renkli ve ŞEKİLLİ büyük düğmeler (▲ ◆ ● ■), klavyeden 1-2-3-4
#   - Doğru cevapta kartpostala pasaport DAMGASI basılır
# ---------------------------------------------------------------------
const SECENEK_RENKLERI := [Color(0.88, 0.24, 0.25), Color(0.16, 0.45, 0.86), Color(0.92, 0.62, 0.06), Color(0.18, 0.62, 0.32)]
const SECENEK_SEKILLERI := ["▲", "◆", "●", "■"]

var soru_katmani: Control = null
var sk_kart: PanelContainer
var sk_rozet: Label
var sk_hak: Label
var sk_soru: Label
var sk_dugmeler: Array = []
var sk_sonuc: Label
var sk_devam: Button
var sk_kartpostal: PanelContainer
var sk_foto: TextureRect
var sk_postal_yazi: Label
var sk_kaynak: Label
var sk_damga: Label
var sk_urunler: HFlowContainer
var sk_foto_no: int = 0
var sk_alan_bitti: bool = false


func dolu_stil(renk: Color, kose: int = 18, kenar: Color = Color.WHITE, kalinlik: int = 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = renk
	s.set_corner_radius_all(kose)
	s.set_border_width_all(kalinlik)
	s.border_color = kenar
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	s.shadow_size = 6
	s.shadow_color = Color(0, 0, 0, 0.22)
	return s


func soru_katmanini_kur() -> void:
	soru_katmani = Control.new()
	soru_katmani.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	soru_katmani.mouse_filter = Control.MOUSE_FILTER_STOP
	%Arayuz.add_child(soru_katmani)
	var karartma := ColorRect.new()
	karartma.color = Color(0.05, 0.04, 0.06, 0.62)
	karartma.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	soru_katmani.add_child(karartma)
	var orta := CenterContainer.new()
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	soru_katmani.add_child(orta)

	sk_kart = PanelContainer.new()
	sk_kart.custom_minimum_size = Vector2(1180, 0)
	orta.add_child(sk_kart)
	var satir := HBoxContainer.new()
	satir.add_theme_constant_override("separation", 28)
	sk_kart.add_child(satir)

	# --- SOL: kartpostal ---
	var sol := VBoxContainer.new()
	sol.custom_minimum_size = Vector2(400, 0)
	sol.add_theme_constant_override("separation", 8)
	satir.add_child(sol)
	sk_kartpostal = PanelContainer.new()
	sk_kartpostal.add_theme_stylebox_override("panel", dolu_stil(Color.WHITE, 6, Color.WHITE, 10))
	sk_kartpostal.custom_minimum_size = Vector2(390, 300)
	sk_kartpostal.rotation_degrees = -2.5
	sol.add_child(sk_kartpostal)
	sk_foto = TextureRect.new()
	sk_foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sk_foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sk_foto.clip_contents = true
	sk_kartpostal.add_child(sk_foto)
	# Damga: fotoğrafın sağ alt köşesinde, eğik, kırmızı çerçeveli mühür
	var damga_yeri := MarginContainer.new()
	damga_yeri.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sk_kartpostal.add_child(damga_yeri)
	var damga_hiza := VBoxContainer.new()
	damga_hiza.alignment = BoxContainer.ALIGNMENT_END
	damga_yeri.add_child(damga_hiza)
	sk_damga = Afis.cip("", 20, Color(0.80, 0.10, 0.12))
	sk_damga.size_flags_horizontal = Control.SIZE_SHRINK_END
	var ds := StyleBoxFlat.new()
	ds.bg_color = Color(1, 0.97, 0.92, 0.82)
	ds.set_border_width_all(4)
	ds.border_color = Color(0.80, 0.10, 0.12)
	ds.set_corner_radius_all(40)
	ds.content_margin_left = 14
	ds.content_margin_right = 14
	ds.content_margin_top = 4
	ds.content_margin_bottom = 4
	sk_damga.add_theme_stylebox_override("normal", ds)
	sk_damga.rotation_degrees = -12
	sk_damga.visible = false
	damga_hiza.add_child(sk_damga)
	sk_postal_yazi = Afis.etiket("", 22, Color(0.98, 0.94, 0.86))
	sk_postal_yazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sol.add_child(sk_postal_yazi)
	sk_kaynak = Afis.etiket("", 13, Color(0.85, 0.82, 0.76))
	sk_kaynak.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sol.add_child(sk_kaynak)
	sk_urunler = HFlowContainer.new()
	sk_urunler.alignment = FlowContainer.ALIGNMENT_CENTER
	sk_urunler.add_theme_constant_override("h_separation", 8)
	sol.add_child(sk_urunler)

	# --- SAĞ: soru ve cevaplar ---
	var sag := VBoxContainer.new()
	sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sag.add_theme_constant_override("separation", 14)
	satir.add_child(sag)
	var ust := HBoxContainer.new()
	ust.add_theme_constant_override("separation", 10)
	sag.add_child(ust)
	sk_rozet = Afis.cip("", 17, Color.WHITE)
	ust.add_child(sk_rozet)
	var bosluk := Control.new()
	bosluk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ust.add_child(bosluk)
	sk_hak = Afis.cip("", 19, Color(1.0, 0.86, 0.45))
	ust.add_child(sk_hak)
	sk_soru = Afis.etiket("", 30, Color.WHITE)
	sk_soru.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sk_soru.custom_minimum_size = Vector2(0, 118)
	sk_soru.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sag.add_child(sk_soru)
	var izgara := GridContainer.new()
	izgara.columns = 2
	izgara.add_theme_constant_override("h_separation", 14)
	izgara.add_theme_constant_override("v_separation", 14)
	sag.add_child(izgara)
	sk_dugmeler.clear()
	for i in 4:
		var d := Button.new()
		d.custom_minimum_size = Vector2(350, 100)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.alignment = HORIZONTAL_ALIGNMENT_LEFT
		d.add_theme_font_size_override("font_size", 22)
		for durum in ["normal", "hover", "pressed", "disabled", "focus"]:
			var renk: Color = SECENEK_RENKLERI[i]
			if durum == "hover":
				renk = renk.lightened(0.12)
			elif durum == "pressed":
				renk = renk.darkened(0.15)
			d.add_theme_stylebox_override(durum, dolu_stil(renk, 18))
		for r in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color"]:
			d.add_theme_color_override(r, Color.WHITE)
		d.pressed.connect(_on_secenek.bind(i))
		izgara.add_child(d)
		sk_dugmeler.append(d)
	sk_sonuc = Afis.etiket("", 22, Color.WHITE)
	sk_sonuc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sag.add_child(sk_sonuc)
	sk_devam = Button.new()
	sk_devam.custom_minimum_size = Vector2(0, 62)
	sk_devam.add_theme_font_size_override("font_size", 22)
	sk_devam.pressed.connect(_on_soru_devam)
	sag.add_child(sk_devam)


func soru_katmanini_ac(acik: bool) -> void:
	soru_katmani.visible = acik
	%UstCubuk.visible = not acik
	%AltCubuk.visible = not acik
	if acik:
		%SagPanel.visible = false


func sk_urunleri_yaz() -> void:
	for c in sk_urunler.get_children():
		c.queue_free()
	var toplanan: Array = Oyun.aktif()["dolap"].get(Oyun.hedef, [])
	for urun in Veri.alanin_urunleri(Oyun.hedef, secilen_sira):
		var var_mi: bool = urun in toplanan
		var cip := Afis.cip(("✔ " if var_mi else "🧺 ") + urun, 17, Color.WHITE)
		cip.add_theme_stylebox_override("normal", dolu_stil(Color(0.18, 0.60, 0.26) if var_mi else Color(0.35, 0.30, 0.26), 14, Color(1, 1, 1, 0.6), 2))
		sk_urunler.add_child(cip)


func soru_sor() -> void:
	if soru_katmani == null:
		soru_katmanini_kur()
	panel_modu = "soru"
	var renk := tur_rengi(secilen_alan)
	sk_kart.add_theme_stylebox_override("panel", dolu_stil(renk.darkened(0.55), 30, renk.lightened(0.25), 6))
	sk_rozet.text = "  %s · %s  " % [secilen_alan.get("tur", ""), secilen_alan["alan"]]
	sk_rozet.add_theme_stylebox_override("normal", dolu_stil(renk, 14, Color(1, 1, 1, 0.7), 2))
	sk_hak.text = "❓ Soru hakkı: %d" % Oyun.kalan_soru(secilen_alan["alan"])
	# Kartpostal: miras alanının fotoğrafları sırayla
	var fotolar: Array = Veri.galeri(Oyun.hedef, secilen_sira)
	if not fotolar.is_empty():
		var dosya: String = fotolar[sk_foto_no % fotolar.size()]
		sk_foto_no += 1
		sk_foto.texture = Veri.gorsel_yukle(dosya)
		sk_kaynak.text = Veri.gorsel_kaynagi(dosya)
	sk_kartpostal.visible = not fotolar.is_empty()
	sk_kaynak.visible = not fotolar.is_empty()
	sk_postal_yazi.text = "📮 %s selamlar!\n%s" % [Veri.ekli(il["il"], "den"), secilen_alan["alan"]]
	sk_damga.visible = Oyun.damga_var_mi(Oyun.aktif(), Oyun.hedef, secilen_sira)
	sk_damga.text = "✪ %s ✪\nDAMGALANDI" % Tabela.buyuk_harf(il["il"])
	sk_damga.scale = Vector2.ONE
	sk_urunleri_yaz()

	soru = Veri.soru_sec(Oyun.hedef, secilen_alan["alan"])
	sk_soru.text = soru["metin"]
	for i in 4:
		var d: Button = sk_dugmeler[i]
		d.text = "%s   %s" % [SECENEK_SEKILLERI[i], soru["secenekler"][i]]
		d.disabled = false
		d.modulate = Color.WHITE
		d.add_theme_stylebox_override("disabled", dolu_stil(SECENEK_RENKLERI[i], 18))
	sk_sonuc.visible = false
	sk_devam.visible = false
	soru_katmanini_ac(true)
	sk_kart.pivot_offset = sk_kart.size / 2
	sk_kart.scale = Vector2(0.92, 0.92)
	sk_kart.modulate.a = 0.0
	var t := sk_kart.create_tween().set_parallel()
	t.tween_property(sk_kart, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(sk_kart, "modulate:a", 1.0, 0.18)


func _on_secenek(i: int) -> void:
	if soru.is_empty() or sk_dugmeler[i].disabled:
		return
	var dogru: bool = (i == soru["dogru"])
	for k in 4:
		var d: Button = sk_dugmeler[k]
		d.disabled = true
		if k == soru["dogru"]:
			d.text = "✔  " + soru["secenekler"][k]
			d.add_theme_stylebox_override("disabled", dolu_stil(Color(0.16, 0.64, 0.30), 18, Color(1.0, 0.88, 0.35), 7))
		elif k == i:
			d.text = "✘  " + soru["secenekler"][k]
			d.modulate = Color(1, 1, 1, 0.75)
		else:
			d.modulate = Color(1, 1, 1, 0.28)
	var sonuc: Dictionary = Oyun.cevap_ver(dogru, secilen_alan["alan"], secilen_sira, soru["metin"])
	var urun: String = sonuc["urun"]
	if dogru:
		sk_sonuc.text = ("✔ Doğru! Rehberin hediyesi: %s" % urun) if urun != "" else "✔ Doğru!"
		if sonuc["seri"] >= 3:
			sk_sonuc.text += "   🔥 %d'li seri!" % sonuc["seri"]
		sk_sonuc.add_theme_stylebox_override("normal", dolu_stil(Color(0.16, 0.58, 0.26), 16, Color(1, 1, 1, 0.6), 2))
		Ses.cal("seri" if sonuc["seri"] >= 3 else "dogru")
		if urun != "":
			Ses.cal("urun")
			Afis.ucan_yazi(%Arayuz, "🧺 +" + urun, sk_urunler.global_position + Vector2(60, -20), Color(0.55, 1.0, 0.55))
		if sonuc["bonus"] > 0:
			Afis.ucan_yazi(%Arayuz, "+%d puan" % sonuc["bonus"], sk_sonuc.global_position + Vector2(sk_sonuc.size.x - 160, -10), Color(1, 0.85, 0.3))
		if sonuc["damga"]:
			damga_bas()
		Afis.konfeti(%Arayuz, 40)
		urun_kazanildi(urun)
	else:
		sk_sonuc.text = "✘ Olmadı. Doğru cevap: %s" % soru["secenekler"][soru["dogru"]]
		sk_sonuc.add_theme_stylebox_override("normal", dolu_stil(Color(0.76, 0.20, 0.15), 16, Color(1, 1, 1, 0.6), 2))
		Ses.cal("yanlis")
		var t := sk_kart.create_tween()
		for k in 4:
			t.tween_property(sk_kart, "position:x", sk_kart.position.x + (8 if k % 2 == 0 else -8), 0.04)
		t.tween_property(sk_kart, "position:x", sk_kart.position.x, 0.04)
	sk_sonuc.visible = true
	sk_hak.text = "❓ Soru hakkı: %d" % Oyun.kalan_soru(secilen_alan["alan"])
	sk_urunleri_yaz()
	ust_bilgiyi_yaz()
	tezgahi_guncelle()
	urun_cipleri(secilen_sira)
	dugmeleri_guncelle()
	sk_alan_bitti = Oyun.kalan_soru(secilen_alan["alan"]) <= 0 or Oyun.alanin_eksik_urunu(Oyun.aktif(), Oyun.hedef, secilen_sira) == ""
	sk_devam.visible = true
	if not sk_alan_bitti:
		sk_devam.text = "Bir soru daha (%d hak) ▶   [Enter]" % Oyun.kalan_soru(secilen_alan["alan"])
	elif sehir_bitti():
		sk_devam.text = "🎉 Şehir tamam! Mutfağa dön ve pişir ▶   [Enter]"
	else:
		var oteki := "dogu" if bulundugu_durak == "bati" else "bati"
		sk_devam.text = ("Alan tamam ✔  Şimdi: %s ▶   [Enter]" % duraklar[oteki]["alan"]["alan"]) if duraklar.has(oteki) else "Devam ▶"


# Pasaport damgası: büyükten küçüğe "küt" diye basılır
func damga_bas() -> void:
	sk_damga.visible = true
	sk_damga.pivot_offset = sk_damga.size / 2
	sk_damga.scale = Vector2(2.6, 2.6)
	sk_damga.modulate.a = 0.0
	var t := sk_damga.create_tween().set_parallel()
	t.tween_property(sk_damga, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(sk_damga, "modulate:a", 1.0, 0.12)
	t.chain().tween_callback(func(): Ses.cal("kart", 0.7))
	var k := sk_kartpostal.create_tween()
	k.tween_interval(0.22)
	k.tween_property(sk_kartpostal, "rotation_degrees", -4.0, 0.05)
	k.tween_property(sk_kartpostal, "rotation_degrees", -2.5, 0.12)


func _on_soru_devam() -> void:
	if not sk_alan_bitti:
		soru_sor()
		return
	soru_katmanini_ac(false)
	devam_dugmesini_alan_sonuna_ayarla()
	if sehir_bitti():
		%Mesaj.text = "🎉 Bu şehirdeki keşfiniz tamamlandı! Ürünler dolaba kondu."
	_on_devam()


# v0.8: Alan bitince düğme kilitlenmez; oyuncuyu bir sonraki yere götürür (oyunu hızlandırır)
func devam_dugmesini_alan_sonuna_ayarla() -> void:
	%DevamDugmesi.disabled = false
	if sehir_bitti():
		panel_modu = "sehir_bitti"
		%DevamDugmesi.text = "🏠 Mutfağa Dön ve Pişir ▶   [Enter]"
		%MutfagaDonDugmesi.visible = true
		return
	var oteki := "dogu" if bulundugu_durak == "bati" else "bati"
	if duraklar.has(oteki):
		panel_modu = "oteki_alan"
		%DevamDugmesi.text = "Alan tamam ✔  Şimdi: %s ▶   [Enter]" % duraklar[oteki]["alan"]["alan"]
	else:
		panel_modu = "sehir_bitti"
		%DevamDugmesi.text = "🏠 Mutfağa Dön ▶"


func mutfaga_don() -> void:
	get_tree().change_scene_to_file("res://sahneler/mutfak.tscn")


func sehir_bitti() -> bool:
	for i in mini(alanlar.size(), 2):
		var a: Dictionary = alanlar[i]
		if Oyun.kalan_soru(a["alan"]) > 0 and Oyun.alanin_eksik_urunu(Oyun.aktif(), Oyun.hedef, i) != "":
			return false
	return true


func urun_kazanildi(urun: String) -> void:
	if urun == "":
		return
	var u := Urun.yap(urun)
	u.position = karakter.position + Vector3(0, 1.6, 0)
	u.scale = Vector3.ONE * 0.2
	dunya.add_child(u)
	var t := create_tween().set_parallel()
	t.tween_property(u, "scale", Vector3.ONE * 3.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(u, "position:y", u.position.y + 1.2, 1.2)
	t.tween_property(u, "rotation:y", TAU * 2, 2.0)
	t.chain().tween_property(u, "scale", Vector3.ZERO, 0.4)
	t.chain().tween_callback(u.queue_free)


func dugmeleri_guncelle() -> void:
	for i in mini(alanlar.size(), 2):
		var d: Button = %BatiyaGit if i == 0 else %DoguyaGit
		var a: Dictionary = alanlar[i]
		var tamam: bool = Oyun.alanin_eksik_urunu(Oyun.aktif(), Oyun.hedef, i) == "" or Oyun.kalan_soru(a["alan"]) <= 0
		d.text = "%d. %s%s" % [i + 2, a["alan"], " ✔" if tamam else ""]
		d.disabled = not Oyun.lokanta_goruldu


func ust_bilgiyi_yaz() -> void:
	var oyuncu: Dictionary = Oyun.aktif()
	var o_hex: String = Oyun.OYUNCU_RENKLERI[Oyun.sira % 4].lightened(0.25).to_html(false)
	var toplanan: Array = oyuncu["dolap"].get(Oyun.hedef, [])
	var parcalar: Array = []
	for urun in il["malzemeler"]:
		parcalar.append(("[color=#7CFC8A]✔ %s[/color]" if urun in toplanan else "[color=#FFD27A]▢ %s[/color]") % urun)
	var haklar: Array = []
	for a in alanlar:
		haklar.append("%s: %d" % [a["alan"], Oyun.kalan_soru(a["alan"])])
	%BilgiEtiketi.text = "[color=#%s][b]● Oyuncu %d[/b][/color]  |  [b]%s[/b]  |  Ürünler: %s  |  Soru hakkı → %s" % [
		o_hex, oyuncu["no"], il["il"], "  ".join(parcalar), ", ".join(haklar)]
	%BilgiEtiketi.text += "  |  ⭐ %d puan" % Oyun.puan(oyuncu)
	if Oyun.olay_mu("bereket") or Oyun.festival_ili_mi(Oyun.hedef):
		%BilgiEtiketi.text += "  |  [color=#FFD27A]%s[/color]" % Oyun.olay["baslik"]
