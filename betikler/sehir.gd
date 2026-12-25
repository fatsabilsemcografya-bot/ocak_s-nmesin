# =====================================================================
# sehir.gd  -  HEDEF ŞEHİR (3B, her şehir kendi coğrafyasında)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
# =====================================================================
extends Node3D

const KARAKTER_SAHNESI := preload("res://sahneler/karakter.tscn")
const UFUK := preload("res://gorseller/anadolu/ufuk.webp")
const ARNAVUT := preload("res://dokular/cobblestone_floor_01.jpg")
const REHBERLER := preload("res://gorseller/defter/rehber.webp")
const GEZI_SAYFASI := preload("res://betikler/gezi_sayfasi.gd")
var gezi := GEZI_SAYFASI.new()
const CERCEVE_SHADER := preload("res://veri/cerceve_ui.gdshader")

const MEYDAN := Vector3(0, 0, 0)
const GIRIS := Vector3(0, 0, 40)
const LOKANTA_ONU := Vector3(1.6, 0, 16)
const BATI_ALAN_ONU := Vector3(-20, 0, 0)
const DOGU_ALAN_ONU := Vector3(20, 0, 0)

const RENK_KULTUREL := Cini.DENIZ
const RENK_DOGAL := Cini.YESIL
const RENK_LOKANTA := Cini.ATES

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
static var portreler: Dictionary = {}
var tezgah_urunleri: Dictionary = {}
var galeri_materyali: ShaderMaterial
var lokanta_cerceve_stili := StyleBoxEmpty.new()
var tepsi: Tepsi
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
	albumu_kur()

	karakter = KARAKTER_SAHNESI.instantiate()
	add_child(karakter)
	karakter.scale = Vector3.ONE * 1.3   # v0.9.1: sokakta daha rahat görünsün
	karakter.hiz = 5.0                    # v0.8 hızlı yürüyüş korunur (1.3 x 5 ≈ 6,5 m/sn)
	karakter.yurunur_mu = yurunur_mu      # v0.9.1: klavyeyle evlerin / çeşmenin içine girilmesin
	yol_agini_kur()
	var o_renk: Color = Oyun.OYUNCU_RENKLERI[Oyun.sira % 4]
	karakter.renk_ver(o_renk)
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
	tepsi = Tepsi.ekle(%Resim)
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
	Cini.dugme(%MutfagaDonDugmesi, Cini.DENIZ)
	durak_isareti()
	%LokantayaGit.text = "Lokanta  ·  " + il["yemek"]
	%DoguyaGit.visible = alanlar.size() > 1
	%SagPanel.visible = false
	%MutfagaDonDugmesi.visible = false
	dugmeleri_guncelle()
	%Mesaj.text = "%s hoş geldiniz! %s ÖNCE LOKANTAYA uğrayın: aşçı size hangi ürünleri arayacağınızı anlatacak.%s" % [Veri.ekli(il["il"], "e"), profil.get("aciklama", ""),
		"" if Ekran.telefon or Dokunma.acik else "  (Kısayollar: cevaplar için 1-2-3-4, devam için Enter)"]
	ust_bilgiyi_yaz()
	Ekran.izle(self, yerlestir)
	for c in [%SagPanel, %AltCubuk, %UstCubuk]:
		c.resized.connect(geziyi_yerlestir)


# Ekrana göre düzen: yatayda kart sağda, dik telefonda altta
func yerlestir() -> void:
	var dik := Ekran.dik
	kamera.keep_aspect = Camera3D.KEEP_WIDTH if dik else Camera3D.KEEP_HEIGHT
	kamera.fov = 58.0 if dik else 60.0
	%BilgiEtiketi.add_theme_font_size_override("normal_font_size", 16 if dik else 17)
	%Mesaj.add_theme_font_size_override("font_size", 16 if dik else 17)
	%RehberYazi.add_theme_font_size_override("font_size", 18 if dik else 17)
	Ekran.yerles(%UstCubuk, Rect2(0, 0, 1, 0), 8, 6, -8, 48)
	%AltCubuk.offset_top = -90 if dik else -105
	%SagPanel.grow_vertical = Control.GROW_DIRECTION_BEGIN if dik else Control.GROW_DIRECTION_END
	if not dik:
		Ekran.yerles(%SagPanel, Rect2(1, 0, 0, 0), -595, 58, -22, 528 if Ekran.basik else 602)
	if panel_modu == "lokanta":
		%Urunler.visible = dik
	if soru_katmani:
		soruyu_diz()
	resim_boyunu_ayarla()
	geziyi_yerlestir()


func geziyi_yerlestir() -> void:
	if Ekran.dik:
		var alt: float = %AltCubuk.size.y + 22.0
		if absf(%SagPanel.offset_bottom + alt) > 0.5 or %SagPanel.anchor_top != 1.0:
			Ekran.yerles(%SagPanel, Rect2(0, 1, 1, 0), 18, -alt - 400, -18, -alt)
	gezi.yerlestir(%UstCubuk.get_rect().end.y, %SagPanel.position.y)


