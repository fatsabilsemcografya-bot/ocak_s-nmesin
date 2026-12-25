# =====================================================================
# tabela.gd  -  ŞEHİRDEKİ TABELALAR (kodla yapılan 3D tabelalar)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Giriş, yön ve lokanta tabelaları defterin lacivert isimliğini paylaşır.
# Gezi panosunun boş kâğıdına her alanın gerçek fotoğrafları asılır.
# Yazılar Label3D ile yazılır; büyük yazı tipi + kalın kenar = uzaktan okunur.
# =====================================================================
class_name Tabela

const DIREK_RENGI := Color("383837")
const YAZI_TIPI := preload("res://yazitipi/kalin.tres")
const ALTIN := Color(0.85, 0.65, 0.2)


# Türkçe büyük harf: "Kayseri" -> "KAYSERİ" (Godot'nun to_upper'ı i'yi I yapar)
static func buyuk_harf(metin: String) -> String:
	return metin.replace("i", "İ").replace("ı", "I").to_upper()


static func yazi(metin: String, boy: float, renk: Color, kenar: Color = Color(0, 0, 0, 0)) -> Label3D:
	var y := Label3D.new()
	y.text = metin
	y.font_size = 128
	y.pixel_size = boy / 128.0     # boy = harf yüksekliği (metre)
	y.modulate = renk
	y.outline_size = 0 if kenar.a == 0 else 24
	y.outline_modulate = kenar
	y.double_sided = false
	y.font = YAZI_TIPI
	y.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return y


static func levha(boy: Vector3, renk: Color, yer: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = boy
	m.material_override = StandardMaterial3D.new()
	m.material_override.albedo_color = renk
	m.position = yer
	return m


static func direk(yukseklik: float, x: float) -> MeshInstance3D:
	var d := MeshInstance3D.new()
	d.mesh = CylinderMesh.new()
	d.mesh.top_radius = 0.07
	d.mesh.bottom_radius = 0.07
	d.mesh.height = yukseklik
	d.material_override = StandardMaterial3D.new()
	d.material_override.albedo_color = DIREK_RENGI
	d.material_override.metallic = 0.5
	d.position = Vector3(x, yukseklik / 2, -0.13)   # direk levhanın arkasında
	return d


# Yol kenarındaki levhaların pirinç halkası ve dağları yazı dışında kalır.
static func etiket(t: Node3D, en: float, boy: float, y: float, metin: String, alt := "") -> void:
	var pano := islemeli_pano(LEVHA, LEVHA_ALANI, en, boy)
	pano.position.y = y
	t.add_child(pano)
	var ad := isimlik(metin, en * 0.58, boy * (0.46 if alt.is_empty() else 0.31))
	ad.position = Vector3(-en * 0.085, y + boy * (0.12 if not alt.is_empty() else 0.0), 0.06)
	t.add_child(ad)
	if not alt.is_empty():
		var aciklama := yazi(alt, boy * 0.17, Cini.ALTIN, Cini.LACIVERT)
		aciklama.position = Vector3(ad.position.x, y - boy * 0.19, 0.06)
		t.add_child(aciklama)


static func giris(il: String, plaka: int) -> Node3D:
	var t := Node3D.new()
	for x in [-1.6, 1.6]:
		t.add_child(direk(3.2, x))
	etiket(t, 5.1, 1.55, 2.7, "%02d · %s" % [plaka, il], "Hoş geldiniz")
	return t


static func turistik(metin: String, alt_metin: String = "") -> Node3D:
	var t := Node3D.new()
	t.add_child(direk(3.0, 0))
	etiket(t, clampf(metin.length() * 0.29, 4.2, 6.0), 1.2, 2.6, metin, alt_metin)
	return t


# Ahşap kasanın ön yüzünde pirinç çıtalar ve dört köşede dövme rozetler.
static func kakma(t: Node3D, merkez: Vector3, en: float, boy: float) -> void:
	var pirinc := StandardMaterial3D.new()
	pirinc.albedo_color = Color("ffd180")
	pirinc.metallic = 0.34
	pirinc.roughness = 0.38
	for yon in [-1, 1]:
		var yatay := levha(Vector3(en, 0.038, 0.042), ALTIN, merkez + Vector3(0, yon * boy / 2, 0))
		var dikey := levha(Vector3(0.038, boy, 0.042), ALTIN, merkez + Vector3(yon * en / 2, 0, 0))
		for parca in [yatay, dikey]:
			parca.material_override = pirinc
			t.add_child(parca)
		for y in [-1, 1]:
			var kosede := merkez + Vector3(yon * (en / 2 - 0.08), y * (boy / 2 - 0.08), 0.016)
			var pul := levha(Vector3(0.15, 0.15, 0.04), ALTIN, kosede)
			pul.rotation_degrees.z = 45
			pul.material_override = pirinc
			t.add_child(pul)
			t.add_child(Mekan.parca(Doga.top(0.052), Cini.DENIZ, kosede + Vector3(0, 0, 0.025)))


static func ahsap(boy: Vector3, yer: Vector3) -> MeshInstance3D:
	var tahta := levha(boy, Color.WHITE, yer)
	tahta.material_override = Atolye.yuzey(Atolye.AHSAP, Color("9e6f58"), 0.52)
	return tahta


const LEVHA := preload("res://gorseller/defter/levha.webp")
const LEVHA_ALANI := Rect2(42, 45, 1166, 211)


# Yazının genişliğini harf sayısı yerine gerçek yazı tipinden ölç.
static func isimlik(metin: String, en: float, boy: float) -> Label3D:
	var olcu := Cini.BASLIK.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 128)
	var harf_boyu := minf(boy, 128 * en / maxf(1.0, olcu.x))
	var ad := yazi(metin, harf_boyu, Cini.KAGIT, Cini.LACIVERT)
	ad.font = Cini.BASLIK
	ad.outline_size = 10
	return ad


