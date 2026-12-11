# =====================================================================
# tabela.gd  -  ŞEHİRDEKİ TABELALAR (kodla yapılan 3D tabelalar)
# Yazan: Öğrenci __
# YZ beyanı: Bu dosyanın ilk iskeleti yapay zekâ desteğiyle hazırlandı.
#
# Türkiye'deki gerçek yol tabelalarından esinlendik:
#   giris(il, plaka)      : şehir girişi - beyaz zemin, siyah yazı, plaka numarası
#   turistik(metin)       : KAHVERENGİ turistik tabela - beyaz yazı (miras alanları)
#   lokanta(yemek)        : lokantanın üstündeki tabela
#   pano(resim, baslik)   : miras alanının önündeki fotoğraflı bilgi panosu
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


# Şehir girişi: "38 KAYSERİ" (Türkiye'deki il giriş tabelaları gibi)
static func giris(il: String, plaka: int) -> Node3D:
	var t := Node3D.new()
	t.add_child(direk(3.4, -1.6))
	t.add_child(direk(3.4, 1.6))
	t.add_child(levha(Vector3(4.2, 1.7, 0.1), Color(0.1, 0.1, 0.1), Vector3(0, 2.7, 0)))      # siyah çerçeve
	t.add_child(levha(Vector3(4.0, 1.5, 0.12), Color(0.97, 0.97, 0.97), Vector3(0, 2.7, 0)))  # beyaz zemin
	var ad := yazi(buyuk_harf(il), 0.55, Color(0.05, 0.05, 0.05))
	ad.position = Vector3(0.35, 2.85, 0.07)
	t.add_child(ad)
	var hos := yazi("Hoş geldiniz", 0.28, Color(0.2, 0.2, 0.2))
	hos.position = Vector3(0.35, 2.3, 0.07)
	t.add_child(hos)
	# Plaka kutusu (mavi şeritli)
	t.add_child(levha(Vector3(0.95, 0.6, 0.13), Color(0.1, 0.25, 0.7), Vector3(-1.45, 2.7, 0)))
	var no := yazi("%02d" % plaka, 0.42, Color.WHITE)
	no.position = Vector3(-1.45, 2.7, 0.08)
	t.add_child(no)
	return t


# Kahverengi turistik tabela (Türkiye'de müze, ören yeri, tabiat alanı tabelaları)
static func turistik(metin: String, alt_metin: String = "") -> Node3D:
	var t := Node3D.new()
	t.add_child(direk(3.0, 0))
	var genislik := maxf(2.4, metin.length() * 0.2 + 0.6)
	t.add_child(levha(Vector3(genislik + 0.12, 1.12, 0.08), Color.WHITE, Vector3(0, 2.6, 0)))
	t.add_child(levha(Vector3(genislik, 1.0, 0.1), Color(0.45, 0.25, 0.1), Vector3(0, 2.6, 0)))
	var y := yazi(metin, 0.36, Color.WHITE)
	y.position = Vector3(0, 2.75 if alt_metin != "" else 2.6, 0.06)
	t.add_child(y)
	if alt_metin != "":
		var a := yazi(alt_metin, 0.2, Color(1, 0.92, 0.75))
		a.position = Vector3(0, 2.38, 0.06)
		t.add_child(a)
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


# Lokanta tabelası: "KAYSERİ MANTISI" (coğrafi işaretli yemek)
static func lokanta(yemek: String) -> Node3D:
	var t := Node3D.new()
	var genislik := maxf(4.0, yemek.length() * 0.28 + 1.0)
	t.add_child(ahsap(Vector3(genislik + 0.27, 1.47, 0.11), Vector3.ZERO))
	kakma(t, Vector3(0, 0, 0.078), genislik + 0.04, 1.24)
	t.add_child(levha(Vector3(genislik, 1.2, 0.12), Cini.LACIVERT, Vector3.ZERO))
	var y := yazi(buyuk_harf(yemek), 0.45, Color(1, 0.95, 0.8))
	y.font = Cini.BASLIK
	y.position = Vector3(0, 0.15, 0.08)
	t.add_child(y)
	var ci := yazi("★ Coğrafi işaretli lezzet ★", 0.2, Color(1, 0.85, 0.4))
	ci.position = Vector3(0, -0.35, 0.07)
	t.add_child(ci)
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