func resim_boyunu_ayarla() -> void:
	var buyuk := 192.0 if tepsi and tepsi.visible else 197.0
	%Resim.custom_minimum_size.y = 128.0 if Ekran.basik else (236.0 if Ekran.dik else buyuk)


func albumu_kur() -> void:
	%Arayuz.add_child(gezi)
	%Arayuz.move_child(gezi, 0)
	%SagPanel.visibility_changed.connect(func():
		if not %SagPanel.visible and panel_modu != "soru":
			gezi.hide())
	%UstCubuk.add_theme_stylebox_override("panel", Cini.pano(true, 20, 7, false))
	%AltCubuk.add_theme_stylebox_override("panel", Cini.pano(false, 24, 10, false))
	%Mesaj.add_theme_color_override("font_color", Cini.LACIVERT)
	%SagPanel.add_theme_stylebox_override("panel", Cini.pano(false, 34, 36))
	%PanelBaslik.add_theme_font_override("font", Cini.BASLIK)
	%DevamDugmesi.add_theme_font_override("font", Cini.BASLIK)
	%DevamDugmesi.add_theme_font_size_override("font_size", 20)
	%DevamDugmesi.custom_minimum_size = Vector2(468, 51)
	%DevamDugmesi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	%DevamDugmesi.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	%DevamDugmesi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Cini.dugme(%DevamDugmesi, Cini.ATES)
	%ResimAltyazi.add_theme_font_size_override("font_size", 13)
	%ResimAltyazi.add_theme_color_override("font_color", Cini.LACIVERT)
	%RehberYazi.add_theme_font_size_override("font_size", 17)
	%RehberYazi.add_theme_color_override("font_color", Cini.LACIVERT)
	%RehberAdi.add_theme_font_override("font", Cini.BASLIK)
	%RehberAdi.add_theme_font_size_override("font_size", 17)
	for ok in [%GeriDugme,%IleriDugme]:
		Cini.dugme(ok, Cini.DENIZ)
		ok.text = "‹" if ok == %GeriDugme else "›"
		ok.add_theme_font_size_override("font_size", 26)
		ok.tooltip_text = "Önceki fotoğraf" if ok == %GeriDugme else "Sonraki fotoğraf"
	%GaleriSayac.add_theme_stylebox_override("normal", Cini.baski(Cini.LACIVERT, 10, 2))
	var damga := Cini.Damga.new(Oyun.hedef)
	%Resim.add_child(damga)
	damga.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE)
	damga.position += Vector2(-15, 5)


func _on_balon_tiklandi(olay: InputEvent) -> void:
	if olay is InputEventMouseButton and olay.pressed:
		if konusma_tween and konusma_tween.is_running():
			konusma_tween.kill()
		%RehberYazi.visible_ratio = 1.0


func tur_rengi(alan: Dictionary) -> Color:
	return RENK_KULTUREL if alan.get("tur", "").begins_with("Kültürel") else RENK_DOGAL


func durak_isareti() -> void:
	var dugmeler := {"lokanta": %LokantayaGit, "bati": %BatiyaGit, "dogu": %DoguyaGit}
	for durak in dugmeler:
		var d: Button = dugmeler[durak]
		var secili: bool = durak == bulundugu_durak
		Cini.dugme(d, Cini.ATES if secili else Cini.DENIZ)
		for durum in Cini.DURUMLAR:
			var stil := d.get_theme_stylebox(durum)
			stil.content_margin_left = 46
			stil.content_margin_right = 8
		var pul := d.get_node_or_null("DurakNo") as Label
		if not pul:
			pul = Afis.cip(str(dugmeler.keys().find(durak) + 1), 21, Cini.LACIVERT)
			pul.name = "DurakNo"
			pul.add_theme_font_override("font", Cini.BASLIK)
			pul.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pul.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
			pul.offset_left = 7
			pul.offset_right = 41
			pul.offset_top = -17
			pul.offset_bottom = 17
			pul.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			d.add_child(pul)
		var zemin := Afis.stil(Cini.KAGIT, Cini.ALTIN if secili else Cini.ATES, 2, 18)
		zemin.shadow_size = 0
		zemin.set_content_margin_all(0)
		pul.add_theme_stylebox_override("normal", zemin)
		d.add_theme_font_override("font", Cini.BASLIK)
		d.custom_minimum_size.y = 43
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


# ---------------------------------------------------------------------
# ŞEHRİ KUR (coğrafyaya göre)
# ---------------------------------------------------------------------
func profilde(sutun: String, deger: String) -> bool:
	return deger in String(profil.get(sutun, "")).split("+")