static func islemeli_pano(doku: Texture2D, alan: Rect2, en: float, boy: float) -> Sprite3D:
	var pano := Sprite3D.new()
	pano.texture = doku
	pano.region_enabled = true
	pano.region_rect = alan
	pano.pixel_size = en / alan.size.x
	pano.scale.y = boy / (alan.size.y * pano.pixel_size)
	pano.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	pano.alpha_scissor_threshold = 0.44
	pano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	pano.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return pano


# Lokanta tabelası uzun yemek adlarında da bilgi kartının arkasına taşmaz.
static func lokanta(yemek: String) -> Node3D:
	var t := Node3D.new()
	etiket(t, 6.2, 1.55, 0.0, yemek, "Coğrafi işaretli lezzet")
	return t


# Fotoğraflı bilgi panosu (fotoğraf + başlık + küçük kaynak yazısı)
static func pano(resim: Texture2D, baslik: String, kaynak: String) -> Node3D:
	var t := Node3D.new()
	t.add_child(direk(1.4, -1.0))
	t.add_child(direk(1.4, 1.0))
	t.add_child(ahsap(Vector3(2.7, 2.2, 0.08), Vector3(0, 2.4, 0)))   # ahşap çerçeve
	kakma(t, Vector3(0, 2.4, 0.05), 2.56, 2.08)
	if resim:
		var foto := MeshInstance3D.new()
		foto.mesh = QuadMesh.new()
		var oran := float(resim.get_width()) / resim.get_height()
		foto.mesh.size = Vector2(minf(2.5, 1.7 * oran), minf(1.7, 2.5 / oran))
		var m := StandardMaterial3D.new()
		m.albedo_texture = resim
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED   # fotoğraf gölgede kararmasın
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		foto.material_override = m
		foto.position = Vector3(0, 2.5, 0.05)
		t.add_child(foto)
	var b := yazi(baslik, 0.24, Color.WHITE, Color(0.2, 0.1, 0.03))
	b.position = Vector3(0, 3.75, 0.05)
	t.add_child(b)
	var k := yazi(kaynak, 0.07, Color(1, 0.95, 0.85))
	k.position = Vector3(0, 1.45, 0.05)
	t.add_child(k)
	return t



# Kâğıt üzerindeki başlık ve fotoğrafların boyutları levha.webp ile orantılı.
const CERCEVE_3B := preload("res://veri/cerceve_3b.gdshader")
const PANO_EN := 6.65
const PANO_BOY := 5.55


static func galeri_panosu(resimler: Array, baslik: String) -> Node3D:
	var pano := Node3D.new()
	var ahsap_pano := islemeli_pano(LEVHA, Rect2(Vector2.ZERO, LEVHA.get_size()), PANO_EN, PANO_BOY)
	ahsap_pano.position.y = PANO_BOY * 0.49
	pano.add_child(ahsap_pano)

	var ad := isimlik(baslik, PANO_EN * 0.493, 0.40)
	ad.position = Vector3(-PANO_EN * 0.087, PANO_BOY * 0.865, 0.045)
	pano.add_child(ad)

	var adet := mini(resimler.size(), 3)
	for i in adet:
		if resimler[i] == null:
			continue
		var aralik := PANO_EN * 0.778 / adet
		var x := (i - (adet - 1) * 0.5) * aralik
		var kart := foto_cerceve(resimler[i], minf(2.94, aralik - 0.08), 1.85)
		kart.position = Vector3(x, PANO_BOY * 0.54, 0.05)
		kart.rotation.z = x * 0.024
		pano.add_child(kart)
	return pano


static func foto_cerceve(resim: Texture2D, en: float, boy: float) -> MeshInstance3D:
	var foto := MeshInstance3D.new()
	foto.mesh = QuadMesh.new()
	foto.mesh.size = Vector2(en, boy)
	var m := ShaderMaterial.new()
	m.shader = CERCEVE_3B
	m.set_shader_parameter("resim", resim)
	m.set_shader_parameter("kutu_oran", en / boy)
	foto.material_override = m
	foto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return foto


# Yol gösteren yön levhası (birden çok satır): [["↑", "Lokanta"], ["←", "Kale"]]
static func yon_levhasi(satirlar: Array) -> Node3D:
	var t := Node3D.new()
	t.add_child(direk(3.4, 0))
	var en := 3.6
	for s in satirlar:
		en = maxf(en, s[1].length() * 0.24 + 1.2)
	for i in satirlar.size():
		var y := 3.2 - i * 0.78
		var renk: Color = satirlar[i][2] if satirlar[i].size() > 2 else Cini.LACIVERT
		t.add_child(levha(Vector3(en + 0.1, 0.72, 0.08), Cini.KAGIT, Vector3(0, y, 0)))
		var zemin := levha(Vector3(en, 0.62, 0.1), renk.darkened(0.12), Vector3(0, y, 0))
		zemin.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED   # güneşte solmasın
		t.add_child(zemin)
		var ok := yazi(satirlar[i][0], 0.42, Color.WHITE)
		ok.position = Vector3(-en / 2 + 0.35, y, 0.10)
		t.add_child(ok)
		var ad := isimlik(satirlar[i][1], en - 1, 0.34)
		ad.outline_size = 0
		ad.position = Vector3(0.2, y, 0.10)
		t.add_child(ad)
	return t