# Fotoğraf galerisi panosu: 3 fotoğraf, her biri altın yaldızlı çerçevede.
# renk: başlık şeridinin rengi (kültürel miras bordo, doğal miras yeşil)
static func galeri_panosu(resimler: Array, baslik: String, renk: Color) -> Node3D:
	var t := Node3D.new()
	for x in [-2.2, 2.2]:
		t.add_child(direk(1.6, x))
	t.add_child(ahsap(Vector3(5.36, 3.8, 0.14), Vector3(0, 3.2, 0)))     # ahşap pano
	t.add_child(levha(Vector3(5.2, 0.7, 0.16), renk, Vector3(0, 4.65, 0)))                     # başlık şeridi
	kakma(t, Vector3(0, 3.2, 0.091), 5.17, 3.57)
	var serit := levha(Vector3(4.88, 0.26, 0.03), Color.WHITE, Vector3(0, 1.77, 0.085))
	serit.material_override = Atolye.yuzey(Atolye.CINI, Color.WHITE, 1.9)
	t.add_child(serit)
	var sacak := ahsap(Vector3(5.68, 0.18, 0.50), Vector3(0, 5.16, 0))
	t.add_child(sacak)
	var b := yazi(baslik, minf(0.40, 7.4 / maxf(1, baslik.length())), Cini.KAGIT, renk.darkened(0.5))
	b.font = Cini.BASLIK
	b.position = Vector3(0, 4.67, 0.1)
	t.add_child(b)
	var n := mini(resimler.size(), 3)
	for i in n:
		var x := 0.0 if n == 1 else (-1.65 + i * 1.65 if n == 3 else -1.1 + i * 2.2)
		var en := 3.1 if n == 1 else (2.06 if n == 2 else 1.54)
		var cerceve := Node3D.new()
		cerceve.position = Vector3(x, 3.12, 0.08)
		t.add_child(cerceve)
		var sekiller := [2, 1, 3] if n == 3 else [2, 0]
		cerceve.add_child(foto_cerceve(resimler[i], en, minf(en * 0.96, 2.13), sekiller[i % sekiller.size()], [-0.05, 0.03, 0.06][i % 3]))
	return t


# Şekilli (yuvarlak köşe / oval / kemer / dalgalı) yaldız çerçeveli fotoğraf.
# Çerçeve ve kırpma veri/cerceve_3b.gdshader içinde çizilir; düz dikdörtgen görünmez.
const CERCEVE_3B := preload("res://veri/cerceve_3b.gdshader")
static func foto_cerceve(resim: Texture2D, en: float, boy: float, sekil: int = 0, egim: float = 0.0) -> Node3D:
	var c := Node3D.new()
	if resim == null:
		return c
	var foto := MeshInstance3D.new()
	foto.mesh = QuadMesh.new()
	foto.mesh.size = Vector2(en, boy) * 1.07
	var m := ShaderMaterial.new()
	m.shader = CERCEVE_3B
	m.set_shader_parameter("resim", resim)
	m.set_shader_parameter("sekil", sekil)
	m.set_shader_parameter("kutu_oran", en / boy)
	m.set_shader_parameter("egim", egim)
	foto.material_override = m
	foto.position = Vector3(0, 0, 0.08)
	c.add_child(foto)
	# Pirinç çivi: fotoğraf panoya asılı dursun
	var civi := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.06; sm.height = 0.1
	civi.mesh = sm
	var cm := StandardMaterial3D.new(); cm.albedo_color = ALTIN; cm.metallic = 0.8; cm.roughness = 0.3
	civi.material_override = cm
	civi.position = Vector3(0, boy * 0.5 + 0.02, 0.1)
	c.add_child(civi)
	return c


# Yol gösteren kahverengi yön levhası (birden çok satır): [["↑", "Lokanta"], ["←", "Kale"]]
static func yon_levhasi(satirlar: Array) -> Node3D:
	var t := Node3D.new()
	t.add_child(direk(3.4, 0))
	var en := 3.6
	for s in satirlar:
		en = maxf(en, s[1].length() * 0.24 + 1.2)
	for i in satirlar.size():
		var y := 3.2 - i * 0.78
		var renk: Color = satirlar[i][2] if satirlar[i].size() > 2 else Color(0.45, 0.25, 0.1)
		t.add_child(levha(Vector3(en + 0.1, 0.72, 0.08), Color.WHITE, Vector3(0, y, 0)))
		t.add_child(levha(Vector3(en, 0.62, 0.1), renk, Vector3(0, y, 0)))
		var ok := yazi(satirlar[i][0], 0.42, Color.WHITE)
		ok.position = Vector3(-en / 2 + 0.35, y, 0.06)
		t.add_child(ok)
		var ad := yazi(satirlar[i][1], 0.34, Color.WHITE)
		ad.position = Vector3(0.2, y, 0.06)
		t.add_child(ad)
	return t