func havayi_kur() -> void:
	var h: Array = Doga.hava(profil["hava"])
	var gok := PanoramaSkyMaterial.new()
	gok.panorama = UFUK
	gok.energy_multiplier = 0.84 if profil["hava"] in ["nemli", "soguk"] else 1.0
	%Ortam.environment.sky.sky_material = gok
	%Ortam.environment.sky_rotation.y = deg_to_rad(28.0 * (Oyun.hedef % 9))
	%Ortam.environment.fog_sky_affect = 0.18
	%Ortam.environment.adjustment_saturation = 1.12
	%Ortam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	%Ortam.environment.ambient_light_color = Color("fff1dc")
	%Ortam.environment.ambient_light_energy = 0.42
	%Ortam.environment.fog_light_color = h[1]
	%Ortam.environment.fog_density = h[3] * 0.64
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
		mt.albedo_texture = Atolye.doku(Atolye.SIVA)
		mt.uv1_scale = Vector3(60, 60, 1)
		mt.albedo_color = Color(0.82, 0.95, 1.22)
		mt.roughness = 0.6
	else:
		var kurak: bool = profil["zemin"] in ["bozkir", "kurak"]
		mt.albedo_texture = Atolye.doku(Atolye.TOPRAK if kurak else Atolye.CAYIR)
		mt.albedo_color = Doga.zemin_rengi(profil["zemin"]).lightened(0.48)
		mt.uv1_scale = Vector3(80, 80, 1)
		mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	z.material_override = mt
	z.position.y = -0.02
	dunya.add_child(z)
	if profil["zemin"] != "kar":
		dunya.add_child(Arazi.ot_serp(Doga.zemin_rengi(profil["zemin"]).darkened(0.22), 620, ot_bitebilir, rng))
	if profil["zemin"] == "kar":
		for i in 25:
			var yer := Vector3(rng.randf_range(-70, 70), 0, rng.randf_range(-60, 60))
			if absf(yer.x) < 26 and absf(yer.z) < 45:
				continue
			dunya.add_child(Doga.tepe(yer, rng.randf_range(0.6, 1.6), rng.randf_range(0.3, 0.8), Color(0.45, 0.43, 0.42)))


# Yolların, meydanın ve evlerin üstünde ot bitmesin
func ot_bitebilir(yer: Vector3) -> bool:
	if Vector2(yer.x, yer.z).length() < 7.6 or (absf(yer.x) < 2.7 and yer.z > 0) or (absf(yer.z) < 2.7 and absf(yer.x) < 24):
		return false
	return not (yer.x > 0 and yer.x < 9 and yer.z > 13 and yer.z < 19)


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
	m.albedo_texture = ARNAVUT if profil["ev"] in ["bazalt", "dogu_tas"] else Atolye.doku(Atolye.SOKAK)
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
	ev_koy(Vector3(12.5, 0, 8.5), -90, n)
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
	var tezgah := Mekan.kutu(Vector3(1.0, 0.9, 4.2), Color.WHITE, Vector3(4.2, 0, 16))
	tezgah.material_override = Atolye.yuzey(Atolye.AHSAP, Color("dbb192"), 0.62)
	dunya.add_child(tezgah)
	var bordur := Mekan.kutu(Vector3(0.04, 0.22, 4.18), Color.WHITE, Vector3(3.68, 0.08, 16))
	bordur.material_override = Atolye.yuzey(Atolye.CINI, Color.WHITE, 2.2)
	dunya.add_child(bordur)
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
	var asci := Atolye.maket(Atolye.USTALAR, 0, 2, 1, 1.95)
	asci.position += Vector3(4.6, 0, 13.0)
	dunya.add_child(asci)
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
		var eserler := {}
		for dosya in Veri.galeri(Oyun.hedef, i):
			# Ana fotoğraf galeride de yer alabilir. Panoda aynı eseri iki kez asma.
			var eser: String = Veri.gorsel_kaynaklari.get(dosya, {}).get("sayfa", "")
			if eser.is_empty():
				eser = dosya
			if eser in eserler:
				continue
			eserler[eser] = true
			resimler.append(Veri.gorsel_yukle(dosya))
			if resimler.size() == 3:
				break
		var pano := Tabela.galeri_panosu(resimler, alan["alan"])
		pano.position = onu + Vector3(yon * 4.7, 0, 5.2)
		pano.rotation_degrees.y = -50 * yon
		pano.scale = Vector3.ONE * 0.73
		dunya.add_child(pano)
		var rehber := Atolye.maket(REHBERLER, 0, 1, 1, 1.8)
		rehber.position += onu + Vector3(yon * 3.0, 0, 2.45)
		dunya.add_child(rehber)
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
		t.position = Vector3(s * 4.6, 0, -5.0)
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


# Yakın planda rehberler, sahnede hareketli 3B karakterler.
func portreleri_kur() -> void:
	if portreler.is_empty():
		portreler["asci"] = Atolye.hucre(Atolye.PORTRE, 0, 2, 1)
		# Panodaki iki çocuk ilk ve ikinci miras alanını sırayla anlatır.
		var resim := REHBERLER.get_image()
		var yuzler := {"kiz": Rect2i(206, 66, 354, 354), "erkek": Rect2i(498, 0, 348, 348)}
		for kim in yuzler:
			var yuz := resim.get_region(yuzler[kim])
			yuz.generate_mipmaps()
			portreler[kim] = ImageTexture.create_from_image(yuz)
	var maske := ShaderMaterial.new()
	maske.shader = preload("res://veri/portre.gdshader")
	%Portre.material = maske
	%Portre.stretch_mode = TextureRect.STRETCH_SCALE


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


func enter_yazisi() -> String:     # klavyesi olmayana kısayol yazma
	return "" if Dokunma.acik else "   [Enter]"


# Sıradaki durak: önce lokanta, sonra ürünü ve soru hakkı kalan miras alanı
func siradaki_durak() -> String:
	if not Oyun.lokanta_goruldu:
		return "lokanta"
	for i in mini(alanlar.size(), 2):
		if Oyun.kalan_soru(alanlar[i]["alan"]) > 0 and Oyun.alanin_eksik_urunu(Oyun.aktif(), Oyun.hedef, i) != "":
			return ["bati", "dogu"][i]
	return ""


# Sıradaki durağın numarası hafifçe büyüyüp küçülür: "şimdi buraya"
func siradakini_goster() -> void:
	var sirada := siradaki_durak() if not karakter.yuruyor else ""
	var dugmeler := {"lokanta": %LokantayaGit, "bati": %BatiyaGit, "dogu": %DoguyaGit}
	for durak in dugmeler:
		var pul := dugmeler[durak].get_node_or_null("DurakNo") as Label
		if pul:
			pul.pivot_offset = pul.size / 2.0
			var nabiz := 1.0 + 0.16 * absf(sin(Time.get_ticks_msec() * 0.004))
			pul.scale = Vector2.ONE * (nabiz if durak == sirada and durak != bulundugu_durak else 1.0)


var gidilen_durak := ""
func duraga_git(ad: String) -> void:
	if not duraklar.has(ad):
		return
	if karakter.yuruyor and ad == gidilen_durak:
		karakter.kosuyor = true            # aynı düğmeye ikinci basış: koş
		%Mesaj.text = "🏃 Koşuyorum!"
		return
	gidilen_durak = ad
	yerine_yuru(duraklar[ad]["yer"])
	if ad != bulundugu_durak and karakter.position.distance_to(duraklar[ad]["yer"]) > 6.0:
		%Mesaj.text = "%s gidiyoruz. Acelen varsa aynı düğmeye bir daha bas, koşalım." % (
			"Lokantaya" if ad == "lokanta" else "Miras alanına")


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
		if gezi.visible:
			return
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
	if soru_katmani and soru_katmani.visible:
		return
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
	if yon.length() > 0.1 or (not karakter.yuruyor and karakter.elle_yuruyor):
		karakter.elle_yuru(yon, delta)
	# Kamera: karakteri ARKASINDAN izler. Tıklayıp yürürken karakterin baktığı yöne
	# yavaşça döner (klavyeyle yürürken dönmez, yoksa tuşların yönü değişirdi).
	if karakter.yuruyor:
		kamera_yonu = lerp_angle(kamera_yonu, karakter.rotation.y, clampf(1.6 * delta, 0, 1))
	var ileri := Vector3(sin(kamera_yonu), 0, cos(kamera_yonu))
	var uzaklik := kamera_uzakligi(karakter.position, -ileri)
	var kamera_yeri := karakter.position - ileri * uzaklik + Vector3(0, 2.9 + uzaklik * 0.12 + (KAMERA_UZAKLIK - uzaklik) * 0.4, 0)
	var bakis := karakter.position + ileri * 4.0 + Vector3(0, 1.9, 0)
	if karakter.position.z > 30:   # girişte tabelalar okunsun diye biraz geride ve alçakta
		kamera_yeri = karakter.position + Vector3(-1.0, 3.8, 10.0)
		bakis = karakter.position + Vector3(0.5, 2.2, -4.0)
	if bulundugu_durak == "bati":
		kamera_yeri = BATI_ALAN_ONU + Vector3(5.0, 4.7, 10.0)
		bakis = BATI_ALAN_ONU + Vector3(-6.0, 3.0, -2.5)
	elif bulundugu_durak == "dogu":
		kamera_yeri = DOGU_ALAN_ONU + Vector3(-5.0, 4.7, 10.0)
		bakis = DOGU_ALAN_ONU + Vector3(6.0, 3.0, -2.5)
	elif bulundugu_durak == "lokanta":
		kamera_yeri = LOKANTA_ONU + Vector3(-5.0, 3.4, 4.5)
		bakis = LOKANTA_ONU + Vector3(3.0, 1.6, 2.6)
	var hiz := clampf(3.0 * delta, 0, 1)
	kamera.global_position = kamera.global_position.lerp(kamera_yeri, hiz)
	kamera_bakisi = kamera_bakisi.lerp(bakis, hiz)
	kamera.look_at(kamera_bakisi)
	durak_kontrol()
	siradakini_goster()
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
	durak_isareti()
	if yakindaki == "":
		%SagPanel.visible = false
	elif yakindaki == "lokanta":
		lokanta_goster()
	else:
		alana_vardi(duraklar[yakindaki])


# ---------------------------------------------------------------------
# PANELLER (Çapa tabanlı yerleşim, alt çubukla asla çakışmaz)
# ---------------------------------------------------------------------
func sayfayi_ac(sira: int) -> void:
	gezi.ac(il["il"], Oyun.hedef, sira)
	geziyi_yerlestir()
	durak_isareti()


func album_basligi(ad: String, metin: String) -> void:
	%Rozet.hide()
	%RozetSimge.hide()
	%PanelBaslik.tooltip_text = metin
	%PanelBaslik.add_theme_color_override("font_color", Cini.LACIVERT)
	var boy := 31
	while boy > 19 and Cini.BASLIK.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x > 394:
		boy -= 1
	%PanelBaslik.add_theme_font_size_override("font_size", boy)
	%PanelBaslik.text = ad


func konusan(tur: String, ad: String, metin: String, renk: Color) -> void:
	%Portre.texture = portreler[tur]
	%RehberAdi.text = ad
	%RehberAdi.add_theme_color_override("font_color", renk)
	var b: StyleBoxFlat = %Balon.get_theme_stylebox("panel").duplicate()
	b.border_color = renk
	b.set_border_width_all(0)
	b.bg_color = Color("fffaf036")
	b.content_margin_top = 2
	b.content_margin_bottom = 2
	b.content_margin_right = 3
	b.border_width_left = 3
	b.set_corner_radius_all(9)
	b.corner_radius_top_left = 0
	%Balon.add_theme_stylebox_override("panel", b)
	var c: StyleBoxFlat = %PortreCerceve.get_theme_stylebox("panel").duplicate()
	c.border_color = Cini.LACIVERT
	c.set_border_width_all(3)
	c.bg_color = Cini.ALTIN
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
	tepsi.visible = seffaf_yemek_modu
	if seffaf_yemek_modu:
		%Galeri.add_theme_stylebox_override("panel", lokanta_cerceve_stili)
		%Resim.material = null
		%Resim.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	else:
		%Galeri.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		%Resim.material = galeri_materyali
		%Resim.stretch_mode = TextureRect.STRETCH_SCALE
	if buyuk:
		resim_boyunu_ayarla()
	else:
		%Resim.custom_minimum_size.y = 110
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
		galeri_materyali.set_shader_parameter("kutu_oran", %Resim.size.x / maxf(%Resim.size.y, 1.0))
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
		var cip := Label.new()
		cip.text = ("✔ " if var_mi else "") + malzemeler[i] + ("" if alan_sirasi >= 0 else "  ›  " + alanlar[sira]["alan"])
		cip.add_theme_font_size_override("font_size", 16 if Ekran.dik else 15)
		cip.add_theme_color_override("font_color", Color.WHITE)
		var renk := Cini.YESIL if var_mi else tur_rengi(alanlar[sira])
		cip.add_theme_stylebox_override("normal", Cini.baski(renk, 8, 2))
		%Urunler.add_child(cip)
	%Urunler.visible = true


func lokanta_goster() -> void:
	panel_modu = "lokanta"
	Oyun.lokanta_goruldu = true
	dugmeleri_guncelle()
	album_basligi(il["yemek"], "Coğrafi işaretli lezzet")
	galeri_ac([il["gorsel"]] if Veri.gorsel_yukle(il["gorsel"]) else [], true, true)
	%RehberSatiri.visible = true
	konusan("asci", "Aşçı", il.get("bilgi", "") + " İki miras alanını gez. Her doğru cevap sana bir ürün kazandırır.", RENK_LOKANTA)
	urun_cipleri(-1)
	%Urunler.visible = Ekran.dik      # yatayda aynı bilgi soldaki alışveriş listesinde
	%SoruMetni.visible = false
	%SoruSonuc.visible = false
	%Secenekler.visible = false
	%DevamDugmesi.visible = true
	%DevamDugmesi.disabled = false
	%DevamDugmesi.text = "Ürünleri ara  •  %s ›" % alanlar[0]["alan"]
	sayfayi_ac(-1)
	%SagPanel.visible = true
	%Mesaj.text = "Aşçı %s yemeğini tanıttı. Şimdi ürünleri toplamak için iki miras alanını ziyaret edin." % il["yemek"]


func alana_vardi(durak: Dictionary) -> void:
	secilen_alan = durak["alan"]
	secilen_sira = durak["sira"]
	var anlatan := "kiz" if secilen_sira == 0 else "erkek"
	sayfayi_ac(secilen_sira)
	album_basligi(secilen_alan["alan"], secilen_alan["tur"])
	%Mesaj.text = "%s   •   %s     |     Rehberi dinle, soruları cevapla ve pasaportuna damga kazan." % [secilen_alan["tur"], secilen_alan["alan"]]
	%SagPanel.visible = true
	if not Oyun.lokanta_goruldu:
		panel_modu = "kilitli"
		galeri_ac([], false, false)
		%RehberSatiri.visible = true
		konusan(anlatan, "Gezgin rehber", "Hoş geldiniz! Önce LOKANTAYA uğrayın: aşçı size hangi ürünleri arayacağınızı anlatacak.", RENK_DOGAL)
		%Urunler.visible = false
		%SoruMetni.visible = false
		%SoruSonuc.visible = false
		%Secenekler.visible = false
		%DevamDugmesi.visible = true
		%DevamDugmesi.disabled = false
		%DevamDugmesi.text = "Önce Lokantaya Git ›"
		return
	panel_modu = "tanitim"
	var seri := Veri.galeri(Oyun.hedef, secilen_sira)
	if Oyun.hedef == 61 and secilen_sira == 0 and seri.size() >= 2:
		seri.push_front(seri.pop_at(1))
	galeri_ac(seri, true, false)
	%RehberSatiri.visible = true
	konusan(anlatan, "Gezgin rehber", secilen_alan.get("rehber", ""), tur_rengi(secilen_alan))
	urun_cipleri(secilen_sira)
	%SoruMetni.visible = false
	%SoruSonuc.visible = false
	%Secenekler.visible = false
	%DevamDugmesi.visible = true
	if Oyun.alanin_eksik_urunu(Oyun.aktif(), Oyun.hedef, secilen_sira) == "" or Oyun.kalan_soru(secilen_alan["alan"]) <= 0:
		devam_dugmesini_alan_sonuna_ayarla()
	else:
		%DevamDugmesi.text = "Sorulara geç (%d soru hakkı) ›" % Oyun.kalan_soru(secilen_alan["alan"])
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
#   - 4 cevap: renkli ve numaralı büyük düğmeler, klavyeden 1-2-3-4
#   - Doğru cevapta kartpostala pasaport DAMGASI basılır
# ---------------------------------------------------------------------
const SECENEK_RENKLERI := [Cini.LACIVERT, Cini.DENIZ, Color("915318"), Color("773939")]
const SECENEK_SEKILLERI := ["1 ·", "2 ·", "3 ·", "4 ·"]

var soru_katmani: Control = null
var sk_kart: PanelContainer
var sk_satir: BoxContainer
var sk_sol: VBoxContainer
var sk_izgara: GridContainer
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


func soru_katmanini_kur() -> void:
	soru_katmani = Control.new()
	soru_katmani.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	soru_katmani.mouse_filter = Control.MOUSE_FILTER_STOP
	%Arayuz.add_child(soru_katmani)
	var karartma := ColorRect.new()
	karartma.color = Color("051c28c4")
	karartma.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	soru_katmani.add_child(karartma)
	var orta := CenterContainer.new()
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	soru_katmani.add_child(orta)

	sk_kart = PanelContainer.new()
	orta.add_child(sk_kart)
	sk_satir = BoxContainer.new()
	var satir := sk_satir
	satir.add_theme_constant_override("separation", 28)
	sk_kart.add_child(satir)

	# --- SOL: kartpostal ---
	sk_sol = VBoxContainer.new()
	var sol := sk_sol
	sol.add_theme_constant_override("separation", 8)
	satir.add_child(sol)
	sk_kartpostal = PanelContainer.new()
	sk_kartpostal.add_theme_stylebox_override("panel", Cini.pano(false, 11, 11, false))
	sk_kartpostal.rotation_degrees = -1.2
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
	sk_postal_yazi = Afis.etiket("", 22, Cini.LACIVERT)
	sk_postal_yazi.add_theme_font_override("font", Cini.BASLIK)
	sk_postal_yazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sol.add_child(sk_postal_yazi)
	sk_kaynak = Afis.etiket("", 13, Cini.DENIZ)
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
	sk_hak = Afis.cip("", 17, Cini.KAGIT)
	sk_hak.add_theme_stylebox_override("normal", Cini.baski(Cini.ATES, 12, 7))
	ust.add_child(sk_hak)
	sk_soru = Afis.etiket("", 25, Cini.LACIVERT)
	sk_soru.add_theme_font_override("font", Cini.BASLIK)
	sk_soru.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sk_soru.custom_minimum_size = Vector2(0, 105)
	sk_soru.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sag.add_child(sk_soru)
	sk_izgara = GridContainer.new()
	var izgara := sk_izgara
	izgara.add_theme_constant_override("h_separation", 14)
	izgara.add_theme_constant_override("v_separation", 14)
	sag.add_child(izgara)
	sk_dugmeler.clear()
	for i in 4:
		var d := Button.new()
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.alignment = HORIZONTAL_ALIGNMENT_LEFT
		d.add_theme_font_size_override("font_size", 22)
		Cini.dugme(d, SECENEK_RENKLERI[i])
		d.pressed.connect(_on_secenek.bind(i))
		izgara.add_child(d)
		sk_dugmeler.append(d)
	sk_sonuc = Afis.etiket("", 19, Color.WHITE)
	sk_sonuc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sag.add_child(sk_sonuc)
	sk_devam = Button.new()
	Cini.dugme(sk_devam, Cini.ATES)
	sk_devam.custom_minimum_size = Vector2(0, 52)
	sk_devam.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sk_devam.add_theme_font_size_override("font_size", 22)
	sk_devam.pressed.connect(_on_soru_devam)
	sag.add_child(sk_devam)
	sk_kart.resized.connect(func(): Ekran.sigdir(sk_kart, 30))
	soruyu_diz()


# Soru kartı: yatayda fotoğraf solda, dik ekranda üstte
func soruyu_diz() -> void:
	var dik := Ekran.dik
	sk_kart.custom_minimum_size.x = Ekran.en(1214, 44)
	sk_kart.add_theme_stylebox_override("panel", Cini.pano(false, 32 if dik else 52, 40 if dik else 44))
	sk_satir.vertical = dik
	sk_satir.add_theme_constant_override("separation", 14 if dik else 28)
	sk_sol.custom_minimum_size.x = 0 if dik else 400
	sk_kartpostal.custom_minimum_size = Vector2(0, 236) if dik else Vector2(390, 230 if Ekran.basik else 282)
	sk_izgara.columns = 1 if dik else 2
	sk_izgara.add_theme_constant_override("v_separation", 10 if dik else 14)
	sk_soru.custom_minimum_size.y = 76 if dik else (90 if Ekran.basik else 105)
	for d in sk_dugmeler:
		d.custom_minimum_size = Vector2(0, 64) if dik else Vector2(300, 72 if Ekran.basik else 81)
	sk_postal_yazi.visible = not dik


func soru_katmanini_ac(acik: bool) -> void:
	soru_katmani.visible = acik
	%UstCubuk.visible = not acik
	%AltCubuk.visible = not acik
	if acik:
		%SagPanel.visible = false
	else:
		gezi.hide()


func sk_urunleri_yaz() -> void:
	for c in sk_urunler.get_children():
		c.queue_free()
	var toplanan: Array = Oyun.aktif()["dolap"].get(Oyun.hedef, [])
	for urun in Veri.alanin_urunleri(Oyun.hedef, secilen_sira):
		var var_mi: bool = urun in toplanan
		var cip := Afis.cip(("✔ " if var_mi else "🧺 ") + urun, 17, Color.WHITE)
		cip.add_theme_stylebox_override("normal", Cini.baski(Cini.YESIL if var_mi else Cini.BAKIR, 12, 6))
		sk_urunler.add_child(cip)


func soru_sor() -> void:
	if soru_katmani == null:
		soru_katmanini_kur()
	panel_modu = "soru"
	var renk := tur_rengi(secilen_alan)
	sk_rozet.text = "  %s · %s  " % [secilen_alan.get("tur", ""), secilen_alan["alan"]]
	sk_rozet.add_theme_stylebox_override("normal", Cini.baski(renk, 12, 7))
	sk_hak.text = "Soru hakkı  ·  %d" % Oyun.kalan_soru(secilen_alan["alan"])
	# Kartpostal: miras alanının fotoğrafları sırayla
	var fotolar: Array = Veri.galeri(Oyun.hedef, secilen_sira)
	if not fotolar.is_empty():
		var dosya: String = fotolar[sk_foto_no % fotolar.size()]
		sk_foto_no += 1
		sk_foto.texture = Veri.gorsel_yukle(dosya)
		sk_kaynak.text = Veri.gorsel_kaynagi(dosya)
	sk_kartpostal.visible = not fotolar.is_empty()
	sk_kaynak.visible = not fotolar.is_empty()
	sk_postal_yazi.text = "%s   ·   %s" % [il["il"], secilen_alan["alan"]]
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
		d.add_theme_stylebox_override("disabled", Cini.baski(SECENEK_RENKLERI[i]))
	sk_sonuc.visible = false
	sk_devam.visible = false
	soru_katmanini_ac(true)
	sk_kart.modulate.a = 0.0
	Ekran.sigdir.call_deferred(sk_kart, 30)
	var t := sk_kart.create_tween()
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
			d.add_theme_stylebox_override("disabled", Cini.baski(Color("147044"), 10, 5, Cini.Bicim.PUL))
		elif k == i:
			d.text = "✘  " + soru["secenekler"][k]
			d.add_theme_stylebox_override("disabled", Cini.baski(Cini.ATES))
		else:
			d.add_theme_stylebox_override("disabled", Cini.baski(Color("5a6b71")))
	var sonuc: Dictionary = Oyun.cevap_ver(dogru, secilen_alan["alan"], secilen_sira, soru["metin"])
	var urun: String = sonuc["urun"]
	if dogru:
		sk_sonuc.text = ("✔ Doğru! Rehberin hediyesi: %s" % urun) if urun != "" else "✔ Doğru!"
		if sonuc["seri"] >= 3:
			sk_sonuc.text += "   🔥 %d'li seri!" % sonuc["seri"]
		sk_sonuc.add_theme_stylebox_override("normal", Cini.baski(Cini.YESIL, 14, 8))
		Ses.cal("seri" if sonuc["seri"] >= 3 else "dogru")
		if urun != "":
			Ses.cal("urun")
			Afis.ucan_yazi(%Arayuz, "🧺 +" + urun, sk_foto.global_position + Vector2(65, 130), Color(0.55, 1.0, 0.55))
		if sonuc["bonus"] > 0:
			Afis.ucan_yazi(%Arayuz, "+%d puan" % sonuc["bonus"], sk_sonuc.global_position + Vector2(sk_sonuc.size.x - 160, -10), Color(1, 0.85, 0.3))
		if sonuc["damga"]:
			damga_bas()
		Afis.konfeti(%Arayuz, 40)
		urun_kazanildi(urun)
	else:
		sk_sonuc.text = "✘ Olmadı. Doğru cevap: %s" % soru["secenekler"][soru["dogru"]]
		sk_sonuc.add_theme_stylebox_override("normal", Cini.baski(Cini.ATES, 14, 8))
		Ses.cal("yanlis")
		var t := sk_kart.create_tween()
		for k in 4:
			t.tween_property(sk_kart, "position:x", sk_kart.position.x + (8 if k % 2 == 0 else -8), 0.04)
		t.tween_property(sk_kart, "position:x", sk_kart.position.x, 0.04)
	sk_sonuc.visible = true
	sk_hak.text = "Soru hakkı  ·  %d" % Oyun.kalan_soru(secilen_alan["alan"])
	sk_urunleri_yaz()
	ust_bilgiyi_yaz()
	tezgahi_guncelle()
	urun_cipleri(secilen_sira)
	dugmeleri_guncelle()
	sk_alan_bitti = Oyun.kalan_soru(secilen_alan["alan"]) <= 0 or Oyun.alanin_eksik_urunu(Oyun.aktif(), Oyun.hedef, secilen_sira) == ""
	sk_devam.visible = true
	if not sk_alan_bitti:
		sk_devam.text = "Bir soru daha (%d hak) ›%s" % [Oyun.kalan_soru(secilen_alan["alan"]), enter_yazisi()]
	elif sehir_bitti():
		sk_devam.text = "🎉 Şehir tamam! Mutfağa dön ve pişir ›" + enter_yazisi()
	else:
		var oteki := "dogu" if bulundugu_durak == "bati" else "bati"
		sk_devam.text = ("Alan tamam ✔  Şimdi: %s ›%s" % [duraklar[oteki]["alan"]["alan"], enter_yazisi()]) if duraklar.has(oteki) else "Devam ›"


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
		%DevamDugmesi.text = "🏠 Mutfağa Dön ve Pişir ›" + enter_yazisi()
		%MutfagaDonDugmesi.visible = true
		return
	var oteki := "dogu" if bulundugu_durak == "bati" else "bati"
	if duraklar.has(oteki):
		panel_modu = "oteki_alan"
		%DevamDugmesi.text = "Alan tamam ✔  •  %s ›" % duraklar[oteki]["alan"]["alan"]
	else:
		panel_modu = "sehir_bitti"
		%DevamDugmesi.text = "🏠 Mutfağa Dön ›"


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
		d.text = "%s%s" % [a["alan"], " ✔" if tamam else ""]
		d.disabled = not Oyun.lokanta_goruldu


func ust_bilgiyi_yaz() -> void:
	var oyuncu: Dictionary = Oyun.aktif()
	var o_hex: String = Oyun.OYUNCU_RENKLERI[Oyun.sira % 4].lightened(0.25).to_html(false)
	var toplanan: Array = oyuncu["dolap"].get(Oyun.hedef, [])
	var parcalar: Array = []
	for urun in il["malzemeler"]:
		parcalar.append(("[color=#7CFC8A]✔ %s[/color]" if urun in toplanan else "[color=#FFD27A]□ %s[/color]") % urun)
	var haklar: Array = []
	for a in alanlar:
		haklar.append("%d. durak • %d" % [haklar.size() + 2, Oyun.kalan_soru(a["alan"])])
	%BilgiEtiketi.add_theme_font_size_override("normal_font_size", 16)
	%BilgiEtiketi.text = "[color=#%s][b]● Oyuncu %d[/b][/color]  |  [b]%s[/b]  |  %s  |  Soru hakkı   %s" % [
		o_hex, oyuncu["no"], il["il"], "  ".join(parcalar), ", ".join(haklar)]
	%BilgiEtiketi.text += "  |  ⭐ %d puan" % Oyun.puan(oyuncu)
	if Oyun.olay_mu("bereket") or Oyun.festival_ili_mi(Oyun.hedef):
		%BilgiEtiketi.text += "  |  [color=#FFD27A]%s[/color]" % Oyun.olay["baslik"]
